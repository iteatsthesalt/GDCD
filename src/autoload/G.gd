extends Node
## Global constants, input map, shared references and small helpers.

## The game's version: the project's own (Project Settings, Application, Config), so there is one place to change it.
var VERSION: String = String(ProjectSettings.get_setting("application/config/version", "?"))
const TILE := 4.0  # metres per dungeon cell (the Meshy modular kit is built on 4 m modules)

enum Mode { NORMAL, CHAOS }

# --- colours used across UI and VFX -------------------------------------------------------------
const C_EMBER := Color(1.0, 0.55, 0.15)
const C_EMBER_HOT := Color(1.0, 0.85, 0.45)
const C_TEAL := Color(0.2, 0.95, 0.85)
const C_CRIMSON := Color(0.95, 0.15, 0.2)
const C_VIOLET := Color(0.75, 0.4, 1.0)
const C_BONE := Color(0.93, 0.89, 0.8)
const C_INK := Color(0.035, 0.035, 0.05)
const C_PANEL := Color(0.07, 0.07, 0.1, 0.92)
const C_DIM := Color(0.62, 0.6, 0.58)

# --- beings (playable characters). All are available from the start. ----------------------------
const BEINGS := {
	# His body is one of the owner's own knights (the Claude Knight, tools/build_hero.py), shown 1.85 m tall
	# as the Knight has always been. He is in plate of his own: see GearRig.
	"knight": {
		"title": "The Ashen Knight", "name": "Aldric", "kind": "Human", "model": "user_claude_hero", "height": 1.85,
		"hp": 130.0, "stamina": 100.0, "dmg": 18.7, "speed": 5.4, "crit": 0.05, "color": Color(1.0, 0.6, 0.25),
		"blurb": "Steel, patience and a heavy arm. Hits hard, shrugs off blows, tires slowly.",
		"special": "Cleaving Arc", "special_desc": "Heavy attack sweeps a wide arc and staggers.",
	},
	"nightfox": {
		"title": "The Nightfox", "name": "Sable", "kind": "Beast", "model": "nightfox",
		"hp": 100.0, "stamina": 135.0, "dmg": 13.75, "speed": 6.9, "crit": 0.18, "color": Color(0.7, 0.45, 1.0),
		"blurb": "Fast, fragile and vicious. Dodges further, strikes twice, crits often.",
		"special": "Pounce", "special_desc": "Heavy attack lunges through enemies, striking all in the path.",
	},
	"unwritten": {
		"title": "The Unwritten", "name": "Nil", "kind": "Hybrid", "model": "unwritten",
		"hp": 105.0, "stamina": 115.0, "dmg": 15.4, "speed": 6.0, "crit": 0.08, "color": Color(0.25, 0.95, 0.8),
		"blurb": "A body the network left unfinished. Embers cling to it; spores answer it.",
		"special": "Spore Burst", "special_desc": "Heavy attack bursts spores all around, weakening what it touches.",
	},
}
const BEING_ORDER := ["knight", "nightfox", "unwritten"]

# --- floors of the persistent world -------------------------------------------------------------
const FLOORS := [
	{"name": "The Fall", "biome": "mine", "rooms": Vector2i(3, 2), "boss": "warden", "level": 1},
	{"name": "Gloomvein Mines", "biome": "mine", "rooms": Vector2i(4, 3), "boss": "", "level": 2},
	{"name": "Crimson Ossuary", "biome": "cata", "rooms": Vector2i(4, 3), "boss": "", "level": 4},
	{"name": "The Red Nave", "biome": "cata", "rooms": Vector2i(4, 3), "boss": "priest", "level": 6},
	{"name": "The Rootdeep", "biome": "root", "rooms": Vector2i(4, 4), "boss": "", "level": 8},
	{"name": "The Root Throne", "biome": "root", "rooms": Vector2i(3, 2), "boss": "ascended", "level": 10},
]

var main: Node = null            # src/core/Main.gd instance
var player: Node3D = null        # currently controlled actor
var rng := RandomNumberGenerator.new()
var time_scale_tween: Tween
var autotest := false
var time_fx := true              # hit-stop and held slow motion at all; off in self-test (a test may turn it on)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	_setup_input()
	autotest = "--autotest" in OS.get_cmdline_user_args()
	time_fx = not autotest


func _setup_input() -> void:
	var defs := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"attack": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE], "interact": [KEY_E],
		"flask": [KEY_Q], "art": [KEY_R, KEY_V], "swap": [KEY_TAB], "pause": [KEY_ESCAPE, KEY_P], "sprint": [KEY_SHIFT],
		"ui_stars": [KEY_C], "lock": [KEY_F, KEY_L],
		"flag": [KEY_F9],          # flag this moment in the play log (PlayLog)
	}
	for action in defs:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for key in defs[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	_add_mouse("attack", MOUSE_BUTTON_LEFT)
	_add_mouse("heavy", MOUSE_BUTTON_RIGHT)
	_add_mouse("lock", MOUSE_BUTTON_MIDDLE)
	_add_joy_button("lock", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button("attack", JOY_BUTTON_X)
	_add_joy_button("heavy", JOY_BUTTON_Y)
	_add_joy_button("dodge", JOY_BUTTON_B)
	_add_joy_button("interact", JOY_BUTTON_A)
	_add_joy_button("flask", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_axis("art", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_button("swap", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("pause", JOY_BUTTON_START)
	_add_joy_button("ui_stars", JOY_BUTTON_BACK)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _add_mouse(action: String, button: MouseButton) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


## Device -1 means "any controller" (what the editor's Input Map writes by default). Without it
## only controller 0 would be read, and on many PCs slot 0 is some other device.
## Key and mouse bindings keep the engine's own default device, which is right in every version.
const ANY_PAD := -1


func _add_joy_button(action: String, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device = ANY_PAD
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_joy_axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = ANY_PAD
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


# --- helpers ------------------------------------------------------------------------------------
func chance(p: float) -> bool:
	return rng.randf() < p


func pick(arr: Array):
	return arr[rng.randi() % arr.size()] if arr.size() > 0 else null


func roman(n: int) -> String:
	var vals := [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms := ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var out := ""
	var v: int = max(n, 1)
	for i in vals.size():
		while v >= vals[i]:
			out += syms[i]
			v -= vals[i]
	return out


func fmt_time(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
	return "%dm %02ds" % [s / 60, s % 60]


func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func hitstop(duration: float = 0.06, scale: float = 0.05) -> void:
	## Brief slow-motion punch on heavy hits.
	if not time_fx:
		return
	if time_scale_tween and time_scale_tween.is_valid() and time_scale_tween.has_meta("held"):
		return          # a held slow motion (a boss's death) outlasts the blow that brought it
	if time_scale_tween and time_scale_tween.is_valid():
		time_scale_tween.kill()
	Engine.time_scale = scale
	time_scale_tween = create_tween()
	time_scale_tween.set_ignore_time_scale(true)
	time_scale_tween.tween_interval(duration)
	time_scale_tween.tween_callback(func(): Engine.time_scale = 1.0)


func slowmo(scale: float = 0.3, duration: float = 0.5) -> void:
	## A longer stretch of slow motion that eases back to full speed (perfect dodges, killing blows).
	if not time_fx:
		return
	if time_scale_tween and time_scale_tween.is_valid() and time_scale_tween.has_meta("held"):
		return          # a held slow motion (a boss's death) outlasts the finisher of the blow that brought it
	if time_scale_tween and time_scale_tween.is_valid():
		time_scale_tween.kill()
	Engine.time_scale = clampf(scale, 0.05, 1.0)
	time_scale_tween = create_tween()
	time_scale_tween.set_ignore_time_scale(true)
	time_scale_tween.tween_interval(duration)
	time_scale_tween.tween_method(func(v: float): Engine.time_scale = v, Engine.time_scale, 1.0, 0.18)


func hold_slowmo(scale: float, secs: float) -> void:
	## Slow motion that holds: the time scale stays at `scale` for `secs` of real time whatever hit-stop is asked
	## or slow motion is asked meanwhile (a boss's death, which the killing swing's hit-stop and finisher follow),
	## then full speed at once.
	if time_scale_tween and time_scale_tween.is_valid():
		time_scale_tween.kill()
	Engine.time_scale = scale
	time_scale_tween = create_tween()
	time_scale_tween.set_meta("held", true)          # hitstop and slowmo leave the clock alone while this tween runs
	time_scale_tween.set_ignore_time_scale(true)
	time_scale_tween.tween_interval(secs)
	time_scale_tween.tween_callback(func(): Engine.time_scale = 1.0)


func chaos_lord_name(base: String, seed_value: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var firsts := ["Vor", "Kesh", "Mal", "Ur", "Dra", "Yth", "Gor", "Sil", "Hae", "Nox", "Bael", "Thar", "Ix", "Mor", "Zul"]
	var lasts := ["gath", "rim", "vek", "ane", "oth", "mire", "karn", "ul", "esh", "ador", "ix", "oon", "ael", "usk"]
	var titles := ["the Ember-Fed", "Crowned in Cinders", "the Kindled", "Who Wears Your Ash", "the Gorged",
		"of the Stolen Flame", "the Unbanked", "Lord of the Pit", "the Ash-Drinker", "the Hollow-Heir"]
	return "%s%s, %s %s" % [firsts[r.randi() % firsts.size()], lasts[r.randi() % lasts.size()], base, titles[r.randi() % titles.size()]]
