class_name GearRules
extends RefCounted
## Self-tests for separate armour: the rules in Gear.gd, what the pieces do to a hero in a fight,
## what is drawn on the rig, the forge and the well. Each prints one "GEAR TEST <name>: ... -> ok"
## line (or FAILED); see AutoBot's scenes "gearrules" (in a dungeon) and "gearhub" (in the town).
## Run them once as each being: the sets differ.

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("GEAR TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


static func _near(a: float, b: float, tol: float = 0.011) -> bool:
	return absf(a - b) <= tol


## The hero in its own set as new: every piece first form, whole, nothing tempered, as the save holds it.
static func _new_set(bot) -> Hero:
	var hero: Hero = bot.main.hero
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(hero.being)
	hero.dive = false
	hero.wear_gear(false)
	hero.gear_aim = ""
	hero.gear_events.clear()
	hero.drop_statuses()
	hero.invulnerable = 0.0
	hero.hp = hero.max_hp
	hero.stamina = hero.max_stamina
	return hero


static func _drops(bot) -> int:
	var n := 0
	for c in bot.main.level.fx.get_children():
		if c is GearRig.Drop:
			n += 1
	return n


## How many armour models a being's whole set is drawn as (twins and the two parts of a cut piece each count).
## What it carries in its hands (a sword, a shield) is not armour and is not counted.
static func _models(being: String) -> int:
	var n := 0
	for row in GearRig.fits(being):
		if Gear.SLOTS.has(String(row["slot"])):
			n += 1
	return n


## A being in plate of its own: the armour is part of its model, so nothing of its set is drawn as a separate
## model, hangs loose or flies off (the Knight: see KnightRules). The rules of its gear are everyone's.
static func _own_plate(being: String) -> bool:
	return _models(being) == 0


## The form of a place as it is seen on the hero: the form drawn there, or, for a being in plate of its own
## (nothing of its set is drawn), the form the rules say is worn there. 0 = broken or off.
static func _seen(hero: Hero, slot: String) -> int:
	if _own_plate(hero.being):
		return Gear.form(hero.gear, slot) if Gear.intact(hero.gear, slot) else 0
	return int(hero.gear_rig.shown.get(slot, 0))


## How many models the Armourer's stand shows a being's whole set as.
static func _stand_models(being: String) -> int:
	var n := 0
	for row in GearRig.stand_rows(being):
		if Gear.SLOTS.has(String(row["slot"])):
			n += 1
	return n


## Triangles in a list of mesh instances.
static func _tris_of(meshes: Array) -> int:
	var n := 0
	for mi in meshes:
		var mesh := (mi as MeshInstance3D).mesh
		if mesh != null:
			for s in mesh.get_surface_count():
				n += mesh.surface_get_array_index_len(s) / 3
	return n


## The middle of what a list of mesh instances draws, in the world.
static func _centre_of(meshes: Array) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m != null and m.mesh != null and m.is_inside_tree():
			sum += m.global_transform * m.mesh.get_aabb().get_center()
			n += 1
	return sum / float(maxi(n, 1))


static func _hit(hero: Hero, dmg: float, opts: Dictionary = {}) -> float:
	hero.invulnerable = 0.0
	return hero.take_damage(dmg, null, Vector3.ZERO, opts)


# --- 1. the rules by themselves -----------------------------------------------------------------------
static func rules(bot) -> void:
	var st := Gear.fresh()
	var fresh_ok := Gear.whole(st) and _near(Gear.dur(st, "head"), 100.0) and _near(Gear.dur(st, "shoulders"), 100.0) \
		and _near(Gear.dur(st, "chest"), 130.0) and _near(Gear.dur(st, "limbs"), 90.0) and Gear.form(st, "shoulders") == 1
	var where := [Gear.struck_slot(0.0), Gear.struck_slot(0.399), Gear.struck_slot(0.40), Gear.struck_slot(0.649),
		Gear.struck_slot(0.65), Gear.struck_slot(0.849), Gear.struck_slot(0.85), Gear.struck_slot(0.9999)]
	var where_ok := where == ["chest", "chest", "shoulders", "shoulders", "limbs", "limbs", "head", "head"]
	# a blow of 20 on a chest piece: it takes 35% (7) on itself and wears by 7 x 2 + 2 = 16
	var hit := Gear.take_blow("nightfox", st, 20.0, false, 0.0)
	var soak_ok := String(hit["slot"]) == "chest" and _near(hit["soaked"], 7.0) and _near(Gear.dur(st, "chest"), 114.0)
	# a heavy blow wears half as much again: 24
	var heavy := Gear.take_blow("nightfox", st, 20.0, true, 0.0)
	var heavy_ok := _near(heavy["soaked"], 7.0) and _near(Gear.dur(st, "chest"), 90.0)
	# under a third it has "gone low" (once); with less left than the blow would wear, it gives what it has and breaks
	st["chest"]["dur"][0] = 45.0
	var low := Gear.take_blow("nightfox", st, 20.0, false, 0.0)
	var low2 := Gear.take_blow("nightfox", st, 20.0, false, 0.0)
	var low_ok := bool(low["went_low"]) and not bool(low2["went_low"]) and Gear.low(st, "chest") and _near(Gear.dur(st, "chest"), 13.0)
	var last := Gear.take_blow("nightfox", st, 20.0, false, 0.0)
	var gone := Gear.take_blow("nightfox", st, 20.0, false, 0.0)
	var break_ok := bool(last["broke"]) and _near(last["soaked"], 7.0 * 13.0 / 16.0, 0.02) and Gear.broken(st, "chest") \
		and not Gear.whole(st) and _near(gone["soaked"], 0.0) and Gear.count_intact(st) == 3
	# a second form takes a fifth more of a blow and lasts longer; a third more again
	st["head"]["dur"][1] = Gear.dur_max("head", 2)
	Gear.change(st, "head", 2)
	var second := Gear.take_blow("nightfox", st, 20.0, false, 0.9)
	var form_ok := String(second["slot"]) == "head" and _near(second["soaked"], 7.2) and _near(Gear.dur_max("head", 2), 140.0) \
		and _near(Gear.dur_max("chest", 3), 247.0) and _near(Gear.dur_max("limbs", 3), 171.0)
	# nothing worn there: the blow lands on the body
	Gear.change(st, "limbs", 0)
	var bare := Gear.take_blow("nightfox", st, 20.0, false, 0.7)
	var bare_ok := String(bare["slot"]) == "limbs" and _near(bare["soaked"], 0.0) and not Gear.intact(st, "limbs")
	_ok(bot, "rules", fresh_ok and where_ok and soak_ok and heavy_ok and low_ok and break_ok and form_ok and bare_ok,
		"a new set is whole (100 / 100 / 130 / 90: %s), blows land chest 40, shoulders 25, limbs 20, head 15 (%s), a chest piece takes %.1f of a blow of 20 on itself and wears by 16 (%s), a heavy blow wears it by 24 (%s), it goes low once (%s), breaks giving %.2f and then nothing (%s), a second-form helm takes %.1f (%s), a bare place takes nothing (%s)"
		% [fresh_ok, where_ok, hit["soaked"], soak_ok, heavy_ok, low_ok, last["soaked"], break_ok, second["soaked"], form_ok, bare_ok])


# --- 2. what the pieces give ------------------------------------------------------------------------------
static func gifts(bot) -> void:
	var k := Gear.gifts("knight", Gear.fresh())
	var k_ok := _near(k.get("hp", 0.0), 12.0) and _near(k.get("stagger_pct", 0.0), 0.15) and _near(k.get("resist", 0.0), 0.04) \
		and _near(k.get("stamina", 0.0), 10.0) and k.size() == 4
	var f := Gear.fresh()
	var fox := Gear.gifts("nightfox", f)
	var fox_ok := _near(fox.get("crit", 0.0), 0.04) and _near(fox.get("speed_pct", 0.0), 0.03) and _near(fox.get("stam_regen_pct", 0.0), 0.10) \
		and _near(fox.get("dmg_pct", 0.0), 0.06) and _near(fox.get("dodge_cost_pct", 0.0), -0.20)
	f["limbs"]["dur"][0] = 0.0                    # the claws break: their gift goes, and so does what the whole set gave
	var fox2 := Gear.gifts("nightfox", f)
	var lost_ok := not fox2.has("dmg_pct") and not fox2.has("dodge_cost_pct") and _near(fox2.get("crit", 0.0), 0.04)
	var n := Gear.gifts("unwritten", Gear.fresh())
	var nil_ok := _near(n.get("ember_pct", 0.0), 0.08) and _near(n.get("dot_pct", 0.0), 0.15) and _near(n.get("hp", 0.0), 10.0) \
		and _near(n.get("magnet", 0.0), 0.6) and _near(n.get("art_pct", 0.0), 0.25)
	var t := Gear.fresh()
	t["head"]["dur"][2] = Gear.dur_max("head", 3)
	Gear.change(t, "head", 3)
	var third_ok := _near(Gear.gifts("knight", t).get("hp", 0.0), 30.0) and Gear.piece_name("knight", "head", 3) == "Dawn Helm" \
		and Gear.piece_name("nightfox", "limbs", 2) == "Eclipse Claws" and Gear.piece_name("unwritten", "chest", 1) == "Graftshell Ribs"
	# on the hero itself: with the set on, every gift is in its bonuses; bare, none is; and health follows
	var hero := _new_set(bot)
	var want := Gear.gifts(hero.being, hero.gear)
	var on: Dictionary = hero.bonus.duplicate()
	var hp_on := hero.max_hp
	hero.bare()
	var off: Dictionary = hero.bonus.duplicate()
	var hp_off := hero.max_hp
	hero.wear_gear(false)
	var hero_ok := want.size() >= 4 and _near(hp_on - hp_off, float(want.get("hp", 0.0)), 0.05)
	for key in want:
		if not _near(float(on.get(key, 0.0)) - float(off.get(key, 0.0)), float(want[key]), 0.001):
			hero_ok = false
	_ok(bot, "gifts", k_ok and fox_ok and lost_ok and nil_ok and third_ok and hero_ok,
		"the Knight's set gives health, stagger, resistance and stamina (%s), the Nightfox's crit, speed, stamina regen, damage and a cheaper dodge while whole (%s; lost with the piece: %s), the Unwritten's embers, poison, health, reach and a faster Art (%s), third forms give more and are named (%s), %s wearing it has +%d health and %d bonuses the bare body has not (%s)"
		% [k_ok, fox_ok, lost_ok, nil_ok, third_ok, hero.display_name, int(round(hp_on - hp_off)), want.size(), hero_ok])


# --- 3. temper, the forge and the well, by themselves ------------------------------------------------------
static func forge(bot) -> void:
	var st := Gear.fresh()
	var none := Gear.add_temper(st, 29)
	var not_yet := none.is_empty() and Gear.temper(st, "head") == 29 and not Gear.ready(st, "head") and not Gear.reforge(st, "head")
	st["limbs"]["dur"][0] = 0.0                              # a broken piece is not tempered
	var now := Gear.add_temper(st, 5)
	var ready_ok := now.size() == 3 and not now.has("limbs") and Gear.ready(st, "head") and Gear.temper(st, "head") == 30 \
		and Gear.temper(st, "limbs") == 29 and Gear.reforge_cost(st, "head") == 150
	st["head"]["dur"][0] = 60.0
	var made := Gear.reforge(st, "head")
	var made_ok := made and Gear.form(st, "head") == 2 and _near(Gear.dur(st, "head"), 140.0) and Gear.temper(st, "head") == 0 \
		and Gear.owned(st, "head", 1) and _near(Gear.dur_of(st, "head", 1), 60.0) and Gear.temper_need(st, "head") == 70 \
		and Gear.reforge_cost(st, "head") == 400 and Gear.best(st, "head") == 2
	# change: any form you have forged, nothing you have not
	var change_ok := Gear.next_owned(st, "head") == 1 and Gear.change(st, "head", 1) and _near(Gear.dur(st, "head"), 60.0) \
		and not Gear.change(st, "head", 3) and Gear.next_owned(st, "head") == 2 and Gear.next_owned(st, "chest") == 1
	# mending: half an ember a point for a first form, never less than five
	var cost := Gear.repair_cost(st, "head")                 # 40 missing
	st["chest"]["dur"][0] = 128.0
	var small := Gear.repair_cost(st, "chest")
	var all_cost := Gear.repair_all_cost(st)                 # head 20 + chest 5 + limbs 45
	Gear.repair(st, "head")
	var mend_ok := cost == 20 and small == 5 and all_cost == 70 and _near(Gear.dur(st, "head"), 100.0) and Gear.repair_cost(st, "head") == 0 \
		and Gear.repair_cost_of(st, "head", 2) == 0 and Gear.repair_cost_of(st, "head", 3) == 0
	# the well: the worst worn piece gets half back (the broken greaves: 0 -> 45), then the next worst, never past whole
	var first := Gear.patch(st)
	var second := Gear.patch(st)
	var patch_ok := first == "limbs" and second == "limbs" and _near(Gear.dur(st, "limbs"), 90.0) and Gear.patch(st) == "chest" \
		and _near(Gear.dur(st, "chest"), 130.0)
	Gear.repair_all(st)
	var whole_again := Gear.patch(st) == "" and Gear.whole(st)
	# a save is plain text: read back, everything still answers the same
	var back = JSON.parse_string(JSON.stringify(st))
	var json_ok: bool = back is Dictionary and Gear.form(back, "head") == 1 and Gear.owned(back, "head", 2) and not Gear.owned(back, "head", 3) \
		and _near(Gear.dur(back, "chest"), 130.0) and Gear.whole(back)
	_ok(bot, "forge", not_yet and ready_ok and made_ok and change_ok and mend_ok and patch_ok and whole_again and json_ok,
		"29 temper is not enough (%s), 30 is, a broken piece earns none, the first reforging costs 150 (%s), it makes the second form whole, wears it and keeps the first as it was (%s), you can change to a form you forged and to no other (%s), mending costs half an ember a point, at least 5 (%d, %d, all %d: %s), a well patches the worst piece by half (%s: %s) and a whole set needs none (%s), and it reads back from a save (%s)"
		% [not_yet, ready_ok, made_ok, change_ok, cost, small, all_cost, mend_ok, first, patch_ok, whole_again, json_ok])


# --- 4. a hero taking blows ---------------------------------------------------------------------------------
static func soak(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	hero.gear_aim = "chest"
	var share := Gear.soak_share(hero.being, hero.gear, "chest")
	var hp0 := hero.hp
	var d0 := Gear.dur(hero.gear, "chest")
	var dealt := _hit(hero, 20.0)
	var came := 20.0 * (1.0 - hero.resist)
	# the wear is scaled back by the floor's level (Tune.UPKEEP's wear_depth, 0.13): ×1 / (1 + 0.13 × (level - 1))
	var depth_k := 1.0 / (1.0 + 0.13 * float(bot.main.level.level_scale - 1))
	var blow_ok := _near(hp0 - hero.hp, came * (1.0 - share), 0.03) and _near(dealt, came * (1.0 - share), 0.03) \
		and _near(d0 - Gear.dur(hero.gear, "chest"), (came * share * 2.0 + 2.0) * depth_k, 0.05) and share > 0.3
	# poison and fire go past it: the hero takes all of it and the piece is untouched
	var d1 := Gear.dur(hero.gear, "chest")
	var hp1 := hero.hp
	_hit(hero, 10.0, {"dot": true})
	var dot_ok := _near(hp1 - hero.hp, 10.0 * (1.0 - hero.resist), 0.03) and _near(Gear.dur(hero.gear, "chest"), d1)
	# a place with nothing on it: the body takes the whole blow
	Gear.change(hero.gear, "chest", 0)
	hero.gear_changed()
	var hp2 := hero.hp
	_hit(hero, 20.0)
	var bare_ok := _near(hp2 - hero.hp, 20.0 * (1.0 - hero.resist), 0.03)
	# what the blow looks like: on a piece it rings (steel) or cracks (bone); on the body it is flesh or, for the Unwritten, not quite there
	Gear.change(hero.gear, "chest", 1)
	hero.gear_changed()
	var metal0 := int(FxLib.played.get("hit_metal", 0)) + int(FxLib.played.get("hit_bone", 0))
	_hit(hero, 6.0)
	var on_piece := hero.material()
	var metal1 := int(FxLib.played.get("hit_metal", 0)) + int(FxLib.played.get("hit_bone", 0))
	hero.gear_aim = "head"
	Gear.change(hero.gear, "head", 0)
	hero.gear_changed()
	_hit(hero, 6.0)
	var on_body := hero.material()
	var look_ok := on_piece == ("bone" if hero.being == "unwritten" else "metal") and on_body == ("ghost" if hero.being == "unwritten" else "flesh") \
		and metal1 == metal0 + 1
	hero.gear_aim = ""
	_ok(bot, "soak", blow_ok and dot_ok and bare_ok and look_ok,
		"a blow of 20 on the chest piece of %s: it takes %d%%, the hero lost %.1f and the piece %.1f (%s), poison goes past it (%s), a bare place takes it all (%s), a blow on a piece is %s and on the body %s (%s)"
		% [hero.display_name, int(round(share * 100.0)), hp0 - hp1, d0 - d1, blow_ok, dot_ok, bare_ok, on_piece, on_body, look_ok])


static func breaks(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	var gr := hero.gear_rig
	var own := _own_plate(hero.being)            # nothing drawn: nothing to fly off or to put back
	var drawn0 := gr.count_drawn()
	var meshes0 := hero.model.meshes.size()
	# a piece under a third hangs loose and the player is told
	hero.gear_aim = "shoulders"
	hero.gear["shoulders"]["dur"][0] = 33.0
	var crack0 := int(FxLib.played.get("gear_crack", 0))
	_hit(hero, 6.0)
	var low_ok := Gear.low(hero.gear, "shoulders") and bool(gr.hanging.get("shoulders", false)) and hero.gear_events.has(["low", "shoulders"]) \
		and int(FxLib.played.get("gear_crack", 0)) == crack0 + 1
	# at nothing it comes off the body and flies: both shoulder guards, as two models
	var gift_key := String(Gear.SETS[hero.being]["pieces"]["shoulders"]["gift"])
	var had := float(hero.bonus.get(gift_key, 0.0))
	var break0 := int(FxLib.played.get("gear_break", 0))
	var drops0 := _drops(bot)
	hero.gear["shoulders"]["dur"][0] = 3.0
	_hit(hero, 12.0)
	await bot._frames(2)
	var thrown := _drops(bot) - drops0
	var gone := 0 if own else 2
	var off_ok := Gear.broken(hero.gear, "shoulders") and _seen(hero, "shoulders") == 0 and thrown == gone \
		and gr.count_drawn() == drawn0 - gone and (hero.model.meshes.size() == meshes0 if own else hero.model.meshes.size() < meshes0) \
		and hero.gear_events.has(["broke", "shoulders"]) and int(FxLib.played.get("gear_break", 0)) == break0 + 1
	var lost_ok := float(hero.bonus.get(gift_key, 0.0)) < had - 0.0001 and not Gear.whole(hero.gear)
	# the next blow there lands on the body
	var hp0 := hero.hp
	_hit(hero, 10.0)
	var open_ok := _near(hp0 - hero.hp, 10.0 * (1.0 - hero.resist), 0.03)
	# the thrown pieces lie a while and are gone
	await bot._wait(6.0)
	var cleared := _drops(bot) == drops0
	# mended, it is worn again and gives again
	Gear.repair(hero.gear, "shoulders")
	hero.gear_changed()
	var back_ok := _seen(hero, "shoulders") == 1 and gr.count_drawn() == drawn0 and hero.model.meshes.size() == meshes0 \
		and _near(float(hero.bonus.get(gift_key, 0.0)), had, 0.0001) and not bool(gr.hanging.get("shoulders", false))
	hero.gear_aim = ""
	_ok(bot, "breaks", low_ok and off_ok and lost_ok and open_ok and cleared and back_ok,
		"under a third the %s hang loose and it is said (%s), at nothing they come off as %d flying models and are no longer drawn (%s), what they gave is gone (%s), the next blow there lands on the body (%s), the thrown pieces are cleared away (%s), and mended they are worn and give again (%s)"
		% [String(Gear.SETS[hero.being]["pieces"]["shoulders"]["noun"]).to_lower(), low_ok, thrown, off_ok, lost_ok, open_ok, cleared, back_ok])


# --- 5. what is drawn ------------------------------------------------------------------------------------------
static func drawn(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	var gr := hero.gear_rig
	var rows := GearRig.fits(hero.being)
	var pieces := 0
	var has_blade := false
	for row in rows:
		if String(row["slot"]) == "weapon":
			has_blade = true
		elif Gear.SLOTS.has(String(row["slot"])):
			pieces += 1
	if _own_plate(hero.being):
		# in plate of its own model: nothing of the set is drawn on the body (KnightRules looks at what it carries);
		# the HUD still shows the four places and every picture of the set is still there
		var bare_ok := gr.count_drawn() == 0 and gr.has_blade() == has_blade and has_blade == (hero.being == "knight")
		bot.main.hud.counts.erase("gear_drawn")
		await bot._frames(3)
		var places_ok := int(bot.main.hud.counts.get("gear_drawn", 0)) == 4
		var pictures := 0
		for slot in Gear.SLOTS:
			for f in [1, 2, 3]:
				if Assets.texture("icon_%s_t%d" % [Gear.asset(hero.being, slot), f]) != null:
					pictures += 1
		_ok(bot, "rig", bare_ok and places_ok and pictures == 12,
			"%s is in plate of his own model: no piece of the set is drawn over him (%d drawn, sword in hand: %s) (%s), the HUD draws the four places (%s) and all 12 pictures exist (%d)"
			% [hero.display_name, gr.count_drawn(), has_blade, bare_ok, places_ok, pictures])
		return
	var worn_ok := pieces >= 6 and gr.count_drawn() == pieces and gr.has_blade() == has_blade and has_blade == (hero.being == "knight")
	# every piece is a model of its own, carried by a bone, and counted as part of the body (it flashes and fades with it)
	var models := 0
	var carried := true
	for slot in Gear.SLOTS:
		for part in gr._parts.get(slot, []):
			models += (part["meshes"] as Array).size()
			if not (part["att"] is BoneAttachment3D) or (part["att"] as BoneAttachment3D).bone_idx < 0:
				carried = false
			for mi in part["meshes"]:
				var mesh := (mi as MeshInstance3D).mesh as ArrayMesh
				if not hero.model.meshes.has(mi) or mesh == null or mesh.surface_get_array_len(0) < 5000:
					carried = false
	var model_ok := models >= 6 and carried
	# a twin (the other shoulder, the other leg) is the mirror image of the mesh on an ordinary placement, because a
	# mirrored model in a two-sided skin is lit from the wrong side; and a piece cut in two (a cuirass and its skirt)
	# is the whole mesh shared out between two bones
	var twins := 0
	var twin_ok := true
	var cuts := 0
	var cut_ok := true
	for slot in Gear.SLOTS:
		var slot_rows: Array = []
		for row in rows:
			if String(row["slot"]) == slot:
				slot_rows.append(row)
		var parts: Array = gr._parts.get(slot, [])
		var cut_sum := 0
		var cut_bones: Dictionary = {}
		for i in mini(parts.size(), slot_rows.size()):
			var row: Dictionary = slot_rows[i]
			var mesh := (parts[i]["meshes"][0] as MeshInstance3D).mesh
			if (parts[i]["holder"] as Node3D).global_transform.basis.determinant() <= 0.0:
				twin_ok = false
			if bool(row.get("mirrored", false)):
				twins += 1
				var first := (parts[0]["meshes"][0] as MeshInstance3D).mesh
				if mesh == first or mesh.surface_get_array_index_len(0) != first.surface_get_array_index_len(0):
					twin_ok = false
			if row.has("cut"):
				cuts += 1
				cut_sum += mesh.surface_get_array_index_len(0)
				cut_bones[(parts[i]["att"] as BoneAttachment3D).bone_idx] = true
				if mesh.surface_get_array_index_len(0) < 900:
					cut_ok = false
		if cut_sum > 0:
			var whole := 0
			var src: Node = Assets.scene(Assets.props[String(slot_rows[0]["asset"])]["path"]).instantiate()
			for n in src.find_children("*", "MeshInstance3D", true, false):
				whole += (n as MeshInstance3D).mesh.surface_get_array_index_len(0)
			src.free()
			if cut_sum != whole or cut_bones.size() != 2:
				cut_ok = false
	twin_ok = twin_ok and twins == 2
	# made once: between places the models are dropped and loaded again; the twin worn afterwards is the mesh made before
	var twin_before: Mesh = (gr._parts["shoulders"][1]["meshes"][0] as MeshInstance3D).mesh
	gr.clear()
	await bot._frames(3)
	Assets.clear_cache()
	gr.refresh()
	gr._carry_blade()
	await bot._frames(2)
	var once_ok: bool = gr.count_drawn() == pieces and (gr._parts["shoulders"][1]["meshes"][0] as MeshInstance3D).mesh == twin_before
	# it moves with the bone that carries it: the head piece stays on the head through a swing
	var head_part: Dictionary = gr._parts["head"][0]
	var bone := (head_part["att"] as BoneAttachment3D).bone_idx
	var off0 := (head_part["holder"] as Node3D).global_position - (hero.model.skel.global_transform * hero.model.skel.get_bone_global_pose(bone)).origin
	hero.model.play_from("attack1", 0.2, 1.0, 0.0)
	await bot._wait(0.5)
	var bone_now := (hero.model.skel.global_transform * hero.model.skel.get_bone_global_pose(bone)).origin
	var off1 := (head_part["holder"] as Node3D).global_position - bone_now
	var follows := absf(off0.length() - off1.length()) < 0.02 and off0.length() < 0.6
	hero.model.play("idle")
	# the three forms are one shape in three skins: its own, its Meshy re-skin, and a Meshy-made material laid over it
	var mi0: MeshInstance3D = head_part["meshes"][0]
	var mesh1: Mesh = mi0.mesh
	var skin1 := mi0.get_surface_override_material(0)
	hero.gear["head"]["dur"][1] = Gear.dur_max("head", 2)
	hero.gear["head"]["dur"][2] = Gear.dur_max("head", 3)
	Gear.change(hero.gear, "head", 2)
	hero.gear_changed()
	var mi2: MeshInstance3D = gr._parts["head"][0]["meshes"][0]
	var skin2 := mi2.get_surface_override_material(0)
	Gear.change(hero.gear, "head", 3)
	hero.gear_changed()
	var mi3: MeshInstance3D = gr._parts["head"][0]["meshes"][0]
	var skin3 := mi3.get_surface_override_material(0)
	var tex1: Texture2D = (skin1 as BaseMaterial3D).albedo_texture if skin1 is BaseMaterial3D else null
	var tex2: Texture2D = (skin2 as BaseMaterial3D).albedo_texture if skin2 is BaseMaterial3D else null
	var forms_ok: bool = mi2.mesh == mesh1 and mi3.mesh == mesh1 and tex1 != null and tex2 != null and tex1 != tex2 \
		and tex2.resource_path.contains("_t2_albedo") and skin3 is ShaderMaterial and int(gr.shown["head"]) == 3 \
		and (skin3 as ShaderMaterial).get_shader_parameter("clad") != null and (skin3 as ShaderMaterial).get_shader_parameter("base_albedo") == tex1
	# the HUD shows the four places
	bot.main.hud.counts.erase("gear_drawn")
	await bot._frames(3)
	var hud_ok := int(bot.main.hud.counts.get("gear_drawn", 0)) == 4
	# every picture the HUD and the forge use is there
	var icons := 0
	for slot in Gear.SLOTS:
		for f in [1, 2, 3]:
			if Assets.texture("icon_%s_t%d" % [Gear.asset(hero.being, slot), f]) != null:
				icons += 1
	var icon_ok := icons == 12
	_ok(bot, "rig", worn_ok and model_ok and twin_ok and once_ok and cut_ok and follows and forms_ok and hud_ok and icon_ok,
		"%s wears %d piece models from %d placements (sword in hand: %s) (%s), each is a real mesh on a bone and part of the body (%d meshes: %s), the %d twins are mirror-image meshes on right-handed placements (%s) and are made once (%s), the %d parts of a cut piece share its whole mesh between two bones (%s), the helm stays on the head through a swing (%.3f m: %s), the three forms are one mesh in three skins (%s), the HUD draws the four places (%s) and all 12 pictures exist (%d: %s)"
		% [hero.display_name, pieces, rows.size(), has_blade, worn_ok, models, model_ok, twins, twin_ok, once_ok, cuts, cut_ok, absf(off0.length() - off1.length()), follows, forms_ok, hud_ok, icons, icon_ok])


# --- 6. kills temper it; the Dive does not keep; the being keeps it across lives ------------------------------------
static func temper(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	var d: Dungeon = bot.main.level
	var e := FxRules._foe(bot, "goblin", Vector3(-3, 0, 0))
	e.take_damage(9999.0, hero)
	await bot._ticks(2)
	var one_ok := true
	for slot in Gear.SLOTS:
		if Gear.temper(hero.gear, slot) != 1:
			one_ok = false
	# an elite is worth three; a broken piece earns nothing
	hero.gear["head"]["dur"][0] = 0.0
	hero.gear_changed()
	var el := FxRules._foe(bot, "goblin", Vector3(3, 0, 0), {"affix": "burning"})
	el.take_damage(9999.0, hero)
	await bot._ticks(2)
	var elite_ok := Gear.temper(hero.gear, "chest") == 4 and Gear.temper(hero.gear, "head") == 1
	# the kill that fills it is announced
	hero.gear["chest"]["temper"] = Gear.TEMPER_NEED[0] - 1
	hero.gear_events.clear()
	var e2 := FxRules._foe(bot, "goblin", Vector3(-3, 0, 2))
	e2.take_damage(9999.0, hero)
	await bot._ticks(2)
	var ready_ok := Gear.ready(hero.gear, "chest") and hero.gear_events.has(["ready", "chest"]) and not Gear.ready(hero.gear, "head")
	# the Dive wears a copy: what happens to it is not kept
	var kept := Gear.dur(Gear.state(hero.being), "limbs")
	hero.dive = true
	hero.wear_gear(true)
	hero.gear_aim = "limbs"
	_hit(hero, 15.0)
	var dive_ok := Gear.dur(hero.gear, "limbs") < kept - 1.0 and _near(Gear.dur(Gear.state(hero.being), "limbs"), kept)
	hero.dive = false
	hero.wear_gear(false)
	hero.gear_aim = ""
	var undone := _near(Gear.dur(hero.gear, "limbs"), kept)
	# the gear is the being's, not the life's: the next incarnation finds it as this one left it, but for the broken
	# helm, which its rising puts back together at 30% (Tune.UPKEEP's rise_patch)
	var lives0: Array = Save.data["lives"].duplicate()
	var next_life := Save.begin_life(hero.being)
	hero.gear_changed()
	var heir := Hero.new()
	d.add_child(heir)
	heir.global_position = FxRules._at(bot, Vector3(0, 0, -4))
	heir.setup(hero.being, next_life, d)
	var heir_ok := _near(Gear.health(heir.gear, "head"), 0.3, 0.001) and _seen(heir, "head") == 1 \
		and Gear.ready(heir.gear, "chest") and heir.gear_rig.count_drawn() == hero.gear_rig.count_drawn() \
		and is_same(heir.gear, hero.gear)
	heir.queue_free()
	Save.data["lives"] = lives0
	Save.meta["incarnations"][hero.being] = int(Save.meta["incarnations"][hero.being]) - 1
	# what was a hero still wears its armour when it stands up again
	var body := d.spawn_enemy("corpse", FxRules._at(bot, Vector3(4, 0, -4)), {"awake": false,
		"corpse": {"being": hero.being, "name": hero.display_name, "embers": 0, "level": 1}, "model": String(G.BEINGS[hero.being]["model"])})
	body.set_physics_process(false)
	var worn := 0
	var armed := false
	for c in body.get_children():
		if c is GearRig:
			worn = (c as GearRig).count_drawn()
			armed = (c as GearRig).has_blade()
	# (a being in plate of its own has no piece drawn, alive or dead; the Knight's corpse still holds his sword)
	var corpse_ok := worn == _models(hero.being) and (worn >= 6 or _own_plate(hero.being)) and armed == (hero.being == "knight")
	_ok(bot, "temper", one_ok and elite_ok and ready_ok and dive_ok and undone and heir_ok and corpse_ok,
		"a kill tempers every worn piece by one (%s), an elite by three and a broken piece not at all (%s), the kill that fills it is announced (%s), the Dive wears a copy (%s) and leaves the real set as it was (%s), the next life of the being finds the gear as it was left, the broken helm put back at 30%% (%s), and what was a hero stands up in its armour (%d pieces: %s)"
		% [one_ok, elite_ok, ready_ok, dive_ok, undone, heir_ok, worn, corpse_ok])


# --- 7. what the whole sets do in play, and the well ----------------------------------------------------------------
static func play(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	var detail := ""
	var whole_ok := false
	match hero.being:
		"knight":
			# Bulwark: whole, every piece takes a tenth more of each blow
			var with := Gear.soak_share("knight", hero.gear, "chest")
			hero.gear["head"]["dur"][0] = 0.0
			var without := Gear.soak_share("knight", hero.gear, "chest")
			whole_ok = _near(with, 0.45) and _near(without, 0.35)
			detail = "Bulwark: the cuirass takes %d%% of a blow while the set is whole, %d%% once the helm is broken" % [int(round(with * 100.0)), int(round(without * 100.0))]
		"nightfox":
			# Moonstep: whole, a dodge costs a fifth less
			hero.stamina = hero.max_stamina
			hero._try_dodge()
			var cost_whole := hero.max_stamina - hero.stamina
			await bot._wait(0.8)
			hero.gear["head"]["dur"][0] = 0.0
			hero.gear_changed()
			hero.set_state(Hero.St.IDLE)
			hero.stamina = hero.max_stamina
			hero._try_dodge()
			var cost_broken := hero.max_stamina - hero.stamina
			await bot._wait(0.8)
			hero.set_state(Hero.St.IDLE)
			whole_ok = _near(cost_whole, 22.0 * 0.8, 0.05) and _near(cost_broken, 22.0, 0.05)
			detail = "Moonstep: a dodge costs %.1f stamina while the set is whole, %.1f once the mask is broken" % [cost_whole, cost_broken]
		_:
			# Closed Circuit: whole, the Ember Art fills a quarter faster
			hero.art = 0.0
			hero.charge_art(10.0)
			var gain_whole := hero.art
			hero.gear["head"]["dur"][0] = 0.0
			hero.gear_changed()
			hero.art = 0.0
			hero.charge_art(10.0)
			var gain_broken := hero.art
			hero.art = 0.0
			whole_ok = _near(gain_whole, 12.5, 0.05) and _near(gain_broken, 10.0, 0.05)
			detail = "Closed Circuit: 10 of Ember Art comes in as %.1f while the set is whole, %.1f once the crown is broken" % [gain_whole, gain_broken]
	# an Ember Well patches the worst piece by half, and shows it
	var mend0 := int(FxLib.played.get("gear_mend", 0))
	var slot := hero.patch_gear()
	var patch_ok := slot == "head" and _near(Gear.dur(hero.gear, "head"), 50.0) and _seen(hero, "head") == 1 \
		and int(FxLib.played.get("gear_mend", 0)) == mend0 + 1
	Gear.repair_all(hero.gear)
	hero.gear_changed()
	var none_ok := hero.patch_gear() == ""
	# the well's screen offers it
	bot.main.open_well(hero, bot.main.level)
	await bot._frames(2)
	var offered := false
	for b in bot.main.modals[-1].find_children("*", "Button", true, false):
		if String((b as Button).text).begins_with("Patch armour"):
			offered = true
	bot.main.close_all()
	await bot._frames(2)
	_ok(bot, "play", whole_ok and patch_ok and none_ok and offered,
		"%s (%s), the well puts the broken piece back at half and it is worn again (%s), offers nothing when all is whole (%s), and its screen has the choice (%s)"
		% [detail, whole_ok, patch_ok, none_ok, offered])


# --- 8. the words: a helm is failing, pauldrons are failing -------------------------------------------------------
static func words(bot) -> void:
	var st := Gear.fresh()
	var said := {
		"knight shoulders": [Gear.failing_text("knight", st, "shoulders"), "Ashen Pauldrons are failing."],
		"knight chest": [Gear.failing_text("knight", st, "chest"), "Ashen Cuirass is failing."],
		"nightfox chest": [Gear.failing_text("nightfox", st, "chest"), "Moonsteel Harness is failing."],
		"nightfox limbs": [Gear.failing_text("nightfox", st, "limbs"), "Moonsteel Claws are failing."],
		"unwritten chest": [Gear.failing_text("unwritten", st, "chest"), "Graftshell Ribs are failing."],
		"unwritten head": [Gear.failing_text("unwritten", st, "head"), "Graftshell Crown is failing."],
		"knight limbs broke": [Gear.broke_text("knight", "limbs", 2), "Cinder Greaves broke. What they gave is gone until they are mended."],
		"knight head broke": [Gear.broke_text("knight", "head", 1), "Ashen Helm broke. What it gave is gone until it is mended."],
		"nightfox shoulders broke": [Gear.broke_text("nightfox", "shoulders", 3), "Starfall Mantle broke. What it gave is gone until it is mended."],
	}
	var wrong: Array = []
	for k in said:
		if String(said[k][0]) != String(said[k][1]):
			wrong.append("%s: \"%s\"" % [k, said[k][0]])
	_ok(bot, "words", wrong.is_empty(), "%d sentences about one piece and about a pair read right (%s)" % [said.size(), "all" if wrong.is_empty() else ", ".join(wrong)])


# --- 9. the user's own Demon Warrior, met below as a foe --------------------------------------------------------------
static func demon(bot) -> void:
	await FxRules._clear(bot)
	var hero := _new_set(bot)
	var known := Enemy.TYPES.has("demon_lava") and Assets.has_char("user_demon")
	var pooled := false
	for biome in Dungeon.ENCOUNTERS:
		for pack in Dungeon.ENCOUNTERS[biome]:
			if (pack as Array).has("demon_lava"):
				pooled = true
	var e := FxRules._foe(bot, "demon_lava", Vector3(-3.5, 0, 0))
	await bot._frames(3)
	# it is the user's model, on bones, with every clip its attacks call for
	var tris := 0
	for mi in e.model.meshes:
		for s in mi.mesh.get_surface_count():
			tris += mi.mesh.surface_get_array_index_len(s) / 3
	var clips_ok := true
	for c in ["idle", "walk", "hit", "death"]:
		if not e.model.has_clip(c):
			clips_ok = false
	for atk in e.def["attacks"]:
		if not e.model.has_clip(String(atk["anim"])):
			clips_ok = false
	# the body alone (what it carries is counted below); on the rig Meshy's website made for it, fingers and all
	var carried_tris := 0
	for w in e.worn_pieces:
		carried_tris += _tris_of(w["meshes"])
	tris -= carried_tris
	var body_ok := not e.model.placeholder and e.model.skel != null and e.model.skel.get_bone_count() >= 60 and tris >= 250000 \
		and absf(e.model.height - 2.3) < 0.05 and e.model.bone_index("LeftHandIndex1") != -1
	# it carries the user's own sword in its right hand and the user's own shield on its left forearm
	var sword: Dictionary = {}
	var shield: Dictionary = {}
	for w in e.worn_pieces:
		if String(w["asset"]) == "user_lava_sword" and String(w["bone"]) == "RightHand":
			sword = w
		if String(w["asset"]) == "user_lava_shield" and String(w["bone"]) == "LeftForeArm":
			shield = w
	var armed := e.worn_pieces.size() == 2 and not sword.is_empty() and not shield.is_empty() \
		and _tris_of(sword.get("meshes", [])) >= 50000 and _tris_of(shield.get("meshes", [])) >= 50000
	var grip := 9.0
	var strap := 9.0
	if armed:
		grip = (sword["att"] as Node3D).global_position.distance_to(e.model.bone_pos("RightHand"))
		strap = _centre_of(shield["meshes"]).distance_to((e.model.bone_pos("LeftForeArm") + e.model.bone_pos("LeftHand")) * 0.5)
	armed = armed and grip < 0.05 and strap < 0.6
	# it moves on those bones: a hand is somewhere else half a second into a swing, and the sword has gone with it
	var hand := e.model.bone_pos("RightHand") - e.global_position
	var blade0 := (_centre_of(sword.get("meshes", [])) - e.global_position) if armed else Vector3.ZERO
	e.model.play_from("attack1", 0.9, 1.0, 0.0)
	await bot._wait(0.4)
	var moved := (e.model.bone_pos("RightHand") - e.global_position).distance_to(hand)
	var swung := ((_centre_of(sword.get("meshes", [])) - e.global_position).distance_to(blade0)) if armed else 0.0
	e.model.play("idle")
	# it is of stone and fire: burning does nothing to it, bleeding neither; a blow does, and enough of them end it
	var nature_ok := e.material() == "stone" and e.status_immune("burn") and e.status_immune("bleed") and not e.status_immune("chill")
	var hp0 := e.hp
	e.take_damage(40.0, hero)
	var hurt := hp0 - e.hp
	e.take_damage(99999.0, hero)
	await bot._ticks(3)
	var ended := not is_instance_valid(e) or not e.alive
	_ok(bot, "demon", known and pooled and body_ok and clips_ok and armed and moved > 0.15 and swung > 0.15 and nature_ok and hurt > 1.0 and ended,
		"the Lava-Scaled Demon is in the bestiary and its model in the game (%s), a pack of the Crimson Ossuary brings it (%s), it is the user's model on Meshy's own rig (%d triangles, %.2f m: %s) with every clip it needs (%s), it carries the user's sword in its right hand (%.3f m from the hand) and the user's shield on its left forearm (%.2f m from the forearm's middle): %s; its hand moves %.2f m in a swing and the sword %.2f m, it is stone and fire (%s), a blow of 40 takes %.1f and enough ends it (%s)"
		% [known, pooled, tris, e.model.height if is_instance_valid(e) else 0.0, body_ok, clips_ok, grip, strap, armed, moved, swung, nature_ok, hurt, ended])


## The owner's further characters that fight in the game.
const CAST_KINDS := ["drixelax", "barkhulk", "imp", "mosscap", "mossbound", "abbot", "wraith_archer", "myc_warden",
	"flame_warden", "slime_behemoth", "claude_knight", "gearblade", "valkyrie", "sillaex"]
## What each of them carries of the owner's un-rigged pieces, and on which bone (every other carries nothing).
const CARRIES := {"mossbound": ["user_knight_sword@RightHand"],
	"claude_knight": ["user_claude_kit@RightHand", "user_claude_kit@LeftForeArm"]}


## Each of the owner's further characters fights in the game: each is in the bestiary, comes with a pack
## somewhere, is the owner's model on the humanoid rig Meshy made for it, has every clip its moves call for,
## moves on those bones, can be hurt and can be ended.
static func cast(bot) -> void:
	var hero := _new_set(bot)
	var lines: Array = []
	var good := true
	for kind in CAST_KINDS:
		await FxRules._clear(bot)
		var def: Dictionary = Enemy.TYPES.get(kind, {})
		var known := not def.is_empty() and Assets.has_char(String(def.get("model", ""))) \
			and String(Assets.chars[String(def["model"])].get("by", "")) == "user"
		var pooled := false
		for biome in Dungeon.ENCOUNTERS:
			for pack in Dungeon.ENCOUNTERS[biome]:
				if (pack as Array).has(kind):
					pooled = true
		if not known:
			good = false
			lines.append("%s: not in the game" % kind)
			continue
		var e := FxRules._foe(bot, kind, Vector3(-3.5, 0, 0))
		await bot._frames(3)
		var clips_ok := true
		for c in ["idle", "walk", "hit", "death"]:
			if not e.model.has_clip(c):
				clips_ok = false
		for atk in e.def["attacks"]:
			if String(atk["anim"]) != "" and not e.model.has_clip(String(atk["anim"])):
				clips_ok = false
		var bones := e.model.skel.get_bone_count() if e.model.skel != null else 0
		var body_ok := not e.model.placeholder and bones >= 45 and _tris_of(e.model.meshes) >= 25000 \
			and absf(e.model.height - float(def["h"])) < 0.05 and e.model.bone_index("LeftHand") != -1 and e.model.bone_index("Head") != -1
		# one that carries the owner's pieces has every one of them on its bone
		var carried: Array = []
		for w in e.worn_pieces:
			carried.append("%s@%s" % [String(w["asset"]), String(w["bone"])])
		carried.sort()
		var should: Array = (CARRIES.get(kind, []) as Array).duplicate()
		should.sort()
		body_ok = body_ok and carried == should
		var hand := e.model.bone_pos("RightHand") - e.global_position
		var first := String((e.def["attacks"][0] as Dictionary)["anim"])
		e.model.play_from(first, 0.9, 1.0, 0.0)
		await bot._wait(0.4)
		var moved := (e.model.bone_pos("RightHand") - e.global_position).distance_to(hand)
		e.model.play("idle")
		var hp0 := e.hp
		e.take_damage(10.0, hero)
		var hurt := hp0 - e.hp
		e.take_damage(99999.0, hero)
		await bot._ticks(3)
		var ended := not is_instance_valid(e) or not e.alive
		var ok := pooled and clips_ok and body_ok and moved > 0.06 * float(def["h"]) and hurt > 1.0 and ended
		good = good and ok
		lines.append("%s (%s): a pack brings it %s, the user's model on %d of Meshy's bones (%d triangles, carrying %s) %s, every clip it needs %s, its hand moves %.2f m in its first move, a blow of 10 takes %.1f, enough ends it %s"
			% [String(def["name"]), kind, pooled, bones, _tris_of(e.model.meshes) if is_instance_valid(e) else 0,
				", ".join(carried) if not carried.is_empty() else "nothing", body_ok, clips_ok, moved, hurt, ended])
	_ok(bot, "cast", good, " | ".join(lines))


## Each of the owner's further foes fights as the game runs it: woken three steps from the hero, who stands still
## and is kept on his feet, it begins its own moves and its blows reach him within nine seconds. Only what it does
## counts: its own blows, shots and what they leave on him, not foes it calls up or wakes.
static func brawl(bot) -> void:
	var hero := _new_set(bot)
	var lines: Array = []
	var good := true
	for kind in CAST_KINDS:
		await FxRules._clear(bot)
		while hero.state == Hero.St.CINEMATIC:                 # the fall onto the floor at the start of the scene
			await bot._wait(0.2)
		# each meets the hero where the test puts him, not wherever the last one knocked him
		hero.global_position = FxRules._at(bot, Vector3.ZERO)
		hero.knock = Vector3.ZERO
		hero.velocity = Vector3.ZERO
		await bot._frames(2)
		var e := FxRules._foe(bot, kind, Vector3(-3.0, 0, 0), {}, true)
		var box := {"hurt": 0.0, "blows": 0, "nil": 0, "states": {}}
		var on_hurt := func(_who, amount, src):
			if src == e or not (src is Enemy):
				box["hurt"] = float(box["hurt"]) + float(amount)
				box["blows"] = int(box["blows"]) + 1
				if float(amount) <= 0.0:
					box["nil"] = int(box["nil"]) + 1
					(box["states"] as Dictionary)[hero.state] = true
		hero.damaged.connect(on_hurt)
		var moves := 0
		var was := false
		var t := 0.0
		var trace := OS.get_cmdline_user_args().has("--probe=" + kind)
		while t < 9.0 and is_instance_valid(e) and e.alive:
			await bot._wait(0.1)
			t += 0.1
			var winding: bool = is_instance_valid(e) and e.state == Enemy.St.WINDUP
			if trace and is_instance_valid(e):
				var rel: Vector3 = G.flat(hero.global_position - e.global_position)
				bot.say("TRACE %s t=%.1f state=%d hit_i=%d dist=%.2f aim=%.2f hero_state=%d hero_at=%s foe_at=%s targets=%d"
					% [kind, t, e.state, e._hit_i, rel.length(), rel.normalized().dot(G.flat(e._lock_dir).normalized()) if rel.length() > 0.01 else 1.0,
						hero.state, str(hero.global_position.snapped(Vector3.ONE * 0.01)), str(e.global_position.snapped(Vector3.ONE * 0.01)),
						bot.main.level.targets_for(e.team).size()])
			if winding and not was:
				moves += 1
			was = winding
			hero.hp = hero.max_hp
		hero.damaged.disconnect(on_hurt)
		var ok := moves >= 1 and float(box["hurt"]) > 0.0
		good = good and ok
		lines.append("%s: %d moves begun, %d blows reached the hero for %.0f%s%s" % [String(Enemy.TYPES[kind]["name"]), moves,
			int(box["blows"]), float(box["hurt"]),
			"" if int(box["nil"]) == 0 else " (%d for nothing, hero in states %s)" % [int(box["nil"]), str((box["states"] as Dictionary).keys())],
			"" if ok else " -> NOT FIGHTING"])
		var lvl: Level = bot.main.level
		for x in lvl.enemies.duplicate():                         # it and anything it called up
			if is_instance_valid(x) and x.alive and (x == e or x.room == -1):
				x.take_damage(99999.0, hero)
		await bot._ticks(3)
	await FxRules._clear(bot)
	hero.hp = hero.max_hp
	_ok(bot, "brawl", good, " | ".join(lines))


## (diagnostic, not in the battery) one foe's wind-ups sampled: where it is and where it aims when it strikes.
static func probe(bot) -> void:
	var hero := _new_set(bot)
	var kind := "imp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			kind = a.split("=")[1]
	await FxRules._clear(bot)
	while hero.state == Hero.St.CINEMATIC:                 # the fall onto the floor at the start of the scene
		await bot._wait(0.2)
	var e := FxRules._foe(bot, kind, Vector3(-3.0, 0, 0), {}, true)
	var tell := func(_who, amount, src):
		bot.say("PROBE DAMAGE %.1f from %s (its base %.2f, out x%.2f; hero resist %.2f, taken x%.2f, shield %.1f, state %d, hp %.1f, struck %s)"
			% [float(amount), str(src), e.base_dmg, e.dmg_out_mult(), hero.resist, hero.damage_taken_mult, hero.shield, hero.state,
				hero.hp, hero._gear_struck])
	hero.damaged.connect(tell)
	var t := 0.0
	var last_hp := hero.hp
	while t < 6.0 and is_instance_valid(e) and e.alive:
		await bot._wait(0.05)
		t += 0.05
		var to: Vector3 = G.flat(hero.global_position - e.global_position)
		var aim: float = to.normalized().dot(G.flat(e._lock_dir).normalized()) if to.length() > 0.01 else 1.0
		if e.state == Enemy.St.WINDUP or hero.hp < last_hp:
			bot.say("PROBE %s t=%.2f state=%d st_t=%.2f hit_i=%d dist=%.2f aim=%.2f hero_hp=%.1f invul=%.2f hero_r=%.2f e_r=%.2f e_y=%.2f h_y=%.2f"
				% [kind, t, e.state, e.state_t, e._hit_i, to.length(), aim, hero.hp, hero.invulnerable, hero.radius, e.radius,
					e.global_position.y, hero.global_position.y])
		last_hp = hero.hp
		hero.hp = hero.max_hp
		last_hp = hero.hp
	hero.damaged.disconnect(tell)


static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	var tests := {"rules": rules, "gifts": gifts, "words": words, "forge": forge, "soak": soak, "breaks": breaks, "rig": drawn, "temper": temper, "play": play,
		"demon": demon, "cast": cast, "brawl": brawl}
	if only == "probe":
		tests = {"probe": probe}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	_new_set(bot)
	bot.say("GEAR TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])


# --- the town: the Armourer's forge ----------------------------------------------------------------------------------
static func hub(bot) -> void:
	failed = 0
	ran = 0
	var lvl: Hub = bot.main.level
	var hero := _new_set(bot)
	var being := hero.being
	# the forge stands in Lastlight, can be used, and its stand wears the next form of every piece
	var it: Interactable = lvl._forge_it
	var there := it != null and lvl.interactables.has(it) and it.prompt.contains("Armourer") and it.global_position.distance_to(lvl.forge_pos) < 0.1
	var stand_n := 0
	if lvl._forge_stand != null:
		for c in lvl._forge_stand.get_children():
			if c.get_child_count() > 0:
				stand_n += 1
	var stand_ok := stand_n >= 6 and stand_n == _stand_models(being)
	_ok(bot, "forge_stands", there and stand_ok, "the Armourer's Forge is in Lastlight and can be used (%s); its stand wears %d pieces of the set's next form (%s)" % [there, stand_n, stand_ok])
	# the screen: mend, change, reforge, paid from the bank
	Save.bank["embers"] = 1000
	hero.gear["chest"]["dur"][0] = 30.0                       # 100 missing: 50 embers
	hero.gear["head"]["dur"][0] = 0.0                         # broken: 100 missing: 50 embers
	hero.gear["limbs"]["temper"] = Gear.TEMPER_NEED[0]        # ready
	hero.gear_changed()
	bot.main.open_armourer()
	await bot._frames(3)
	var m: Modal = bot.main.modals[-1]
	var buttons: Array = m.find_children("*", "Button", true, false)
	var by_text := func(prefix: String):
		for b in buttons:
			if String((b as Button).text).begins_with(prefix):
				return b
		return null
	var mend0 := int(FxLib.played.get("gear_mend", 0))
	var mend_btn: Button = by_text.call("Mend  ·  50")
	var opened := mend_btn != null and by_text.call("Reforge  ·  150") != null and by_text.call("Mend everything worn  ·  100") != null
	if mend_btn != null:
		mend_btn.pressed.emit()
	await bot._frames(2)
	var mended := int(Save.bank["embers"]) == 950 and (Gear.health(hero.gear, "head") >= 0.999 or Gear.health(hero.gear, "chest") >= 0.999) \
		and int(FxLib.played.get("gear_mend", 0)) == mend0 + 1
	var all_btn: Button = by_text.call("Mend everything worn")
	if all_btn != null:
		all_btn.pressed.emit()
	await bot._frames(2)
	var all_mended := int(Save.bank["embers"]) == 900 and Gear.repair_all_cost(hero.gear) == 0 and _seen(hero, "head") == 1
	# reforge: the greaves (or claws) become their second form, worn at once; the stand moves on to the third
	var forge0 := int(FxLib.played.get("gear_reforge", 0))
	var re_btn: Button = null
	var open_n := 0
	for b in buttons:
		if String((b as Button).text).begins_with("Reforge  ·") and not (b as Button).disabled:
			re_btn = b
			open_n += 1
	if re_btn != null and open_n == 1:              # only the tempered piece can be reforged
		re_btn.pressed.emit()
	await bot._frames(3)
	var reforged := int(Save.bank["embers"]) == 750 and Gear.form(hero.gear, "limbs") == 2 and _seen(hero, "limbs") == 2 \
		and int(FxLib.played.get("gear_reforge", 0)) == forge0 + 1 and Gear.owned(hero.gear, "limbs", 1)
	# change: back to the first form, and forward again
	var change_btn: Button = null
	for b in buttons:
		if String((b as Button).text) == "Wear I":
			change_btn = b
	if change_btn != null:
		change_btn.pressed.emit()
	await bot._frames(2)
	var changed := Gear.form(hero.gear, "limbs") == 1 and _seen(hero, "limbs") == 1 and int(Save.bank["embers"]) == 750
	# with an empty bank nothing can be bought
	hero.gear["chest"]["dur"][0] = 30.0
	Save.bank["embers"] = 3
	bot.main.close_all()
	await bot._frames(2)
	bot.main.open_armourer()
	await bot._frames(3)
	var poor := true
	for b in bot.main.modals[-1].find_children("*", "Button", true, false):
		var text := String((b as Button).text)
		if (text.begins_with("Mend") or text.begins_with("Reforge  ·")) and not (b as Button).disabled:
			poor = false
	bot.main.close_all()
	await bot._frames(2)
	_ok(bot, "forge_screen", opened and mended and all_mended and reforged and changed and poor,
		"the screen offers mending and reforging at their prices (%s), mending one piece takes 50 from the bank and shows at the forge (%s), mending everything takes the rest and the broken piece is worn again (%s), reforging takes 150 and the second form is worn at once (%s), changing back is free (%s), and an empty bank buys nothing (%s)"
		% [opened, mended, all_mended, reforged, changed, poor])
	# the Armourer stands at her anvil: the user's own Samurai, on bones, standing easy
	var who: CharModel = lvl.armourer
	var who_tris := 0
	if who != null:
		for mi in who.meshes:
			for s in mi.mesh.get_surface_count():
				who_tris += mi.mesh.surface_get_array_index_len(s) / 3
	# what she wears is the user's own: the armour (its cuirass on her chest, its belt on her hips), one boot on
	# each foot, the blade at her hip. Each is a real part of the user's model, where it belongs.
	var wears: Array = lvl.armourer_wears
	var worn_tris := {}
	var on_bone := {}
	for w in wears:
		var key := String(w["asset"])
		worn_tris[key] = int(worn_tris.get(key, 0)) + _tris_of(w["meshes"])
		on_bone[key + "@" + String(w["bone"])] = _tris_of(w["meshes"])
	who_tris -= int(worn_tris.get("user_samurai_armour", 0)) + int(worn_tris.get("user_samurai_boots", 0)) + int(worn_tris.get("user_katana", 0))
	var who_ok := who != null and not who.placeholder and who.skel != null and who.skel.get_bone_count() >= 60 and who_tris >= 250000 \
		and who.current == "idle" and who.has_clip("idle") and who.global_position.distance_to(lvl.forge_pos) < 1.6
	var dressed := wears.size() == 5 and wears.size() == GearRig.worn_rows("user_samurai").size() \
		and absi(int(worn_tris.get("user_samurai_armour", 0)) - 200000) <= 2000 and absi(int(worn_tris.get("user_samurai_boots", 0)) - 120000) <= 1200 \
		and int(worn_tris.get("user_katana", 0)) >= 50000 \
		and int(on_bone.get("user_samurai_armour@Spine2", 0)) > 100000 and int(on_bone.get("user_samurai_armour@Hips", 0)) > 5000 \
		and int(on_bone.get("user_samurai_boots@LeftFoot", 0)) > 40000 and int(on_bone.get("user_samurai_boots@RightFoot", 0)) > 40000 \
		and int(on_bone.get("user_katana@Hips", 0)) >= 50000
	var fit_off := 9.0
	var feet_off := 9.0
	if dressed and who_ok:
		for w in wears:
			if String(w["bone"]) == "Spine2":
				fit_off = _centre_of(w["meshes"]).distance_to(who.bone_pos("Spine2"))
			if String(w["bone"]) == "LeftFoot":
				feet_off = _centre_of(w["meshes"]).distance_to((who.bone_pos("LeftFoot") + who.bone_pos("LeftLeg")) * 0.5)
	dressed = dressed and fit_off < 0.3 and feet_off < 0.3
	var stirred := 0.0
	if who_ok:
		var hand0 := who.bone_pos("LeftHand")
		await bot._wait(1.2)
		stirred = who.bone_pos("LeftHand").distance_to(hand0)
	_ok(bot, "armourer", who_ok and dressed and stirred > 0.002,
		"the Armourer stands at her anvil: the user's Samurai (%d triangles), on the %d bones of Meshy's own rig, playing her idle (%s); she wears the user's armour, boots and blade in %d parts (armour %d triangles, boots %d, blade %d; the cuirass %.2f m from her chest, a boot %.2f m from her shin: %s); her hand moves %.3f m in a second of her idle"
		% [who_tris, who.skel.get_bone_count() if who != null and who.skel != null else 0, who_ok, wears.size(), int(worn_tris.get("user_samurai_armour", 0)),
			int(worn_tris.get("user_samurai_boots", 0)), int(worn_tris.get("user_katana", 0)), fit_off, feet_off, dressed, stirred])
	# her collection beside the forge: every one of the user's pieces she is not wearing, and a word about them
	var shown: Array = lvl._collection_shown
	var all_shown := true
	var real := lvl._collection != null
	var smallest := -1
	for id in Hub.COLLECTION:
		if worn_tris.has(id):
			if shown.has(id):
				all_shown = false                       # worn and on the rack: one model too many
			continue
		if not shown.has(id) or not Assets.has_prop(id):
			all_shown = false
		var t := 0
		var n: Node = lvl._collection.get_node_or_null(id) if lvl._collection != null else null
		if n != null:
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var mesh := (mi as MeshInstance3D).mesh
				if mesh is ArrayMesh:
					for s in mesh.get_surface_count():
						t += mesh.surface_get_array_index_len(s) / 3
		if t < 30000:
			real = false
		smallest = t if smallest < 0 else mini(smallest, t)
	var cit: Interactable = lvl._collection_it
	var told := false
	if cit != null and lvl.interactables.has(cit) and cit.prompt.contains("Collection"):
		var open0: int = bot.main.modals.size()
		cit.on_use.call(hero)
		await bot._frames(2)
		told = bot.main.modals.size() == open0 + 1 and lvl.collection_lines().size() >= 3
		bot.main.close_all()
		await bot._frames(2)
	_ok(bot, "collection", all_shown and real and told and shown.size() >= 2,
		"beside the forge stand the %d of the user's pieces the Armourer is not wearing (every piece is worn or shown, none both: %s), each a real model (the lightest has %d triangles: %s), and the Armourer says what they are (%s)"
		% [shown.size(), all_shown, smallest, real, told])
	# Codex stands by the Memorial: the owner's model on Meshy's rig, playing his idle, and he talks
	var cx: CharModel = lvl.codex
	var cx_ok := cx != null and not cx.placeholder and cx.skel != null and cx.skel.get_bone_count() >= 55 \
		and _tris_of(cx.meshes) >= 25000 and cx.current == "idle" and cx.has_clip("idle")
	var spoke := false
	if cx_ok and lvl.codex_it != null and lvl.interactables.has(lvl.codex_it):
		var n0: int = bot.main.modals.size()
		lvl.codex_it.on_use.call(hero)
		await bot._frames(2)
		spoke = bot.main.modals.size() == n0 + 1 and lvl.codex_lines().size() >= 3
		bot.main.close_all()
		await bot._frames(2)
	_ok(bot, "codex", cx_ok and spoke, "Codex stands by the Memorial: the owner's model (%d triangles) on %d bones of Meshy's rig, playing his idle (%s), and he talks (%s)"
		% [_tris_of(cx.meshes) if cx != null else 0, cx.skel.get_bone_count() if cx != null and cx.skel != null else 0, cx_ok, spoke])
	_new_set(bot)
	bot.say("GEAR TEST hub: %d run, %d failed -> %s (as %s)" % [ran, failed, "ok" if failed == 0 else "FAILED", being])
