class_name FxRules
extends RefCounted
## Self-tests for the rules the effects pass added: what statuses do and to whom, what breaks and
## burns, what shots can do, how things die, the Ember Arts, the weather and the switches in
## Settings. Each prints one "FX TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scenes
## "fxrules" (in a dungeon), "fxweather" (in the town) and "fxlab" (in the Effects Lab).

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("FX TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## An open spot `off` from the middle of the room the tests run in.
static func _at(bot, off: Vector3) -> Vector3:
	var d: Dungeon = bot.main.level
	var c: Vector3 = d.rooms[d.start_room]["center"]
	var p := Vector3(c.x + off.x, 0.0, c.z + off.z)
	if d.is_blocked(p) or d.is_pit(p):
		p = d.random_open_near(p, 2.0)
	return p


## Something to test on: it stands where it is put and does nothing unless `live`.
static func _foe(bot, type_id: String, off: Vector3, opts: Dictionary = {}, live: bool = false) -> Enemy:
	var d: Dungeon = bot.main.level
	var o := opts.duplicate()
	o["awake"] = live
	var e := d.spawn_enemy(type_id, _at(bot, off), o)
	if not live:
		e.set_physics_process(false)
	return e


static func _clear(bot) -> void:
	var lvl: Level = bot.main.level
	for e in lvl.enemies.duplicate():
		if is_instance_valid(e) and e.room == -1:
			lvl.enemies.erase(e)
			e.queue_free()
	for n in lvl.get_children():
		if n is Projectile or n is Zone or n is BeamSweep:
			n.queue_free()
	for b in lvl.breakables.duplicate():
		if is_instance_valid(b) and b.get_meta("test", false):
			b.queue_free()
	var hero: Hero = bot.main.hero
	hero.drop_statuses()
	hero.cc_immune = 0.0
	hero.invulnerable = 0.0
	hero.hp = hero.max_hp
	hero.stamina = hero.max_stamina
	hero.knock = Vector3.ZERO
	hero.global_position = _at(bot, Vector3(0, 0, 4))
	await bot._ticks(3)


## Run a body's statuses forward by hand (its own tick is switched off), in tenths of a second.
static func _run_status(e: Actor, seconds: float) -> void:
	var n := int(round(seconds / 0.1))
	for i in n:
		if is_instance_valid(e) and e.alive:
			e.tick_status(0.1)


static func _near(a: float, b: float, tol: float = 0.06) -> bool:
	return absf(a - b) <= tol


# --- 1. damage over time ---------------------------------------------------------------------------
static func dots(bot) -> void:
	var e := _foe(bot, "goblin", Vector3(-3, 0, 0))
	e.max_hp = 1000.0
	e.hp = 1000.0
	# burn: 22% of the attacker's base damage a second for 3 s, in half-second ticks
	Status.inflict(e, "burn", 20.0)
	_run_status(e, 3.3)
	var burn := 1000.0 - e.hp
	var burn_ok := (_near(burn, 11.0) or _near(burn, 13.2)) and not e.has_status("burn")
	# poison: 18% a second for 4 s; healing is worth 60% while it lasts
	e.hp = 500.0
	Status.inflict(e, "poison", 20.0)
	e.heal(100.0)
	var healed := e.hp - 500.0
	e.hp = 1000.0
	_run_status(e, 4.3)
	var poison := 1000.0 - e.hp
	var poison_ok := (_near(poison, 12.6) or _near(poison, 14.4)) and _near(healed, 60.0)
	# bleed: stacks; three stacks standing still are three times one
	e.hp = 1000.0
	for i in 3:
		Status.inflict(e, "bleed", 20.0)
	var stacks := e.status_stacks("bleed")
	_run_status(e, 1.05)
	var bleed := 1000.0 - e.hp
	var bleed_ok := stacks == 3 and _near(bleed, 20.0 * 0.09 * 0.5 * 3.0 * 2.0)
	e.clear_status("bleed")
	# shock: a jolt a second; 40% harder on something drenched
	e.hp = 1000.0
	Status.inflict(e, "shock", 20.0)
	_run_status(e, 2.05)
	var dry := 1000.0 - e.hp
	e.clear_status("shock")
	e.hp = 1000.0
	e.add_status("wet", 9.0)
	Status.inflict(e, "shock", 20.0)
	_run_status(e, 2.05)
	var wet := 1000.0 - e.hp
	var shock_ok := dry > 2.0 and _near(wet, dry * 1.4, 0.1)
	_ok(bot, "dots", burn_ok and poison_ok and bleed_ok and shock_ok,
		"burn %.1f over 3 s, poison %.1f over 4 s (a 100 heal gave %.0f), bleed x%d %.2f a second, shock %.1f dry and %.1f drenched over 2 s" % [burn, poison, healed, stacks, bleed, dry, wet])
	await _clear(bot)


# --- 2. what the statuses do to each other and to damage ------------------------------------------------
static func rules(bot) -> void:
	var hero: Hero = bot.main.hero
	var bad: Array = []
	var e := _foe(bot, "goblin", Vector3(-3, 0, 0))
	e.max_hp = 1000.0
	e.hp = 1000.0
	# water puts fire out and keeps it out
	e.add_status("wet", 6.0)
	if e.add_status("burn", 3.0, 5.0) or e.has_status("wet") or e.has_status("burn"):
		bad.append("a drenched body caught fire")
	# three chills freeze
	for i in 3:
		e.add_status("chill", 4.0)
	if not e.has_status("freeze") or e.has_status("chill") or not e.is_held():
		bad.append("three chills did not freeze")
	# a blow on something frozen: half again as much, and the ice is gone; then it cannot be frozen straight away
	e.hp = 1000.0
	var dealt := e.take_damage(10.0, hero, Vector3.ZERO, {})
	if not _near(dealt, 15.0) or e.has_status("freeze"):
		bad.append("shatter dealt %.1f for a blow of 10" % dealt)
	if e.cc_immune <= 0.0 or e.add_status("freeze", 2.2):
		bad.append("it could be frozen again at once")
	e.cc_immune = 0.0
	# a ward takes the damage first
	e.hp = 1000.0
	e.add_status("shield", 10.0, 30.0)
	var first := e.take_damage(20.0, hero, Vector3.ZERO, {})
	var left := e.shield
	var second := e.take_damage(20.0, hero, Vector3.ZERO, {})
	if not _near(first, 0.0) or not _near(left, 10.0) or not _near(second, 10.0) or e.has_status("shield"):
		bad.append("ward: took %.1f then %.1f with %.1f left between" % [first, second, left])
	# sundered +25%, blessed -20%, emboldened +30% out, cursed -25% out and half healing
	e.add_status("weak", 4.0)
	var weak := e.take_damage(10.0, hero, Vector3.ZERO, {})
	e.clear_status("weak")
	e.add_status("bless", 4.0)
	var blessed := e.take_damage(10.0, hero, Vector3.ZERO, {})
	e.clear_status("bless")
	e.add_status("might", 4.0, 0.3)
	var might := e.dmg_out_mult()
	e.clear_status("might")
	e.add_status("curse", 5.0)
	var cursed := e.dmg_out_mult()
	e.hp = 500.0
	e.heal(100.0)
	var cursed_heal := e.hp - 500.0
	if not _near(weak, 12.5) or not _near(blessed, 8.0) or not _near(might, 1.3) or not _near(cursed, 0.75) or not _near(cursed_heal, 50.0):
		bad.append("marks: sundered %.1f blessed %.1f emboldened x%.2f cursed x%.2f heal %.0f" % [weak, blessed, might, cursed, cursed_heal])
	# cleansing takes off what ails and leaves what helps
	e.add_status("burn", 3.0, 2.0)
	e.add_status("haste", 5.0)
	e.cleanse()
	if e.has_status("burn") or e.has_status("curse") or not e.has_status("haste"):
		bad.append("cleanse took the wrong things")
	# what things are made of
	var bone := _foe(bot, "skeleton", Vector3(-5, 0, 2))
	var frost := _foe(bot, "golem_frost", Vector3(5, 0, 2))
	var pod := _foe(bot, "sporepod", Vector3(5, 0, -3))
	if bone.add_status("bleed", 4.0, 1.0) or bone.add_status("poison", 4.0, 1.0) or not bone.add_status("burn", 3.0, 1.0):
		bad.append("bone bled, sickened or would not burn")
	if frost.add_status("chill", 4.0) or frost.add_status("freeze", 2.0) or frost.add_status("bleed", 4.0, 1.0):
		bad.append("a frost golem was chilled or bled")
	if pod.add_status("root", 2.0) or pod.add_status("fear", 2.0):
		bad.append("a spore pod was rooted or frightened")
	# the mighty shrug most of it off, and get a rest afterwards
	var boss := _foe(bot, "warden", Vector3(0, 0, -5))
	boss.add_status("stun", 1.1, 0.0, hero)
	var held := boss.status_time("stun")
	boss.clear_status("stun")
	var again := boss.add_status("stun", 1.1, 0.0, hero)
	if not _near(held, 0.33, 0.02) or again or boss.add_status("fear", 3.0, 0.0, hero):
		bad.append("boss: stunned %.2fs (want 0.33), stunned again %s" % [held, str(again)])
	_ok(bot, "rules", bad.is_empty(), "water and fire, three chills, shatter x1.5 then immunity, ward, sundered / blessed / emboldened / cursed, cleanse, materials, boss resistance%s" % (
		"" if bad.is_empty() else " | " + "; ".join(bad)))
	await _clear(bot)


# --- 3. what control does to something that is trying to kill you ---------------------------------------
static func control(bot) -> void:
	var hero: Hero = bot.main.hero
	var bad: Array = []
	# a stun breaks a blow that was coming
	var s := _foe(bot, "skeleton", Vector3(0, 0, 1.9), {}, true)
	s.damage_taken_mult = 0.0
	var waited := 0.0
	while is_instance_valid(s) and s.state != Enemy.St.WINDUP and waited < 6.0:
		await bot._ticks(1)
		waited += bot.get_physics_process_delta_time()
	var wound: bool = is_instance_valid(s) and s.state == Enemy.St.WINDUP
	var hp_before := hero.hp
	if wound:
		s.add_status("stun", 1.1, 0.0, hero)
		await bot._ticks(3)
		if s.state == Enemy.St.WINDUP or s.winding or not s._tele.is_empty():
			bad.append("a stunned skeleton kept winding up")
		await bot._wait(0.7)
		if hero.hp < hp_before - 0.01:
			bad.append("the stunned skeleton's blow still landed")
	else:
		bad.append("the skeleton never wound up")
	await _clear(bot)
	# roots hold it where it stands
	var g := _foe(bot, "goblin", Vector3(0, 0, -6), {}, true)
	g.damage_taken_mult = 0.0
	await bot._wait(0.3)
	g.add_status("root", 1.6, 0.0, hero)
	var from := g.global_position
	await bot._wait(1.0)
	var crept := G.flat_dist(g.global_position, from)
	await bot._wait(1.6)
	var after := G.flat_dist(g.global_position, from)
	if crept > 0.2 or after < 0.8:
		bad.append("rooted goblin moved %.2f m while held, %.2f m after" % [crept, after])
	await _clear(bot)
	# fear sends it the other way
	var f := _foe(bot, "goblin", Vector3(0, 0, 0.5), {}, true)
	f.damage_taken_mult = 0.0
	await bot._wait(0.3)
	var d0 := G.flat_dist(f.global_position, hero.global_position)
	f.add_status("fear", 2.5, 0.0, hero)
	await bot._wait(1.3)
	var d1 := G.flat_dist(f.global_position, hero.global_position)
	if d1 < d0 + 1.5:
		bad.append("frightened goblin went from %.1f m to %.1f m" % [d0, d1])
	await _clear(bot)
	# a silenced caster casts nothing; when it wears off it does
	var c := _foe(bot, "cultist", Vector3(0, 0, -4.5), {}, true)
	c.damage_taken_mult = 0.0
	c._gcd = 0.0
	for k in c._cds.keys():
		c._cds[k] = 0.0
	c.add_status("silence", 3.0, 0.0, hero)
	var cast_while := false
	var t := 0.0
	while t < 2.6:
		await bot._ticks(1)
		t += bot.get_physics_process_delta_time()
		if c.state == Enemy.St.WINDUP:
			if not cast_while:
				bot.say("   silence debug: winding up '%s' at %.2fs, silenced %s (%.2fs left), statuses %s" % [String(c._atk.get("name", "?")), t,
					str(c.has_status("silence")), c.status_time("silence"), str(c.statuses.keys())])
			cast_while = true
	var cast_after := false
	t = 0.0
	while t < 7.0 and not cast_after:
		await bot._ticks(1)
		t += bot.get_physics_process_delta_time()
		cast_after = c.state == Enemy.St.WINDUP
	if cast_while or not cast_after:
		bad.append("cultist cast while silenced: %s, cast afterwards: %s" % [str(cast_while), str(cast_after)])
	# someone unseen is lost to it
	hero.add_status("stealth", 3.0)
	var lost: bool = c._pick_target() == null
	hero.clear_status("stealth")
	var found: bool = c._pick_target() == hero
	if not lost or not found:
		bad.append("stealth: lost %s, found again %s" % [str(lost), str(found)])
	_ok(bot, "control", bad.is_empty(), "stun breaks a wind-up, roots hold, fear flees, silence stops casting, stealth is lost sight of%s" % (
		"" if bad.is_empty() else " | " + "; ".join(bad)))
	await _clear(bot)


# --- 4. kegs and spore clouds ----------------------------------------------------------------------------
static func kegs(bot) -> void:
	var d: Dungeon = bot.main.level
	var hero: Hero = bot.main.hero
	hero.global_position = _at(bot, Vector3(0, 0, 9))
	var kegs_made: Array = []
	for i in 3:
		var b := d.breakable("keg", _at(bot, Vector3(-3.0 + i * 3.0, 0, -2)))
		b.set_meta("test", true)
		kegs_made.append(b)
	var crate := d.breakable("crate", _at(bot, Vector3(4.2, 0, -3.4)))
	crate.set_meta("test", true)
	var witness := _foe(bot, "goblin", Vector3(4.4, 0, -0.6))
	witness.max_hp = 1000.0
	witness.hp = 1000.0
	await bot._ticks(2)
	var before := FxLib.played.get("fire_explosion", 0) as int
	kegs_made[0].hit(1.0, hero)
	var fused: bool = kegs_made[0].fuse >= 0.0 and not kegs_made[0].broken
	await bot._wait(4.0)
	var gone := 0
	for b in kegs_made:
		if not is_instance_valid(b) or b.broken:
			gone += 1
	var blasts: int = (FxLib.played.get("fire_explosion", 0) as int) - before
	var hurt := 1000.0 - witness.hp
	var crate_gone: bool = not is_instance_valid(crate) or crate.broken
	_ok(bot, "kegs", fused and gone == 3 and blasts >= 3 and hurt > 20.0 and crate_gone,
		"one keg struck: it burned a fuse first (%s), then %d of 3 went up in %d explosions; a goblin beside the last lost %.0f, the crate beside it broke: %s" % [
			str(fused), gone, blasts, hurt, str(crate_gone)])
	await _clear(bot)
	# a spore cloud that fire reaches goes up
	var cloud := d.add_zone(_at(bot, Vector3(-4, 0, -2)), 2.4, 20.0, 4.0, "poison", Color(0.5, 1.0, 0.35), "all", null)
	var inside := _foe(bot, "goblin", Vector3(-4, 0, -2))
	inside.max_hp = 1000.0
	inside.hp = 1000.0
	await bot._ticks(3)
	var zones_before := d.zones.size()
	var lit := d.ignite(_at(bot, Vector3(-4, 0, -2)), 1.0, hero)
	await bot._ticks(3)
	var burned := 1000.0 - inside.hp
	_ok(bot, "spores", lit == 1 and d.zones.size() == zones_before - 1 and burned >= 14.0 and inside.has_status("burn"),
		"fire touched a spore cloud: %d went up, what stood in it lost %.0f and is burning: %s" % [lit, burned, str(inside.has_status("burn"))])
	if is_instance_valid(cloud):
		cloud.queue_free()
	await _clear(bot)


# --- 5. what shots can do --------------------------------------------------------------------------------
static func _shot(bot, from: Vector3, dir: Vector3, set: Dictionary) -> Projectile:
	var lvl: Level = bot.main.level
	var p := Projectile.new()
	p.level = lvl
	p.team = "hero"
	p.owner_actor = bot.main.hero
	p.dir = G.flat(dir).normalized()
	p.speed = 12.0
	p.damage = 8.0
	p.life = 3.0
	for k in set:
		p.set(k, set[k])
	lvl.add_child(p)
	p.global_position = Vector3(from.x, 1.0, from.z)
	return p


static func shots(bot) -> void:
	var lvl: Dungeon = bot.main.level
	var hero: Hero = bot.main.hero
	var bad: Array = []
	var ev := Projectile.events
	var mid := _at(bot, Vector3.ZERO)
	hero.global_position = _at(bot, Vector3(0, 0, 5))
	# nothing breakable may stand between the middle of the room and its walls for this
	for old in lvl.breakables.duplicate():
		if is_instance_valid(old) and G.flat_dist(old.global_position, mid) < 18.0:
			old.queue_free()
	await bot._ticks(2)
	# which way is the nearest wall?
	var wall_dir := Vector3(1, 0, 0)
	var wall_at := 99.0
	for a in 8:
		var dir := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
		for s in range(2, 30):
			if lvl.is_blocked(mid + dir * (s * 0.5)) and not lvl.is_pit(mid + dir * (s * 0.5)):
				if s * 0.5 < wall_at:
					wall_at = s * 0.5
					wall_dir = dir
				break
	# bounce: it comes back off the wall
	var n0 := int(ev.get("bounce", 0))
	var b := _shot(bot, mid, wall_dir, {"bounces": 1, "life": 2.5})
	await bot._wait(wall_at / 12.0 + 0.25)
	var alive_after: bool = is_instance_valid(b) and not b.is_queued_for_deletion()
	if int(ev.get("bounce", 0)) != n0 + 1 or not alive_after:
		bad.append("bounce: %d bounces, still flying %s" % [int(ev.get("bounce", 0)) - n0, str(alive_after)])
	# split: three fragments when it ends
	n0 = int(ev.get("split", 0))
	var before_n := lvl.get_children().filter(func(x): return x is Projectile).size()
	_shot(bot, mid + Vector3(0.2, 0, 0.2), wall_dir, {"split": 3})
	await bot._wait(wall_at / 12.0 + 0.12)
	var frags := lvl.get_children().filter(func(x): return x is Projectile and (x as Projectile).gen == 1).size()
	if int(ev.get("split", 0)) != n0 + 1 or frags != 3:
		bad.append("split: %d splits, %d fragments (%d shots before)" % [int(ev.get("split", 0)) - n0, frags, before_n])
	await _clear(bot)
	hero.global_position = _at(bot, Vector3(0, 0, 6))
	# blast: the one it hits takes it all, the one beside it part
	var t1 := _foe(bot, "goblin", Vector3(0, 0, -3))
	var t2 := _foe(bot, "goblin", Vector3(1.4, 0, -3))
	for e in [t1, t2]:
		e.max_hp = 1000.0
		e.hp = 1000.0
	n0 = int(ev.get("blast", 0))
	_shot(bot, _at(bot, Vector3(0, 0, 2)), t1.global_position - _at(bot, Vector3(0, 0, 2)), {"blast": 2.2})
	await bot._wait(0.7)
	if int(ev.get("blast", 0)) != n0 + 1 or not _near(1000.0 - t1.hp, 8.0, 0.1) or not _near(1000.0 - t2.hp, 4.8, 0.1):
		bad.append("blast: direct %.1f (want 8), beside %.1f (want 4.8)" % [1000.0 - t1.hp, 1000.0 - t2.hp])
	# chain: on to the next two
	var t3 := _foe(bot, "goblin", Vector3(2.8, 0, -3))
	t3.max_hp = 1000.0
	for e in [t1, t2, t3]:
		e.hp = 1000.0
	n0 = int(ev.get("chain", 0))
	_shot(bot, _at(bot, Vector3(0, 0, 2)), t1.global_position - _at(bot, Vector3(0, 0, 2)), {"chain": 2, "effect": "shock"})
	await bot._wait(0.7)
	if int(ev.get("chain", 0)) != n0 + 2 or not _near(1000.0 - t2.hp, 4.8, 0.1) or not _near(1000.0 - t3.hp, 4.8, 0.1) or not t3.has_status("shock"):
		bad.append("chain: %d arcs, second lost %.1f, third %.1f" % [int(ev.get("chain", 0)) - n0, 1000.0 - t2.hp, 1000.0 - t3.hp])
	await _clear(bot)
	hero.global_position = _at(bot, Vector3(0, 0, 4))
	# comes back: through the target on the way out and again on the way home
	var t4 := _foe(bot, "goblin", Vector3(0, 0, 0.5))
	t4.max_hp = 1000.0
	t4.hp = 1000.0
	n0 = int(ev.get("back", 0))
	var back := _shot(bot, hero.global_position, t4.global_position - hero.global_position, {"comes_back": true, "pierce": true, "life": 1.0, "speed": 10.0})
	await bot._wait(1.6)
	if int(ev.get("back", 0)) != n0 + 1 or not _near(1000.0 - t4.hp, 16.0, 0.1) or is_instance_valid(back):
		bad.append("return: turned %d times, target lost %.1f (want 16), still there %s" % [int(ev.get("back", 0)) - n0, 1000.0 - t4.hp, str(is_instance_valid(back))])
	await _clear(bot)
	# orbit: held in a ring round its owner, then let go
	var o := _shot(bot, hero.global_position + Vector3(2.5, 0, 0), Vector3(0, 0, 1), {"orbit": 2.5, "orbit_time": 1.0, "life": 1.0})
	await bot._wait(0.6)
	var ring := G.flat_dist(o.global_position, hero.global_position) if is_instance_valid(o) else -1.0
	await bot._wait(1.0)
	var flown := G.flat_dist(o.global_position, hero.global_position) if is_instance_valid(o) else 99.0
	if not _near(ring, 2.5, 0.15) or flown < 3.5:
		bad.append("orbit: %.2f m from its owner while held (want 2.5), %.1f m after" % [ring, flown])
	# weave: it swings from side to side on its way
	var w := _shot(bot, mid, -wall_dir, {"weave": 1.0, "speed": 6.0, "life": 1.2})
	var widest := 0.0
	var t := 0.0
	while t < 1.0 and is_instance_valid(w):
		await bot._ticks(1)
		t += bot.get_physics_process_delta_time()
		if is_instance_valid(w):
			var rel: Vector3 = G.flat(w.global_position - mid)
			widest = maxf(widest, absf(rel.dot(Vector3(-wall_dir.z, 0, wall_dir.x))))
	if widest < 0.7:
		bad.append("weave: swung only %.2f m" % widest)
	_ok(bot, "shots", bad.is_empty(), "bounce, split in three, blast (8 and 4.8), chain to two more, there and back (hit twice), orbit at 2.5 m, weave %.1f m%s" % [
		widest, "" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


# --- 6. how things die, and the elites ----------------------------------------------------------------------
static func deaths(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	var bad: Array = []
	var seen := Enemy.deaths
	var want := {"death_ash": "goblin", "death_bones": "skeleton", "death_crumble": "golem_emerald", "death_ghost": "ghost", "death_splat": "slimelet",
		"death_spores": "sporepod"}
	var bodies: Array = []
	var i := 0
	for style in want:
		var n0 := int(seen.get(style, 0))
		var e := _foe(bot, String(want[style]), Vector3(-6.0 + i * 2.4, 0, -4))
		i += 1
		# two blows, so that nothing small is simply blown away
		e.take_damage(e.max_hp * 0.5, hero, Vector3.ZERO, {})
		e.take_damage(e.max_hp * 0.6, hero, Vector3.ZERO, {})
		bodies.append(e)
		if int(seen.get(style, 0)) != n0 + 1:
			bad.append("%s did not die as %s" % [String(want[style]), style])
	# one blow of far too much: blown away. Frozen: shattered.
	var n_v := int(seen.get("vaporize", 0))
	var small := _foe(bot, "goblin", Vector3(-6, 0, 0))
	small.take_damage(small.max_hp * 5.0, hero, Vector3.ZERO, {})
	bodies.append(small)
	var n_s := int(seen.get("shatter", 0))
	var iced := _foe(bot, "goblin", Vector3(-3.5, 0, 0))
	iced.max_hp = 200.0
	iced.hp = 20.0
	iced.add_status("freeze", 2.0)
	iced.take_damage(30.0, hero, Vector3.ZERO, {})
	bodies.append(iced)
	if int(seen.get("vaporize", 0)) != n_v + 1 or int(seen.get("shatter", 0)) != n_s + 1:
		bad.append("blown away %d, shattered %d" % [int(seen.get("vaporize", 0)) - n_v, int(seen.get("shatter", 0)) - n_s])
	await bot._wait(3.2)
	var left := bodies.filter(func(x): return is_instance_valid(x)).size()
	if left > 0:
		bad.append("%d bodies still there after 3 s" % left)
	await _clear(bot)
	# Deathless: falls, rises once at 45%, then dies for good; fire keeps it down
	var dl := _foe(bot, "goblin", Vector3(-2, 0, -3), {"affix": "deathless"}, true)
	dl.take_damage(1e6, hero, Vector3.ZERO, {})
	var fell: bool = dl.alive and dl._down_t > 0.0
	await bot._wait(3.3)
	var rose: bool = is_instance_valid(dl) and dl.alive and dl._down_t <= 0.0 and _near(dl.hp / dl.max_hp, 0.45, 0.06)
	if is_instance_valid(dl):
		dl.invulnerable = 0.0
		dl.take_damage(1e6, hero, Vector3.ZERO, {})
	var dead_now: bool = not is_instance_valid(dl) or not dl.alive
	var dl2 := _foe(bot, "goblin", Vector3(2, 0, -3), {"affix": "deathless"})
	dl2.add_status("burn", 3.0, 1.0, hero)
	dl2.take_damage(1e6, hero, Vector3.ZERO, {})
	var burned_dead: bool = not dl2.alive
	var dl3 := _foe(bot, "goblin", Vector3(4.5, 0, -3), {"affix": "deathless"})
	dl3.take_damage(1e6, hero, Vector3.ZERO, {})
	lvl.ignite(dl3.global_position, 1.0, hero)
	var scorched_dead: bool = not dl3.alive
	if not fell or not rose or not dead_now or not burned_dead or not scorched_dead:
		bad.append("deathless: fell %s, rose at 45%% %s, then died %s; burning it stayed dead %s; fire on the body finished it %s" % [
			str(fell), str(rose), str(dead_now), str(burned_dead), str(scorched_dead)])
	await _clear(bot)
	# Volatile: the corpse goes off and hurts what stands near, friend or foe
	hero.global_position = _at(bot, Vector3(0, 0, 9))
	var vol := _foe(bot, "goblin", Vector3(0, 0, -3), {"affix": "volatile"})
	var by := _foe(bot, "goblin", Vector3(2.0, 0, -3))
	by.max_hp = 1000.0
	by.hp = 1000.0
	vol.take_damage(1e6, hero, Vector3.ZERO, {})
	await bot._wait(0.6)
	var early := 1000.0 - by.hp
	await bot._wait(1.2)
	var late := 1000.0 - by.hp
	if early > 0.01 or late < 5.0:
		bad.append("volatile: bystander lost %.1f before the blast and %.1f after" % [early, late])
	await _clear(bot)
	# Warded: a shield of 30% that comes back; Quickened: fast; Vampiric: heals on what it deals
	var ward := _foe(bot, "skeleton", Vector3(-2, 0, -3), {"affix": "warded"})
	var had := ward.shield / ward.max_hp
	ward.take_damage(ward.shield + 1.0, hero, Vector3.ZERO, {})
	var broke: bool = not ward.has_status("shield")
	ward.state = Enemy.St.CHASE
	for k in 40:
		ward._affix_tick(0.25)
	var back: bool = ward.has_status("shield") and ward.shield > 0.0
	var quick := _foe(bot, "goblin", Vector3(2, 0, -3), {"affix": "hasted"})
	var fast := quick.speed_mult()
	var vamp := _foe(bot, "goblin", Vector3(0, 0, 2.2), {"affix": "vampiric"})
	vamp.hp = vamp.max_hp * 0.5
	vamp._atk = Enemy.A_STAB
	hero.invulnerable = 0.0
	var hp0 := vamp.hp
	var landed := vamp._hurt(hero, 1.0)
	var fed := vamp.hp - hp0
	if not _near(had, 0.3, 0.01) or not broke or not back or not _near(fast, 1.3, 0.01) or not landed or fed <= 0.0 or not hero.has_status("bleed"):
		bad.append("warded %.2f of its health, broke %s, came back %s; quickened x%.2f; vampiric blow landed %s and fed it %.1f" % [had, str(broke), str(back), fast, str(landed), fed])
	await _clear(bot)
	# Charged: six bolts every five seconds, each a shock that arcs; Rimebound: a pulse of cold
	var n_b := int(Projectile.fired.get("bolt", 0))
	var ch := _foe(bot, "skeleton", Vector3(0, 0, -5), {"affix": "charged"})
	ch.state = Enemy.St.CHASE
	for k in 21:
		ch._affix_tick(0.25)
	var bolts := int(Projectile.fired.get("bolt", 0)) - n_b
	var rime := _foe(bot, "skeleton", Vector3(0, 0, 2.0), {"affix": "frozen"})
	hero.invulnerable = 0.0
	rime._cold_pulse()
	await bot._wait(1.1)
	var chilled: bool = hero.has_status("chill") or hero.has_status("freeze")
	if bolts != 6 or not chilled:
		bad.append("charged loosed %d bolts (want 6); rimebound pulse chilled the hero: %s" % [bolts, str(chilled)])
	_ok(bot, "deaths", bad.is_empty(), "eight ways to die (ash, bones, rubble, fading, bursting, spores, blown away, shattered), bodies cleared; deathless, volatile, warded, quickened, vampiric, charged, rimebound%s" % (
		"" if bad.is_empty() else " | " + "; ".join(bad)))
	await _clear(bot)


# --- 7. the hero: perfect dodge, the Ember Art, fear ----------------------------------------------------------
static func hero_arts(bot) -> void:
	var hero: Hero = bot.main.hero
	var bad: Array = []
	# a blow that passes through a roll is a perfect dodge
	var g := _foe(bot, "goblin", Vector3(0, 0, 2.4))
	g._atk = Enemy.A_STAB
	hero.art = 0.0
	var n0 := hero.perfect_dodges
	hero.move_input = Vector3(1, 0, 0)
	var rolled := hero._try_dodge()
	var hit := g._hurt(hero, 1.0)
	if not rolled or hit or hero.perfect_dodges != n0 + 1 or not hero.has_status("might") or hero.art < 13.9:
		bad.append("perfect dodge: rolled %s, was hit %s, counted %d, emboldened %s, art %.0f" % [str(rolled), str(hit), hero.perfect_dodges - n0, str(hero.has_status("might")), hero.art])
	await bot._still(hero)
	await _clear(bot)
	# blows fill the art; silence stops it being spent; spent, it does what it says
	var dummy := _foe(bot, "golem_emerald", Vector3(0, 0, 1.0))
	dummy.max_hp = 100000.0
	dummy.hp = 100000.0
	hero.art = 0.0
	hero._atk = Hero.ATTACKS[hero.being]["chain"][0]
	hero._strike(dummy, 1.0, false)
	var per_hit := hero.art
	hero.art = 100.0
	hero.add_status("silence", 2.0)
	var silenced := hero._try_art()
	hero.clear_status("silence")
	var hp0 := dummy.hp
	var spent := hero._try_art()
	var burning: bool = hero.art_t > 0.0 and hero.art == 0.0
	var what := ""
	match hero.being:
		"knight":
			await bot._wait(1.3)
			var early := hp0 - dummy.hp
			await bot._wait(float(Hero.ARTS["knight"]["time"]))
			var total := hp0 - dummy.hp
			what = "Cinderstorm burned %.0f in its first second and %.0f in all, and left it burning: %s" % [early, total, str(dummy.has_status("burn"))]
			if early <= 0.0 or total < hero.base_dmg * 3.0:
				bad.append(what)
		"nightfox":
			var hidden: bool = hero.has_status("stealth") and hero.has_status("haste") and hero.has_status("fury")
			var lost: bool = dummy._pick_target() == null
			what = "Gloamstep: unseen, quick and furious %s, lost to the foe %s" % [str(hidden), str(lost)]
			if not hidden or not lost:
				bad.append(what)
			await bot._wait(float(Hero.ARTS["nightfox"]["time"]) + 0.3)
			if hero.has_status("stealth"):
				bad.append("Gloamstep did not end")
		_:
			await bot._ticks(2)
			var held: bool = dummy.has_status("timestop")
			await bot._wait(float(Hero.ARTS["unwritten"]["time"]) + 0.4)
			var paid := hp0 - dummy.hp
			what = "Unmaking held the foe %s, and it paid %.0f when time came back" % [str(held), paid]
			if not held or paid < hero.base_dmg or dummy.has_status("timestop"):
				bad.append(what)
	if per_hit < 3.0 or silenced or not spent or not burning or hero.arts_used < 1:
		bad.append("art: %.1f a blow, spent while silenced %s, spent %s, burning %s" % [per_hit, str(silenced), str(spent), str(burning)])
	await _clear(bot)
	# terror takes your legs
	var scare := _foe(bot, "goblin", Vector3(0, 0, 1.0))
	hero.global_position = _at(bot, Vector3(0, 0, 3.0))
	await bot._ticks(2)
	var d0 := G.flat_dist(hero.global_position, scare.global_position)
	hero.add_status("fear", 2.5, 0.0, scare)
	var took := hero.status_time("fear")
	await bot._wait(1.2)
	var d1 := G.flat_dist(hero.global_position, scare.global_position)
	if not _near(took, 1.5, 0.05) or d1 < d0 + 1.5:
		bad.append("fear: lasts %.2fs on the hero (want 1.5), ran from %.1f m to %.1f m" % [took, d0, d1])
	_ok(bot, "hero", bad.is_empty(), "perfect dodge (+might, +art), %.1f art a blow, silence blocks it; %s; fear makes you run%s" % [per_hit, what,
		"" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


# --- 8. the switches in Settings -----------------------------------------------------------------------------
static func switches(bot) -> void:
	var main = bot.main
	var post: PostFx = main.post
	var lvl: Level = main.level
	var bad: Array = []
	var keep: Dictionary = Save.settings.duplicate()
	for k in ["post", "flash", "shake", "blood", "numbers"]:
		Save.settings[k] = true
	main.apply_settings()
	# screen effects
	# screen effects: with the switch off the whole layer is not drawn at all
	post.pulse("chroma", 1.0, 2.0)
	await bot._frames(2)
	var on_v := post.value("chroma") if post.rect.visible else 0.0
	Save.settings["post"] = false
	main.apply_settings()
	post.pulse("chroma", 1.0, 2.0)
	await bot._frames(2)
	var off_v := post.value("chroma") if post.rect.visible else 0.0
	if on_v < 0.5 or off_v > 0.001 or post.enabled() or post.rect.visible:
		bad.append("screen effects: %.2f on, %.2f off (layer drawn: %s)" % [on_v, off_v, str(post.rect.visible)])
	Save.settings["post"] = true
	main.apply_settings()
	# flashes
	post.flash(Color(1, 1, 1), 0.8, 0.5)
	var full := post._flash.a
	Save.settings["flash"] = false
	main.apply_settings()
	post.flash(Color(1, 1, 1), 0.8, 0.5)
	var soft := post._flash.a
	if full < 0.7 or soft > 0.13 or not FxParts.soft_flashes:
		bad.append("flashes: %.2f full, %.2f reduced" % [full, soft])
	Save.settings["flash"] = true
	main.apply_settings()
	# shake
	lvl.cam._shake = 0.0
	lvl.cam.shake(0.8)
	var shook: float = lvl.cam._shake
	Save.settings["shake"] = false
	lvl.cam._shake = 0.0
	lvl.cam.shake(0.8)
	var still: float = lvl.cam._shake
	if shook <= 0.0 or still > 0.0:
		bad.append("shake: %.2f on, %.2f off" % [shook, still])
	Save.settings["shake"] = true
	# blood
	await bot._wait(2.5)
	var p0 := FxParts.puffs_alive
	FxLib.play(lvl, "bleed_drip", _at(bot, Vector3(0, 0, 0)) + Vector3(0, 1, 0), {"quiet": true})
	var with_blood := FxParts.puffs_alive - p0
	Save.settings["blood"] = false
	main.apply_settings()
	p0 = FxParts.puffs_alive
	for i in 6:
		FxLib.play(lvl, "bleed_drip", _at(bot, Vector3(0, 0, 0)) + Vector3(0, 1, 0), {"quiet": true})
	var without := FxParts.puffs_alive - p0
	if with_blood < 1 or without != 0:
		bad.append("blood: %d pieces with it on, %d with it off" % [with_blood, without])
	for k in keep:
		Save.settings[k] = keep[k]
	main.apply_settings()
	_ok(bot, "switches", bad.is_empty(), "screen effects %.2f / %.2f, flashes %.2f / %.2f, shake %.2f / %.2f, blood %d / %d pieces (on / off)%s" % [
		on_v, off_v, full, soft, shook, still, with_blood, without, "" if bad.is_empty() else " | " + "; ".join(bad)])


# --- 9. beams, falling things, bosses --------------------------------------------------------------------------
static func bosses(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	var bad: Array = []
	# a turning beam warns before it burns, and a wall stops it
	var caster := _foe(bot, "skeleton", Vector3(0, 0, -2))
	hero.global_position = _at(bot, Vector3(0, 0, 2))
	await bot._ticks(2)
	hero.invulnerable = 0.0
	var b0 := BeamSweep.burns
	var sweep := BeamSweep.new()
	lvl.add_child(sweep)
	sweep.setup(caster, 1, 9.0, 2.2, 0.0, 6.0, Color(0.3, 1.0, 0.85))
	var to: Vector3 = G.flat(hero.global_position - caster.global_position)
	sweep.angle = atan2(to.z, to.x)
	var hp0 := hero.hp
	await bot._wait(BeamSweep.WARM * 0.7)
	var early := hp0 - hero.hp
	await bot._wait(1.2)
	var late := hp0 - hero.hp
	var burns := BeamSweep.burns - b0
	var reach: float = sweep._reach(caster.global_position, Vector3(cos(sweep.angle + PI), 0, sin(sweep.angle + PI))) if is_instance_valid(sweep) else 0.0
	await bot._wait(1.2)
	if early > 0.01 or late <= 0.0 or burns < 2 or is_instance_valid(sweep):
		bad.append("beam: %.1f lost during the warning, %.1f after, %d burns, still there %s" % [early, late, burns, str(is_instance_valid(sweep))])
	await _clear(bot)
	# a golem calls its element down: three of what it is made of, and what the element leaves behind
	var drops := FxFall.dropped
	hero.invulnerable = 6.0             # what comes down here is not the point of the test
	var i0 := int(drops.get("icicle", 0))
	var frost := _foe(bot, "golem_frost", Vector3(-5, 0, -3))
	frost.target = hero
	frost._atk = Enemy.A_GOLEM_CALL
	frost._lock_pos = hero.global_position
	frost._lob(Enemy.A_GOLEM_CALL["lob"], 1.0)
	var z0 := lvl.zones.size()
	var sea := _foe(bot, "golem_sapphire", Vector3(5, 0, -3))
	sea.target = hero
	sea._atk = Enemy.A_GOLEM_CALL
	sea._lock_pos = hero.global_position
	sea._lob(Enemy.A_GOLEM_CALL["lob"], 1.0)
	# and the Warden's meteors: five, each leaving fire
	var m0 := int(drops.get("meteor", 0))
	var warden := _foe(bot, "warden", Vector3(0, 0, -6))
	warden.target = hero
	warden._atk = Enemy.A_BOSS_METEORS
	warden._lock_pos = hero.global_position
	warden._lob(Enemy.A_BOSS_METEORS["lob"], 1.0)
	await bot._wait(2.3)
	var pools := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "wet").size()
	var fires := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "burn").size()
	if int(drops.get("icicle", 0)) != i0 + 3 or pools != 3 or int(drops.get("meteor", 0)) != m0 + 5 or fires != 5:
		bad.append("falls: %d icicles (want 3), %d pools (want 3), %d meteors (want 5), %d fires (want 5), zones before %d" % [
			int(drops.get("icicle", 0)) - i0, pools, int(drops.get("meteor", 0)) - m0, fires, z0])
	await _clear(bot)
	# a boss crossing a threshold is enraged for a while; when it falls, what followed it runs. Both are awake and
	# their blows land, so the hero is kept from them: what they do to him is not the point here, and a hero they
	# killed would spoil every test after this one.
	hero.invulnerable = 8.0
	var boss := _foe(bot, "warden", Vector3(0, 0, -4), {}, true)
	var follower := _foe(bot, "goblin", Vector3(3, 0, -4), {}, true)
	bot.say("   boss: woken")
	await bot._wait(0.4)
	boss.invulnerable = 0.0
	# past its phase line: 50%, or 35% for this hero without the Emberbrand (Tune.SWORD's warden_phase)
	boss.take_damage(boss.max_hp * (1.05 - float(boss.phases[0])), hero, Vector3.ZERO, {})
	bot.say("   boss: taken past its threshold")
	await bot._ticks(4)
	var raged: bool = boss.phase == 1 and boss.has_status("enrage") and _near(boss.dmg_out_mult(), 1.3)
	await bot._wait(2.0)
	var n_d := int(Enemy.deaths.get("death_boss", 0))
	boss.invulnerable = 0.0
	boss.take_damage(1e7, hero, Vector3.ZERO, {})
	bot.say("   boss: killed")
	await bot._ticks(4)
	var ran_away: bool = is_instance_valid(follower) and follower.has_status("fear")
	await bot._wait(4.0)
	bot.say("   boss: body gone")
	bot.main.hud.boss_ref = null
	if not raged or int(Enemy.deaths.get("death_boss", 0)) != n_d + 1 or not ran_away or is_instance_valid(boss):
		bad.append("boss: enraged at the threshold %s, died as a boss %s, follower afraid %s, body cleared %s" % [str(raged),
			str(int(Enemy.deaths.get("death_boss", 0)) == n_d + 1), str(ran_away), str(not is_instance_valid(boss))])
	_ok(bot, "bosses", bad.is_empty(), "beam warns %.1fs then burns (%d burns, stopped by a wall at %.1f m); golem calls: 3 icicles, 3 pools; 5 meteors, 5 fires; boss enrages and its followers flee%s" % [
		BeamSweep.WARM, burns, reach, "" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


# --- 10. what the place does: things to smash, the air ----------------------------------------------------------
static func place(bot) -> void:
	var lvl: Dungeon = bot.main.level
	var hero: Hero = bot.main.hero
	var bad: Array = []
	var kinds: Dictionary = {}
	for b in lvl.breakables:
		if is_instance_valid(b):
			kinds[b.kind] = int(kinds.get(b.kind, 0)) + 1
	if lvl.breakables.is_empty():
		bad.append("nothing to smash on this floor")
	# a crate: a real blow breaks it, it leaves the list and the way it stood in is open again
	var crate := lvl.breakable("crate", _at(bot, Vector3(-3, 0, 0)))
	crate.set_meta("test", true)
	await bot._ticks(2)
	var blocked: bool = lvl.is_blocked(crate.global_position)
	var spot := crate.global_position
	lvl.hit_breakables(spot, 1.0, 99.0, hero)
	await bot._ticks(3)
	if not blocked or is_instance_valid(crate) or lvl.is_blocked(spot):
		bad.append("crate: stood in the way %s, gone %s, way open again %s" % [str(blocked), str(not is_instance_valid(crate)), str(not lvl.is_blocked(spot))])
	# a glowcap that leaves its spores, an urn with something in it, bones that stand up
	var cap := lvl.breakable("shroom_teal", _at(bot, Vector3(3, 0, 0)))
	cap.def = cap.def.duplicate()
	cap.def["cloud"] = 1.0
	var urn := lvl.breakable("urn", _at(bot, Vector3(0, 0, -3)))
	urn.def = urn.def.duplicate()
	urn.def["haunt"] = 1.0
	var bones := lvl.breakable("bones", _at(bot, Vector3(-3, 0, -3)))
	bones.def = bones.def.duplicate()
	bones.def["rise"] = 1.0
	await bot._ticks(2)
	var z0 := lvl.zones.size()
	var e0 := lvl.enemies.size()
	cap.smash(hero)
	urn.smash(hero)
	bones.smash(hero)
	await bot._ticks(3)
	var clouds := lvl.zones.size() - z0
	var risen := lvl.enemies.size() - e0
	for e in lvl.enemies:
		if is_instance_valid(e) and e.room == -1 and e.alive:
			e.set_physics_process(false)
	if clouds != 1 or risen != 2:
		bad.append("smashed a glowcap, an urn and bones: %d spore clouds (want 1), %d things came out (want 2)" % [clouds, risen])
	# the air: the roof drips, a heavy blow shakes grit loose, and each place has its own room sound
	var amb: Ambience = lvl.ambience
	var air := amb._air.keys() if amb != null else []
	var s0 := int(amb.counts.get("shaken", 0)) if amb != null else 0
	if amb != null:
		amb.shaken(hero.global_position, 1.0)
	if amb == null or air.is_empty() or int(amb.counts.get("shaken", 0)) != s0 + 1:
		bad.append("air: %s, shaken %s" % [str(air), str(amb != null)])
	_ok(bot, "place", bad.is_empty(), "%s biome: %d things to smash %s; a crate blocks and breaks; glowcap cloud, haunted urn, bones that rise; air %s%s" % [
		lvl.biome, lvl.breakables.size(), str(kinds), str(air), "" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


# --- 11. the later rules: guard, mending, the well, spore-sickness, dread, what the place does back --------------
static func hooks(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	var bad: Array = []
	# guard: light blows never count; two heavy ones are not enough; the third breaks it and leaves it Sundered
	var golem := _foe(bot, "golem_emerald", Vector3(0, 0, -3))
	golem.max_hp = 100000.0
	golem.hp = 100000.0
	var g0 := Enemy.guards_broken
	var p0 := int(FxLib.played.get("poise_break", 0))
	for i in 6:
		golem.take_damage(5.0, hero, Vector3.ZERO, {"stagger": 0.2})
	var by_light := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"crit": true})
	var by_two := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"stagger": 0.6})
	var by_three := Enemy.guards_broken - g0
	var sundered: bool = golem.has_status("weak") and golem.state == Enemy.St.STAGGER
	# it rests: three more straight away do nothing; and a count is forgotten after six seconds
	for i in 3:
		golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var at_once := Enemy.guards_broken - g0
	golem._guard_tick(5.1)
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem._guard_tick(Enemy.GUARD_MEMORY + 0.1)
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var forgot := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var second := Enemy.guards_broken - g0
	# a goblin flinches at every blow: it has no guard to break
	var gob := _foe(bot, "goblin", Vector3(3, 0, -3))
	gob.max_hp = 100000.0
	gob.hp = 100000.0
	for i in 4:
		gob.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var small := Enemy.guards_broken - g0 - second
	var shown := int(FxLib.played.get("poise_break", 0)) - p0
	if by_light != 0 or by_two != 0 or by_three != 1 or not sundered or at_once != 1 or forgot != 1 or second != 2 or small != 0 or shown != 2:
		bad.append("guard: broken by light blows %d, by two %d, by three %d (sundered and staggered %s), again at once %d, after forgetting %d, second time %d, a goblin %d, shown %d" % [
			by_light, by_two, by_three, str(sundered), at_once, forgot, second, small, shown])
	await _clear(bot)
	# a boss needs five; and where it falls the ground mends whoever stands on it
	hero.invulnerable = 30.0
	var boss := _foe(bot, "warden", Vector3(0, 0, -5), {}, true)
	await bot._wait(0.4)
	boss.invulnerable = 0.0
	var b0 := Enemy.guards_broken
	for i in 4:
		boss.take_damage(1.0, hero, Vector3.ZERO, {"heavy": true})
	var by_four := Enemy.guards_broken - b0
	boss.take_damage(1.0, hero, Vector3.ZERO, {"heavy": true})
	var by_five := Enemy.guards_broken - b0
	var fell: Vector3 = boss.global_position
	boss.invulnerable = 0.0
	boss.take_damage(1e7, hero, Vector3.ZERO, {})
	await bot._ticks(3)
	var mends := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "heal" and G.flat_dist(z.global_position, fell) < 1.0).size()
	hero.global_position = Vector3(fell.x, 0.0, fell.z)
	hero.hp = hero.max_hp * 0.4
	var h0 := hero.hp
	await bot._wait(1.4)
	var mended := hero.hp - h0
	if OS.get_cmdline_user_args().has("--fx-hero-trace"):
		bot.say("FX HERO at the fallen boss: fell=%s pit=%s blocked=%s hero alive=%s state=%d at=%s mended=%.1f" % [str(fell.snapped(Vector3.ONE * 0.01)),
			str(lvl.is_pit(fell)), str(lvl.is_blocked(fell)), str(hero.alive), hero.state, str(hero.global_position.snapped(Vector3.ONE * 0.01)), mended])
	var want := maxf(14.0, hero.max_hp * 0.07) * 0.5
	if by_four != 0 or by_five != 1 or mends != 1 or mended < want - 0.01:
		bad.append("boss: guard broken by four %d, by five %d; healing ground where it fell %d, gave back %.1f (want at least %.1f)" % [by_four, by_five, mends, mended, want])
	await bot._wait(3.2)
	bot.main.hud.boss_ref = null
	await _clear(bot)
	# a flask goes on mending after the swallow
	hero.hp = hero.max_hp * 0.3
	hero.flasks = maxi(hero.flasks, 1)
	hero._drink()
	var drunk := hero.hp
	var mending: bool = hero.has_status("regen")
	await bot._wait(2.3)
	var more := hero.hp - drunk
	if not mending or more < hero.max_hp * 0.02 or more > hero.max_hp * 0.07:
		bad.append("flask: mending %s, gave %.1f more over two seconds (max health %.0f)" % [str(mending), more, hero.max_hp])
	await bot._still(hero)
	# resting at a well: whatever ails you is gone, and you leave Blessed and Warded
	hero.drop_statuses()
	hero.add_status("poison", 6.0, 1.0)
	hero.hp = 1.0
	hero.refill()
	var ward := hero.shield
	var rested: bool = hero.has_status("bless") and hero.has_status("shield") and not hero.has_status("poison") and hero.hp >= hero.max_hp
	var striker := _foe(bot, "goblin", Vector3(0, 0, -3))
	var hp1 := hero.hp
	hero.take_damage(10.0, striker, Vector3.ZERO, {})
	var soaked: bool = hero.hp == hp1 and hero.shield < ward and hero.shield > 0.0
	if not rested or not _near(ward, hero.max_hp * 0.25, 0.5) or not soaked:
		bad.append("well: blessed, warded, cleansed and whole %s; ward %.1f of %.0f; the ward took a blow %s" % [str(rested), ward, hero.max_hp, str(soaked)])
	await _clear(bot)
	# too long in a spore cloud and the air swims; out of it, it passes
	hero.delirium = 0.0
	var d0 := int(FxLib.played.get("delirium", 0))
	var a0 := int(FxLib.played.get("apparition", 0))
	var cloud: Zone = lvl.add_zone(hero.global_position, 3.0, 9.0, 0.5, "poison", Color(0.4, 1.0, 0.5), "hero", null)
	await bot._wait(1.2)
	var early_sick: bool = hero._delirious
	await bot._wait(3.2)
	var sick: bool = hero._delirious and hero.delirium >= 0.55
	var seen := int(FxLib.played.get("apparition", 0)) - a0
	if is_instance_valid(cloud):
		cloud.queue_free()
	hero.drop_statuses()
	await bot._wait(4.5)
	var passed: bool = not hero._delirious and hero.delirium < 0.3
	if early_sick or not sick or int(FxLib.played.get("delirium", 0)) != d0 + 1 or not passed or (hero.human and seen < 1):
		bad.append("spores: sick after a second %s, after four %s (%.2f), shown %d, phantoms %d, passed %s" % [str(early_sick), str(sick), hero.delirium,
			int(FxLib.played.get("delirium", 0)) - d0, seen, str(passed)])
	await _clear(bot)
	# the thing that killed the last of you wakes: for a moment your legs will not hold
	hero.cc_immune = 0.0
	var lord := _foe(bot, "skeleton", Vector3(0, 0, -5), {"lord": {"embers": 0, "name": "The Test Lord"}})
	await bot._ticks(2)
	lord.wake(0.0)
	var dread: bool = hero.has_status("fear")
	await bot._wait(1.9)
	# the Unwritten's burst takes their words
	var mute := _foe(bot, "cultist", Vector3(0, 0, 1.2))
	mute.max_hp = 100000.0
	mute.hp = 100000.0
	var kept: Dictionary = hero._atk
	hero._atk = Hero.ATTACKS["unwritten"]["heavy"]
	hero._strike(mute, 1.0, true)
	hero._atk = kept
	var hushed: bool = mute.has_status("silence")
	if not dread or hero.has_status("fear") or not hushed:
		bad.append("dread: afraid as the lord woke %s, over in two seconds %s; a burst silences %s" % [str(dread), str(not hero.has_status("fear")), str(hushed)])
	await _clear(bot)
	# the Ascended's grasp holds whoever it catches and leaves a rooting patch for a moment
	hero.cc_immune = 0.0
	hero.invulnerable = 0.0
	var grasper := _foe(bot, "ascended", Vector3(0, 0, -7))
	grasper.target = hero
	grasper._atk = Enemy.A_ASC_GRASP
	grasper._lock_pos = hero.global_position
	await bot._ticks(3)             # the frame that loaded the boss is a long one: let it pass
	grasper._lob(Enemy.A_ASC_GRASP["lob"], 1.0)
	var grasp_from: float = bot.t
	var grasp_t := 0.0
	while grasp_t < 2.5 and not hero.has_status("root"):
		await bot._wait(0.1)
		grasp_t = bot.t - grasp_from
	var held: bool = hero.has_status("root") and grasp_t >= 0.6
	var patches := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "root").size()
	await bot._wait(2.6)
	var patches_after := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "root" and not z._ending).size()
	if not held or patches != 1 or patches_after != 0:
		bad.append("grasp: held %s, rooting patches %d (want 1), still there after it should be gone %d" % [str(held), patches, patches_after])
	await _clear(bot)
	# an elite's shots show what it carries, unless the shot already has an effect of its own
	var looks: Array = []
	for spec in [["archer", "", Enemy.A_BOWSHOT], ["archer", "frozen", Enemy.A_BOWSHOT], ["slinger", "spored", Enemy.A_SLING],
			["archer", "burning", Enemy.A_BOWSHOT], ["cultist", "frozen", Enemy.A_HEXBOLT], ["archer", "warded", Enemy.A_BOWSHOT]]:
		var shooter := _foe(bot, String(spec[0]), Vector3(-6, 0, -4), {"affix": String(spec[1])} if String(spec[1]) != "" else {})
		var had := lvl.get_child_count()
		shooter._shoot(Vector3(1, 0, 0), (spec[2] as Dictionary)["proj"], 1.0)
		var shot: Projectile = lvl.get_child(had) as Projectile
		looks.append("%s/%s" % [shot.look, shot.effect] if shot != null else "none")
		if shot != null:
			shot.queue_free()
		lvl.enemies.erase(shooter)
		shooter.queue_free()
	var want_looks := ["arrow/", "ice/chill", "spore/poison", "fire/burn", "hex/weak", "arrow/"]
	# water meeting fire is steam; an elite brought down is a triumph, a goblin is not
	var st0 := int(FxLib.played.get("steam", 0))
	var wetted := _foe(bot, "goblin", Vector3(5, 0, -4))
	wetted.max_hp = 100000.0
	wetted.hp = 100000.0
	wetted.add_status("burn", 5.0, 1.0, hero)
	wetted.add_status("wet", 5.0, 0.0, hero)
	var steamed := int(FxLib.played.get("steam", 0)) - st0
	var tr0 := int(FxLib.played.get("triumph", 0))
	var plain := _foe(bot, "goblin", Vector3(5, 0, -6))
	plain.take_damage(1e6, hero, Vector3.ZERO, {})
	var tri_plain := int(FxLib.played.get("triumph", 0)) - tr0
	var elite := _foe(bot, "goblin", Vector3(7, 0, -6), {"affix": "hasted"})
	elite.take_damage(1e6, hero, Vector3.ZERO, {})
	var tri_elite := int(FxLib.played.get("triumph", 0)) - tr0
	# a roll ends with feet planting; on wet ground with a splash
	await bot._still(hero)
	var l0 := int(FxLib.played.get("land", 0))
	var sp0 := int(FxLib.played.get("splash", 0))
	hero.stamina = hero.max_stamina
	hero.move_input = Vector3(0, 0, 1)
	var rolled := hero._try_dodge()
	await bot._wait(0.8)
	var dry_land := int(FxLib.played.get("land", 0)) - l0
	var dry_splash := int(FxLib.played.get("splash", 0)) - sp0
	await bot._still(hero)
	var puddle2: Zone = lvl.add_zone(hero.global_position, 9.0, 6.0, 0.0, "wet", Color(0.5, 0.7, 1.0), "enemy", null)
	await bot._ticks(2)
	hero.stamina = hero.max_stamina
	hero.move_input = Vector3(0, 0, -1)
	var rolled2 := hero._try_dodge()
	await bot._wait(0.8)
	hero.move_input = Vector3.ZERO
	var wet_land := int(FxLib.played.get("land", 0)) - l0 - dry_land
	var wet_splash := int(FxLib.played.get("splash", 0)) - sp0 - dry_splash
	if is_instance_valid(puddle2):
		puddle2.queue_free()
	if looks != want_looks or steamed != 1 or wetted.has_status("burn") or tri_plain != 0 or tri_elite != 1 or not rolled or not rolled2 \
			or dry_land != 1 or dry_splash != 0 or wet_land != 0 or wet_splash != 1:
		bad.append("shots %s (want %s); steam %d and the fire out %s; triumph for a goblin %d, for an elite %d; a roll ends with %d landing and %d splash on dry ground, %d and %d on wet" % [
			str(looks), str(want_looks), steamed, str(not wetted.has_status("burn")), tri_plain, tri_elite, dry_land, dry_splash, wet_land, wet_splash])
	await _clear(bot)
	# the place: something unseen shifts a crate but never a keg; braziers flare when the room shakes;
	# a puddle is wet underfoot; a footprint points the way the foot went; rubble takes more than one blow
	var amb: Ambience = lvl.ambience
	var crate := lvl.breakable("crate", _at(bot, Vector3(7, 0, 0)))
	crate.set_meta("test", true)
	var keg := lvl.breakable("keg", _at(bot, Vector3(-5, 0, 0)))
	keg.set_meta("test", true)
	await bot._ticks(2)
	var n0 := int(amb.counts.get("haunts", 0))
	var pol0 := int(FxLib.played.get("poltergeist", 0))
	var everything: Array = lvl.breakables
	lvl.breakables = [keg]
	var moved_keg := 1 if amb.haunt(hero.global_position) != null else 0
	lvl.breakables = [keg, crate]
	var moved := 1 if amb.haunt(hero.global_position) == crate else 0
	lvl.breakables = everything
	var haunted: bool = moved == 1 and moved_keg == 0 and int(amb.counts.get("haunts", 0)) == n0 + 1 and int(FxLib.played.get("poltergeist", 0)) == pol0 + 1
	var f0 := int(amb.counts.get("flares", 0))
	var flame_at: Vector3 = hero.global_position + Vector3(3, 2, 0)
	lvl.flames.append(flame_at)
	lvl.flames.append(hero.global_position + Vector3(40, 2, 0))
	amb.shaken(hero.global_position, 1.0)
	lvl.flames.resize(lvl.flames.size() - 2)
	var flared := int(amb.counts.get("flares", 0)) - f0
	var dry: Dictionary = lvl.ground_at(hero.global_position)
	var pool: Zone = lvl.add_zone(hero.global_position, 2.0, 5.0, 0.0, "wet", Color(0.5, 0.7, 1.0), "all", null)
	var wet: Dictionary = lvl.ground_at(hero.global_position)
	var beyond: Dictionary = lvl.ground_at(hero.global_position + Vector3(4, 0, 0))
	var puddle: bool = String(wet.get("sound", "")) == "wet" and wet.get("splash", false) and String(dry.get("sound", "")) != "wet" and String(beyond.get("sound", "")) != "wet"
	if is_instance_valid(pool):
		pool.queue_free()
	FxLib.play(lvl, "footprint", hero.global_position + Vector3(1, 0, 1), {"dir": Vector3(1, 0, 0), "quiet": true})
	var mark: Decal = FxParts._marks.back() if not FxParts._marks.is_empty() else null
	var pointed: bool = mark != null and _near(wrapf(mark.rotation.y, 0.0, TAU), PI * 1.5, 0.01) and _near(mark.size.z, mark.size.x * 1.25, 0.01) and _near(mark.size.y, 0.3, 0.01)
	var pile := lvl.breakable("rubble", _at(bot, Vector3(-3, 0, 3)))
	pile.set_meta("test", true)
	await bot._ticks(2)
	var r0 := int(FxLib.played.get("break_rubble", 0))
	pile.hit(12.0, hero)
	var stood: bool = is_instance_valid(pile) and not pile.broken
	pile.hit(12.0, hero)
	pile.hit(12.0, hero)
	await bot._ticks(3)
	var broke: bool = stood and not is_instance_valid(pile) and int(FxLib.played.get("break_rubble", 0)) == r0 + 1
	if not haunted or flared != 1 or not puddle or not pointed or not broke:
		bad.append("place: haunting moved %d things (%d of them kegs) and counted %s; %d braziers flared (want 1 of the 2); puddle wet underfoot %s; footprint aimed %s; rubble stood one blow and broke on the third %s" % [
			moved, moved_keg, str(haunted), flared, str(puddle), str(pointed), str(broke)])
	_ok(bot, "hooks", bad.is_empty(), "guard breaks on the third heavy blow (fifth on a boss), rests and forgets; the ground mends where a boss fell (+%.0f); a flask goes on mending (+%.0f); a well leaves you blessed and warded (%.0f); spore-sickness comes and passes (%d phantoms); a lord's waking frightens; a burst silences; elite shots %s; steam, triumph, a roll's landing and its splash; haunting, flaring braziers, puddles, aimed footprints, rubble%s" % [
		mended, more, ward, seen, " ".join(looks), "" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


## Everything that runs in a dungeon.
static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	await _clear(bot)
	# these rules were written for a bare body, and their numbers are a bare body's: the hero's armour comes
	# off for them (what armour does has its own tests, GearRules)
	bot.main.hero.bare()
	var tests := {"dots": dots, "rules": rules, "control": control, "kegs": kegs, "shots": shots, "deaths": deaths, "hero": hero_arts,
		"switches": switches, "bosses": bosses, "place": place, "hooks": hooks}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
			if OS.get_cmdline_user_args().has("--fx-hero-trace"):
				var h: Hero = bot.main.hero
				bot.say("FX HERO after %s: alive=%s hp=%.0f/%.0f state=%d invul=%.1f" % [t, str(h.alive), h.hp, h.max_hp, h.state, h.invulnerable])
	bot.say("FX TEST rules: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])


# --- the town: weather -----------------------------------------------------------------------------------------
static func weather(bot) -> void:
	failed = 0
	ran = 0
	var lvl: Hub = bot.main.level
	var amb: Ambience = lvl.ambience
	var bad: Array = []
	amb.hold = true
	var fixed := amb._fixed.filter(func(x): return is_instance_valid(x)).size()
	var seen: Array = []
	for id in Ambience.ORDER:
		amb.set_weather(id, true)
		await bot._frames(3)
		var w: Dictionary = Ambience.WEATHER[id]
		var on: Array = []
		for k in amb._air:
			if (amb._air[k] as CPUParticles3D).emitting:
				on.append(k)
		on.sort()
		var want: Array = (w["air"] as Array).duplicate()
		want.sort()
		var ground := String(lvl.ground_at(Vector3.ZERO)["sound"])
		var want_ground := "wet" if w.get("wet", false) else ("soft" if w.get("cold", false) else "dirt")
		var fog_ok := _near(lvl.env.environment.fog_density, amb._fog_base * float(w["fog"]), 0.0005)
		# a running step throws up what lies on the ground: dust, a splash, or snow; and leaves a print
		var step_ids := ["step_dust", "rain_splash", "snow_puff", "footprint"]
		var before: Array = step_ids.map(func(s): return int(FxLib.played.get(s, 0)))
		bot.main.hero.drop_statuses()
		bot.main.hero._footfall(true)
		var stepped: Array = []
		for si in step_ids.size():
			if int(FxLib.played.get(step_ids[si], 0)) > int(before[si]):
				stepped.append(step_ids[si])
		var want_step: Array = ["step_dust", "rain_splash", "footprint"] if w.get("wet", false) else (["snow_puff", "footprint"] if w.get("cold", false) else ["step_dust", "footprint"])
		seen.append("%s (%s, %s underfoot)" % [id, ",".join(on).replace("amb_", ""), ground])
		if stepped != want_step:
			bad.append("%s: a running step threw up %s (want %s)" % [id, str(stepped), str(want_step)])
		if on != want or lvl.cold != bool(w.get("cold", false)) or ground != want_ground or not fog_ok:
			bad.append("%s: falling %s (want %s), cold %s, ground %s (want %s), fog right %s" % [id, str(on), str(want), str(lvl.cold), ground, want_ground, str(fog_ok)])
	# a storm: rain lands on the ground round you, and thunder comes
	amb.set_weather("storm", true)
	amb._thunder_t = 1.0
	amb._gust_t = 0.6
	var g0 := int(amb.counts.get("gusts", 0))
	var t0 := int(amb.counts.get("thunder", 0))
	var s0 := int(amb.counts.get("splashes", 0))
	await bot._wait(3.0)
	var thunder := int(amb.counts.get("thunder", 0)) - t0
	var splashes := int(amb.counts.get("splashes", 0)) - s0
	var gusts := int(amb.counts.get("gusts", 0)) - g0
	# a change that is not instant moves the sky a little at a time
	amb.set_weather("clear", true)
	amb.set_weather("fog")
	await bot._wait(1.0)
	var mid_fog := amb._fog_k
	amb.hold = false
	amb._change_t = 0.2
	await bot._wait(0.6)
	var moved_on := amb.weather
	if gusts < 1:
		bad.append("no gust of wind in three seconds of storm")
	if thunder < 1 or splashes < 5 or mid_fog <= 0.75 or mid_fog >= 2.55 or moved_on != "rain":
		bad.append("storm: %d thunderclaps, %d splashes in 3 s; fog a second into a change x%.2f (clear 0.7, fog 2.6); left alone it moved on to %s" % [thunder, splashes, mid_fog, moved_on])
	if fixed < 6:
		bad.append("only %d fixtures in the town carry an emitter (chimneys, lamps, trees, the sinkhole)" % fixed)
	_ok(bot, "weather", bad.is_empty(), "%s; a running step throws up dust, rain or snow to match; storm: %d thunder, %d splashes, %d gusts; %d fixtures (chimney smoke, moths, leaves, embers)%s" % [" · ".join(seen), thunder, splashes, gusts, fixed,
		"" if bad.is_empty() else " | " + "; ".join(bad)])
	bot.say("FX TEST rules: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])


# --- the Effects Lab ---------------------------------------------------------------------------------------------
static func lab(bot) -> void:
	failed = 0
	ran = 0
	var main = bot.main
	var bad: Array = []
	var panel: FxLabPanel = null
	for m in main.modals:
		if m is FxLabPanel:
			panel = m
	if panel == null:
		_ok(bot, "lab", false, "the Effects Lab did not open")
		return
	var total := FxLib.all().size()
	var everything := panel.shown.size()
	var by_cat := 0
	for c in FxLib.CATS:
		panel.pick_cat(String(c[0]))
		await bot._frames(1)
		by_cat += panel.shown.size()
		if panel.shown.is_empty():
			bad.append("group %s is empty" % String(c[0]))
	panel.pick_cat("")
	panel.search("thunder")
	await bot._frames(1)
	var thunder: Array = panel.shown.duplicate()
	panel.search("sound explosion")
	await bot._frames(1)
	var booms := panel.shown.size()
	panel.search("zzzz")
	await bot._frames(1)
	var none := panel.shown.size()
	var none_name := panel._name.text
	panel.search("")
	await bot._frames(1)
	var p0 := int(FxLib.played.get("fire_explosion", 0))
	panel.pick("fire_explosion")
	await bot._frames(2)
	var played := int(FxLib.played.get("fire_explosion", 0)) - p0
	var parts := panel._parts.text
	# the six facets: what it is made of, what it takes, where it is used, what it needs, what it costs, where it draws
	var facets := panel._facets.text
	var takes: Array = FxLib.params("fire_explosion")
	var needs: Dictionary = FxLib.deps("fire_explosion")
	var slash_takes: Array = FxLib.params("slash")
	var marked := 0
	var odd: Array = []
	for id in FxLib.all():
		var dd: Dictionary = FxLib.deps(id)
		if (dd["systems"] as Array).has("decals"):
			marked += 1
			if not String(FxLib.renderers(id)["compatibility"]).begins_with("without"):
				odd.append("%s leaves a mark but claims Compatibility whole" % id)
		for k in FxLib.params(id):
			if not FxLib.PARAM_HELP.has(k):
				odd.append("%s takes unknown %s" % [id, k])
		for child in dd["effects"]:
			if not FxLib.has(String(child)):
				odd.append("%s chains to unknown %s" % [id, child])
		for s in dd["sprites"] + dd["marks"]:
			if not ResourceLoader.exists(FxParts.TEX_DIR + String(s).trim_suffix("0-7") + ("3" if String(s).ends_with("0-7") else "") + ".png"):
				odd.append("%s needs a picture that is not there: %s" % [id, s])
	panel.search("decals")
	await bot._frames(1)
	var by_need := panel.shown.size()
	panel.search("")
	await bot._frames(1)
	var back = JSON.parse_string(JSON.stringify(FxLib.library()))
	var whole: bool = back is Dictionary and (back["effects"] as Array).size() == total and (back["statuses"] as Array).size() == Status.DEFS.size()
	if whole:
		for e in back["effects"]:
			for k in ["components", "parameters", "trigger", "dependencies", "cost", "renderers"]:
				if not (e as Dictionary).has(k) or (k == "trigger" and String(e[k]) == ""):
					odd.append("%s has no %s" % [String(e["id"]), k])
	if not facets.contains("Takes:") or not facets.contains("Needs:") or not facets.contains("Draws in:") or not takes.has("scale") or not takes.has("quiet") \
			or (needs["sounds"] as Array).is_empty() or (needs["sprites"] as Array).is_empty() or not slash_takes.has("reverse") or slash_takes.has("to") \
			or marked < 10 or by_need != marked or not whole or not odd.is_empty():
		bad.append("facets: panel '%s'; an explosion takes %s and needs %s; a sword arc takes %s; %d leave marks, search by need finds %d; written out whole %s; %s" % [
			facets.replace("\n", " / ").substr(0, 90), str(takes), str(needs), str(slash_takes), marked, by_need, str(whole), "; ".join(odd.slice(0, 5))])
	panel.tint_i = 2
	panel.play()
	await bot._wait(1.5)
	main.swap_lab_panel(false)
	await bot._frames(3)
	var rig_side: bool = main.modals.size() == 1 and main.modals[0] is RigLabPanel and not (main.level as RigLab).fx_mode
	main.swap_lab_panel(true)
	await bot._frames(3)
	var fx_side: bool = main.modals.size() == 1 and main.modals[0] is FxLabPanel and (main.level as RigLab).fx_mode
	if everything != total or by_cat != total or not thunder.has("thunder_far") or booms < 3 or none != 0 or none_name != "Nothing matches" \
			or played != 1 or parts == "" or not rig_side or not fx_side:
		bad.append("%d of %d listed, %d by group, thunder finds %s, 'sound explosion' finds %d, nonsense finds %d ('%s'), picked plays %d, parts '%s', rig side %s, back %s" % [
			everything, total, by_cat, str(thunder), booms, none, none_name, played, parts.substr(0, 40), str(rig_side), str(fx_side)])
	_ok(bot, "lab", bad.is_empty(), "%d effects listed, the same %d through the %d groups; search finds thunder (%d), explosions by their sound (%d) and the %d that leave a mark; picking one plays it and lists its parts, what it takes, needs and where it draws; the library writes out whole; Rig Lab and back%s" % [
		everything, by_cat, FxLib.CATS.size(), thunder.size(), booms, marked, "" if bad.is_empty() else " | " + "; ".join(bad)])
	bot.say("FX TEST rules: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
