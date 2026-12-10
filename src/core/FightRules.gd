extends RefCounted
## Self-tests for the hero's damage taken, in its order: the multipliers (Sundered, frozen), then the ward, then
## the armour, then the safety nets (a blow that "never kills you", the Kindled Heart, once per life), and a keg
## that does not burn through a dodge. Each prints one "FIGHT TEST <name>: ... -> ok" line (or FAILED); see
## AutoBot's scene "fightrules" and tools/ci/fight_test.sh. No class_name: AutoBot loads it by its path.

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("FIGHT TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## A new life of that being at level 3, without the Emberbrand, on floor 1: every modal closed (a death screen
## included), 30 frames after the floor was entered, in its whole set as new (what an earlier test took off or
## wore down is forgotten). Tests that end a life call it afterwards.
static func _fresh(bot, being: String = "knight") -> Hero:
	var main = bot.main
	if main.hero == null or not is_instance_valid(main.hero) or not main.hero.alive:
		await bot._wait(0.5)          # the death screen comes a moment after a death: let it come, then close it
	main.close_all()
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(being)
	main.life = Save.begin_life(being)
	main.life["level"] = 3
	main.life["weapon"] = false
	await main.enter_floor(1)
	await bot._frames(30)
	return main.hero


## The hero as a test needs it: whole health, nothing on it, nothing that could turn a blow aside by chance
## (Nine Lives) or save it unasked (the Kindled Heart), the heart unspent in this life, out of its drop-in.
static func _bare(hero: Hero) -> void:
	if hero.state == Hero.St.CINEMATIC:
		hero.set_state(Hero.St.IDLE)
	hero.drop_statuses()
	hero.invulnerable = 0.0
	hero.cc_immune = 0.0
	hero.knock = Vector3.ZERO
	hero.hp = hero.max_hp
	hero.bonus["flags"].erase("nine_lives")
	hero.bonus["flags"].erase("kindled_heart")
	hero.kindled_used = false
	hero.life["kindled"] = false


## The chest piece off and the blows aimed there: the body takes what the multipliers make of a blow, and no piece
## breaks under it (a piece that breaks recomputes the hero's gifts, which would take away a star set by hand).
## Call it before _bare: it recomputes.
static func _bare_chest(hero: Hero) -> void:
	hero.gear_aim = "chest"
	Gear.change(hero.gear, "chest", 0)
	hero.gear_changed()


static func _hit(hero: Hero, dmg: float, opts: Dictionary = {}) -> float:
	hero.invulnerable = 0.0
	return hero.take_damage(dmg, null, Vector3.ZERO, opts)


static func _durs(hero: Hero) -> Array:
	var out: Array = []
	for slot in Gear.SLOTS:
		out.append(Gear.dur(hero.gear, slot))
	return out


static func _worn(before: Array, after: Array) -> int:
	var n := 0
	for i in before.size():
		if float(after[i]) < float(before[i]) - 0.0001:
			n += 1
	return n


# --- 1. a blow that "never kills you" (a spore cloud lit by your own fire), judged after the multipliers ---------
static func nonlethal_marked(bot) -> void:
	var said := ""
	var hero: Hero = await _fresh(bot)
	_bare_chest(hero)
	_bare(hero)
	if not hero.add_status("weak", 10.0):
		said += " (Sundered did not take)"
	_hit(hero, hero.hp * 3.0, {"nonlethal": true, "kb": 9.0})
	var s_alive := hero.alive
	var s_hp := hero.hp
	if not hero.alive:
		hero = await _fresh(bot)
	_bare_chest(hero)
	_bare(hero)
	if not hero.add_status("freeze", 3.0):
		said += " (the freeze did not take)"
	_hit(hero, hero.hp * 3.0, {"nonlethal": true, "kb": 9.0})
	var f_alive := hero.alive
	var f_hp := hero.hp
	var good := said == "" and s_alive and is_equal_approx(s_hp, 1.0) and f_alive and is_equal_approx(f_hp, 1.0)
	_ok(bot, "nonlethal_marked", good, "sundered alive=%s hp=%.1f, frozen alive=%s hp=%.1f%s" % [s_alive, s_hp, f_alive, f_hp, said])


# --- 2. the Kindled Heart, asked once the blow has been dealt in full -------------------------------------------
## One case: the heart lit and unspent, the chest bare and aimed at (so the armour takes nothing and the blow is
## what the test says), a status on the hero, then the blow. Returns [whether it lived at 1 with the heart spent,
## "alive=.. hp=.. kindled_used=.."].
static func _kindled_case(bot, status: String, amount_of_hp: float) -> Array:
	var hero: Hero = bot.main.hero
	if not hero.alive:
		hero = await _fresh(bot)
	_bare_chest(hero)
	_bare(hero)
	hero.bonus["flags"]["kindled_heart"] = true          # as Stars.bonuses sets it
	var took := hero.add_status(status, 10.0 if status == "weak" else 3.0)
	# what reaches the body before the status's multiplier is amount_of_hp of its health
	var amount := hero.hp * amount_of_hp / maxf((1.0 - hero.resist) * hero.damage_taken_mult, 0.01)
	_hit(hero, amount)
	var good := took and hero.alive and is_equal_approx(hero.hp, 1.0) and hero.kindled_used
	return [good, "alive=%s hp=%.1f kindled_used=%s%s" % [hero.alive, hero.hp, hero.kindled_used, "" if took else " (%s did not take)" % status]]


static func kindled_marked(bot) -> void:
	await _fresh(bot)
	var a: Array = await _kindled_case(bot, "weak", 3.0)
	var b: Array = await _kindled_case(bot, "weak", 0.9)          # lethal only after Sundered's x1.25
	var c: Array = await _kindled_case(bot, "freeze", 3.0)
	_ok(bot, "kindled_marked", bool(a[0]) and bool(b[0]) and bool(c[0]),
		"sundered, three times its health: %s; sundered, 0.9 of its health: %s; frozen, three times its health: %s" % [a[1], b[1], c[1]])


# --- 3. the ward takes its share before the armour: a blow it takes whole wears nothing --------------------------
static func ward_spares_armour(bot) -> void:
	await _fresh(bot)
	var hero: Hero = GearRules._new_set(bot)
	_bare(hero)
	hero.add_status("shield", 45.0, 40.0)
	var d0 := _durs(hero)
	var hp0 := hero.hp
	_hit(hero, 20.0)
	var d1 := _durs(hero)
	var first_worn := _worn(d0, d1)
	var first_ok := first_worn == 0 and is_equal_approx(hero.hp, hp0)
	# a second blow of 60 on a ward of 40: what gets past it wears exactly one piece
	hero.add_status("shield", 45.0, 40.0)
	var ward := hero.shield
	var hp1 := hero.hp
	_hit(hero, 60.0)
	var d2 := _durs(hero)
	var second_worn := _worn(d1, d2)
	var second_ok := is_equal_approx(ward, 40.0) and second_worn == 1 and hero.hp < hp1
	_ok(bot, "ward_spares_armour", first_ok and second_ok,
		"a blow of 20 on a ward of 40: %d pieces worn, health %.1f -> %.1f; a blow of 60 on a ward of %.0f: %d piece worn, health %.1f -> %.1f"
		% [first_worn, hp0, hp1, ward, second_worn, hp1, hero.hp])


# --- 4. the Kindled Heart is once per life, not once per place ---------------------------------------------------
static func kindled_once_per_life(bot) -> void:
	var hero: Hero = await _fresh(bot)
	_bare_chest(hero)
	_bare(hero)
	hero.bonus["flags"]["kindled_heart"] = true
	_hit(hero, hero.hp * 3.0)
	var spent := hero.alive and hero.kindled_used
	var main = bot.main
	if hero.alive:
		await main.enter_floor(2)          # a new place: a new Hero node, the same life
		await bot._frames(30)
	var next: Hero = main.hero
	var carried: bool = next.kindled_used
	var marked := bool(main.life.get("kindled", false))
	var anew: Hero = await _fresh(bot)
	var unspent := not anew.kindled_used
	_ok(bot, "kindled_once_per_life", spent and carried and marked and unspent,
		"spent on floor 1 (%s), on floor 2 kindled_used=%s and life[\"kindled\"]=%s, a new life kindled_used=%s"
		% [spent, carried, marked, anew.kindled_used])


# --- 5. a keg does not set you burning through a dodge ------------------------------------------------------------
## Which way from a keg the hero and the goblin can stand 1 m either side of it (open ground, no pit), or
## Vector3.ZERO when no way is open.
static func _keg_spot(lvl: Dungeon, keg: Breakable) -> Vector3:
	for i in 8:
		var dir := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0))
		var a := keg.global_position + dir
		var b := keg.global_position - dir
		if not lvl.is_blocked(a) and not lvl.is_pit(a) and not lvl.is_blocked(b) and not lvl.is_pit(b):
			return dir
	return Vector3.ZERO


static func keg_dodged(bot) -> void:
	var hero: Hero = await _fresh(bot)
	_bare(hero)
	var lvl: Dungeon = bot.main.level
	var keg: Breakable = null
	var dir := Vector3.ZERO
	# a keg of the floor with room on both sides and no other keg near enough to catch
	for b in lvl.breakables:
		if not is_instance_valid(b) or not b.volatile or b.broken:
			continue
		var alone := true
		for o in lvl.breakables:
			if is_instance_valid(o) and o != b and o.volatile and G.flat_dist(o.global_position, b.global_position) < Breakable.BLAST * 2.0:
				alone = false
		var d := _keg_spot(lvl, b)
		if alone and d != Vector3.ZERO:
			keg = b
			dir = d
			break
	var how := "a keg of the floor"
	if keg == null:
		# none fit: one is placed as Level places them (Dungeon.breakable), in the open near the hero
		keg = lvl.breakable("keg", lvl.random_open_near(hero.global_position + hero.facing * 4.0, 1.5))
		await bot._frames(2)
		dir = _keg_spot(lvl, keg)
		how = "no keg of the floor fit, one placed"
	if dir == Vector3.ZERO:
		dir = Vector3(1, 0, 0)
	var at := keg.global_position
	hero.global_position = at + dir
	hero.knock = Vector3.ZERO
	var gob: Enemy = lvl.spawn_enemy("goblin", at - dir, {})
	gob.max_hp = 500.0          # it must live through the blast to show it burns
	gob.hp = 500.0
	await bot._frames(2)
	var hp0 := hero.hp
	# the hero rolls in place as the keg goes up: untouchable, as in a roll
	hero._dodge_dir = Vector3.ZERO
	hero.set_state(Hero.St.DODGE)
	hero.invulnerable = 0.42
	keg.light_fuse(null, true)
	var waited := 0.0
	while is_instance_valid(keg) and not keg.broken and waited < 2.0:
		await bot.get_tree().process_frame
		waited += bot.get_process_delta_time()
	var went_up := not is_instance_valid(keg) or keg.broken
	var gob_burns := is_instance_valid(gob) and gob.alive and gob.has_status("burn")
	# out of the fire it leaves on the ground (standing in that burns, rightly), and out of the goblin's reach;
	# held untouchable while it waits so nothing else on the floor lands a blow (burning would still show)
	if is_instance_valid(gob):
		lvl.enemies.erase(gob)
		gob.queue_free()
	hero.global_position = lvl.random_open_near(at + dir * 8.0, 1.5)
	var held := 0.0
	while held < 1.0:
		hero.invulnerable = maxf(hero.invulnerable, 0.2)
		await bot.get_tree().process_frame
		held += bot.get_process_delta_time()
	var burns := hero.has_status("burn")
	var lost := hp0 - hero.hp
	_ok(bot, "keg_dodged", went_up and gob_burns and not burns and lost <= 0.001,
		"%s went up (%s) 1 m from a rolling hero: the hero burns=%s and lost %.1f health; the goblin 1 m beyond burns=%s"
		% [how, went_up, burns, lost, gob_burns])


static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	var tests := {"nonlethal_marked": nonlethal_marked, "kindled_marked": kindled_marked, "ward_spares_armour": ward_spares_armour,
		"kindled_once_per_life": kindled_once_per_life, "keg_dodged": keg_dodged}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	bot.say("FIGHT TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
