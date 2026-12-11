extends Node
## The play log: what happened while someone played, one JSON line an event, so that a session can be read back
## afterwards without anyone having to describe it. F9 flags a moment: a picture of the screen and a line.
##
## A line is {"t": seconds since launch, "kind": ..., and what belongs to that kind}:
##   launch {version, when, save}  life_begin {being}
##   floor_enter {floor, name, build_ms, load_ms, files}: how long the floor took to appear behind its loading
##       screen (the game stands still for it), how much of that was reading models from disk, and which
##   town_enter {tier, build_ms, load_ms, files}    dive_enter {depth, biome, build_ms, load_ms, files}
##   title_enter    lab_enter: the title screen was shown, or the Rig Lab or the Effects Lab was opened; neither
##       is play, so the time from here on is not the last place's
##   companion_wake {being, load_ms, files}: Chaos chosen at the Ordeal Board; the second hero is read then
##   model_read {file, ms, floor}: a model read from disk in the middle of play (a hitch), with its name;
##       a place reads what it can need later before it is shown, so there should be none. Only play counts
##       (a floor, the town, the Dive, the moments after the hero falls included): the title and the labs read
##       what they show, and that is not written
##   save_trouble: the saved world, two ways. At launch {status, kept}: it could not be read as it should
##       (status restored, unreadable, stranded or from_launch: see Save.load_status; kept is the damaged file
##       set aside, or ""). Or {status: "not_written", step}: a step of a save failed (Save._write_failed), each
##       step written once until a save goes through cleanly, however often it fails again
##   hit_taken {by, amount, floor, who, dot}: dot (true, else absent) says it was damage over time (a burn, a
##       poison, a bleed, a shock's tick), not a blow
##   death {killer, floor, lived_s, who, cause, had_weapon, killer_type, lord}: cause as the Memorial has it
##       (wounds, spikes, fell, ...); killer_type the killing foe's kind (Enemy.type_id), "" when no foe killed;
##       lord true when that foe was a Chaos Lord before the blow
##   boss_dead {boss}              stall {ms, floor}              flag {floor, hp, x, z, png, note}
##   floor_exit {floor, why, game_s, level_in, level_out, kills, kills_by, elites, dealt, taken, healed, flasks,
##       embers_gained, embers_banked, embers_lost, gear_broke, lords_met, depth (the Dive only)}: once a visit of
##       a floor or a Dive depth,
##       when it ends (Dungeon.close_visit). why: exit (a deeper floor or Dive depth), town, title, death, fell or
##       dive_end; game_s in game seconds (none while a menu pauses the game, less in slow motion); the party's
##       tally over the visit:
##         kills: every foe that died there, whoever ended it (kills_by {type_id: n}, elites those with an affix)
##         dealt: the health foes lost to the heroes: blows, arts and the damage over time the heroes laid
##         taken: the health the heroes lost (a killing blow for what was left)
##         healed: health put back: every heal (a flask and its mending, a mending zone, lifesteal), a rest at a
##           well, and a level gained (beyond what the new maximum grew by)
##         flasks drunk; embers picked up, banked at a well, and lost with a life (lost counts what a dead life
##           carried, though a killer, a lord or a pit may hold it to be won back, then counted again as picked
##           up); gear_broke the armour pieces that broke (a list of slots); lords_met the Chaos Lords waiting there
##       Amounts are whole numbers; level_in and level_out are the life's level. In the Dive, floor is -1 and depth
##       says which; a depth's line is written when the Dive ends, its embers banked and lost being its own share
##       of what the Dive kept (all lost when the Dive is left for the title). A visit cut off by quitting the game
##       writes none (in the Dive, none of its depths')
##   gear_break {slot, form, floor}    spend {what, cost, bank_after, next_chaos}: embers spent from the bank (what:
##       stars, apothecary, forge or other)    lord_crowned {type, affix, floor, embers}    rest {floor}
##   first_draw {after, frame_ms, next_ms, floor, flag}: the two frames after a line of BUILT (named in after), in
##       whole milliseconds of real time: the frame the place was built in (or the companion woken) and the one
##       after it. floor is the floor when it is written. flag (true, else absent) says a flag's picture was saved
##       in one of the two, and its time is in them. Under a software renderer (tools/ci/playlog_test.sh picture)
##       floor 0 took frame_ms 1402 and next_ms 5600: the first drawing fell into the frame after the build. On a
##       real graphics card, where it falls is not known
##   quit
## A stall is one frame longer than STALL_MS in real time. The two frames after a line of BUILT (the frame in which
## the game builds a place or wakes the companion, and the one after it) are its own work behind a loading screen
## or at a menu: they are not stalls, and first_draw says how long they took. Nor is the frame in which a flag
## saves its picture a stall; outside those two frames it is written nowhere.
## Floor -1 is the town. The file is user://ashroot_playlog.jsonl and grows by about 100 KB an hour of play;
## each line is added at the end of the file as it is then, so two games writing at once both keep their lines.
## The pictures go to user://flags/. tools/playlog_report.py turns the file into a short report.
## The self-tests are in src/core/PlayLogRules.gd (AutoBot's scene "playlog").

const PATH := "user://ashroot_playlog.jsonl"
const TEST_PATH := "user://ashroot_playlog_test.jsonl"      # a self-test writes here, and starts it empty
const FLAGS := "user://flags"
const TEST_FLAGS := "user://flags_test"
const STALL_MS := 250.0          # one frame longer than this, in real time, is written down as a stall
## The lines written in the very frame a place was built in (or the companion woken): neither that frame nor the
## next is a stall. Both are written as one first_draw line (see the list of lines above).
const BUILT := ["floor_enter", "town_enter", "dive_enter", "lab_enter", "companion_wake"]

var path := PATH
var flags_dir := FLAGS
var _file: FileAccess
var _launch_ms := 0
var _last_ms := -1
var _unwatched := 0              # frames not taken for stalls; the two after a line of BUILT are measured for first_draw
var _drawing_after := ""         # the line of BUILT whose two frames are being measured for first_draw, or ""
var _drawing_ms: Array[int] = [] # those frames measured so far
var _drawing_flag := false       # a flag's picture was saved in one of those frames (its time is in them)
var _flagged := false            # a flag's picture was saved since the last frame was measured


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # menus pause the tree; a flag or a stall still counts there
	_launch_ms = Time.get_ticks_msec()
	if G.autotest:
		path = TEST_PATH
		flags_dir = TEST_FLAGS
		_file = FileAccess.open(path, FileAccess.WRITE)
	elif FileAccess.file_exists(path):
		_file = FileAccess.open(path, FileAccess.READ_WRITE)
		# a session cut off in the middle of its last line: end that line, or this launch's would be glued to it
		if _file != null and _file.get_length() > 0:
			_file.seek(_file.get_length() - 1)
			if _file.get_8() != 10:
				_file.store_8(10)
	else:
		_file = FileAccess.open(path, FileAccess.WRITE)
	event("launch", {"version": String(ProjectSettings.get_setting("application/config/version", "")),
		"when": Time.get_datetime_string_from_system(), "save": String(Save.load_status)})


func _exit_tree() -> void:
	event("quit")
	_file = null


## Write one line. It is on disk when this returns, so a crash right after loses nothing.
## True when it was written; false when the log could not be opened or written to.
func event(kind: String, data: Dictionary = {}) -> bool:
	if kind in BUILT:
		_unwatched = 2          # this frame was spent building, and the next is the first after it: first_draw
		_drawing_after = kind          # a place built again before both have passed: they are the later one's
		_drawing_ms.clear()
		_drawing_flag = false
	if _file == null:
		return false
	var line := {"t": snappedf(float(Time.get_ticks_msec() - _launch_ms) / 1000.0, 0.01), "kind": kind}
	line.merge(data)
	var text: String = JSON.stringify(line, "", false)          # keys as given: the time and the kind first
	_file.seek_end()          # the end as it is now: another game may have added lines since this one's last
	var before: int = _file.get_length()
	var stored: bool = _file.store_line(text)
	_file.flush()
	# store_line only says the line went into the file's buffer, and flush says nothing: on a full disk the line is
	# lost there. It was written when the file grew by it
	return stored and _file.get_length() >= before + text.to_utf8_buffer().size() + 1


## Flag this moment: save a picture of the screen and write down where the hero stands.
## Returns the picture's path, or "" when there is no renderer to take one from.
func flag(note: String = "") -> String:
	_unwatched = maxi(_unwatched, 1)          # the frame the picture is saved in is the game's own work, not a stall
	_flagged = true          # and if it is one of the two frames of a first_draw, that line says so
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
	var written: bool = event("flag", d)
	if main != null and main.has_method("toast"):
		if written:
			main.toast("Moment flagged. It is in the play log.", G.C_TEAL, 2.5)
		elif png != "":
			main.toast("The play log cannot be written to, so only the picture of this moment was kept.", G.C_BONE, 4.0)
		else:
			main.toast("The play log cannot be written to, so this moment was not kept.", G.C_BONE, 4.0)
	return png


## From the pause menu: the picture shows the game, sharp. The game stays paused and the menus are hidden while
## it is taken, and the pause blur is dropped at once (left to ease out, it would still be strong in the picture).
## Then the menus come back and the menu it was asked from closes, as its button says.
func flag_from_menu(menu) -> void:
	var main = G.main
	main.modal_root.visible = false
	main.post.drop("blur")
	await get_tree().process_frame          # drawn once without the menus and the blur, then taken
	await get_tree().process_frame
	flag()
	main.modal_root.visible = true
	if is_instance_valid(menu):
		menu.close()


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
	# who or what is to blame, in the words the death screen uses (Actor.blame): the foe, your own spark, the status
	# and who laid it, the ground, a keg, a spike trap
	var by: String = _name_of(source)
	if actor != null and is_instance_valid(actor) and actor is Actor:
		by = String(actor.blame(source, actor.last_hit_opts))
	# whether a foe was behind it, whatever the words: the report counts the damage that had none
	var d := {"by": by, "foe": Actor.is_foe(source), "amount": snappedf(lost, 0.1), "floor": current_floor(),
		"who": who}
	if actor != null and is_instance_valid(actor) and actor is Hero and actor.dot_hit:
		d["dot"] = true          # a tick of damage over time, not a blow
	event("hit_taken", d)


## One frame took this long in real time. A frame the game spent on its own work (a place built and first drawn,
## the companion woken, a flag's picture saved: see _unwatched) is not a stall. The two after a line of BUILT are
## written together as first_draw when the second has passed (with flag when a picture was saved in them); a
## flag's frame outside them is written nowhere.
func frame_took(ms: float) -> void:
	var flagged := _flagged
	_flagged = false
	if _unwatched > 0:
		_unwatched -= 1
		if _drawing_after != "":
			_drawing_ms.append(int(ms))
			_drawing_flag = _drawing_flag or flagged
			if _drawing_ms.size() == 2:
				var d := {"after": _drawing_after, "frame_ms": _drawing_ms[0], "next_ms": _drawing_ms[1], "floor": current_floor()}
				if _drawing_flag:
					d["flag"] = true          # F9 pressed as the place appeared: the picture's time is in these frames
				event("first_draw", d)
				_drawing_after = ""
				_drawing_ms.clear()
				_drawing_flag = false
		return
	if ms > STALL_MS:
		event("stall", {"ms": int(ms), "floor": current_floor()})


## The floor the game is on now: 0 is the first, -1 is the town or no place at all.
func current_floor() -> int:
	var main = G.main
	if main == null or main.level == null or not is_instance_valid(main.level) or not (main.level is Dungeon):
		return -1
	return int((main.level as Dungeon).floor_index)


## On a floor, in the town or in the Dive (the Dive's depths are floors too), whatever becomes of the hero there.
func _in_a_place() -> bool:
	var main = G.main
	if main == null or main.level == null or not is_instance_valid(main.level):
		return false
	return main.level is Dungeon or main.level is Hub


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
	# a model read from disk in the middle of play: the hitch gets a name. Play is a place (a floor, the town, the
	# Dive), with or without a living hero; the title and the labs read what they show, and those reads are let go
	# unwritten
	if not Assets.reads.is_empty():
		if _in_a_place():
			for r in Assets.reads:
				event("model_read", {"file": String(r["file"]), "ms": int(r["ms"]), "floor": current_floor()})
		Assets.reads.clear()


func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("flag"):
		flag()
		get_viewport().set_input_as_handled()
