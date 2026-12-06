class_name KnightRules
extends RefCounted
## Self-tests for the Knight's body. The owner's word (6 December 2026): the default knight is one of the
## owner's own knights. He is the owner's Claude Knight, as the owner made him: in plate already, so none of
## his set is drawn over him as a separate model; he carries the owner's sword and shield; the rules of his
## gear are what they were. Each prints one "KNIGHT TEST <name>: ... -> ok" line (or FAILED); see AutoBot's
## scene "knightrules".

## The clips a hero plays (see Hero.gd): the player kit.
const KIT := ["idle", "walk", "run", "attack1", "attack2", "attack3", "heavy", "dodge", "hit", "death", "rise", "drink", "cast"]
const STANDS_TALL := 1.85          # the Knight's height in metres, as it has been since the first build

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("KNIGHT TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


static func _model_id() -> String:
	return String(G.BEINGS["knight"]["model"])


## Triangles of the meshes under a node that are real meshes (a piece of a model, not a post or a marker).
static func _piece_tris(under: Node) -> int:
	if under == null or not is_instance_valid(under):
		return 0
	var meshes: Array = []
	for n in under.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh is ArrayMesh:
			meshes.append(n)
	return GearRules._tris_of(meshes)


# --- 1. which model he is ----------------------------------------------------------------------------------
static func body(bot) -> void:
	var id := _model_id()
	var info: Dictionary = Assets.chars.get(id, {})
	var owners := String(info.get("by", "")) == "user"
	var on_disk := Assets.has_char(id)
	var missing: Array = []
	for clip in KIT:
		if not (info.get("anims", {}) as Dictionary).has(clip):
			missing.append(clip)
	# the body he had before (a man in arming clothes) and the sword made for its hand are not in the game any more
	var gone := not Assets.chars.has("knight_body") and not Assets.props.has("item_knight_sword")
	_ok(bot, "body", owners and on_disk and missing.is_empty() and gone,
		"the Knight's body is %s: one of the owner's own models (%s), in the game's files (%s), with the %d clips a hero plays (missing: %s); the body and the sword it replaces are no longer listed (%s)"
		% [id, owners, on_disk, KIT.size(), "none" if missing.is_empty() else ", ".join(missing), gone])


# --- 2. the hero in play -------------------------------------------------------------------------------------
static func hero(bot) -> void:
	await FxRules._clear(bot)
	var h: Hero = GearRules._new_set(bot)
	var info: Dictionary = Assets.chars.get(_model_id(), {})
	var his := h.being == "knight" and not h.model.placeholder and String(h.model.info.get("path", "")) == String(info.get("path", "-"))
	# the owner's model as the owner made it: every triangle of it
	var skinned: Array = []
	if h.model.inst != null:
		for n in h.model.inst.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).skin != null and (n as MeshInstance3D).mesh != null:
				skinned.append(n)
	var tris := GearRules._tris_of(skinned)
	var as_made := tris == int(info.get("tris", -1)) and tris > 30000
	var bones := h.model.skel.get_bone_count() if h.model.skel != null else 0
	var rig_ok := bones >= 60 and h.model.bone_index("RightHand") >= 0 and h.model.bone_index("LeftForeArm") >= 0
	var tall := absf(h.model.height - STANDS_TALL) < 0.01
	var lacking: Array = []
	for clip in KIT:
		if not h.model.has_clip(clip):
			lacking.append(clip)
	_ok(bot, "hero", his and as_made and rig_ok and tall and lacking.is_empty(),
		"%s in play is that model (%s), all of it (%d triangles: %s), on Meshy's rig of %d bones (%s), %.2f m tall (%s), and can play every clip of a hero (cannot: %s)"
		% [h.display_name, his, tris, as_made, bones, rig_ok, h.model.height, tall, "none" if lacking.is_empty() else ", ".join(lacking)])


# --- 3. his plate is his own: nothing of his set is drawn over him, and the rules are what they were ------------
static func plate(bot) -> void:
	await FxRules._clear(bot)
	var h: Hero = GearRules._new_set(bot)
	var gr := h.gear_rig
	var worn := Gear.whole(h.gear) and Gear.count_intact(h.gear) == 4
	var none_drawn := gr.count_drawn() == 0 and GearRules._models("knight") == 0
	# the chest piece takes its share of a blow on itself and wears
	h.gear_aim = "chest"
	var share := Gear.soak_share("knight", h.gear, "chest")
	var hp0 := h.hp
	var d0 := Gear.dur(h.gear, "chest")
	GearRules._hit(h, 20.0)
	var came := 20.0 * (1.0 - h.resist)
	var soak_ok := share > 0.3 and GearRules._near(hp0 - h.hp, came * (1.0 - share), 0.03) and Gear.dur(h.gear, "chest") < d0 - 1.0
	# what the pieces give is counted: the greaves' ten stamina
	h.gear_aim = ""
	var with := h.max_stamina
	h.bare()
	var without := h.max_stamina
	h = GearRules._new_set(bot)
	var gift_ok := GearRules._near(with - without, 10.0)
	# a piece that breaks is said and its gift is lost; nothing was drawn, so nothing flies off
	var drops0 := GearRules._drops(bot)
	h.gear_aim = "shoulders"
	h.gear["shoulders"]["dur"][0] = 3.0
	GearRules._hit(h, 12.0)
	await bot._frames(2)
	var broke_ok := Gear.broken(h.gear, "shoulders") and h.gear_events.has(["broke", "shoulders"]) \
		and GearRules._drops(bot) == drops0 and h.gear_rig.count_drawn() == 0
	h.gear_aim = ""
	GearRules._new_set(bot)
	_ok(bot, "plate", worn and none_drawn and soak_ok and gift_ok and broke_ok,
		"he wears his four pieces (%s) as the plate of his own model: no piece of the set is drawn over him (%d drawn: %s); the cuirass still takes %d%% of a blow and wears (%s), the greaves still give their ten stamina (%.0f: %s), and pauldrons that break are said and lost with nothing to fly off (%s)"
		% [worn, gr.count_drawn(), none_drawn, int(round(share * 100.0)), soak_ok, with - without, gift_ok, broke_ok])


# --- 4. what he carries: the owner's sword and shield --------------------------------------------------------
static func arms(bot) -> void:
	await FxRules._clear(bot)
	var h: Hero = GearRules._new_set(bot)
	var gr := h.gear_rig
	var shield: Node3D = gr.get("_shield") as Node3D
	var armed: bool = gr.has_blade() and shield != null and is_instance_valid(shield)
	# both are parts of the owner's one model of the two: together they are all of it
	var sword_tris := _piece_tris(gr.get("_blade") as Node3D)
	var shield_tris := _piece_tris(shield)
	var whole := 0
	if Assets.has_prop("user_claude_kit"):
		var src: Node = Assets.scene(Assets.props["user_claude_kit"]["path"]).instantiate()
		whole = _piece_tris(src)
		src.free()
	var kit_ok := sword_tris >= 900 and shield_tris >= 900 and sword_tris + shield_tris == whole
	# the sword is in the right hand and the ribbon of a swing runs along its blade, from near the guard to near the tip
	var hand := h.model.bone_pos("RightHand")
	var pts: Array = h._blade_points()
	var near: Vector3 = pts[0]
	var far: Vector3 = pts[1]
	var length := near.distance_to(far)
	var blade_ok := armed and length > 0.45 and length < 0.75 and hand.distance_to(near) < 0.45 and hand.distance_to(far) > hand.distance_to(near) + 0.3
	# and both go where the arms go: through a swing the blade stays in the hand and the shield on the forearm
	var arm := h.model.bone_pos("LeftForeArm")
	var held0 := hand.distance_to(near)
	var strap0 := arm.distance_to(shield.global_position) if armed else 0.0
	h.model.play_from("attack1", 0.2, 1.0, 0.0)
	await bot._wait(0.5)
	var pts1: Array = h._blade_points()
	var held1 := h.model.bone_pos("RightHand").distance_to(pts1[0])
	var strap1 := h.model.bone_pos("LeftForeArm").distance_to(shield.global_position) if armed else 9.0
	var follows := armed and absf(held1 - held0) < 0.03 and absf(strap1 - strap0) < 0.03 and near.distance_to(pts1[0]) > 0.05
	h.model.play("idle")
	_ok(bot, "arms", armed and kit_ok and blade_ok and follows,
		"he carries the owner's sword and shield (%s): two parts of the one model, %d and %d triangles of its %d (%s); the swing's ribbon runs %.2f m along the blade from %.2f m off the hand (%s); through a swing the blade stays in the hand and the shield on the forearm (%.3f and %.3f m: %s)"
		% [armed, sword_tris, shield_tris, whole, kit_ok, length, hand.distance_to(near), blade_ok, absf(held1 - held0), absf(strap1 - strap0), follows])


# --- 5. the Armourer's stand still shows his set --------------------------------------------------------------
static func stand(bot) -> void:
	var forms := {}
	for slot in Gear.SLOTS:
		forms[slot] = 1
	var s := GearRig.stand("knight", forms)
	var pieces := 0
	var real := true
	var posts := 0
	for c in s.get_children():
		if c is MeshInstance3D:
			posts += 1
		else:
			pieces += 1
			if _piece_tris(c) < 900:
				real = false
	s.free()
	var shown_ok := pieces == 7 and real and posts == 2
	_ok(bot, "stand", shown_ok,
		"the Armourer's stand shows the Ashen Plate as %d real models on a post (%s)" % [pieces, shown_ok])


# --- 6. nothing in the game names a model that is not there ------------------------------------------------------
static func named(bot) -> void:
	var bad: Array = []
	var n := 0
	for b in G.BEINGS:
		n += 1
		if not Assets.has_char(String(G.BEINGS[b]["model"])):
			bad.append("the being %s: %s" % [b, G.BEINGS[b]["model"]])
	for kind in Enemy.TYPES:
		var d: Dictionary = Enemy.TYPES[kind]
		if d.has("static"):
			n += 1
			if not Assets.has_prop(String(d["static"])):
				bad.append("%s: %s" % [kind, d["static"]])
		elif d.has("model"):
			n += 1
			if not Assets.has_char(String(d["model"])):
				bad.append("%s: %s" % [kind, d["model"]])
	_ok(bot, "named", bad.is_empty(),
		"%d beings and kinds of foe name a model, and every one of them is in the game's files (not there: %s)" % [n, "none" if bad.is_empty() else "; ".join(bad)])


# --- 7. the picture on the card is his ----------------------------------------------------------------------------
static func portrait(bot) -> void:
	var lacking: Array = []
	for b in G.BEING_ORDER:
		var path := "res://assets/ui/portraits/%s.jpg" % String(G.BEINGS[b]["model"])
		if not ResourceLoader.exists(path):
			lacking.append(String(b))
	_ok(bot, "portrait", lacking.is_empty(),
		"each of the %d beings has its portrait for the cards, named after its model (without one: %s)" % [G.BEING_ORDER.size(), "none" if lacking.is_empty() else ", ".join(lacking)])


static func all(bot) -> void:
	failed = 0
	ran = 0
	body(bot)
	await hero(bot)
	await plate(bot)
	await arms(bot)
	stand(bot)
	named(bot)
	portrait(bot)
	GearRules._new_set(bot)
	bot.say("KNIGHT TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
