extends RefCounted
## Self-tests for the balance numbers: each rule that src/core/Tune.gd holds is what the game uses. Each prints one
## "BALANCE TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scene "balancerules" and
## tools/ci/balance_test.sh. No class_name: AutoBot loads it by its path.
##
##   tune_foe   a goblin of floor level 4, at Heat 0 and Chaos 0, has the health, damage, experience and embers that
##              Tune.FOE_SCALE gives it (24 × 1.75 = 42 health, 7 × 1.39 = 9.73 damage)

const Tune := preload("res://src/core/Tune.gd")

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("BALANCE TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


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


# --- 1. a foe's strength by its floor level: Tune.FOE_SCALE, read by Enemy.setup -----------------------------
static func tune_foe(bot) -> void:
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	var level: Dungeon = main.level
	# Heat and Chaos also scale a foe: both are set to 0 for the spawn, and put back after
	var heat_was = Save.settings.get("heat", 0)
	var chaos_was = main.life.get("chaos", 0.0)
	Save.settings["heat"] = 0
	main.life["chaos"] = 0.0
	var heat: int = Save.heat()
	var chaos: float = level.chaos()
	var at: Vector3 = hero.global_position + Vector3(6.0, 0.0, 0.0)
	var gob: Enemy = level.spawn_enemy("goblin", at, {"room": -1, "level": 4})
	Save.settings["heat"] = heat_was
	main.life["chaos"] = chaos_was
	var def: Dictionary = Enemy.TYPES["goblin"]
	# the rule's own numbers, written out: 1 + 0.2 × 3 = 1.6 times the experience, 1 + 0.15 × 3 = 1.45 times the
	# embers
	var want_xp: float = float(def["xp"]) * 1.6
	var want_embers: int = int(round(float(def["embers"]) * 1.45))
	var good: bool = heat == 0 and chaos == 0.0 and absf(gob.max_hp - 42.0) < 0.01
	good = good and absf(gob.base_dmg - 9.73) < 0.01 and absf(gob.xp - want_xp) < 0.01 and gob.ember_drop == want_embers
	_ok(bot, "tune_foe", good, ("a goblin of floor level 4 at Heat %d and Chaos %.1f: health %.2f (42), damage %.2f"
		+ " (9.73), xp %.2f (%.2f), embers %d (%d); Tune.FOE_SCALE %s") % [heat, chaos, gob.max_hp, gob.base_dmg,
			gob.xp, want_xp, gob.ember_drop, want_embers, str(Tune.FOE_SCALE)])
	level.enemies.erase(gob)
	gob.queue_free()


static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	var tests := {"tune_foe": tune_foe}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	bot.say("BALANCE TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
