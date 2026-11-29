class_name FxShots
extends RefCounted
## Stills of the effects pass at work in the game itself (not on the lab stage): a fight with
## elites, the Ember Art, a keg, what each status looks like on a body, each golem's slam and call,
## the bosses' new attacks, the ways things die. Scene "fxplay" (see AutoBot); the parts can be
## chosen with --at-only=fight,art,keg,status,golems,boss,deaths,later.


static var _long_x := false       # the room the stills are taken in is longer east-west than north-south
static var _half := 8.0           # half its length along that side, in metres


## Offsets in this file are written as if the hero stood at +z looking toward -z. The room decides
## which way that really is: its long side, so that the camera has room behind the hero.
static func _setup_stage(bot) -> void:
	var d: Dungeon = bot.main.level
	var rect: Rect2i = d.rooms[d.start_room]["rect"]
	_long_x = rect.size.x > rect.size.y
	_half = maxf(rect.size.x, rect.size.y) * 2.0
	bot.say("   stage: room %d x %d m, staged along %s" % [rect.size.x * 4, rect.size.y * 4, "x" if _long_x else "z"])


static func _o(off: Vector3) -> Vector3:
	return Vector3(off.z, off.y, -off.x) if _long_x else off


static func _p(bot, off: Vector3) -> Vector3:
	var o := off
	o.z = minf(o.z, _half - 5.6)        # the camera sits 4 m behind: keep that much clear of the wall
	return FxRules._at(bot, _o(o))


static func _f(bot, type_id: String, off: Vector3, opts: Dictionary = {}, live: bool = false) -> Enemy:
	return FxRules._foe(bot, type_id, _o(off), opts, live)

static func _face(bot, at: Vector3, toward: Vector3) -> void:
	bot._goto(at, toward)
	await bot._frames(4)


static func _snap(bot, tag: String, wait: float = 0.0) -> void:
	if wait > 0.0:
		await bot._wait(wait)
	await bot.shot(tag)


static func run(bot) -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = Array(a.split("=")[1].split(","))
	var parts := {"fight": fight, "art": art, "keg": keg, "status": status, "golems": golems, "boss": boss, "deaths": deaths, "later": later}
	bot.god = true
	_setup_stage(bot)
	await FxRules._clear(bot)
	for p in parts:
		if only.is_empty() or only.has(p):
			await (parts[p] as Callable).call(bot)
			await FxRules._clear(bot)
			await bot._wait(2.5)             # let what the last part left in the air die away


## A real fight: the bot at the controls, three goblins and two elites.
static func fight(bot) -> void:
	var hero: Hero = bot.main.hero
	await _face(bot, _p(bot, Vector3(0, 0, 4)), _p(bot, Vector3(0, 0, -4)))
	for off in [Vector3(-2, 0, -3), Vector3(2, 0, -3)]:
		_f(bot, "goblin", off, {}, true)
	_f(bot, "skeleton", Vector3(0, 0, -5), {"affix": "burning"}, true)
	_f(bot, "skeleton", Vector3(3.5, 0, -5), {"affix": "warded"}, true)
	_f(bot, "slime", Vector3(-3.5, 0, -5), {}, true)
	for e in bot.main.level.enemies:
		if is_instance_valid(e) and e.room == -1:
			e.max_hp *= 3.0
			e.hp = e.max_hp
	await bot._frames(4)
	bot.main.toggle_lock()
	bot.passive = false
	for i in 9:
		await _snap(bot, "fight_%d" % (i + 1), 0.45)
	bot.passive = true
	hero.drop_statuses()


## The Ember Art of whoever is playing, from the moment it is spent.
static func art(bot) -> void:
	var hero: Hero = bot.main.hero
	await _face(bot, _p(bot, Vector3(0, 0, 3)), _p(bot, Vector3(0, 0, -4)))
	for off in [Vector3(-2.2, 0, 0.5), Vector3(2.2, 0, 0.5), Vector3(0, 0, -0.5), Vector3(-1.2, 0, 1.2), Vector3(1.6, 0, 1.0)]:
		var e := _f(bot, "goblin", off, {}, true)
		e.max_hp *= 6.0
		e.hp = e.max_hp
	await bot._wait(0.6)
	hero.art = 100.0
	await _snap(bot, "art_ready", 0.25)
	hero._queued = ""
	hero.set_state(Hero.St.IDLE)
	hero._try_art()
	for i in 6:
		await _snap(bot, "art_%d" % (i + 1), 0.3 if i < 3 else 0.9)


## An ember keg among crates, lit, with something standing too close.
static func keg(bot) -> void:
	var d: Dungeon = bot.main.level
	await _face(bot, _p(bot, Vector3(0, 0, 6)), _p(bot, Vector3(0, 0, -2)))
	var k := d.breakable("keg", _p(bot, Vector3(0, 0, -1)))
	k.set_meta("test", true)
	for off in [Vector3(-1.2, 0, -1.6), Vector3(1.3, 0, -1.4), Vector3(0.3, 0, -2.4)]:
		d.breakable("crate", _p(bot, off)).set_meta("test", true)
	d.breakable("keg", _p(bot, Vector3(2.8, 0, -0.4))).set_meta("test", true)
	_f(bot, "goblin", Vector3(-1.5, 0, 0.2))
	_f(bot, "skeleton", Vector3(1.4, 0, 0.6))
	await _snap(bot, "keg_before", 0.4)
	k.hit(1.0, bot.main.hero)
	await _snap(bot, "keg_fuse", 0.5)
	for i in 5:
		await _snap(bot, "keg_%d" % (i + 1), 0.22 if i < 3 else 0.6)


## What each status looks like on a body, six at a time.
static func status(bot) -> void:
	var rows := [["burn", "poison", "bleed", "chill", "freeze", "shock"], ["wet", "stun", "root", "slow", "weak", "curse"],
		["fear", "silence", "shield", "might", "haste", "enrage"]]
	var n := 0
	for row in rows:
		n += 1
		await _face(bot, _p(bot, Vector3(0, 0, 4.5)), _p(bot, Vector3(0, 0, -2)))
		var i := 0
		for id in row:
			var e := _f(bot, "skeleton" if i % 2 == 0 else "gloomtaken", Vector3(-4.0 + i * 1.6, 0, -1.5 + (0.6 if i % 2 == 0 else 0.0)))
			e.face(_o(Vector3(0, 0, 1)), true)
			e.max_hp = 5000.0
			e.hp = 5000.0
			e.add_status(String(id), 30.0, 3.0 if id != "shield" else 500.0, bot.main.hero)
			Fx.text(bot.main.level.fx, e.global_position + Vector3(0, e.body_height + 0.7, 0), String(Status.DEFS[id]["name"]), Status.DEFS[id]["color"], 34, 0.0, 1.6)
			i += 1
		await _snap(bot, "status_%d_a" % n, 0.35)
		for e in bot.main.level.enemies:
			if is_instance_valid(e) and e.room == -1:
				FxRules._run_status(e, 1.0)
		await _snap(bot, "status_%d_b" % n, 0.5)
		await FxRules._clear(bot)


## Each golem's slam (its element thrown up) and then its call.
static func golems(bot) -> void:
	var hero: Hero = bot.main.hero
	var i := 0
	for el in ["emerald", "amethyst", "sapphire", "obsidian", "topaz", "frost"]:
		i += 1
		await _face(bot, _p(bot, Vector3(0, 0, 7)), _p(bot, Vector3(0, 0, -2)))
		hero.invulnerable = 30.0
		var g := _f(bot, "golem_" + el, Vector3(0, 0, -1))
		g.face(_o(Vector3(0, 0, 1)), true)
		g.target = hero
		g._lock_dir = _o(Vector3(0, 0, 1))
		g._lock_pos = hero.global_position
		g._atk = Enemy.A_GOLEM_SLAM
		if not g._static_body:
			g.model.play_from("slam", 1.5, 1.0, 0.0)
		g._strike()
		await _snap(bot, "golem_%d_%s_slam" % [i, el], 0.16)
		await _snap(bot, "golem_%d_%s_slam2" % [i, el], 0.4)
		g._atk = Enemy.A_GOLEM_CALL
		g._lock_pos = _p(bot, Vector3(0, 0, 3.2))
		g.target = null
		g._lob(Enemy.A_GOLEM_CALL["lob"], 1.0)
		await _snap(bot, "golem_%d_%s_call" % [i, el], 0.7)
		await _snap(bot, "golem_%d_%s_land" % [i, el], 0.42)
		await FxRules._clear(bot)


## The bosses' new attacks: meteors, the turning beams, the orbs, the well that pulls, the root grasp.
static func boss(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	await _face(bot, _p(bot, Vector3(0, 0, 7)), _p(bot, Vector3(0, 0, -2)))
	hero.invulnerable = 60.0
	var w := _f(bot, "warden", Vector3(0, 0, -3))
	w.face(_o(Vector3(0, 0, 1)), true)
	w.target = null
	w._lock_pos = _p(bot, Vector3(0, 0, 2))
	w._atk = Enemy.A_BOSS_METEORS
	w._lob(Enemy.A_BOSS_METEORS["lob"], 1.0)
	await _snap(bot, "boss_meteors_fall", 0.95)
	await _snap(bot, "boss_meteors_land", 0.55)
	await _snap(bot, "boss_meteors_after", 0.5)
	w._atk = Enemy.A_BOSS_JUDGMENT
	w._lock_dir = _o(Vector3(0, 0, 1))
	w._strike()
	await _snap(bot, "boss_judgment", 0.2)
	w._atk = Enemy.A_BOSS_LEAP
	w._lock_pos = w.global_position
	w._strike()
	await _snap(bot, "boss_leap", 0.2)
	await FxRules._clear(bot)
	await _face(bot, _p(bot, Vector3(0, 0, 7)), _p(bot, Vector3(0, 0, -2)))
	hero.invulnerable = 60.0
	var a := _f(bot, "ascended", Vector3(0, 0, -2))
	a.face(_o(Vector3(0, 0, 1)), true)
	a.target = hero
	a._atk = Enemy.A_ASC_BEAMS
	a._beams(Enemy.A_ASC_BEAMS["beams"], 1.0)
	await _snap(bot, "boss_beams_warn", 0.4)
	await _snap(bot, "boss_beams_1", 0.7)
	await _snap(bot, "boss_beams_2", 0.8)
	a._atk = Enemy.A_ASC_ORBS
	a._lock_dir = _o(Vector3(0, 0, 1))
	a._strike()
	await _snap(bot, "boss_orbs", 1.0)
	a._atk = Enemy.A_ASC_GRASP
	a._lock_pos = _p(bot, Vector3(2, 0, 3))
	a.target = null
	a._lob(Enemy.A_ASC_GRASP["lob"], 1.0)
	await _snap(bot, "boss_grasp", 1.0)
	await FxRules._clear(bot)
	await _face(bot, _p(bot, Vector3(0, 0, 7)), _p(bot, Vector3(0, 0, -2)))
	hero.invulnerable = 60.0
	var p := _f(bot, "priest", Vector3(0, 0, -3))
	p.face(_o(Vector3(0, 0, 1)), true)
	p.target = null
	p._atk = Enemy.A_PRIEST_WELL
	p._lock_pos = _p(bot, Vector3(-1, 0, 2))
	p._lob(Enemy.A_PRIEST_WELL["lob"], 1.0)
	await _snap(bot, "boss_well", 1.3)
	p._atk = Enemy.A_PRIEST_RAIN
	p._lock_pos = _p(bot, Vector3(1, 0, 2))
	p._lob(Enemy.A_PRIEST_RAIN["lob"], 1.0)
	await _snap(bot, "boss_rain_fall", 0.9)
	await _snap(bot, "boss_rain_land", 0.5)
	p._atk = Enemy.A_PRIEST_NOVA
	p._strike()
	await _snap(bot, "boss_nova", 0.5)
	for z in lvl.zones.duplicate():
		if is_instance_valid(z):
			z.queue_free()


## The ways things die, side by side.
static func deaths(bot) -> void:
	var hero: Hero = bot.main.hero
	await _face(bot, _p(bot, Vector3(0, 0, 6)), _p(bot, Vector3(0, 0, -2)))
	var kinds := ["goblin", "skeleton", "golem_emerald", "ghost", "slime", "sporepod", "beastfolk"]
	var made: Array = []
	var i := 0
	for k in kinds:
		var e := _f(bot, String(k), Vector3(-6.0 + i * 2.0, 0, -1.0 - (i % 2) * 1.2))
		e.face(_o(Vector3(0, 0, 1)), true)
		made.append(e)
		i += 1
	await _snap(bot, "deaths_before", 0.3)
	for e in made:
		e.take_damage(e.max_hp * 0.5, hero, Vector3.ZERO, {})
		e.take_damage(e.max_hp * 0.6, hero, Vector3.ZERO, {})
	for n in 5:
		await _snap(bot, "deaths_%d" % (n + 1), 0.2 if n < 2 else 0.5)


## The later rules: a guard broken, healing ground where a boss fell, elite shots, a well's blessing,
## spore-sickness, steam and a triumph.
static func later(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	await _face(bot, _p(bot, Vector3(0, 0, 5)), _p(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var g := _f(bot, "golem_amethyst", Vector3(0, 0, 1.6))
	g.face(_o(Vector3(0, 0, 1)), true)
	g.max_hp = 100000.0
	g.hp = 100000.0
	for i in 3:
		g.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	await _snap(bot, "later_guard_1", 0.12)
	await _snap(bot, "later_guard_2", 0.35)
	await FxRules._clear(bot)
	# three elites loose what they carry: ice, fire, spores (and a plain arrow beside them)
	await _face(bot, _p(bot, Vector3(0, 0, 6)), _p(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var n := 0
	for spec in [["archer", "frozen", Enemy.A_BOWSHOT], ["archer", "burning", Enemy.A_BOWSHOT], ["slinger", "spored", Enemy.A_SLING], ["archer", "", Enemy.A_BOWSHOT]]:
		var s := _f(bot, String(spec[0]), Vector3(-4.5 + n * 3.0, 0, -3.0), {"affix": String(spec[1])} if String(spec[1]) != "" else {})
		s.face(_o(Vector3(0, 0, 1)), true)
		var p: Dictionary = ((spec[2] as Dictionary)["proj"] as Dictionary).duplicate()
		p["speed"] = 4.0
		s._shoot(_o(Vector3(0.05 * (n - 1.5), 0, 1)), p, 0.0)
		n += 1
	await _snap(bot, "later_shots_1", 0.5)
	await _snap(bot, "later_shots_2", 0.5)
	await FxRules._clear(bot)
	# rested at a well: Blessed and Warded
	await _face(bot, _p(bot, Vector3(0, 0, 3)), _p(bot, Vector3(0, 0, -4)))
	hero.refill()
	await _snap(bot, "later_well_1", 0.2)
	await _snap(bot, "later_well_2", 0.8)
	hero.drop_statuses()
	# steam, then a triumph
	var wet := _f(bot, "goblin", Vector3(-1.6, 0, 0.5))
	wet.face(_o(Vector3(0, 0, 1)), true)
	wet.max_hp = 5000.0
	wet.hp = 5000.0
	wet.add_status("burn", 8.0, 1.0, hero)
	await bot._wait(0.5)
	wet.add_status("wet", 8.0, 0.0, hero)
	await _snap(bot, "later_steam", 0.25)
	var elite := _f(bot, "skeleton", Vector3(1.6, 0, 0.5), {"affix": "runed"})
	elite.face(_o(Vector3(0, 0, 1)), true)
	await bot._wait(0.4)
	elite.take_damage(1e6, hero, Vector3.ZERO, {})
	await _snap(bot, "later_triumph_1", 0.25)
	await _snap(bot, "later_triumph_2", 0.5)
	await FxRules._clear(bot)
	# where a boss fell
	await _face(bot, _p(bot, Vector3(0, 0, 4)), _p(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var w := _f(bot, "warden", Vector3(0, 0, 0.5))
	w.face(_o(Vector3(0, 0, 1)), true)
	await bot._wait(0.3)
	w.invulnerable = 0.0
	w.take_damage(1e7, hero, Vector3.ZERO, {})
	await _snap(bot, "later_bossfall_1", 0.5)
	await bot._wait(3.2)
	hero.global_position = Vector3(w.global_position.x, 0.0, w.global_position.z) if is_instance_valid(w) else _p(bot, Vector3(0, 0, 0.5))
	hero.hp = hero.max_hp * 0.3
	await _snap(bot, "later_mending_ground", 0.9)
	bot.main.hud.boss_ref = null
	await FxRules._clear(bot)
	# spore-sickness
	await _face(bot, _p(bot, Vector3(0, 0, 3)), _p(bot, Vector3(0, 0, -4)))
	hero.invulnerable = 0.0
	lvl.add_zone(hero.global_position, 3.2, 8.0, 0.2, "poison", Color(0.4, 1.0, 0.5), "hero", null)
	hero.delirium = 0.5
	await _snap(bot, "later_spores_1", 1.2)
	await _snap(bot, "later_spores_2", 1.6)
	hero.delirium = 0.0
