class_name SaveRules
extends RefCounted
## Self-tests for the saved world (src/autoload/Save.gd): what is written comes back, a save that cannot be read
## is never overwritten, the save before it is restored, and a game started again from a save plays on. Each
## prints one "SAVE TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scene "saverules".
## They work on the self-test's own save file and never touch the real one.

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("SAVE TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## Where two values differ, as text. A number is a number: 3 and 3.0 are the same, which is what a save file
## makes of them. A whole number must come back exactly (a world seed is one); a fraction to within what the
## file keeps of it. Returns "" when they are the same.
static func differ(a, b, at: String = "save") -> String:
	var ta := typeof(a)
	var tb := typeof(b)
	var num_a: bool = ta == TYPE_INT or ta == TYPE_FLOAT
	var num_b: bool = tb == TYPE_INT or tb == TYPE_FLOAT
	if num_a and num_b:
		var whole: bool = float(a) == floorf(float(a))
		var same: bool = float(a) == float(b) if whole else is_equal_approx(float(a), float(b))
		return "" if same else "%s: %s became %s" % [at, str(a), str(b)]
	if ta != tb:
		return "%s: a %s became a %s" % [at, type_string(ta), type_string(tb)]
	if ta == TYPE_DICTIONARY:
		for k in a:
			if not b.has(k):
				return "%s.%s is gone" % [at, str(k)]
			var d := differ(a[k], b[k], "%s.%s" % [at, str(k)])
			if d != "":
				return d
		for k in b:
			if not a.has(k):
				return "%s.%s appeared" % [at, str(k)]
		return ""
	if ta == TYPE_ARRAY:
		if a.size() != b.size():
			return "%s: %d entries became %d" % [at, a.size(), b.size()]
		for i in a.size():
			var d := differ(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s became %s" % [at, str(a), str(b)]


static func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Remove the self-test's save, its backup and every copy set aside, so that each test starts from nothing. The
## empty directories a test puts on those names (to stand for a file another program holds) go too: a run that
## dies between making one and removing it leaves it, and the next run would meet it where it puts a file.
static func _clean() -> void:
	var dir := DirAccess.open("user://")
	var stem: String = Save.TEST_PATH.get_file().get_basename()
	for name in dir.get_files():
		if name.begins_with(stem):
			dir.remove(name)
	for name in dir.get_directories():
		if name.begins_with(stem):
			dir.remove(name)      # only an empty one can be removed: a directory with something in it is not the tests'


## Put a directory on every name Save._set_aside could give the save or its backup in the next ten seconds, so
## that it cannot move either: what another program holding the file open does on Windows. Returns them all.
static func _block_set_aside(path: String) -> Array:
	var out: Array = []
	var now: int = int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system()["bias"]) * 60
	for i in 10:
		var stamp: String = Time.get_datetime_string_from_unix_time(now + i).replace(":", "-").replace("T", "_")
		for stem in [path.get_basename(), path.get_basename() + ".bak"]:
			var d: String = "%s.broken_%s.json" % [stem, stamp]
			DirAccess.make_dir_absolute(d)
			out.append(d)
	return out


## A whole save holding `embers`, as the text of a file.
static func _save_text(embers: int) -> String:
	var world: Dictionary = Save.fresh()
	world["bank"]["embers"] = embers
	return JSON.stringify(world, "\t")


## The names of the self-test's files that are a save holding `embers`.
static func _holding(embers: int) -> Array:
	var out: Array = []
	for name in DirAccess.open("user://").get_files():
		if name.begins_with(Save.TEST_PATH.get_file().get_basename()):
			var parsed = Save._parse("user://" + name)
			if parsed != null and int(parsed["bank"]["embers"]) == embers:
				out.append(name)
	return out


## The lines in the play log that tell of a step of a save that failed; with `step`, only steps that begin so.
static func _trouble_lines(step: String = "") -> int:
	var n := 0
	for line in FileAccess.get_file_as_string(PlayLog.path).split("\n", false):
		var parsed = JSON.parse_string(line)
		if typeof(parsed) == TYPE_DICTIONARY and parsed.get("kind", "") == "save_trouble" and parsed.get("status", "") == "not_written":
			if String(parsed.get("step", "")).begins_with(step):
				n += 1
	return n


## The files the game reads (the save, .tmp, .bak, .launch, .launch.tmp) that are a save holding `embers`.
static func _burned_in(path: String, embers: int) -> Array:
	var out: Array = []
	for f in [path, path + ".tmp", path + ".bak", path + ".launch", path + ".launch.tmp"]:
		var held = Save._parse(f)
		if held != null and int(held["bank"]["embers"]) == embers:
			out.append(String(f).get_file())
	return out


## A world with something in every part of the save: a life in the town, a life on the third floor, a life
## that ended, embers banked and spent, a town that has grown, and things the world remembers.
static func _build_world() -> Dictionary:
	Save.data = Save.fresh()
	var ended: Dictionary = Save.begin_life("knight")
	ended["level"] = 4
	ended["kills"] = 37
	ended["embers"] = 900
	Save.deposit(ended)
	Save.spend(450)                                  # the town reaches its first tier
	Save.end_life(ended, "slain", "Pit Warden", "The Fall")
	var deep: Dictionary = Save.begin_life("knight")
	deep["level"] = 7
	deep["xp"] = 123.5
	deep["hp"] = 88.5
	deep["flasks"] = 2
	deep["embers"] = 61
	deep["floor"] = 2
	deep["weapon"] = true
	deep["deepest"] = 2
	deep["playtime"] = 1234.25
	Save.add_deed(deep, "Felled the Gloom Champion")
	var town: Dictionary = Save.begin_life("nightfox")
	town["level"] = 2
	Save.world["boss_dead"]["warden_c0"] = true
	Save.world["sinkhole_open"] = true
	Save.world["cycle"] = 1
	Save.world["seed"] = 20261207                    # one layout of the third floor, so that the places below are open floor
	Save.set_opened("gate_fall")
	# what the world remembers, with the keys the game writes (Dungeon.on_hero_death and hero_fell), all on the
	# third floor where the deep life is continued; the lord stands above the floor's own level (8 in cycle 1), so
	# that the level it is made at shows it came from the save. The lords go into the save as it holds them: the
	# governor (Save.crown_or_feed) crowns no lord fed nothing, and an older save can hold one
	Save.world["chaos_lords"].append({"id": "lord_test", "floor": 2, "type": "skeleton", "affix": "charged",
		"name": "Test Lord", "embers": 120, "level": 10, "victim": "Knight I", "kills": 1})
	# and one whose affix the game does not know (a save from another version of the game could hold one)
	Save.world["chaos_lords"].append({"id": "lord_unknown", "floor": 2, "type": "skeleton", "affix": "no_such_affix",
		"name": "Odd Lord", "embers": 0, "level": 10, "victim": "Knight I", "kills": 1})
	Save.world["pits"].append({"floor": 2, "x": 46.0, "z": 46.0, "being": "knight", "name": "Knight II", "level": 3, "embers": 40})
	Save.world["monuments"].append({"floor": 2, "x": 48.5, "z": 69.5, "name": "Knight I", "level": 4, "lives": 1, "embers": 0,
		"epitaph": "Ended by Test Lord in Crimson Ossuary."})
	Save.settings["quality"] = 1
	Save.settings["master"] = 0.5
	Save.meta["last_life"] = deep["id"]
	return deep


## The level a foe was made at, read back from its experience (a foe keeps no level of its own): the kind's
## experience times 1 + 0.2 a level above the first, three times that for an elite, five times for a lord (a lord
## with an affix takes none of the elite's multipliers).
static func _level_of(e: Enemy) -> int:
	var base: float = float(e.def["xp"])
	if e.affix != "" and Enemy.AFFIXES.has(e.affix) and not e.is_lord:
		base *= 3.0
	if e.is_lord:
		base *= 5.0
	return int(round((e.xp / base - 1.0) / 0.2)) + 1


## The health a lord of this kind and level has, fed on these embers, with no affix (the formula of Enemy.setup): an
## affix it came back with changes what it does in a fight, not how strong it is.
static func _lord_health(kind: String, level: int, embers: int) -> float:
	var fed: float = clamp(embers / 500.0, 0.0, 2.0)
	return float(Enemy.TYPES[kind]["hp"]) * (1.0 + 0.25 * (level - 1)) * (1.0 + 0.5 * Save.heat()) * (2.2 + 0.6 * fed)


## What a floor shows of the world's memory, for the first lord, pit and monument in the save: one foe that carries
## the lord, of the kind, level (never below the floor's own) and affix the save gives it; one corpse whose pit is the
## saved pit; the monument with its name, at its place (within the 2.5 m it may be moved off something in the way).
## Returns [all three found, what was found of each].
static func _memory_on(dungeon: Dungeon) -> Array:
	if Save.world["chaos_lords"].is_empty() or Save.world["pits"].is_empty() or Save.world["monuments"].is_empty():
		return [false, "the save holds no lord, pit or monument"]
	var lord: Dictionary = Save.world["chaos_lords"][0]
	var pit: Dictionary = Save.world["pits"][0]
	var stone: Dictionary = Save.world["monuments"][0]
	var live: Array = dungeon.enemies.filter(func(e): return is_instance_valid(e))
	var said: Array = []
	# the lord
	var carriers: Array = live.filter(func(e): return e.is_lord and String(e.lord.get("id", "")) == String(lord.get("id", "")))
	var want_kind: String = String(lord.get("type", "(no type saved)"))
	var want_level: int = maxi(dungeon.level_scale, int(lord.get("level", 1)))
	var want_affix: String = String(lord.get("affix", ""))
	var lord_ok := false
	if carriers.size() == 1:
		var e: Enemy = carriers[0]
		var want_hp: float = _lord_health(want_kind, want_level, int(lord.get("embers", 0))) if Enemy.TYPES.has(want_kind) else -1.0
		lord_ok = e.type_id == want_kind and _level_of(e) == want_level and e.affix == want_affix and is_equal_approx(e.max_hp, want_hp)
		said.append("the lord %s stands as a %s of level %d, affix '%s', health %.0f (the save: a %s of level %d, affix '%s'; a lord of that kind and level without an affix: health %.0f)" % [
			String(lord.get("name", "?")), e.type_id, _level_of(e), e.affix, e.max_hp, want_kind, want_level, want_affix, want_hp])
	else:
		said.append("%d foes carry the lord %s (saved on floor %d)" % [carriers.size(), String(lord.get("name", "?")), int(lord.get("floor", -1))])
	# the corpse over the pit
	var corpses: Array = live.filter(func(e): return e.type_id == "corpse" and e.has_meta("pit") and differ(pit, e.get_meta("pit")) == "")
	var place := Vector3(float(pit.get("x", 0.0)), 0.0, float(pit.get("z", 0.0)))
	if corpses.size() == 1:
		said.append("one corpse over the pit, %.1f m from its place" % G.flat_dist(corpses[0].global_position, place))
	else:
		said.append("%d corpses over the pit (saved on floor %d)" % [corpses.size(), int(pit.get("floor", -1))])
	# the monument
	var stone_name: String = String(stone.get("name", "(no name saved)"))
	var stones: Array = dungeon.interactables.filter(func(i): return is_instance_valid(i) and String(i.prompt).ends_with(stone_name))
	var at := Vector3(float(stone.get("x", 0.0)), 0.0, float(stone.get("z", 0.0)))
	var off := -1.0
	for s in stones:
		var d: float = G.flat_dist(s.global_position, at)
		if off < 0.0 or d < off:
			off = d
	var stone_ok: bool = stones.size() == 1 and off <= 2.5
	if stones.is_empty():
		said.append("no monument to %s (saved on floor %d)" % [stone_name, int(stone.get("floor", -1))])
	else:
		said.append("%d monument%s to %s, %.1f m from its place" % [stones.size(), "" if stones.size() == 1 else "s", stone_name, off])
	return [lord_ok and corpses.size() == 1 and stone_ok, "; ".join(said)]


static func all(bot) -> void:
	failed = 0
	ran = 0
	var main = bot.main
	var path: String = Save.save_path()
	main.close_all()

	# no save at all
	_clean()
	_ok(bot, "no_save", Save.read_from(path) == "none" and Save.data["lives"].is_empty(), "with no file the world is new")

	# a self-test starts from a clean world: one not started with --at-keep-save (this scene is not) reads no save,
	# even a whole one at its own path
	_clean()
	_put(path, _save_text(555))
	var was_status: String = Save.load_status
	Save.load_game()
	var start_status: String = Save.load_status
	var start_embers: int = int(Save.bank["embers"])
	Save.load_status = was_status
	_ok(bot, "clean_start", start_status == "none" and start_embers != 555,
		"a whole save holding 555 at the self-test's path, the game loaded without --at-keep-save: status '%s', %d embers" % [start_status, start_embers])

	# what is written comes back
	var deep: Dictionary = _build_world()
	var deep_id: String = String(deep["id"])
	Save.write()
	var before: Dictionary = Save.data.duplicate(true)
	var status: String = Save.read_from(path)
	var d := differ(before, Save.data)
	_ok(bot, "roundtrip", status == "ok" and d == "", "written and read back: %s" % ("every value the same" if d == "" else d))

	# the save before the last one is kept
	Save.bank["embers"] = 111
	Save.write()
	Save.bank["embers"] = 222
	Save.write()
	var newest: String = Save.read_from(path)
	var newest_embers: int = int(Save.bank["embers"])
	var older: String = Save.read_from(path + ".bak")
	var older_embers: int = int(Save.bank["embers"])
	_ok(bot, "backup", newest == "ok" and newest_embers == 222 and older == "ok" and older_embers == 111,
		"after two writes the save holds %d embers and the copy before it %d" % [newest_embers, older_embers])

	# a save cut short in the middle: it is put aside untouched and the copy before it is used
	var whole: String = _text(path)
	var torn: String = whole.substr(0, whole.length() / 2)
	_put(path, torn)
	status = Save.read_from(path)
	var aside: String = Save.last_set_aside
	_ok(bot, "damaged", status == "restored" and int(Save.bank["embers"]) == 111 and aside != "" and _text(aside) == torn,
		"a save cut in half: status '%s', %d embers back from the copy before, the damaged file kept as %s" % [
			status, int(Save.bank["embers"]), aside.get_file() if aside != "" else "nothing"])
	Save.write()
	_ok(bot, "heals", Save.read_from(path) == "ok" and int(Save.bank["embers"]) == 111 and (aside == "" or _text(aside) == torn),
		"the next write makes a whole save again and leaves the damaged copy alone")

	# nothing readable at all: a new world, and still nothing is thrown away
	_put(path, "{ this is not a save")
	_put(path + ".bak", "nor is this")
	status = Save.read_from(path)
	var kept: int = 0
	for name in DirAccess.open("user://").get_files():
		if name.begins_with(Save.TEST_PATH.get_file().get_basename()) and name.contains(".broken_"):
			kept += 1
	_ok(bot, "unreadable", status == "unreadable" and Save.data["lives"].is_empty() and kept >= 3,
		"neither file readable: status '%s', a new world, %d damaged files kept aside" % [status, kept])

	# a save that was never read is not written over, even by a write that comes before any read
	_clean()
	_put(path, "{ torn")
	Save.write()
	var still_torn := ""
	for name in DirAccess.open("user://").get_files():
		if name.begins_with(Save.TEST_PATH.get_file().get_basename()) and _text("user://" + name) == "{ torn":
			still_torn = name
	_ok(bot, "never_overwritten", still_torn != "",
		"a file at the save path that is not a save, then a write: it is still there as %s" % (still_torn if still_torn != "" else "NOTHING"))

	# a write stopped between its two renames: the new save sits whole in .tmp, the save path is empty
	_clean()
	Save.bank["embers"] = 111
	Save.write()
	Save.bank["embers"] = 222
	Save.write()
	DirAccess.rename_absolute(path, path + ".bak")
	Save.bank["embers"] = 333
	_put(path + ".tmp", JSON.stringify(Save.data, "\t"))
	status = Save.read_from(path)
	var stranded_embers: int = int(Save.bank["embers"])
	_ok(bot, "interrupted", stranded_embers == 333 and status != "restored",
		"no save, the one before it holds 222, a whole one holding 333 in .tmp: status '%s', %d embers" % [status, stranded_embers])

	# ... and the next write puts that .tmp in its place before it writes its own there: it is not written over
	Save.bank["embers"] = 444
	Save.write()
	var after_stranded = Save._parse(path)
	var copy_before = Save._parse(path + ".bak")
	var saved_embers: int = int(after_stranded["bank"]["embers"]) if after_stranded != null else -1
	var copy_embers: int = int(copy_before["bank"]["embers"]) if copy_before != null else -1
	_ok(bot, "stranded_kept", saved_embers == 444 and copy_embers == 333,
		"after that read, a write of 444 embers: the save holds %d, the copy from before it %d" % [saved_embers, copy_embers])

	# a save that cannot be read and a whole one in .tmp: the one in .tmp is newer than the copy from before
	_clean()
	_put(path, "{ torn by a crash")
	_put(path + ".bak", _save_text(222))
	_put(path + ".tmp", _save_text(333))
	status = Save.read_from(path)
	aside = Save.last_set_aside
	_ok(bot, "stranded_damaged", status == "stranded" and int(Save.bank["embers"]) == 333 and aside != "" and _text(aside) == "{ torn by a crash",
		"a damaged save, the one before it holding 222, a whole one holding 333 in .tmp: status '%s', %d embers, the damaged file kept as %s" % [
			status, int(Save.bank["embers"]), aside.get_file() if aside != "" else "nothing"])

	# a step that keeps failing is told to the play log once, even when two steps fail by turns at every retry
	_clean()
	Save.data = Save.fresh()
	Save.write()                                     # a write that goes through cleanly: nothing told yet
	var told_before: int = _trouble_lines()
	for step in ["keep the save from before", "make room for the new save", "keep the save from before", "make room for the new save"]:
		Save._write_failed(step)
	var told_lines: int = _trouble_lines() - told_before
	Save.write()                                     # clean again, for the tests below
	_ok(bot, "told_once", told_lines == 2,
		"two steps failing by turns, four failures: %d save_trouble lines in the play log (one a step)" % told_lines)

	# a write that cannot be made keeps the change waiting, to be tried again
	_clean()
	DirAccess.make_dir_absolute(path + ".tmp")
	Save.mark()
	Save.write()
	var still_waiting: bool = Save._dirty
	DirAccess.remove_absolute(path + ".tmp")
	Save.write()
	_ok(bot, "write_fails", still_waiting, "the new save cannot be opened: the change is still waiting to be written: %s" % ("yes" if still_waiting else "NO"))

	# a new save that does not read back whole never takes the save's place. JSON.stringify writes a vertical tab in
	# a string as \v, which the JSON parser of Godot 4.7.2 does not take back ("Invalid escape sequence"), so a
	# string holding one makes a new save that is written whole but cannot be read
	_clean()
	Save.data = Save.fresh()
	Save.bank["embers"] = 111
	Save.write()                                     # a write that goes through cleanly: nothing told yet
	var held_before: String = _text(path)
	var told_torn_before: int = _trouble_lines("write the new save whole")
	Save.bank["embers"] = 222
	Save.meta["torn_write"] = "a vertical tab: \v"
	Save.mark()
	Save.write()
	var held_still: bool = held_before != "" and _text(path) == held_before
	var torn_waiting: bool = Save._dirty
	var torn_told: int = _trouble_lines("write the new save whole") - told_torn_before
	Save.meta.erase("torn_write")                    # the save can be read again: clean again, for the tests below
	Save.write()
	_ok(bot, "torn_write", held_still and torn_waiting and torn_told == 1,
		"a save holding 111, then a new one holding 222 that does not read back: the save still holds 111: %s; the change still waiting: %s; save_trouble lines for it: %d" % [
			"yes" if held_still else "NO", "yes" if torn_waiting else "NO", torn_told])

	# both files damaged and held at launch, then mended (or let go) before the writes: neither is written over
	_clean()
	_put(path, "{ held")
	_put(path + ".bak", "{ held too")
	var blocks: Array = _block_set_aside(path)
	status = Save.read_from(path)
	for b in blocks:
		DirAccess.remove_absolute(b)
	_put(path, _save_text(777))
	_put(path + ".bak", _save_text(888))
	Save.write()
	Save.write()
	var held_save: Array = _holding(777)
	var held_copy: Array = _holding(888)
	_ok(bot, "held", status == "unreadable" and not held_save.is_empty() and not held_copy.is_empty(),
		"neither file could be moved at launch (status '%s'), both read again by the time of two writes: the save is in %s, the copy before it in %s" % [
			status, ", ".join(held_save) if not held_save.is_empty() else "NOTHING", ", ".join(held_copy) if not held_copy.is_empty() else "NOTHING"])

	# a copy from before that cannot be cleared does not stop the save
	_clean()
	Save.data = Save.fresh()
	Save.bank["embers"] = 444
	Save.write()
	DirAccess.make_dir_absolute(path + ".bak")
	Save.bank["embers"] = 999
	Save.mark()
	Save.write()
	var landed = Save._parse(path)
	var landed_embers: int = int(landed["bank"]["embers"]) if landed != null else -1
	var unsaved: bool = Save._dirty
	DirAccess.remove_absolute(path + ".bak")
	Save.write()
	_ok(bot, "backup_held", landed_embers == 999 and not unsaved,
		"the copy from before cannot be moved, 999 embers written: the save holds %d, still waiting: %s" % [landed_embers, "YES" if unsaved else "no"])

	# the player is told, once, when the save could not be read
	# everything save_notice() reads is set here, for a damaged save that was set aside, and put back at the end
	var was_set_aside: String = Save.last_set_aside
	var was_left: Array = Save.left_in_place.duplicate()
	Save.last_set_aside = path.get_basename() + ".broken_notice.json"
	Save.left_in_place = []
	Save.load_status = "restored"
	main.show_title()
	await bot._frames(3)
	var told := false
	var top = main.modals[main.modals.size() - 1] if not main.modals.is_empty() else null
	if top != null:
		for l in top.find_children("*", "Label", true, false):
			if String((l as Label).text).contains("could not be read"):
				told = true
	var again_told: bool = main.save_notice()
	main.close_all()
	Save.load_status = "ok"
	var quiet: bool = not main.save_notice()
	_ok(bot, "notice", told and not again_told and quiet,
		"after a restored save the title says so: %s; it says it once: %s; a good save says nothing: %s" % [
			"yes" if told else "NO", "yes" if not again_told else "NO", "yes" if quiet else "NO"])
	main.close_all()

	# ... and when the world was found only in the copy made at launch, the title says that, once
	Save.last_set_aside = ""
	Save.left_in_place = []
	Save.load_status = "from_launch"
	main.show_title()
	await bot._frames(3)
	var told_launch := false
	top = main.modals[main.modals.size() - 1] if not main.modals.is_empty() else null
	if top != null:
		for l in top.find_children("*", "Label", true, false):
			if String((l as Label).text).contains("the copy of the save kept the last time the game started"):
				told_launch = true
	var again_launch: bool = main.save_notice()
	main.close_all()
	_ok(bot, "notice_from_launch", told_launch and not again_launch,
		"after a world taken up from the copy made at launch the title says so: %s; it says it once: %s" % [
			"yes" if told_launch else "NO", "yes" if not again_launch else "NO"])
	Save.load_status = "ok"
	Save.last_set_aside = was_set_aside
	Save.left_in_place = was_left

	# a save that was missing, not damaged: the title does not speak of a damaged file kept aside
	_clean()
	Save.data = Save.fresh()
	Save.bank["embers"] = 111
	Save.write()
	Save.bank["embers"] = 222
	Save.write()
	DirAccess.remove_absolute(path)
	Save.load_status = Save.read_from(path)
	status = Save.load_status
	main.show_title()
	await bot._frames(3)
	var says := ""
	top = main.modals[main.modals.size() - 1] if not main.modals.is_empty() else null
	if top != null:
		for l in top.find_children("*", "Label", true, false):
			says += String((l as Label).text) + " "
	main.close_all()
	var shown: bool = says.contains("THE SAVED WORLD")
	var false_claim: bool = says.contains("broken") or says.contains("could not be read")
	_ok(bot, "nothing_kept", status == "restored" and shown and not false_claim,
		"no save file, the copy before it whole: status '%s', the title %s" % [status,
			"says nothing" if not shown else ("speaks of a damaged file" if false_claim else "tells it truly")])

	# closing the window does not lose the last moments: what is not written yet is written then
	_clean()
	Save.data = Save.fresh()
	Save.write()
	Save.bank["embers"] = 333
	Save.mark()
	Save.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var on_disk = Save._parse(path)
	var closed_embers: int = int(on_disk["bank"]["embers"]) if on_disk != null else -1
	_ok(bot, "closing", closed_embers == 333, "333 embers marked but not yet written, then the window is closed: the file holds %d" % closed_embers)

	# ... and leaving the tree any other way does not lose them either. The save's own handler is called as the engine
	# calls it when the save leaves the tree; not Save.notification(), which would also run the engine's own leaving of
	# the tree on a node that stays in it (it would stop being processed)
	_clean()
	Save.data = Save.fresh()
	Save.write()
	Save.bank["embers"] = 444
	Save.mark()
	Save._notification(Node.NOTIFICATION_EXIT_TREE)
	var left_on_disk = Save._parse(path)
	var left_embers: int = int(left_on_disk["bank"]["embers"]) if left_on_disk != null else -1
	_ok(bot, "leaving", left_embers == 444,
		"444 embers marked but not yet written, then the save's handler called as the engine calls it when the save leaves the tree: the file holds %d" % left_embers)

	# burning the save is for good: no copy of the burned world is left beside the new one
	_clean()
	Save.data = Save.fresh()
	Save.bank["embers"] = 444
	Save.write()
	Save.bank["embers"] = 555
	Save.write()                                   # the save holds 555 now, and the copy from before it 444
	Save.wipe()
	var burned: String = Save.read_from(path)
	var burned_embers: int = int(Save.bank["embers"])
	var old_copy = Save._parse(path + ".bak")
	var old_embers: int = int(old_copy["bank"]["embers"]) if old_copy != null else 0
	_ok(bot, "burn", burned == "ok" and burned_embers == 0 and old_copy == null,
		"a world with 555 embers burned: the save holds %d, and the copy from before it %s" % [burned_embers,
			"is gone" if old_copy == null else "still holds %d" % old_embers])

	# a copy of the save made at launch outlives the save and the copy from before it, both torn by one power cut
	_clean()
	_put(path, _save_text(111))
	var copied: bool = Save.keep_launch_copy(path)
	var launch_copy = Save._parse(path + ".launch")
	var launch_embers: int = int(launch_copy["bank"]["embers"]) if launch_copy != null else -1
	Save.data = Save.fresh()
	Save.bank["embers"] = 222
	Save.write()
	Save.bank["embers"] = 333
	Save.write()                                   # the save holds 333 now, and the copy from before it 222
	_put(path, "{ torn")
	_put(path + ".bak", "{ torn")
	status = Save.read_from(path)
	var torn_kept: int = 0
	for name in DirAccess.open("user://").get_files():
		if name.begins_with(Save.TEST_PATH.get_file().get_basename()) and name.contains(".broken_") and _text("user://" + name) == "{ torn":
			torn_kept += 1
	_ok(bot, "launch_copy", copied and launch_embers == 111 and status == "from_launch" and int(Save.bank["embers"]) == 111 and torn_kept == 2,
		"a save holding 111 copied at launch (%s, the copy holds %d), then 222 and 333 written, then the save and the copy from before both torn: status '%s', %d embers, %d torn files kept aside" % [
			"yes" if copied else "NO", launch_embers, status, int(Save.bank["embers"]), torn_kept])

	# the copy made at launch is never replaced by a save that cannot be read, nor lost when the new copy cannot be written
	_clean()
	_put(path + ".launch", _save_text(111))
	_put(path, "{ torn")
	var copied_torn: bool = Save.keep_launch_copy(path)
	var after_torn = Save._parse(path + ".launch")
	var after_torn_embers: int = int(after_torn["bank"]["embers"]) if after_torn != null else -1
	var torn_beside: bool = FileAccess.file_exists(path + ".launch.tmp")      # a torn save is not even written out
	DirAccess.remove_absolute(path + ".launch.tmp")
	_put(path, _save_text(222))
	var blocked: bool = DirAccess.make_dir_absolute(path + ".launch.tmp") == OK
	var copied_blocked: bool = Save.keep_launch_copy(path)
	DirAccess.remove_absolute(path + ".launch.tmp")
	var after_blocked = Save._parse(path + ".launch")
	var after_blocked_embers: int = int(after_blocked["bank"]["embers"]) if after_blocked != null else -1
	_ok(bot, "launch_copy_kept", not copied_torn and after_torn_embers == 111 and not torn_beside and blocked and not copied_blocked and after_blocked_embers == 111,
		"a copy holding 111: a torn save copied %s, written out beside it %s, the copy then holds %d; a save holding 222 that cannot be copied (%s), copied %s, the copy then holds %d" % [
			"YES" if copied_torn else "no", "YES" if torn_beside else "no", after_torn_embers,
			".launch.tmp made a directory" if blocked else "the directory COULD NOT BE MADE", "YES" if copied_blocked else "no", after_blocked_embers])

	# a copy whose last steps failed lies whole in .launch.tmp: it is the newest copy made at launch, and is read
	_clean()
	_put(path, "{ torn")
	_put(path + ".bak", "{ torn")
	_put(path + ".launch.tmp", _save_text(222))
	var alone_status: String = Save.read_from(path)
	var alone_embers: int = int(Save.bank["embers"])
	_clean()
	_put(path, "{ torn")
	_put(path + ".bak", "{ torn")
	_put(path + ".launch", _save_text(111))
	_put(path + ".launch.tmp", _save_text(222))
	var beside_status: String = Save.read_from(path)
	var beside_embers: int = int(Save.bank["embers"])
	_ok(bot, "launch_copy_stranded", alone_status == "from_launch" and alone_embers == 222 and beside_status == "from_launch" and beside_embers == 222,
		"the save and the copy from before torn, a whole .launch.tmp holding 222: status '%s', %d embers; and beside a whole .launch holding 111: status '%s', %d embers" % [
			alone_status, alone_embers, beside_status, beside_embers])

	# no save and no copy from before (both missing, not torn), only a whole copy made at launch: the world goes on from it
	_clean()
	_put(path + ".launch", _save_text(111))
	var only_status: String = Save.read_from(path)
	var only_embers: int = int(Save.bank["embers"])
	_ok(bot, "launch_copy_only", only_status == "from_launch" and only_embers == 111,
		"no save, no copy from before, a whole copy made at launch holding 111: status '%s', %d embers" % [only_status, only_embers])

	# a step that fails before the play log can take a line (the copy is made before PlayLog is ready) is told later
	_clean()
	Save.data = Save.fresh()
	Save.write()                                     # a write that goes through cleanly: nothing told yet
	var told_before_log: int = _trouble_lines("keep a copy of the save at launch")
	var log_file = PlayLog._file
	PlayLog._file = null                             # as at launch: the play log has no file yet
	DirAccess.make_dir_absolute(path + ".launch.tmp")
	Save.keep_launch_copy(path)
	DirAccess.remove_absolute(path + ".launch.tmp")
	PlayLog._file = log_file
	await bot._frames(3)
	var told_later: int = _trouble_lines("keep a copy of the save at launch") - told_before_log
	Save.write()                                     # clean again, for the tests below
	_ok(bot, "told_later", told_later == 1,
		"the copy at launch fails while the play log has no file yet, then the log opens: %d save_trouble lines for it" % told_later)

	# burning the save removes the copies made at launch too
	_clean()
	_put(path, _save_text(111))
	_put(path + ".bak", _save_text(111))
	_put(path + ".launch", _save_text(111))
	_put(path + ".launch.tmp", _save_text(111))
	Save.data = Save.fresh()
	Save.bank["embers"] = 111
	Save.wipe()
	var burned_left: Array = _burned_in(path, 111)
	_ok(bot, "burn_launch", burned_left.is_empty(),
		"a world with 111 embers, its copy from before and its copies made at launch, burned: the burned world is in %s" % [
			"no file the game reads" if burned_left.is_empty() else ", ".join(burned_left)])

	# a burn whose write fails at first is still for good once the write goes through at a later try
	_clean()
	_put(path, _save_text(111))
	_put(path + ".bak", _save_text(111))
	_put(path + ".launch", _save_text(111))
	_put(path + ".launch.tmp", _save_text(111))
	Save.data = Save.fresh()
	Save.bank["embers"] = 111
	DirAccess.make_dir_absolute(path + ".tmp")
	Save.wipe()
	DirAccess.remove_absolute(path + ".tmp")
	Save.write()
	var still_burned: Array = _burned_in(path, 111)
	# ... and one whose write never goes through before the game ends: a save that could not be read or moved at
	# launch, the world restored from the copy from before, then burned; the next launch begins a new world
	_clean()
	_put(path, "{ held")
	_put(path + ".bak", _save_text(111))
	_put(path + ".launch", _save_text(111))
	_put(path + ".launch.tmp", _save_text(111))
	var held_blocks: Array = _block_set_aside(path)
	var held_status: String = Save.read_from(path)
	Save.wipe()                                      # its write cannot set the held save aside: nothing is written
	for b in held_blocks:
		DirAccess.remove_absolute(b)
	var next_status: String = Save.read_from(path)   # the next launch
	var next_embers: int = int(Save.bank["embers"])
	Save.write()                                     # goes through now: clean again, for the tests below
	# ... the same with no copy from before, but a whole save from before the burn in .tmp (left by a write that did
	# not finish): the burn removes that too, or the next launch would take the burned world up from it
	_clean()
	_put(path, "{ held")
	_put(path + ".tmp", _save_text(111))
	var tmp_blocks: Array = _block_set_aside(path)
	var tmp_status: String = Save.read_from(path)
	Save.wipe()                                      # its write cannot set the held save aside: nothing is written
	for b in tmp_blocks:
		DirAccess.remove_absolute(b)
	var tmp_next_status: String = Save.read_from(path)
	var tmp_next_embers: int = int(Save.bank["embers"])
	Save.write()
	# ... and a burn whose write fails at its last rename: the new world lies whole in .tmp, nothing at the save path
	# (a directory there, which the new save cannot take the name of), the burned world in the copies; the next
	# launch still begins a new world, and takes it up from .tmp with the settings the player had
	_clean()
	_put(path + ".bak", _save_text(111))
	_put(path + ".launch", _save_text(111))
	Save.data = Save.fresh()
	Save.bank["embers"] = 111
	Save.settings["master"] = 0.31                   # not the defaults (0.85 and 1.0)
	Save.settings["look"] = 1.7
	DirAccess.make_dir_absolute(path)
	Save.wipe()
	var stopped_last: bool = Save._dirty
	DirAccess.remove_absolute(path)
	var last_status: String = Save.read_from(path)
	var last_embers: int = int(Save.bank["embers"])
	var last_master: float = float(Save.settings["master"])
	var last_look: float = float(Save.settings["look"])
	Save.write()
	_ok(bot, "burn_after_failed_write", still_burned.is_empty() and held_status == "restored" and next_embers != 111
		and tmp_status == "stranded" and tmp_next_embers != 111 and stopped_last and last_status == "stranded"
		and last_embers != 111 and is_equal_approx(last_master, 0.31) and is_equal_approx(last_look, 1.7),
		"a world with 111 embers burned while its write fails, then written at the next try: the burned world is in %s; burned with the save held (status '%s') and the game ended before any write: the next launch says '%s', %d embers; the same with the burned world whole in .tmp (status '%s'): '%s', %d embers; burned with the last rename failing (%s) and master 0.31, look 1.7: '%s', %d embers, master %.2f, look %.2f" % [
			"no file the game reads" if still_burned.is_empty() else ", ".join(still_burned), held_status, next_status, next_embers,
			tmp_status, tmp_next_status, tmp_next_embers, "it failed" if stopped_last else "it DID NOT FAIL", last_status, last_embers,
			last_master, last_look])

	# a whole save and a whole .tmp beside it: the save is read, the .tmp is a write that did not finish
	_clean()
	_put(path, _save_text(222))
	_put(path + ".tmp", _save_text(333))
	status = Save.read_from(path)
	_ok(bot, "tmp_beside_save", status == "ok" and int(Save.bank["embers"]) == 222,
		"a save holding 222 and a whole .tmp holding 333: status '%s', %d embers" % [status, int(Save.bank["embers"])])

	# the game started again from a save: the town, the screens, and a life continued on its floor
	_clean()
	deep = _build_world()
	deep_id = String(deep["id"])
	Save.write()
	status = Save.read_from(path)                    # from here on every number has been through the file
	var kinds := "floor is %s, hub_tier is %s, level is %s" % [
		type_string(typeof(Save.living()[0]["floor"])), type_string(typeof(Save.world["hub_tier"])), type_string(typeof(Save.living()[0]["level"]))]
	var offered = main.last_life()                   # what the title screen's "Continue" would take up
	var picked: bool = offered != null and String(offered["id"]) == deep_id
	var in_town = Save.living_of("nightfox")         # the life that was saved in the town
	if in_town != null:
		main.continue_life(in_town)
		for i in 600:
			await bot._frames(2)
			if main.state == "hub" and not main._busy:
				break
	await bot._frames(6)
	var tier_ok: bool = in_town != null and main.level is Hub and (main.level as Hub).tier == 1
	main.open_beings()
	await bot._frames(2)
	main.close_all()
	main.open_memorial()
	await bot._frames(2)
	main.close_all()
	main.open_stars(true)
	await bot._frames(2)
	main.close_all()
	main.open_settings()
	await bot._frames(2)
	main.close_all()
	var again = null
	for l in Save.living():
		if String(l["id"]) == deep_id:
			again = l
	if again != null:
		main.continue_life(again)
		for i in 600:
			await bot._frames(2)
			if main.state == "floor" and not main._busy:
				break
	await bot._frames(6)
	var on_floor: bool = main.level is Dungeon and int((main.level as Dungeon).floor_index) == 2
	var hero_ok: bool = main.hero != null and is_instance_valid(main.hero) and main.hero.alive and int(main.life.get("level", 0)) == 7
	_ok(bot, "second_launch", status == "ok" and tier_ok and picked and on_floor and hero_ok,
		"read back (%s): town at tier 1 %s, the last life offered %s, continued on the third floor %s, hero level 7 %s" % [
			kinds, "yes" if tier_ok else "NO", "yes" if picked else "NO", "yes" if on_floor else "NO", "yes" if hero_ok else "NO"])

	# ... and what the world remembers of past lives stands on that floor: the lord, the corpse over its pit, the monument
	var memory: Array = _memory_on(main.level) if on_floor else [false, "the life was not continued on the third floor"]
	_ok(bot, "world_memory", memory[0], "on the continued floor: %s" % memory[1])

	# ... and a lord saved with an affix the game does not know comes back as a lord, without it
	var odd: Array = []
	if on_floor:
		odd = (main.level as Dungeon).enemies.filter(func(e): return is_instance_valid(e) and e.is_lord and String(e.lord.get("id", "")) == "lord_unknown")
	var odd_affix: String = String(odd[0].affix) if odd.size() == 1 else "(not there)"
	_ok(bot, "unknown_affix", odd.size() == 1 and odd_affix == "",
		"a lord saved with the affix 'no_such_affix': %d foes carry it on the continued floor, its affix '%s'" % [odd.size(), odd_affix])

	_clean()
	Save.data = Save.fresh()
	bot.say("SAVE TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
