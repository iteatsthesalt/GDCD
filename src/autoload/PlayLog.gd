extends Node
## The play log: what happened while someone played, one JSON line an event, so that a session can be read back
## afterwards without anyone having to describe it. F9 flags a moment: a picture of the screen and a line.
##
## A line is {"t": seconds since launch, "kind": ..., and what belongs to that kind}:
##   launch {version, when, save}  life_begin {being}
##   floor_enter {floor, name, build_ms, load_ms, files}: how long the floor took to appear behind its loading
##       screen (the game stands still for it), how much of that was reading models from disk, and which
##   town_enter {tier, build_ms, load_ms, files}    dive_enter {depth, biome, build_ms, load_ms, files}
##   companion_wake {being, load_ms, files}: Chaos chosen at the Ordeal Board; the second hero is read then
##   model_read {file, ms, floor}: a model read from disk in the middle of play (a hitch), with its name;
##       a place reads what it can need later before it is shown, so there should be none
##   save_trouble {status, kept}: the saved world could not be read at launch (see Save.load_status)
##   hit_taken {by, amount, floor, who}                           death {killer, floor, lived_s, who}
##   boss_dead {boss}              stall {ms, floor}              flag {floor, hp, x, z, png, note}
##   quit
## Floor -1 is the town. The file is user://ashroot_playlog.jsonl and grows by about 100 KB an hour of play;
## the pictures go to user://flags/. tools/playlog_report.py turns the file into a short report.
## The self-tests are in src/core/PlayLogRules.gd (AutoBot's scene "playlog").

const PATH := "user://ashroot_playlog.jsonl"
const TEST_PATH := "user://ashroot_playlog_test.jsonl"      # a self-test writes here, and starts it empty
const FLAGS := "user://flags"
const TEST_FLAGS := "user://flags_test"
const STALL_MS := 250.0          # one frame longer than this, in real time, is written down as a stall

var path := PATH
var flags_dir := FLAGS
var _file: FileAccess
var _launch_ms := 0
var _last_ms := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # menus pause the tree; a flag or a stall still counts there
	_launch_ms = Time.get_ticks_msec()
	if G.autotest:
		path = TEST_PATH
		flags_dir = TEST_FLAGS
		_file = FileAccess.open(path, FileAccess.WRITE)
	elif FileAccess.file_exists(path):
		_file = FileAccess.open(path, FileAccess.READ_WRITE)
		if _file != null:
			_file.seek_end()
	else:
		_file = FileAccess.open(path, FileAccess.WRITE)
	event("launch", {"version": String(ProjectSettings.get_setting("application/config/version", "")),
		"when": Time.get_datetime_string_from_system(), "save": String(Save.load_status)})


func _exit_tree() -> void:
	event("quit")
	_file = null


## Write one line. It is on disk when this returns, so a crash right after loses nothing.
func event(kind: String, data: Dictionary = {}) -> void:
	if _file == null:
		return
	var line := {"t": snappedf(float(Time.get_ticks_msec() - _launch_ms) / 1000.0, 0.01), "kind": kind}
	line.merge(data)
	_file.store_line(JSON.stringify(line, "", false))          # keys as given: the time and the kind first
	_file.flush()


## Flag this moment: save a picture of the screen and write down where the hero stands.
## Returns the picture's path, or "" when there is no renderer to take one from.
func flag(note: String = "") -> String:
	var png := ""
	if DisplayServer.get_name() != "headless":
		var img: Image = get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			DirAccess.make_dir_recursive_absolute(flags_dir)
			var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
			png = "%s/%s.png" % [flags_dir, stamp]
			var n := 2
			while FileAccess.file_exists(png):
				png = "%s/%s_%d.png" % [flags_dir, stamp, n]
				n += 1
			if img.save_png(png) != OK:
				png = ""
	var d := {"floor": current_floor(), "hp": -1.0, "x": 0.0, "z": 0.0, "png": png}
	var main = G.main
	if main != null and main.hero != null and is_instance_valid(main.hero):
		d["hp"] = snappedf(float(main.hero.hp), 0.1)
		d["x"] = snappedf(float(main.hero.global_position.x), 0.1)
		d["z"] = snappedf(float(main.hero.global_position.z), 0.1)
	if note != "":
		d["note"] = note
	event("flag", d)
	if main != null and main.has_method("toast"):
		main.toast("Moment flagged. It is in the play log.", G.C_TEAL, 2.5)
	return png


## From a menu: let the menu close and the game be drawn again first, so that the picture shows the game.
func flag_soon() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	flag()


## The hero's "damaged" signal ends here. The game also reports blows that did nothing (while the hero falls
## into a floor, or behind a ward): those are not damage taken and are not written.
## The amount written is the health actually lost: a killing blow counts for what the hero had left, not for
## all it could have done.
func hero_hit(actor, amount, source) -> void:
	var lost: float = float(amount)
	var who := ""
	if actor != null and is_instance_valid(actor):
		who = String(actor.display_name)
		lost += minf(float(actor.hp), 0.0)          # the signal comes after the blow: health below zero is overkill
	if lost <= 0.0:
		return
	event("hit_taken", {"by": _name_of(source), "amount": snappedf(lost, 0.1), "floor": current_floor(), "who": who})


## One frame took this long in real time.
func frame_took(ms: float) -> void:
	if ms > STALL_MS:
		event("stall", {"ms": int(ms), "floor": current_floor()})


## The floor the game is on now: 0 is the first, -1 is the town or no place at all.
func current_floor() -> int:
	var main = G.main
	if main == null or main.level == null or not is_instance_valid(main.level) or not (main.level is Dungeon):
		return -1
	return int((main.level as Dungeon).floor_index)


func _name_of(source) -> String:
	if typeof(source) != TYPE_OBJECT:
		return "the world" if source == null else str(source)
	if not is_instance_valid(source):
		return "the world"
	if source is Actor:
		return String(source.display_name)
	if source is Node:
		return String(source.name)
	return str(source)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if _last_ms >= 0:
		frame_took(float(now - _last_ms))
	_last_ms = now
	# a model read from disk in the middle of play: the hitch gets a name
	if not Assets.reads.is_empty():
		for r in Assets.reads:
			event("model_read", {"file": String(r["file"]), "ms": int(r["ms"]), "floor": current_floor()})
		Assets.reads.clear()


func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("flag"):
		flag()
		get_viewport().set_input_as_handled()
