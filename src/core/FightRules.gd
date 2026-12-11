extends RefCounted
## Self-tests for the hero's damage taken, in its order: the multipliers (Sundered, frozen), then the ward, then
## the armour, then the safety nets (a blow that "never kills you", the Kindled Heart, once per life), and a keg
## that does not burn through a dodge. Then bosses, time and the screen: a boss's death holds its slow motion, its
## killing blow changes no phase while damage over time does, Leave to title wins over a fall through the sinkhole,
## and the last hero's death takes its screen effects with it. Then pits: a pit's corpse writes what it drains from
## you into the pit's record, a pit's corpse is never stronger than a Chaos Lord fed to its cap, a hero held over a pit falls, and the fall stops out of sight. Then the Chaos party:
## its lead stays through a swap, a partner that has ended stays ended, a partner woken takes the lead's Chaos and
## Luck and not the next life's, an old save gets the old pair; and the bot's pose check waits for a place to be
## built. Last, a menu that pauses the game stops the world under it: on a floor (a foe, a shot, a burn, the hero,
## the floor's clock), in the town, and under every menu that pauses. Each prints one
## "FIGHT TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scene "fightrules" and tools/ci/fight_test.sh. No class_name: AutoBot loads it by its path.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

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


## Waits that long in real time, whatever the time scale (a hit-stop or a slow motion must not stretch the wait).
static func _real(bot, secs: float) -> void:
	await bot.get_tree().create_timer(secs, true, false, true).timeout


## A new life on the first floor, whose boss is the Warden (its model is read ahead there).
static func _floor_of_warden(bot) -> Hero:
	await _fresh(bot)
	await bot.main.enter_floor(0)
	await bot._frames(30)
	var hero: Hero = bot.main.hero
	_bare(hero)
	return hero


## The Warden, awake, 2.5 m before the hero, at full health and open to a blow.
static func _warden(bot, hero: Hero) -> Enemy:
	var lvl: Level = bot.main.level
	var w: Enemy = lvl.spawn_enemy(String(G.FLOORS[0]["boss"]), lvl.random_open_near(hero.global_position + hero.facing * 2.5, 1.0), {"awake": true})
	await bot._frames(2)
	w.invulnerable = 0.0
	w.hp = w.max_hp
	return w


static func _goblins(lvl: Level) -> int:
	var n := 0
	for e in lvl.enemies:
		if is_instance_valid(e) and e.type_id == "goblin":
			n += 1
	return n


# --- 6. a boss's death holds its slow motion through the hit-stop of the swing that killed it --------------------
static func boss_slowmo(bot) -> void:
	await _fresh(bot)
	var main = bot.main
	var speed: float = bot.speed
	bot.speed = 1.0          # the bot holds the clock at its own speed: let the game's own time scale be seen
	Engine.time_scale = 1.0
	G.time_fx = true
	main.on_boss_dead({"display_name": "Test"})
	G.hitstop(0.07)          # as the killing swing asks it, back in Hero._do_hit, after the boss has died
	await _real(bot, 0.3)
	var held := Engine.time_scale
	await _real(bot, 1.5)
	var after := Engine.time_scale
	G.time_fx = false
	bot.speed = speed
	_ok(bot, "boss_slowmo", absf(held - 0.3) <= 0.01 and is_equal_approx(after, 1.0),
		"a boss died, then a hit-stop of 0.07 s: time_scale=%.2f at 0.3 s of real time, %.2f 1.5 s later" % [held, after])


# --- 6b. the same through the real killing swing: a heavy blow (a crit takes the same way) plays the finisher,
# whose own slow motion must not cut the boss's short either --------------------------------------------------------
static func boss_slowmo_heavy(bot) -> void:
	var hero: Hero = await _floor_of_warden(bot)
	var w: Enemy = await _warden(bot, hero)
	w.hp = 1.0          # under any phase line already passed: the blow only kills
	w.phase = (w.def.get("phases", []) as Array).size()
	var speed: float = bot.speed
	bot.speed = 1.0          # the bot holds the clock at its own speed: let the game's own time scale be seen
	Engine.time_scale = 1.0
	G.time_fx = true
	var finishers := int(FxLib.played.get("finisher", 0))
	hero._strike(w, 10.0, true)
	G.hitstop(0.07)          # as Hero._do_hit asks it after the swing's strikes
	var finished := int(FxLib.played.get("finisher", 0)) - finishers
	await _real(bot, 0.3)
	var held := Engine.time_scale
	await _real(bot, 1.5)
	var after := Engine.time_scale
	G.time_fx = false
	bot.speed = speed
	_ok(bot, "boss_slowmo_heavy", not w.alive and finished == 1 and absf(held - 0.3) <= 0.01 and is_equal_approx(after, 1.0),
		"the Warden killed by a heavy blow (alive=%s, finisher played %d): time_scale=%.2f at 0.3 s of real time, %.2f 1.5 s later"
		% [w.alive, finished, held, after])


# --- 7. a boss's killing blow does not change its phase ----------------------------------------------------------
static func phase_not_on_kill(bot) -> void:
	var hero: Hero = await _floor_of_warden(bot)
	var lvl: Level = bot.main.level
	var w: Enemy = await _warden(bot, hero)
	var before := _goblins(lvl)
	w.take_damage(w.max_hp * 2.0, hero, Vector3.ZERO, {})
	var summoned := _goblins(lvl) - before
	_ok(bot, "phase_not_on_kill", not w.alive and w.phase == 0 and summoned == 0,
		"the Warden at full health, one blow of twice its health: alive=%s phase=%d, goblins summoned %d" % [w.alive, w.phase, summoned])


# --- 8. damage over time changes a boss's phase as it crosses the line --------------------------------------------
static func phase_on_dot(bot) -> void:
	var hero: Hero = await _floor_of_warden(bot)
	var lvl: Level = bot.main.level
	var w: Enemy = await _warden(bot, hero)
	# just past his phase line: 50%, or 35% for this hero without the Emberbrand (Tune.SWORD's warden_phase)
	var dot: float = 1.0 - float(w.phases[0]) + 0.01
	w.take_damage(w.max_hp * dot, hero, Vector3.ZERO, {"dot": true})
	var ph := w.phase
	var left := w.hp / w.max_hp
	var alive := w.alive
	lvl.enemies.erase(w)          # it is enraged now: out of the hero's way before the next test
	w.queue_free()
	_ok(bot, "phase_on_dot", alive and ph == 1,
		"the Warden at full health, damage over time of %.2f of its health: health %.2f, phase=%d at once"
		% [dot, left, ph])


# --- 9. leaving to the title while falling through the sinkhole stays at the title --------------------------------
static func title_wins_sinkhole(bot) -> void:
	await _fresh(bot)
	var main = bot.main
	var speed: float = bot.speed
	var fall_s: float = main.sinkhole_s
	bot.speed = 1.0          # the bot holds the clock at its own speed: let the game's own time scale be seen
	Engine.time_scale = 1.0
	await main.enter_hub(false)
	main.sinkhole_s = 0.55
	main.fall_to_floor(main.hero, 0)          # not awaited: the player opens the menu while falling
	await bot._frames(2)
	main.to_title()
	await _real(bot, 1.2)
	var st: String = main.state
	var place: String = "none" if main.level == null else ("a floor" if main.level is Dungeon else "the town")
	var ts := Engine.time_scale
	main.sinkhole_s = fall_s
	bot.speed = speed
	_ok(bot, "title_wins_sinkhole", st == "title" and main.level == null and is_equal_approx(ts, 1.0),
		"into the sinkhole, two frames, Leave to title, 1.2 s of real time: state=%s level=%s time_scale=%.2f" % [st, place, ts])
	await _fresh(bot)


# --- 10. the last hero's death takes its screen effects with it ---------------------------------------------------
static func calm_after_death(bot) -> void:
	var hero: Hero = await _fresh(bot)
	_bare(hero)
	var post: PostFx = bot.main.post
	# as a delirious, hasted, time-stopped, frozen hero near death would have them, set in the frame it dies
	post.hold("warp", 0.8)
	post.hold("desat", 0.7)
	post.hold("lines", 0.45)
	post.low_health = 0.8
	post.status_color = Color(0.6, 0.85, 1.0, 0.5)
	_hit(hero, hero.max_hp * 10.0)
	var died := not hero.alive
	await bot._frames(2)
	var left: Array = []
	for what in ["warp", "desat", "lines"]:
		if post._hold.has(what):
			left.append("%s %.2f" % [what, float(post._hold[what])])
	if post.low_health > 0.0:
		left.append("low_health %.2f" % post.low_health)
	if post.status_color.a > 0.0:
		left.append("status_color alpha %.2f" % post.status_color.a)
	_ok(bot, "calm_after_death", died and left.is_empty(),
		"the last hero died (%s), two frames later still on the screen: %s" % [died, "nothing" if left.is_empty() else ", ".join(left)])
	await _fresh(bot)


# --- 11. a pit's corpse writes what it drains from you into the pit's record, as it takes it ----------------------
static func corpse_keeps_drain(bot) -> void:
	var hero: Hero = await _fresh(bot)
	_bare(hero)
	var lvl: Dungeon = bot.main.level
	var pos := lvl.random_open_near(hero.global_position + hero.facing * 3.0, 0.5)          # 2.5 to 3.5 m away
	var pit := {"floor": lvl.floor_index, "x": pos.x, "z": pos.z, "being": "knight", "name": "Test I", "level": 1,
		"embers": 50}
	Save.world["pits"].append(pit)
	# as Dungeon._world_memory raises it
	var e: Enemy = lvl.spawn_enemy("corpse", pos, {"room": lvl.room_at(pos), "corpse": pit,
		"model": G.BEINGS["knight"]["model"]})
	e.set_meta("pit", pit)
	hero.life["embers"] = 400
	# the hero stands there 3 s, untouchable (the corpse fights), always within the 7.5 m it drinks from
	var held := 0.0
	var near := true
	while held < 3.0:
		hero.invulnerable = maxf(hero.invulnerable, 0.2)
		await bot.get_tree().process_frame
		held += bot.get_process_delta_time()
		near = near and G.flat_dist(hero.global_position, e.global_position) < 7.5
	var kept := int(pit.get("embers", 0))
	var drunk := e.held_embers
	var carried := int(hero.life.get("embers", 0))
	lvl.enemies.erase(e)
	e.queue_free()
	Save.world["pits"] = Save.world["pits"].filter(func(p): return p != pit)
	_ok(bot, "corpse_keeps_drain", near and kept == drunk and drunk > 50 and kept + carried == 450,
		"a corpse holding 50, a hero with 400 by it for 3 s (near all along=%s): record %d, corpse %d, hero %d"
		% [near, kept, drunk, carried])


# --- 11b. a pit's corpse is never stronger than a Chaos Lord fed to its cap (Tune.LORD) ----------------------------
## The body of a level-20 life that fell carrying 2,218 embers (play log jump_n208, 11 December) rose on the Fall at
## ×14.4 health and ×5.4 damage and killed the next four lives, each a level-1 Nightfox of 100 health, in a blow or
## two. A small corpse keeps its own numbers; a rich one stops at the fed lord's ×3.4 health and ×1.5 damage, and still holds every ember.
static func corpse_bounded(bot) -> void:
	await _fresh(bot)
	var lvl: Dungeon = bot.main.level
	var pos := lvl.random_open_near(bot.main.hero.global_position + Vector3(0, 0, 12.0), 2.0)
	var got := {}
	for k in [["plain", 0, 1], ["small", 100, 3], ["rich", 2218, 20]]:
		var pit := {"floor": lvl.floor_index, "x": pos.x, "z": pos.z, "being": "nightfox", "name": "Test I",
			"level": k[2], "embers": k[1]}
		var e: Enemy = lvl.spawn_enemy("corpse", pos, {"room": lvl.room_at(pos), "corpse": pit,
			"model": G.BEINGS["nightfox"]["model"]})
		got[k[0]] = [e.max_hp, e.base_dmg, e.held_embers]
		lvl.enemies.erase(e)
		e.queue_free()
	var hp0: float = got["plain"][0]
	var dmg0: float = got["plain"][1]
	var lt: Dictionary = Tune.LORD
	var hp_top: float = float(lt["hp_base"]) + float(lt["hp_fed"]) * float(lt["fed_cap"])
	var dmg_top: float = float(lt["dmg_base"]) + float(lt["dmg_fed"]) * float(lt["fed_cap"])
	var small_hp: float = got["small"][0] / hp0
	var small_dmg: float = got["small"][1] / dmg0
	var rich_hp: float = got["rich"][0] / hp0
	var rich_dmg: float = got["rich"][1] / dmg0
	var good := absf(small_hp - 1.74) < 0.01 and absf(small_dmg - 1.2) < 0.01 \
		and rich_hp <= hp_top + 0.001 and rich_dmg <= dmg_top + 0.001 and rich_hp > 3.0 \
		and int(got["rich"][2]) == 2218
	_ok(bot, "corpse_bounded", good, ("against a corpse of 0 embers at level 1: one of 100 at level 3 has health"
		+ " ×%.2f (want 1.74), damage ×%.2f (want 1.20); one of 2,218 at level 20 has health ×%.2f, damage ×%.2f"
		+ " (want at most the fed lord's ×%.2f and ×%.2f), holding %d embers (want all 2,218)") % [small_hp, small_dmg,
			rich_hp, rich_dmg, hp_top, dmg_top, int(got["rich"][2])])


## The first pit cell of the floor, as a point at its middle (Dungeon's cells are 4 m), or Vector3.INF if it has none.
static func _first_pit(lvl: Dungeon) -> Vector3:
	for cy in lvl.H:
		for cx in lvl.W:
			if lvl.cell(cx, cy) == Dungeon.PIT:
				return Vector3(cx * 4.0 + 2.0, 0.0, cy * 4.0 + 2.0)
	return Vector3.INF


# --- 12. a hero held over a pit (frozen, stunned, frightened) falls at once; 13. the fall stops out of sight ------
static func held_over_pit(bot) -> void:
	var pits_before: Array = (Save.world["pits"] as Array).duplicate()
	var said: Array = []
	var good := true
	var case_i := 0
	for status in ["freeze", "stun", "fear"]:
		var hero: Hero = await _fresh(bot)
		_bare(hero)
		var lvl: Dungeon = bot.main.level
		var spot := _first_pit(lvl)
		if spot == Vector3.INF:
			_ok(bot, "held_over_pit", false, "floor %d has no pit cell" % lvl.floor_index)
			Save.world["pits"] = pits_before
			await _fresh(bot)
			return
		var took := hero.add_status(status, 3.0)
		hero.global_position = spot
		var on_pit := lvl.is_pit(hero.global_position)
		var frames := 0
		while frames < 10 and hero.state != Hero.St.FALLING:
			await bot.get_tree().physics_frame
			frames += 1
		var fell := hero.state == Hero.St.FALLING
		good = good and took and on_pit and fell
		said.append("%s (took=%s, on the pit=%s): falling=%s after %d frames" % [status, took, on_pit, fell, frames])
		if case_i == 0:
			await bot._wait(3.0)
			var y := hero.global_position.y
			var going := hero.is_physics_processing()
			# what the player sees by then: the death screen up over a stopped world, the body gone from sight,
			# its fall ended by the hero's own 1.5 s of game time (at most one physics step past it), not cut short
			var screen: bool = bot.main.modals.size() > 0 and bot.get_tree().paused
			var fall_s: float = hero.state_t
			var step: float = bot.get_physics_process_delta_time()
			_ok(bot, "fall_ends", fell and y > -40.0 and not going and not hero.visible and screen
				and fall_s > 1.5 and fall_s <= 1.5 + step + 0.001, ("frozen over a pit, 3 s after the fall began:"
				+ " height %.1f m, still processing=%s, seen=%s; the fall lasted %.2f s of game time; the death"
				+ " screen up over a paused world: %s") % [y, going, hero.visible, fall_s, screen])
		case_i += 1
	Save.world["pits"] = pits_before          # the falls left pits (and corpses) on the floor the next tests use
	_ok(bot, "held_over_pit", good, ", ".join(said))
	await _fresh(bot)


## What a Chaos test changes and puts back: the mode, the party's lead and ended beings, and what the next life
## wakes with.
static func _party_kept() -> Dictionary:
	var kept := {"mode": Save.mode(), "next_chaos": Save.meta.get("next_chaos", 0.0),
		"next_luck": Save.meta.get("next_luck", 0.0), "spent_window": Save.bank.get("spent_window", 0)}
	for k in ["party_lead", "party_ended"]:
		if Save.meta.has(k):
			kept[k] = Save.meta[k]
	return kept


static func _party_back(bot, kept: Dictionary) -> void:
	Save.settings["mode"] = kept["mode"]
	Save.meta["next_chaos"] = kept["next_chaos"]
	Save.meta["next_luck"] = kept["next_luck"]
	Save.bank["spent_window"] = kept["spent_window"]
	for k in ["party_lead", "party_ended"]:
		if kept.has(k):
			Save.meta[k] = kept[k]
		else:
			Save.meta.erase(k)
	await _fresh(bot)


## The beings of the party as it stands: "hero+companion" ("none" for a missing companion).
static func _party(main) -> String:
	var c: String = "none"
	if main.companion != null and is_instance_valid(main.companion):
		c = String(main.companion.being)
	return "%s+%s" % [String(main.hero.being), c]


static func _living_count(being: String) -> int:
	return Save.living().filter(func(l): return String(l["being"]) == being).size()


## Until the place being built (enter_hub or enter_floor, not awaited) is done.
static func _built(bot) -> void:
	var frames := 0
	while bot.main._busy and frames < 600:
		await bot.get_tree().process_frame
		frames += 1


# --- 14. Chaos as the Unwritten: after a swap (Tab), the next place keeps the Unwritten and the Nightfox ----------
static func party_keeps_lead(bot) -> void:
	var kept := _party_kept()
	var main = bot.main
	Save.settings["mode"] = G.Mode.CHAOS
	main.close_all()
	main.begin_life("unwritten")          # as Rise from ashes; its Rise screen is closed and the town entered
	main.close_all()
	await main.enter_hub(false)
	var first := _party(main)
	var begun := int(Save.world["lives_begun"])
	var knights := _living_count("knight")
	await bot._frames(10)
	main.hero.set_state(Hero.St.IDLE)          # out of anything that would refuse the swap
	main._swap()
	var swapped := _party(main)
	await main.enter_hub(false)
	var after := _party(main)
	var begun_after := int(Save.world["lives_begun"])
	var knights_after := _living_count("knight")
	main.to_title()
	main.continue_life(main.last_life())
	await _built(bot)
	var continued := _party(main)
	var pair := func(p: String) -> bool: return p == "unwritten+nightfox" or p == "nightfox+unwritten"
	_ok(bot, "party_keeps_lead", first == "unwritten+nightfox" and swapped == "nightfox+unwritten"
		and pair.call(after) and pair.call(continued) and begun_after == begun and knights_after == knights,
		"Chaos, a new Unwritten in town: %s; Tab: %s; the town again: %s (lives begun %d -> %d, " % [first, swapped,
		after, begun, begun_after] + "living Knights %d -> %d); " % [knights, knights_after]
		+ "to the title and Continue: %s" % continued)
	await _party_back(bot, kept)


# --- 15. Chaos: a partner that has ended stays ended at the next place, and takes nothing of the next life ---------
static func partner_stays_ended(bot) -> void:
	var kept := _party_kept()
	var main = bot.main
	Save.settings["mode"] = G.Mode.CHAOS
	main.close_all()
	main.begin_life("knight")
	main.close_all()
	await main.enter_floor(1)
	await bot._frames(30)
	var first := _party(main)
	Save.meta["next_chaos"] = 1.5
	var begun := int(Save.world["lives_begun"])
	var died := false
	if main.companion != null:
		var c: Hero = main.companion
		_bare(c)
		_hit(c, c.max_hp * 10.0)
		died = not c.alive
	await bot._frames(10)
	var hero_lives: bool = main.hero.alive
	await main.enter_floor(1)
	await bot._frames(10)
	var next_chaos := float(Save.meta.get("next_chaos", 0.0))
	var begun_after := int(Save.world["lives_begun"])
	_ok(bot, "partner_stays_ended", first == "knight+nightfox" and died and hero_lives and main.companion == null
		and is_equal_approx(next_chaos, 1.5) and begun_after == begun,
		"Chaos, %s on floor 2, next_chaos 1.5; the companion killed (died=%s, the Knight lives=%s); floor 2 again: %s, "
		% [first, died, hero_lives, _party(main)]
		+ "next_chaos %.2f, lives begun %d -> %d" % [next_chaos, begun, begun_after])
	await _party_back(bot, kept)


# --- 16. Chaos switched on at the Ordeal Board: the partner takes the lead's Chaos and Luck, not the next life's --
static func partner_keeps_next(bot) -> void:
	var kept := _party_kept()
	var main = bot.main
	Save.settings["mode"] = G.Mode.NORMAL
	main.close_all()
	main.begin_life("knight")
	main.close_all()
	await main.enter_hub(false)
	main.life["chaos"] = 0.7
	main.life["luck"] = 0.4
	# no living Nightfox for the while: the partner is woken new, as it is the first time Chaos is switched on
	var asleep: Array = Save.living().filter(func(l): return String(l["being"]) == "nightfox")
	for l in asleep:
		l["alive"] = false
	Save.meta["next_chaos"] = 1.5
	Save.meta["next_luck"] = 0.8
	Save.bank["spent_window"] = 1350
	# as a Chaos expedition left them, led by another being, whose Nightfox ended; then Normal was switched on at
	# the board: that ends it (no ended partner is kept), and switching Chaos on makes this hero the lead
	Save.meta["party_lead"] = "unwritten"
	Save.meta["party_ended"] = ["nightfox"]
	main.mode_changed()
	var alone := _party(main)
	Save.settings["mode"] = G.Mode.CHAOS
	main.mode_changed()
	var woken := _party(main)
	var chaos := -1.0
	var luck := -1.0
	if main.companion != null:
		chaos = float(main.companion.life.get("chaos", -1.0))
		luck = float(main.companion.life.get("luck", -1.0))
	var nc := float(Save.meta.get("next_chaos", 0.0))
	var nl := float(Save.meta.get("next_luck", 0.0))
	var sw := int(Save.bank.get("spent_window", 0))
	for l in asleep:
		l["alive"] = true
	_ok(bot, "partner_keeps_next", alone == "knight+none" and woken == "knight+nightfox" and is_equal_approx(chaos, 0.7)
		and is_equal_approx(luck, 0.4) and is_equal_approx(nc, 1.5) and is_equal_approx(nl, 0.8) and sw == 1350,
		"Normal (switched on after a Chaos expedition whose Nightfox ended), a Knight with Chaos 0.7 and Luck 0.4 "
		+ "in town (%s); next 1.5 and 0.8, 1350 spent; Chaos switched on: "
		% alone + "%s, the partner wakes with Chaos %.2f Luck %.2f; next %.2f and %.2f, %d spent"
		% [woken, chaos, luck, nc, nl, sw])
	await _party_back(bot, kept)


# --- 17. an old save, without a party lead or ended beings: Chaos gives the old pair -----------------------------
static func party_old_save(bot) -> void:
	var kept := _party_kept()
	var main = bot.main
	await _fresh(bot)
	Save.meta.erase("party_lead")
	Save.meta.erase("party_ended")
	Save.settings["mode"] = G.Mode.CHAOS
	var old := not Save.meta.has("party_lead") and not Save.meta.has("party_ended")
	await main.enter_hub(false)
	var party := _party(main)
	_ok(bot, "party_old_save", old and party == "knight+nightfox",
		"no party lead or ended beings in the save (%s), Chaos, the town: %s" % [old, party])
	await _party_back(bot, kept)


# --- 17b. Chaos switched off and on at the board after a swap: the lead stays, the same two wake ----------------
static func party_lead_through_board(bot) -> void:
	var kept := _party_kept()
	var main = bot.main
	Save.settings["mode"] = G.Mode.CHAOS
	main.close_all()
	main.begin_life("unwritten")
	main.close_all()
	await main.enter_hub(false)
	var first := _party(main)
	await bot._frames(10)
	main.hero.set_state(Hero.St.IDLE)          # out of anything that would refuse the swap
	main._swap()
	var swapped := _party(main)
	var begun := int(Save.world["lives_begun"])
	Save.settings["mode"] = G.Mode.NORMAL          # "Switch mode" twice at the Ordeal Board
	main.mode_changed()
	var alone := _party(main)
	Save.settings["mode"] = G.Mode.CHAOS
	main.mode_changed()
	var again := _party(main)
	var begun_after := int(Save.world["lives_begun"])
	_ok(bot, "party_lead_through_board", first == "unwritten+nightfox" and swapped == "nightfox+unwritten"
		and alone == "nightfox+none" and again == "nightfox+unwritten" and begun_after == begun,
		"Chaos, a new Unwritten in town: %s; Tab: %s; Normal at the board: %s; Chaos again: %s " % [first, swapped,
		alone, again] + "(lives begun %d -> %d)" % [begun, begun_after])
	await _party_back(bot, kept)


# --- 18. the bot's pose check waits for a place to be built: its models are posed only at the next animation step
static func pose_waits_for_build(bot) -> void:
	var main = bot.main
	var unwatched: int = PlayLog._unwatched
	PlayLog._unwatched = 2          # as a line of BUILT sets it
	var building: bool = bot.pose_check_due()
	PlayLog._unwatched = 0
	var busy: bool = main._busy
	var built: bool = bot.pose_check_due()
	PlayLog._unwatched = unwatched
	_ok(bot, "pose_waits_for_build", not building and not busy and built,
		"two frames after a build: due=%s; none, not busy (%s): due=%s" % [building, busy, built])


# --- 19. a menu that pauses the game stops the world under it: the place (Level) is pausable, though Main runs always
## Esc as the player presses it: the "pause" action down and up, which Main._unhandled_input reads (it opens the
## pause menu in play, and closes the menu on top).
static func _press_esc(bot) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "pause"
		ev.pressed = down
		Input.parse_input_event(ev)
		await bot._frames(1)


## An awake goblin 6 m from a hero that nothing hurts (its invulnerability falls every frame the hero runs: the
## hero's clock), burning for a long time (the burn's time left falls every frame the goblin runs, and its tick
## takes health every half second). Returns the goblin.
static func _live_goblin(hero: Hero, level: Dungeon) -> Enemy:
	_bare(hero)
	hero.invulnerable = 100.0
	var foe: Enemy = level.spawn_enemy("goblin", hero.global_position + Vector3(6.0, 0.0, 0.0), {"room": -1})
	foe.wake()
	foe.add_status("burn", 100.0, 2.0, hero)
	return foe


## What moves on a floor: the goblin's place, its burn's time left, its health; the shot's place; the hero's
## invulnerability; the floor's game_s.
static func _floor_now(foe: Enemy, shot: Projectile, hero: Hero, level: Dungeon) -> Array:
	var burn: float = float(foe.statuses.get("burn", {}).get("t", 0.0))
	return [foe.global_position, burn, foe.hp, shot.global_position, hero.invulnerable, float(level.tally["game_s"])]


## Which of a and b differ, by name (names in the order of the arrays).
static func _changed(names: Array, a: Array, b: Array) -> Array:
	var out: Array = []
	for i in names.size():
		if a[i] != b[i]:
			out.append(names[i])
	return out


## Names as the line says them: "none", or "a, b".
static func _said(names: Array) -> String:
	return "none" if names.is_empty() else ", ".join(names)


static func pause_stops_world(bot) -> void:
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	var level: Dungeon = main.level
	var foe := _live_goblin(hero, level)
	# a slow shot of the hero's flying away from the goblin
	var shot := Projectile.new()
	shot.level = level
	shot.team = "hero"
	shot.owner_actor = hero
	shot.dir = Vector3(-1.0, 0.0, 0.0)
	shot.speed = 0.5
	shot.life = 60.0
	level.add_child(shot)
	shot.global_position = hero.global_position + Vector3(0.0, 1.0, 0.0)
	await bot._frames(5)
	var names := ["goblin's place", "burn left", "goblin health", "shot's place", "hero's clock", "game_s"]
	var there: bool = foe.alive and foe.statuses.has("burn") and is_instance_valid(shot) and main.modals.is_empty()
	await _press_esc(bot)
	var paused: bool = main.get_tree().paused and main.modals.size() == 1
	var at: Array = _floor_now(foe, shot, hero, level)
	await bot._frames(30)
	var held: Array = _floor_now(foe, shot, hero, level)
	await _press_esc(bot)
	var closed: bool = main.modals.is_empty() and not main.get_tree().paused
	await bot._frames(30)
	var ok_after: bool = foe.alive and is_instance_valid(shot)
	var later: Array = _floor_now(foe, shot, hero, level) if ok_after else held
	var moved_paused := _changed(names, at, held)
	var still_after := names.filter(func(n): return not _changed(names, held, later).has(n))
	_ok(bot, "pause_stops_world", there and paused and closed and ok_after and moved_paused.is_empty()
		and still_after.is_empty(), ("an awake burning goblin and a flying shot (all there: %s); Esc: paused with one"
		+ " menu %s; 30 frames: what moved %s; Esc again: closed %s; 30 frames: what did not move %s (goblin and shot"
		+ " still there: %s)") % [there, paused, _said(moved_paused), closed, _said(still_after), ok_after])
	if is_instance_valid(shot):
		shot.queue_free()
	level.enemies.erase(foe)
	foe.queue_free()


static func pause_stops_town(bot) -> void:
	await _fresh(bot)
	var main = bot.main
	main.close_all()
	await main.enter_hub(false)
	await bot._frames(10)
	var hub: Hub = main.level
	var hero: Hero = main.hero
	_bare(hero)
	hero.invulnerable = 100.0
	# the Lamplighter turns to face a hero within 9 m; turned away from the hero here, it turns while the town runs
	hero.global_position = hub.npc.get_parent().global_position + Vector3(0.0, 0.0, 5.0)
	hub.npc.rotation.y = PI
	await bot._frames(2)
	var now := func() -> Array: return [hub.npc.rotation.y, hub._rustle_t, hero.invulnerable]
	var names := ["the Lamplighter's turn", "the town's rustle timer", "hero's clock"]
	await _press_esc(bot)
	var paused: bool = main.get_tree().paused and main.modals.size() == 1
	var at: Array = now.call()
	await bot._frames(30)
	var held: Array = now.call()
	await _press_esc(bot)
	var closed: bool = main.modals.is_empty() and not main.get_tree().paused
	await bot._frames(30)
	var later: Array = now.call()
	var moved_paused := _changed(names, at, held)
	var still_after := names.filter(func(n): return not _changed(names, held, later).has(n))
	_ok(bot, "pause_stops_town", main.state == "hub" and paused and closed and moved_paused.is_empty()
		and still_after.is_empty(), ("in town (%s), the Lamplighter turned away from a hero 5 m off; Esc: paused with"
		+ " one menu %s; 30 frames: what moved %s; Esc again: closed %s; 30 frames: what did not move %s")
		% [main.state, paused, _said(moved_paused), closed, _said(still_after)])
	await _fresh(bot)


## Every menu that pauses the game, opened over a floor the way the game opens it (Esc, the stations' calls, the
## screens Main pushes). The title and the Rise screen come only over no place at all (Main clears the place
## first); the labs' panels do not pause (the lab runs under them).
static func menu_list(bot) -> void:
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	var level: Dungeon = main.level
	var foe := _live_goblin(hero, level)
	var entry := {"name": "Aldric III", "being": "knight", "level": 6, "kills": 4, "cause": "wounds",
		"killer": "Goblin", "where": "Gloomvein Mines", "playtime": 60.0}
	var menus := {
		"pause": func(): await _press_esc(bot),
		"settings": func(): main.open_settings(),
		"effects": func(): main.push(Screens.effects_settings(main)),
		"notice": func(): main.push(Screens.notice("A NOTICE", "Something to be told.")),
		"confirm": func(): main.confirm("A QUESTION", "Sure?", "Yes", func(): pass),
		"talk": func(): main.talk("The Lamplighter", ["One.", "Two."]),
		"death": func(): main.push(Screens.death(main, entry, "")),
		"memorial": func(): main.open_memorial(),
		"board": func(): main.open_board(),
		"travel": func(): main.open_travel(),
		"well": func(): main.open_well(hero, level),
		"stall": func(): main.open_stall(),
		"beings": func(): main.open_beings(),
		"dive_summary": func(): main.push(Screens.dive_summary(main, {"died": false, "depth": 2, "xp": 10,
			"embers": 20, "banked": 20})),
		"armour": func(): main.open_armourer(),
		"stars": func(): main.open_stars(true)}
	var now := func() -> Array: return [foe.global_position, float(foe.statuses.get("burn", {}).get("t", 0.0)),
		hero.invulnerable, float(level.tally["game_s"])]
	var names := ["goblin's place", "burn left", "hero's clock", "game_s"]
	var clocks := ["burn left", "hero's clock", "game_s"]          # what runs whenever the floor runs
	var bad: Array = []
	for m in menus:
		await bot._frames(2)
		await (menus[m] as Callable).call()
		await bot._frames(2)
		var paused: bool = main.get_tree().paused and main.modals.size() > 0
		var at: Array = now.call()
		await bot._frames(10)
		var moved := _changed(names, at, now.call())
		main.close_all()
		var before: Array = now.call()
		await bot._frames(10)
		var after := _changed(names, before, now.call())
		var stood := clocks.filter(func(n): return not after.has(n))
		if not paused or not moved.is_empty() or not stood.is_empty() or not foe.alive:
			bad.append("%s (paused %s, moved %s; after it closed, did not run %s)"
				% [m, paused, _said(moved), _said(stood)])
	var how: String = "each paused, nothing moved, all ran on after" if bad.is_empty() else "; ".join(bad)
	_ok(bot, "menu_list", bad.is_empty(), "%d menus over a floor with an awake burning goblin (%s), each 10 frames"
		% [menus.size(), ", ".join(menus.keys())] + " open, then 10 closed: %s" % how)
	level.enemies.erase(foe)
	foe.queue_free()
	await _fresh(bot)


static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	var tests := {"nonlethal_marked": nonlethal_marked, "kindled_marked": kindled_marked, "ward_spares_armour": ward_spares_armour,
		"kindled_once_per_life": kindled_once_per_life, "keg_dodged": keg_dodged, "boss_slowmo": boss_slowmo,
		"boss_slowmo_heavy": boss_slowmo_heavy,
		"phase_not_on_kill": phase_not_on_kill, "phase_on_dot": phase_on_dot, "title_wins_sinkhole": title_wins_sinkhole,
		"calm_after_death": calm_after_death, "corpse_keeps_drain": corpse_keeps_drain, "corpse_bounded": corpse_bounded, "held_over_pit": held_over_pit,
		"party_keeps_lead": party_keeps_lead, "partner_stays_ended": partner_stays_ended,
		"partner_keeps_next": partner_keeps_next, "party_old_save": party_old_save,
		"party_lead_through_board": party_lead_through_board,
		"pose_waits_for_build": pose_waits_for_build, "pause_stops_world": pause_stops_world,
		"pause_stops_town": pause_stops_town, "menu_list": menu_list}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	bot.say("FIGHT TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
