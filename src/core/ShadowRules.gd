class_name ShadowRules
extends RefCounted
## Self-tests for what casts shadows: Level.shadow_plan and the four places that read it (the sun, the lamps of
## Level.add_light and Hub._lamp, the hero's lantern). Each prints one "SHADOW TEST <name>: ... -> ok" line (or
## FAILED); see AutoBot's scene "shadowrules". They read the lights and draw nothing, so they need no renderer.
## The load probe (PerfProbe) says when shadows cost too much. These say when one is missing or one too many.

const KINDS := ["off", "dual", "cube"]          # cheapest first
const NAMES := ["Low", "Medium", "High"]
## The tests all() runs: plans, kinds, the town and a floor at each of the three settings, the grown town. A test
## that stops with an error prints no line, so "all" says ok only when every one of them printed its own.
const TESTS := 9
## The least reach of the sun's shadow wherever it casts one, in metres: the 30 m of the plan of 29 November
## 2026 (docs/plans_2026-11-29/2_continuation_plan.txt). The stills showed no loss at 30 m; nothing shorter was
## ever looked at, and a shadow that ends a few metres from the camera would pass every other test.
const LEAST_REACH := 30.0

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("SHADOW TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


static func _is_kind(light: OmniLight3D, kind: String) -> bool:
	if kind == "off":
		return not light.shadow_enabled
	var mode := OmniLight3D.SHADOW_CUBE if kind == "cube" else OmniLight3D.SHADOW_DUAL_PARABOLOID
	return light.shadow_enabled and light.omni_shadow_mode == mode


## The plans themselves: well formed, Low casts nothing, no setting casts less than the one below it, High casts
## the sun's, the lantern's and the lamps' shadows, and the sun's reaches at least LEAST_REACH wherever it casts.
static func plans(bot) -> void:
	var notes := PackedStringArray()
	var wrong := PackedStringArray()
	var before: Dictionary = {}
	for q in 3:
		var p: Dictionary = Level.shadow_plan(q)
		var passes := int(p.get("sun_passes", -1))
		var reach := float(p.get("sun_reach", 0.0))
		var lantern := String(p.get("lantern", "?"))
		var lamps := String(p.get("lamps", "?"))
		if not [0, 2, 4].has(passes) or reach <= 0.0 or not KINDS.has(lantern) or not KINDS.has(lamps):
			wrong.append("%s is not a plan" % NAMES[q])
		elif q == 0 and (passes != 0 or lantern != "off" or lamps != "off"):
			wrong.append("Low casts a shadow")
		elif q > 0 and (passes < int(before["sun_passes"]) or KINDS.find(lantern) < KINDS.find(String(before["lantern"]))
				or KINDS.find(lamps) < KINDS.find(String(before["lamps"]))):
			wrong.append("%s casts less than %s" % [NAMES[q], NAMES[q - 1]])
		elif q == 2 and (passes == 0 or lantern == "off" or lamps == "off"):
			wrong.append("High does not cast the sun's, the lantern's and the lamps' shadows")
		if passes > 0 and reach < LEAST_REACH:
			wrong.append("%s's sun shadow reaches %.1f m, less than %d" % [NAMES[q], reach, int(LEAST_REACH)])
		notes.append("%s: sun in %d passes to %d m, lantern %s, lamps %s" % [NAMES[q], passes, int(reach), lantern, lamps])
		before = p
	if Level.shadow_plan(-5) != Level.shadow_plan(0) or Level.shadow_plan(9) != Level.shadow_plan(2):
		wrong.append("a setting outside 0 to 2 is not held to Low or High")
	_ok(bot, "plans", wrong.is_empty(), "; ".join(notes) + ("" if wrong.is_empty() else " (" + ", ".join(wrong) + ")"))


## A lamp given each kind of shadow in turn.
static func kinds(bot) -> void:
	var l := OmniLight3D.new()
	var wrong := PackedStringArray()
	for kind in ["off", "dual", "cube", "off"]:
		Level.apply_omni_shadow(l, kind)
		if not _is_kind(l, kind):
			wrong.append(kind)
	l.free()
	_ok(bot, "kinds", wrong.is_empty(), "off casts nothing, dual is two half-spheres, cube is six sides, and off again turns it off"
		+ ("" if wrong.is_empty() else " (wrong: " + ", ".join(wrong) + ")"))


## One place at one setting: the sun, every hero's lantern and the lamps do what the plan says, and no more.
static func place(bot, where: String, q: int) -> void:
	var level: Level = bot.main.level
	var plan: Dictionary = Level.shadow_plan(q)
	var wrong := PackedStringArray()
	# the sun, and no other light from the sky
	var passes := int(plan["sun_passes"])
	var sun: DirectionalLight3D = level.sun
	if sun.shadow_enabled != (passes > 0):
		wrong.append("the sun casts a shadow" if sun.shadow_enabled else "the sun casts no shadow")
	elif passes > 0:
		var mode := DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if passes >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if sun.directional_shadow_mode != mode:
			wrong.append("the sun's shadow is not drawn in %d passes" % passes)
		if not is_equal_approx(sun.directional_shadow_max_distance, float(plan["sun_reach"])):
			wrong.append("the sun's shadow reaches %d m, not %d" % [int(sun.directional_shadow_max_distance), int(plan["sun_reach"])])
	for d in level.find_children("*", "DirectionalLight3D", true, false):
		if d != sun and (d as DirectionalLight3D).shadow_enabled:
			wrong.append("a second light from the sky casts a shadow")
	# spot lights (a floor's shaft of light where you land) cast no shadow at any setting
	var spots: Array = level.find_children("*", "SpotLight3D", true, false)
	for s in spots:
		if (s as SpotLight3D).shadow_enabled:
			wrong.append("a spot light casts a shadow")
	# every hero's lantern
	var lanterns: Array = []
	for h in level.heroes:
		var lantern: OmniLight3D = (h as Hero).lantern
		lanterns.append(lantern)
		if not _is_kind(lantern, String(plan["lantern"])):
			wrong.append("a lantern's shadow is not '%s'" % plan["lantern"])
	if lanterns.is_empty():
		wrong.append("no hero in the place")
	# the lamps: only the ones that ask cast one, and in the plan's kind
	var casting := 0
	for o in level.find_children("*", "OmniLight3D", true, false):
		if lanterns.has(o) or not (o as OmniLight3D).shadow_enabled:
			continue
		casting += 1
		if not _is_kind(o, String(plan["lamps"])):
			wrong.append("a lamp's shadow is not '%s'" % plan["lamps"])
	var asking := 0
	if level is Hub:
		asking = 2 + (1 if (level as Hub).tier >= 3 else 0)      # the first two street lamps, and the lantern tower once it is lit
	var want := 0 if String(plan["lamps"]) == "off" else asking
	if casting != want:
		wrong.append("%d lamps cast a shadow, not %d" % [casting, want])
	_ok(bot, "%s_%s" % [where, NAMES[q].to_lower()], wrong.is_empty(),
		"sun %s, %d lantern(s) %s, %d of the %d lamps that ask cast one%s%s" % [
			"in %d passes to %d m" % [passes, int(plan["sun_reach"])] if passes > 0 else "off", lanterns.size(), plan["lantern"],
			casting, asking, "" if spots.is_empty() else ", %d spot light(s) casting none" % spots.size(),
			"" if wrong.is_empty() else " (" + ", ".join(wrong) + ")"])


## The plans, a lamp of each kind, the town and a floor at Low, Medium and High, then the grown town at High.
static func all(bot) -> void:
	failed = 0
	ran = 0
	var keep: int = int(Save.settings.get("quality", 2))
	plans(bot)
	kinds(bot)
	for q in 3:
		Save.settings["quality"] = q
		await bot.main.enter_hub(false)
		await bot._frames(6)
		place(bot, "town", q)
		await bot.main.enter_floor(maxi(bot.scene_floor, 1))
		await bot._frames(6)
		place(bot, "floor", q)
	# the town fully grown: the lantern tower is lit by then, and it asks for a shadow too. A self-test
	# starts from a new world, so without this the costliest lamp in the game would never be looked at.
	var tier_before: int = int(Save.world.get("hub_tier", 0))
	Save.settings["quality"] = 2
	Save.world["hub_tier"] = PerfProbe.TOWN_TIER
	await bot.main.enter_hub(false)
	await bot._frames(6)
	place(bot, "town_grown", 2)
	Save.world["hub_tier"] = tier_before
	Save.settings["quality"] = keep
	bot.say("SHADOW TEST all: %d of %d run, %d failed%s -> %s" % [ran, TESTS, failed,
		"" if ran == TESTS else " (%d gave no line)" % (TESTS - ran), "ok" if failed == 0 and ran == TESTS else "FAILED"])
