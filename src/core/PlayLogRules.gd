class_name PlayLogRules
extends RefCounted
## Self-tests for the play log (src/autoload/PlayLog.gd): a short scripted life is played, then the log is read
## back from disk. Each prints one "PLAY TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scene "playlog".
## They run without a window, but only a run with a renderer proves that a flag saves its picture
## (tools/ci/playlog_test.sh does that).

static var failed := 0
static var ran := 0
static var left_out: Array = []          # tests this run could not make, by name and why (see the summary line)


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("PLAY TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## A test this run was told it cannot make. It is neither ok nor FAILED, is not counted as run, and the summary
## names it.
static func _left_out(bot, test: String, why: String) -> void:
	left_out.append("%s (%s)" % [test, why])
	bot.say("PLAY TEST %s: left out, not run: %s" % [test, why])


## Every line of the log as written to disk, oldest first. A line that is not JSON comes back as {}.
static func read_log() -> Array:
	var out: Array = []
	for line in FileAccess.get_file_as_string(PlayLog.path).split("\n", false):
		var d = JSON.parse_string(line)
		out.append(d if d is Dictionary else {})
	return out


const FULL_PATH := "user://playlog_full_test.bin"
const FULL_MB_MAX := 40          # tools/ci/playlog_test.sh limits a file to 32 MB; past this, there was no limit


## A file as a full disk leaves it: filled up to the largest size a file may have here (tools/ci/playlog_test.sh
## sets it with ulimit -f, and has a write past it fail instead of stopping the game), then opened again for one
## more line, which it will take into its buffer and never write. Null when no limit was met within FULL_MB_MAX.
static func _full_file() -> FileAccess:
	var path := FULL_PATH
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return null
	var chunk := PackedByteArray()
	chunk.resize(1 << 20)
	var full := false
	for i in FULL_MB_MAX:
		var before: int = f.get_length()
		f.store_buffer(chunk)
		f.flush()
		if f.get_length() < before + chunk.size():
			full = true
			break
	f = null          # closed: a fresh handle has an empty buffer that takes the next line
	if not full:
		DirAccess.remove_absolute(path)
		return null
	var again := FileAccess.open(path, FileAccess.READ_WRITE)
	if again != null:
		again.seek_end()
	return again


## PLAY TEST unwritten: F9 pressed while the log is a file on a full disk must not say the moment is in the log.
## `how` is "limit" when the runner set a file size limit; anything else cannot make a full disk and fails.
static func _unwritten(bot, main, how: String) -> void:
	var full: FileAccess = _full_file() if how == "limit" else null
	var full_ready: bool = full != null
	var said := ""
	if full_ready:
		var real_log: FileAccess = PlayLog._file
		PlayLog._file = full
		var f9 := InputEventKey.new()
		f9.physical_keycode = KEY_F9
		f9.keycode = KEY_F9
		f9.pressed = true
		Input.parse_input_event(f9)
		await bot._frames(3)
		PlayLog._file = real_log
		full = null
		DirAccess.remove_absolute(FULL_PATH)
		var toasts: Array = main.hud._toasts
		said = String(toasts[-1][0]) if not toasts.is_empty() else ""
	var why := "no file size limit was met (run it through tools/ci/playlog_test.sh, which sets one)"
	if how != "limit":
		why = "this run was not told how to make a full disk (run it through tools/ci/playlog_test.sh)"
	_ok(bot, "unwritten", full_ready and said != "" and not said.contains("It is in the play log"),
		"F9 pressed with a log that cannot be written: %s" % (("it said '%s'" % said) if said != "" else
			("nothing was said" if full_ready else why)))


## PLAY TEST boss_dead: the boss of floor 0 ended as a fight ends a foe (blows through its own take_damage, from
## the hero) writes one boss_dead line, naming the dungeon's boss. He is in the level from the moment the floor is
## built, asleep in his room. What his death marks in the saved world and in the life (the boss marked dead, a boss
## kill, a deed, triumphs, the hoard) is put back afterwards, so the rest of the scene plays on the world it had.
static func _boss_dead(bot, main) -> void:
	var dungeon: Dungeon = main.level
	var boss: Enemy = dungeon.boss
	var here := "in the level" if boss != null and is_instance_valid(boss) and boss.alive and boss.is_boss else "not in the level"
	var key: String = dungeon.boss_id + "_c%d" % int(Save.world.get("cycle", 0))
	var life: Dictionary = main.life
	var kept := {"boss_kills": life.get("boss_kills", null), "deeds": (life["deeds"] as Array).duplicate(),
		"triumphs": (Save.meta["triumphs"] as Dictionary).duplicate(), "hoard": (Save.world.get("boss_hoard", {}) as Dictionary).duplicate(),
		"had_hoard": Save.world.has("boss_hoard"), "marked": Save.world["boss_dead"].has(key)}
	var before: int = _of(read_log(), "boss_dead").size()
	if here == "in the level":
		for i in 8:
			if not boss.alive:
				break
			boss.invulnerable = 0.0
			boss.take_damage(1.0e6, main.hero)
			await bot._frames(2)
	await bot._frames(2)
	var lines: Array = _of(read_log(), "boss_dead").slice(before)
	var named := String(lines[0].get("boss", "")) if lines.size() == 1 else ""
	_ok(bot, "boss_dead", here == "in the level" and lines.size() == 1 and named == dungeon.boss_id and named != "",
		"the boss of floor 0 (%s) was %s and is %s: %d boss_dead line%s" % [dungeon.boss_id, here,
			"dead" if boss != null and is_instance_valid(boss) and not boss.alive else "alive", lines.size(),
			"" if lines.is_empty() else ", naming '%s'" % String(lines[0].get("boss", ""))])
	# put back what the death marked
	if not kept["marked"]:
		Save.world["boss_dead"].erase(key)
	if kept["boss_kills"] == null:
		life.erase("boss_kills")
	else:
		life["boss_kills"] = kept["boss_kills"]
	life["deeds"] = kept["deeds"]
	Save.meta["triumphs"] = kept["triumphs"]
	if kept["had_hoard"]:
		Save.world["boss_hoard"] = kept["hoard"]
	else:
		Save.world.erase("boss_hoard")
	Save.mark()


## PLAY TEST dot_marked: damage over time on the hero is marked as such in its hit_taken line, a blow is not. A
## burn with no source (so that its lines say "the world", and a blow of the woken foe cannot be taken for one) is
## laid on the hero; its first tick must write a line with "dot": true. Then the burn is taken off and the hero
## takes one blow, from nobody: that line has no "dot".
static func _dot_marked(bot, hero: Hero) -> void:
	var before: int = _of(read_log(), "hit_taken").size()
	var burning: bool = hero.apply_burn(4.0, 3.0, null)
	var tick: Dictionary = {}
	for i in 90:
		for e in _of(read_log(), "hit_taken").slice(before):
			if String(e.get("by", "")) == "the world":
				tick = e
				break
		if not tick.is_empty():
			break
		await bot._frames(1)
	hero.clear_status("burn")
	hero.invulnerable = 0.0
	var blows_before: int = _of(read_log(), "hit_taken").size()
	hero.take_damage(3.0, null)
	var blow_lines: Array = _of(read_log(), "hit_taken").slice(blows_before)
	var blow: Dictionary = blow_lines[0] if blow_lines.size() == 1 else {}
	var ticked: String = ("wrote %s" % JSON.stringify(tick)) if not tick.is_empty() else "wrote no line"
	_ok(bot, "dot_marked", burning and tick.get("dot", false) == true and blow_lines.size() == 1
		and not blow.has("dot"), "a burn on the hero (%s): its first tick %s; a blow after it wrote %d line%s" % [
			"taken" if burning else "refused", ticked, blow_lines.size(),
			(" (%s)" % JSON.stringify(blow)) if not blow.is_empty() else ""])


## PLAY TEST spend_line: embers spent from the bank write a spend line that says on what, how many and what the
## bank holds after. The bank, the Chaos and Luck the spending promised and the town's tier are put back afterwards.
static func _spend_line() -> Array:
	var kept := {"bank": Save.bank.duplicate(true), "chaos": Save.meta.get("next_chaos", 0.0),
		"luck": Save.meta.get("next_luck", 0.0), "tier": Save.world.get("hub_tier", 0)}
	var before: int = _of(read_log(), "spend").size()
	Save.bank["embers"] = 300
	var paid: bool = Save.spend(100, "stars")
	var lines: Array = _of(read_log(), "spend").slice(before)
	for k in (kept["bank"] as Dictionary):
		Save.bank[k] = kept["bank"][k]
	Save.meta["next_chaos"] = kept["chaos"]
	Save.meta["next_luck"] = kept["luck"]
	Save.world["hub_tier"] = kept["tier"]
	Save.mark()
	return [paid, lines]


## Every field of a floor_exit line (see the list at the top of PlayLog.gd).
const EXIT_FIELDS := ["floor", "why", "game_s", "level_in", "level_out", "kills", "kills_by", "elites", "dealt",
	"taken", "healed", "flasks", "embers_gained", "embers_banked", "embers_lost", "gear_broke", "lords_met"]


## PLAY TEST floor_exit: a visit of a floor writes one floor_exit line when it ends, with the visit's tally. A new
## life on the scene's floor (floor 0, from the title the scene ends on): three goblins spawned beside the hero and
## killed by it (blows through their own take_damage, the hero as their source), two blows of 5 taken from one of
## them before, one flask drunk, then the town. Goblins are what the mines already read ahead. Also: damage dealt is
## all the health the goblins lost to the hero, a tick of its damage over time included (one goblin takes one
## before it dies), the health healed is what the flask put back (its mending after is taken off at once), the
## life's level in and out, and some game time.
static func _floor_exit(bot, main) -> void:
	main.life = Save.begin_life(bot.being)
	await main.enter_floor(0)
	var hero: Hero = await _landed(bot, main)
	var level: Dungeon = main.level
	await _game_s_paused(bot, main, level)
	var level_in: int = int(main.life.get("level", 1))
	var goblins: Array = []
	var goblin_hp := 0.0
	for i in 3:
		var at: Vector3 = hero.global_position + Vector3(2.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 3.0)
		goblins.append(level.spawn_enemy("goblin", at, {"room": -1}))
		goblin_hp += (goblins[i] as Enemy).max_hp
	# all of it in one frame: nothing else can strike in between
	var hp_before: float = hero.hp
	for i in 2:
		hero.invulnerable = 0.0
		hero.take_damage(5.0, goblins[0])
	var lost: float = hp_before - hero.hp
	(goblins[1] as Enemy).take_damage(3.0, hero, Vector3.ZERO, {"dot": true, "status": "burn"})
	var killed := 0
	for g in goblins:
		(g as Enemy).invulnerable = 0.0
		(g as Enemy).take_damage(1.0e6, hero)
		killed += 0 if (g as Enemy).alive else 1
	var flasks_had: int = hero.flasks
	var hp_drink: float = hero.hp
	if flasks_had > 0:
		hero._drink()
		hero.clear_status("regen")
	var drunk: float = hero.hp - hp_drink
	var level_out: int = int(main.life.get("level", 1))
	var before: int = _of(read_log(), "floor_exit").size()
	await main.enter_hub(false)
	var lines: Array = _of(read_log(), "floor_exit").slice(before)
	var line: Dictionary = lines[0] if lines.size() == 1 else {}
	var missing := PackedStringArray()
	for f in EXIT_FIELDS:
		if not line.has(f):
			missing.append(f)
	var kills_by = line.get("kills_by", {})
	# the preconditions (each goblin died, there was a flask, the blows took health), then the line
	var good: bool = killed == 3 and flasks_had > 0 and lost > 0.0
	good = good and lines.size() == 1 and missing.is_empty() and String(line.get("why", "")) == "town"
	good = good and int(line.get("floor", -9)) == 0 and int(line.get("kills", -1)) == 3
	good = good and kills_by is Dictionary and kills_by.size() == 1 and int(kills_by.get("goblin", 0)) == 3
	good = good and int(line.get("flasks", -1)) == 1 and int(line.get("taken", -1)) == int(round(lost))
	good = good and drunk > 0.0 and int(line.get("dealt", -1)) == int(round(goblin_hp))
	good = good and int(line.get("healed", -1)) == int(round(drunk)) and int(line.get("game_s", 0)) > 0
	good = good and int(line.get("level_in", -1)) == level_in and int(line.get("level_out", -1)) == level_out
	var said := ""
	if not line.is_empty():
		said = (" (why %s, floor %d, kills %d, kills_by %s, flasks %d, taken %d, dealt %d, healed %d, game_s %d,"
			+ " level %d to %d%s)") % [String(line.get("why", "?")), int(line.get("floor", -9)),
			int(line.get("kills", -1)), JSON.stringify(kills_by), int(line.get("flasks", -1)),
			int(line.get("taken", -1)), int(line.get("dealt", -1)), int(line.get("healed", -1)),
			int(line.get("game_s", -1)), int(line.get("level_in", -1)), int(line.get("level_out", -1)),
			"" if missing.is_empty() else "; without " + ", ".join(missing)]
	_ok(bot, "floor_exit", good, ("3 goblins spawned (%.0f health in all), %d killed by the hero; %.1f health lost to"
		+ " two blows of 5; %d flask%s to drink, it healed %.1f; level %d to %d; then the town: %d floor_exit line%s%s")
		% [goblin_hp, killed, lost, flasks_had, "" if flasks_had == 1 else "s", drunk, level_in, level_out,
			lines.size(), "" if lines.size() == 1 else "s", said])


## PLAY TEST game_s_paused: a visit's game time (floor_exit's game_s) does not run while a menu pauses the game:
## the pause menu open for 30 frames adds nothing to the floor's tally; the 30 frames after it closes add some.
static func _game_s_paused(bot, main, level: Dungeon) -> void:
	var menu = main.push(Screens.pause(main))
	await bot._frames(2)
	var paused: bool = main.get_tree().paused
	var at := float(level.tally["game_s"])
	await bot._frames(30)
	var in_menu := float(level.tally["game_s"]) - at
	menu.close()
	await bot._frames(30)
	var after := float(level.tally["game_s"]) - at - in_menu
	_ok(bot, "game_s_paused", paused and in_menu == 0.0 and after > 0.0,
		"the pause menu open (the game paused: %s) for 30 frames added %.2f s of game time; 30 frames after it, %.2f s"
		% [paused, in_menu, after])


## The hero of the place just entered, once it has landed (nothing hurts it while it falls in).
static func _landed(bot, main) -> Hero:
	var hero: Hero = main.hero
	for i in 400:
		if hero.state != Hero.St.CINEMATIC:
			break
		await bot._frames(2)
	return hero


## PLAY TEST heal_counted: health healed counts the heals that are not a call of Actor.heal: a level gained (what
## it puts back beyond the new maximum's growth) and a rest at a well (Hero.refill). A visit of floor 0 from the
## town: a blow, a level gained, a blow, a rest; then the Dive is begun from there, which ends the visit (exit).
## The Dive goes on in _dive_exit.
static func _heal_counted(bot, main) -> void:
	main.life = Save.begin_life(bot.being)
	await main.enter_floor(0)
	var hero: Hero = await _landed(bot, main)
	var level_in: int = int(main.life.get("level", 1))
	hero.invulnerable = 0.0
	hero.take_damage(30.0, null)
	var hp_a: float = hero.hp
	var max_a: float = hero.max_hp
	main.life["xp"] = 0.0
	hero.gain_xp(hero.xp_needed())
	var leveled: float = (hero.hp - hp_a) - (hero.max_hp - max_a)
	hero.invulnerable = 0.0
	hero.take_damage(30.0, null)
	var hp_b: float = hero.hp
	hero.refill()
	var rested: float = hero.hp - hp_b
	var before: int = _of(read_log(), "floor_exit").size()
	main._begin_dive()
	await _settled(bot, main, 1)
	var lines: Array = _of(read_log(), "floor_exit").slice(before)
	var line: Dictionary = lines[0] if lines.size() == 1 else {}
	_ok(bot, "heal_counted", leveled > 0.0 and rested > 0.0 and lines.size() == 1
		and String(line.get("why", "")) == "exit" and int(line.get("floor", -9)) == 0
		and int(line.get("healed", -1)) == int(round(leveled + rested))
		and int(line.get("level_out", -1)) == level_in + 1,
		("a level gained put back %.1f beyond its growth, a rest %.1f; the visit's floor_exit line%s") % [leveled,
			rested, (": %s" % JSON.stringify(line)) if not line.is_empty() else "s: %d" % lines.size()])


## Until the Dive's depth n stands built and its hero has landed.
static func _settled(bot, main, n: int) -> void:
	for i in 600:
		if main.state == "dive" and not main._busy and main.dive_depth == n and main.hero != null:
			break
		await bot._frames(2)
	await _landed(bot, main)


## PLAY TEST dive_exit: each depth of the Dive writes its own floor_exit line, with its depth, and the embers picked
## up there come to what the Dive's end made of them, depth by depth: a Dive ended by a death keeps half (three
## quarters from the town's tier 2), and what it did not keep is lost. Depth 1: 10 embers picked up; down to depth
## 2: 20 more; then the hero dies there. The lines are written when the Dive ends.
static func _dive_exit(bot, main) -> void:
	var counts: Array = [10, 20]
	var gained: Array = []
	var before: int = _of(read_log(), "floor_exit").size()
	for d in 2:
		if d == 1:
			main.descend()
			await _settled(bot, main, 2)
		var hero: Hero = main.hero
		var p := Pickup.new()
		p.kind = "ember"
		p.amount = counts[d]
		hero.collect(p)
		p.free()
		gained.append(int(round(counts[d] * hero.ember_mult)))
	var keep: float = 0.75 if int(Save.world.get("hub_tier", 0)) >= 2 else 0.5
	var total: int = int(round((gained[0] + gained[1]) * keep))
	main.end_dive(true, "death")
	var lines: Array = _of(read_log(), "floor_exit").slice(before)
	var wrong := PackedStringArray()
	if lines.size() != 2:
		wrong.append("%d lines, not 2" % lines.size())
	var banked := 0
	for i in mini(lines.size(), 2):
		var l: Dictionary = lines[i]
		var g: int = int(l.get("embers_gained", -1))
		banked += int(l.get("embers_banked", 0))
		if int(l.get("depth", -1)) != i + 1 or String(l.get("why", "")) != ["exit", "death"][i] or g != gained[i]:
			wrong.append("depth %d: %s" % [i + 1, JSON.stringify(l)])
		elif int(l.get("embers_banked", -1)) + int(l.get("embers_lost", -1)) != g:
			wrong.append("depth %d banked and lost are not what it gained: %s" % [i + 1, JSON.stringify(l)])
		elif i == 0 and int(l.get("embers_banked", -1)) != int(round(g * keep)):
			wrong.append("depth 1 banked %d of %d at a keep of %.2f" % [int(l.get("embers_banked", -1)), g, keep])
	if lines.size() == 2 and banked != total:
		wrong.append("the depths banked %d, the Dive %d" % [banked, total])
	_ok(bot, "dive_exit", wrong.is_empty(), ("embers picked up: %d at depth 1, %d at depth 2; the Dive ended in a"
		+ " death (keeps %.2f, %d): %s") % [gained[0], gained[1], keep, total, "each depth's line says its own"
			if wrong.is_empty() else "; ".join(wrong)])
	await bot._wait(2.0)          # the Dive's summary comes a moment after its end: let it come, then close it
	main.close_all()


## PLAY TEST dive_title: a Dive left for the title (the pause menu's Leave to title) banks nothing: its depth's line
## is written then, with all its embers lost. A new Dive: 10 embers picked up at depth 1, then the title.
static func _dive_title(bot, main) -> void:
	var before: int = _of(read_log(), "floor_exit").size()
	main._begin_dive()
	await _settled(bot, main, 1)
	var hero: Hero = main.hero
	var p := Pickup.new()
	p.kind = "ember"
	p.amount = 10
	hero.collect(p)
	p.free()
	var gained: int = int(round(10 * hero.ember_mult))
	main.show_title()
	var lines: Array = _of(read_log(), "floor_exit").slice(before)
	var line: Dictionary = lines[0] if lines.size() == 1 else {}
	_ok(bot, "dive_title", lines.size() == 1 and String(line.get("why", "")) == "title"
		and int(line.get("depth", -1)) == 1 and int(line.get("embers_gained", -1)) == gained
		and int(line.get("embers_banked", -1)) == 0 and int(line.get("embers_lost", -1)) == gained,
		"%d embers picked up at depth 1, then the title: %s" % [gained, JSON.stringify(line) if lines.size() == 1
			else "%d floor_exit lines" % lines.size()])


static func _of(events: Array, kind: String) -> Array:
	var out: Array = []
	for e in events:
		if String(e.get("kind", "")) == kind:
			out.append(e)
	return out


## What first_draw lines say, for a test's printed line: "after frame_ms+next_ms" each, and "flag" if they say so.
static func _said(draws: Array) -> String:
	if draws.is_empty():
		return "no first_draw"
	var out := PackedStringArray()
	for d in draws:
		out.append("%s %d+%d ms%s" % [String(d.get("after", "?")), int(d.get("frame_ms", -1)), int(d.get("next_ms", -1)),
			", flag %s" % str(d["flag"]) if d.has("flag") else ""])
	return "; ".join(out)


static func all(bot) -> void:
	failed = 0
	ran = 0
	left_out = []
	var main = bot.main
	main.close_all()
	# where the log is on disk, in a line of its own: tools/ci/playlog_test.sh reads the log's last line there after
	# the game has ended (PLAY TEST quit)
	bot.say("PLAY LOG file: %s" % ProjectSettings.globalize_path(PlayLog.path))
	# a life, a floor, a foe
	main.life = Save.begin_life(bot.being)
	# the frame the floor is built in is the game's own doing behind the loading screen, not a stall in play
	var stalls_before: int = _of(read_log(), "stall").size()
	await main.enter_floor(0)
	var built_stalls: Array = _of(read_log(), "stall").slice(stalls_before)
	var entered: Array = _of(read_log(), "floor_enter")
	var build_ms: int = int(entered[-1].get("build_ms", -1)) if not entered.is_empty() else -1
	_ok(bot, "own_stall", built_stalls.is_empty(), "the first floor took %d ms to build; stall lines written while it was entered: %d%s" % [
		build_ms, built_stalls.size(), "" if built_stalls.is_empty() else " (of %s ms)" % ", ".join(PackedStringArray(built_stalls.map(func(e): return str(int(e.get("ms", 0))))))])
	await bot._frames(6)
	# the first drawing of the floor: the two frames after its floor_enter are written as one first_draw line (said
	# below, after the flags, which must write none)
	var log_now: Array = read_log()
	var entered_at := -1
	for i in log_now.size():
		if String(log_now[i].get("kind", "")) == "floor_enter":
			entered_at = i
	var since_enter: Array = log_now.slice(entered_at + 1) if entered_at >= 0 else []
	var drawn: Array = _of(since_enter, "first_draw")
	var draw: Dictionary = drawn[0] if not drawn.is_empty() else {}
	var draw_stalls := 0          # stall lines between the floor_enter and its first_draw (or the end, if none)
	for e in since_enter:
		if String(e.get("kind", "")) == "first_draw":
			break
		if String(e.get("kind", "")) == "stall":
			draw_stalls += 1
	var hero: Hero = main.hero
	var foe: Enemy = null
	for e in main.level.enemies:
		if is_instance_valid(e) and e.alive and not e.is_boss:
			foe = e
			break
	if foe == null:
		_ok(bot, "setup", false, "no foe on the first floor to be hit by")
		bot.say("PLAY TEST all: %d run, %d failed -> FAILED" % [ran, failed])
		return
	foe.wake()
	# a blow that does nothing is not damage taken (the game reports those too, at 0)
	var hits_before: int = _of(read_log(), "hit_taken").size()
	PlayLog.hero_hit(hero, 0.0, foe)
	var hits_after: int = _of(read_log(), "hit_taken").size()
	_ok(bot, "nothing", hits_after == hits_before, "a blow that did no damage wrote %d line" % (hits_after - hits_before))
	# the hero falls into the floor first, and nothing hurts it until it has landed
	for i in 400:
		if hero.state != Hero.St.CINEMATIC:
			break
		await bot._frames(2)
	# one blow
	hero.invulnerable = 0.0
	hero.take_damage(10.0, foe)
	# a flag by call: its picture
	var draws_before_flags: int = _of(read_log(), "first_draw").size()
	var with_renderer: bool = DisplayServer.get_name() != "headless"
	var png: String = PlayLog.flag("self-test")
	if with_renderer:
		var img: Image = null
		if png != "" and FileAccess.file_exists(png):
			img = Image.load_from_file(png)
		var size: Vector2i = DisplayServer.window_get_size()
		_ok(bot, "picture", img != null and img.get_size() == size,
			"the flag saved %s; the window is %dx%d" % ["a picture of %dx%d" % [img.get_width(), img.get_height()] if img != null else "no picture", size.x, size.y])
	else:
		_ok(bot, "picture", png == "", "no renderer, so the flag is written down without a picture")
	# a flag by key: F9
	var before: int = _of(read_log(), "flag").size()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F9
	key.keycode = KEY_F9
	key.pressed = true
	Input.parse_input_event(key)
	await bot._frames(3)
	var after_key: int = _of(read_log(), "flag").size()
	_ok(bot, "key", InputMap.has_action("flag") and after_key == before + 1, "F9 pressed once in play: %d flag written" % (after_key - before))
	# a flag from the pause menu: the menu closes first, so the picture shows the game
	var menu = main.push(Screens.pause(main))
	var button: Button = null
	for b in menu.find_children("*", "Button", true, false):
		if String((b as Button).text).begins_with("Flag this moment"):
			button = b
	var found: bool = button != null          # asked now: the menu frees its buttons when it closes
	if found:
		button.pressed.emit()
	await bot._frames(5)
	var after_menu: int = _of(read_log(), "flag").size()
	_ok(bot, "menu", found and after_menu == after_key + 1 and main.modals.is_empty(),
		"the pause menu %s; pressed: %d flag written, %d menu left open" % [
			"has the button 'Flag this moment (F9)'" if found else "has no flag button", after_menu - after_key, main.modals.size()])
	# ... and the picture is sharp: the pause blur is gone when it is taken, not still easing out
	menu = main.push(Screens.pause(main))
	# the blur eases in on the real clock, so it is waited for on that clock, not for a count of frames: frames are
	# shorter on a faster machine. But PostFx counts at most 0.1 s a frame, so it eases at most 0.7 of the way to
	# the pause's 0.7 in one frame (0.49), and passes 0.6 only in a second frame however long the frames are. Under
	# the software renderer one frame can take over 5 s (a first_draw's next_ms of 5600 ms was seen there), and a
	# 3 s wait ended at 0.49. So the wait is up to 30 s, room for a few such frames; the loop ends as soon as the
	# blur passes 0.6, which with a renderer at speed is within half a second
	var blur_until: int = Time.get_ticks_msec() + 30000
	while main.post.value("blur") <= 0.6 and Time.get_ticks_msec() < blur_until:
		await bot._frames(1)
	var blur_pressed: float = main.post.value("blur")
	button = null
	for b in menu.find_children("*", "Button", true, false):
		if String((b as Button).text).begins_with("Flag this moment"):
			button = b
	var blur_flagged := -1.0
	if button != null:
		var flags_before: int = _of(read_log(), "flag").size()
		button.pressed.emit()
		for i in 60:
			await bot._frames(1)
			if _of(read_log(), "flag").size() > flags_before:
				blur_flagged = main.post.value("blur")
				break
	_ok(bot, "menu_sharp", blur_pressed > 0.6 and blur_flagged >= 0.0 and blur_flagged < 0.05,
		"the pause blur was %.3f when 'Flag this moment' was pressed; when the flag line was written it was %s" % [
			blur_pressed, "%.3f" % blur_flagged if blur_flagged >= 0.0 else "never written"])
	await bot._frames(3)
	main.close_all()          # had the menu stayed open, the tests below would run paused
	# a long frame is a stall, a short one is not
	var stalls: int = _of(read_log(), "stall").size()
	PlayLog.frame_took(100.0)
	var after_short: int = _of(read_log(), "stall").size()
	PlayLog.frame_took(300.0)
	var all_stalls: Array = _of(read_log(), "stall")
	var last_stall: Dictionary = all_stalls[all_stalls.size() - 1] if not all_stalls.is_empty() else {}
	_ok(bot, "stall", after_short == stalls and all_stalls.size() == stalls + 1 and int(last_stall.get("ms", 0)) == 300 and int(last_stall.get("floor", -9)) == 0,
		"a frame of 100 ms wrote %d line, one of 300 ms wrote %d, with ms %d and floor %d" % [
			after_short - stalls, all_stalls.size() - after_short, int(last_stall.get("ms", 0)), int(last_stall.get("floor", -9))])
	# the frame a flag saves its picture in is the game's own work, not a stall; the frame after is watched again.
	# Both frames are fed to the watch by hand as 300 ms long, as a slow disk would make them, so that this holds
	# whatever saving a picture takes here (no time at all without a renderer)
	var before_flag: int = _of(read_log(), "stall").size()
	PlayLog.flag("own frame")
	PlayLog.frame_took(300.0)
	var flag_frame: int = _of(read_log(), "stall").size() - before_flag
	PlayLog.frame_took(300.0)
	var next_frame: int = _of(read_log(), "stall").size() - before_flag - flag_frame
	_ok(bot, "flag_frame", flag_frame == 0 and next_frame == 1, "a flag's own frame of 300 ms wrote %d stall line; the frame after, also 300 ms, wrote %d" % [
		flag_frame, next_frame])
	# the floor's first drawing was written once, after its floor_enter, for the frame it was built in and the next;
	# the flags since (by call, by F9, from the menu, and the frames fed by hand above) wrote none
	var flag_draws: int = _of(read_log(), "first_draw").size() - draws_before_flags
	# two cases fed by hand, frame by frame, as flag_frame does. A flag inside the two frames after a line of BUILT
	# (F9 pressed while a place first appears): the first_draw is still written, and says a picture was saved in
	# its frames, whose time is in them
	var by_hand: int = _of(read_log(), "first_draw").size()
	PlayLog.event("lab_enter")
	PlayLog.frame_took(100.0)
	PlayLog.flag("inside the first drawing")
	PlayLog.frame_took(200.0)
	var flagged: Array = _of(read_log(), "first_draw").slice(by_hand)
	var flagged_draw: Dictionary = flagged[0] if flagged.size() == 1 else {}
	# a second line of BUILT before the two frames of the first have passed: one first_draw, the later one's, with
	# its own two frames only. It comes after the flag above, which was outside its frames: it has no flag
	by_hand = _of(read_log(), "first_draw").size()
	PlayLog.event("lab_enter")
	PlayLog.frame_took(110.0)
	PlayLog.event("companion_wake", {"being": "self_test", "load_ms": 0, "files": []})
	PlayLog.frame_took(120.0)
	PlayLog.frame_took(130.0)
	var again: Array = _of(read_log(), "first_draw").slice(by_hand)
	var again_draw: Dictionary = again[0] if again.size() == 1 else {}
	_ok(bot, "first_draw", drawn.size() == 1 and String(draw.get("after", "")) == "floor_enter"
		and int(draw.get("frame_ms", -1)) >= build_ms and build_ms >= 0 and int(draw.get("next_ms", -1)) >= 0
		and int(draw.get("floor", -9)) == 0 and not draw.has("flag") and draw_stalls == 0 and flag_draws == 0
		and flagged.size() == 1 and flagged_draw.get("flag", false) == true and int(flagged_draw.get("frame_ms", -1)) == 100
		and int(flagged_draw.get("next_ms", -1)) == 200
		and again.size() == 1 and String(again_draw.get("after", "")) == "companion_wake" and int(again_draw.get("frame_ms", -1)) == 120
		and int(again_draw.get("next_ms", -1)) == 130 and not again_draw.has("flag"),
		"floor 0 built in %d ms: %d first_draw line after its floor_enter%s, %d stall in those frames; the flags since wrote %d first_draw; a flag inside the two frames: %s; a second line of BUILT inside them: %s" % [
			build_ms, drawn.size(), "" if draw.is_empty() else " (after %s, frame_ms %d, next_ms %d, floor %d%s)" % [
				String(draw.get("after", "?")), int(draw.get("frame_ms", -1)), int(draw.get("next_ms", -1)), int(draw.get("floor", -9)),
				", flag" if draw.has("flag") else ""],
			draw_stalls, flag_draws, _said(flagged), _said(again)])
	# a flag inside the two frames of one line of BUILT, then a second line of BUILT before those frames have passed:
	# the flag was the first one's, and the second's first_draw (the only one written) does not carry it
	by_hand = _of(read_log(), "first_draw").size()
	PlayLog.event("lab_enter")
	PlayLog.flag("inside the first of two")
	PlayLog.frame_took(100.0)          # the frame that takes the flag (PlayLog._flagged) into the first one's measuring
	PlayLog.event("companion_wake", {"being": "self_test", "load_ms": 0, "files": []})
	PlayLog.frame_took(120.0)
	PlayLog.frame_took(130.0)
	var once: Array = _of(read_log(), "first_draw").slice(by_hand)
	var once_draw: Dictionary = once[0] if once.size() == 1 else {}
	_ok(bot, "flag_once", once.size() == 1 and String(once_draw.get("after", "")) == "companion_wake"
		and int(once_draw.get("frame_ms", -1)) == 120 and int(once_draw.get("next_ms", -1)) == 130 and not once_draw.has("flag"),
		"a place built again (companion_wake) inside the two frames of the first (lab_enter) takes the measuring over, and a flag saved in the first one's frame must leave no mark on its line: %s" % _said(once))
	# a long frame of the game's own becomes a stall through PlayLog._process, with no frame fed by hand. The frames
	# after a line of BUILT are no stalls, so the test waits until none is pending; the game then stands still for
	# 400 ms of real time inside one frame. This coroutine is resumed by the tree's process_frame signal, which Godot
	# emits before it calls the nodes' _process in the same frame: the stand-still falls between PlayLog's measure of
	# the frame before and its measure of this one, so the first stall written after the count is this frame's. Only
	# that one is judged; the machine's own stalls in the frames after it do not matter
	for i in 60:
		if PlayLog._unwatched == 0:
			break
		await bot._frames(1)
	var pending: int = PlayLog._unwatched
	var stalls_wired: int = _of(read_log(), "stall").size()
	OS.delay_msec(400)
	await bot._frames(3)
	var made: Array = _of(read_log(), "stall").slice(stalls_wired, stalls_wired + 1)
	var made_stall: Dictionary = made[0] if made.size() == 1 else {}
	_ok(bot, "wired", pending == 0 and int(made_stall.get("ms", 0)) >= 400 and int(made_stall.get("floor", -9)) == PlayLog.current_floor(),
		"frames of a first drawing pending: %d; the game stood still 400 ms inside one frame on floor %d: the next stall line %s" % [
			pending, PlayLog.current_floor(), "is none" if made_stall.is_empty() else "says %d ms on floor %d" % [
				int(made_stall.get("ms", 0)), int(made_stall.get("floor", -9))]])
	# a model read from disk in the middle of play is a hitch: it is written down with its name
	Assets.reads.append({"file": "self_test_model.glb", "ms": 321})
	await bot._frames(2)
	var named := false
	for e in _of(read_log(), "model_read"):
		if String(e.get("file", "")) == "self_test_model.glb" and int(e.get("ms", 0)) == 321 and int(e.get("floor", -9)) == 0:
			named = true
	_ok(bot, "model_read", named and Assets.reads.is_empty(), "a model that took 321 ms to read in play: %s" % ("written with its name, its time and the floor" if named else "not written"))
	# a second game writing to the same log at the same time: its line is kept, not written over by this game's next
	var other := FileAccess.open(PlayLog.path, FileAccess.READ_WRITE)
	var opened: bool = other != null
	if opened:
		other.seek_end()
		other.store_line("{\"t\":0,\"kind\":\"other\"}")          # shorter than this game's next line
		other.close()
	PlayLog.event("self_test")
	var theirs := -1
	var ours := -1
	var torn := 0
	var lines: Array = read_log()
	for i in lines.size():
		var kind := String(lines[i].get("kind", ""))
		if lines[i].is_empty():
			torn += 1
		elif kind == "other":
			theirs = i
		elif kind == "self_test":
			ours = i
	_ok(bot, "two_writers", opened and theirs >= 0 and ours > theirs and torn == 0,
		"a line added through a second handle is %s; this game's next line is %s; %d lines not readable" % [
			"kept" if theirs >= 0 else ("lost" if opened else "not added (the log could not be opened twice)"),
			"after it" if ours > theirs and theirs >= 0 else ("written" if ours >= 0 else "missing"), torn])
	# a log that cannot be written (a full disk): F9 does not say the moment is in it. A full disk takes a line into
	# the file's buffer and then refuses it; tools/ci/playlog_test.sh says how this run can make one
	# (PLAYLOG_FULL_DISK: "limit", a file size limit to fill a file up to; "none", the picture run, which has none)
	var how := OS.get_environment("PLAYLOG_FULL_DISK")
	if how == "none":
		_left_out(bot, "unwritten", "it needs a full disk, made with a file size limit the software renderer cannot run under")
	else:
		await _unwritten(bot, main, how)
	# embers spent from the bank: on what, how many, what is left
	var spent: Array = _spend_line()
	var spend: Dictionary = spent[1][0] if (spent[1] as Array).size() == 1 else {}
	_ok(bot, "spend_line", spent[0] and (spent[1] as Array).size() == 1 and String(spend.get("what", "")) == "stars"
		and int(spend.get("cost", -1)) == 100 and int(spend.get("bank_after", -1)) == 200 and spend.has("next_chaos"),
		"100 embers spent on the stars with 300 banked (%s): %d spend line%s" % ["paid" if spent[0] else "refused",
			(spent[1] as Array).size(), (" (%s)" % JSON.stringify(spend)) if not spend.is_empty() else ""])
	# damage over time is marked in its line
	await _dot_marked(bot, hero)
	await _boss_dead(bot, main)
	# the end of the life
	var foe_name := String(foe.display_name)
	var foe_type := String(foe.type_id)
	var most: float = float(hero.max_hp)
	# the life ends carrying the Emberbrand (only its record says so: death_fields reads had_weapon); what the death
	# does to the sword in the saved world is put back after it, so the later visits find the world as it was
	var weapon_was: Dictionary = (Save.world["weapon"] as Dictionary).duplicate(true)
	hero.life["weapon"] = true
	for i in 8:
		if not hero.alive:
			break
		hero.invulnerable = 0.0
		hero.take_damage(1.0e6, foe)
		await bot._frames(2)
	await bot._frames(4)
	Save.world["weapon"] = weapon_was
	Save.mark()
	# the floor plays on for a moment after the last hero has fallen: a model read then is still a hitch there
	var dead_state: String = String(main.state)
	var playing: bool = main.in_play()
	Assets.reads.append({"file": "self_test_after_death.glb", "ms": 123})
	await bot._frames(2)
	var dead_read := false
	for e in _of(read_log(), "model_read"):
		if String(e.get("file", "")) == "self_test_after_death.glb" and int(e.get("floor", -9)) == 0:
			dead_read = true
	_ok(bot, "dead_read", not hero.alive and not playing and dead_read,
		"a model read on the floor after the hero fell (the game's state: %s): %s" % [dead_state, "written" if dead_read else "not written"])
	# what the log says
	var events: Array = read_log()
	var want := ["launch", "life_begin", "floor_enter", "hit_taken", "flag", "death"]
	var at := 0
	var broken := 0
	for e in events:
		if e.is_empty():
			broken += 1
		elif at < want.size() and String(e.get("kind", "")) == want[at]:
			at += 1
	_ok(bot, "order", at == want.size() and broken == 0 and not hero.alive,
		"%d lines, %d not readable; in order: %s%s" % [events.size(), broken, ", ".join(PackedStringArray(want.slice(0, at))),
			"" if at == want.size() else " (then no %s)" % want[at]])
	var life_begin: Dictionary = _of(events, "life_begin")[0] if not _of(events, "life_begin").is_empty() else {}
	var enter: Dictionary = _of(events, "floor_enter")[0] if not _of(events, "floor_enter").is_empty() else {}
	var hit: Dictionary = _of(events, "hit_taken")[0] if not _of(events, "hit_taken").is_empty() else {}
	var flag: Dictionary = _of(events, "flag")[0] if not _of(events, "flag").is_empty() else {}
	var death: Dictionary = _of(events, "death")[0] if not _of(events, "death").is_empty() else {}
	var wrong := PackedStringArray()
	if String(life_begin.get("being", "")) != String(bot.being):
		wrong.append("life_begin does not name the being")
	if int(enter.get("floor", -9)) != 0 or String(enter.get("name", "")) == "":
		wrong.append("floor_enter lacks the floor or its name")
	if not (enter.has("load_ms") and enter.get("files") is Array) or float(enter.get("build_ms", -1.0)) < float(enter.get("load_ms", 0.0)):
		wrong.append("floor_enter does not say how long the floor took to read and to build")
	if not life_begin.is_empty() and not _of(events, "launch").is_empty() and not _of(events, "launch")[0].has("save"):
		wrong.append("launch does not say how the save was found")
	if String(hit.get("by", "")) != foe_name or float(hit.get("amount", 0.0)) <= 0.0 or float(hit.get("amount", 0.0)) > 10.0 or int(hit.get("floor", -9)) != 0:
		wrong.append("hit_taken does not say who, how much or where")
	for e in _of(events, "hit_taken"):
		if float(e.get("amount", 0.0)) > most + 0.5:
			wrong.append("a blow is written as %.0f, more than the %.0f the hero had" % [float(e.get("amount", 0.0)), most])
			break
	if not (flag.has("floor") and flag.has("hp") and flag.has("x") and flag.has("z") and flag.has("png")) or String(flag.get("note", "")) != "self-test":
		wrong.append("flag lacks a field")
	if String(death.get("killer", "")) == "" or int(death.get("floor", -9)) != 0 or not death.has("lived_s"):
		wrong.append("death does not say who, where or after how long")
	for e in events:
		if not e.is_empty() and (not e.has("t") or float(e["t"]) < 0.0):
			wrong.append("a line has no time")
			break
	_ok(bot, "fields", wrong.is_empty(), "hit by %s for %.1f on floor %d; death by '%s' on floor %d%s" % [
		String(hit.get("by", "?")), float(hit.get("amount", 0.0)), int(hit.get("floor", -9)), String(death.get("killer", "?")), int(death.get("floor", -9)),
		"" if wrong.is_empty() else " (" + ", ".join(wrong) + ")"])
	# what the death line says of the death itself: how, whether the Emberbrand was carried, which kind of foe, and
	# whether it was a Chaos Lord (the foe of this life was an ordinary one until the blow)
	var death_wrong := PackedStringArray()
	if death.is_empty():
		death_wrong.append("no death line")
	if String(death.get("cause", "")) != "wounds":
		death_wrong.append("cause %s, not wounds" % str(death.get("cause", "absent")))
	if death.get("had_weapon") != true:
		death_wrong.append("had_weapon %s, not true" % str(death.get("had_weapon", "absent")))
	if String(death.get("killer_type", "?")) != foe_type:
		death_wrong.append("killer_type %s, not %s" % [str(death.get("killer_type", "absent")), foe_type])
	if death.get("lord") != false:
		death_wrong.append("lord %s, not false" % str(death.get("lord", "absent")))
	_ok(bot, "death_fields", death_wrong.is_empty(), "the life ended by a %s on floor %d: %s" % [foe_type,
		int(death.get("floor", -9)), "cause, had_weapon, killer_type and lord as they were" if death_wrong.is_empty()
			else ", ".join(death_wrong)])
	# one version: the project's own is what the launch line says and what the title screen shows
	var project_v := String(ProjectSettings.get_setting("application/config/version", ""))
	var logged_v := String(_of(events, "launch")[0].get("version", "")) if not _of(events, "launch").is_empty() else ""
	main.show_title()
	await bot._frames(3)
	var shown_v := ""
	for l in main.get_tree().root.find_children("*", "Label", true, false):
		var words := String((l as Label).text)
		if words.contains("made with Meshy") and words.contains(" v"):
			shown_v = words.substr(words.rfind(" v") + 2).strip_edges()
	_ok(bot, "version", project_v != "" and logged_v == project_v and shown_v == project_v,
		"the project is version %s; the launch line says %s; the title screen shows %s" % [project_v, logged_v, shown_v if shown_v != "" else "none"])
	await _floor_exit(bot, main)
	await _heal_counted(bot, main)
	await _dive_exit(bot, main)
	await _dive_title(bot, main)
	var gaps := "" if left_out.is_empty() else ", %d left out: %s" % [left_out.size(), "; ".join(PackedStringArray(left_out))]
	bot.say("PLAY TEST all: %d run, %d failed%s -> %s" % [ran, failed, gaps, "ok" if failed == 0 else "FAILED"])
