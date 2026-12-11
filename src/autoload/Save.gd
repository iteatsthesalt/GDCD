extends Node
## Persistent state: the world that never rewinds, the shared ember bank, the constellation,
## living characters and the Memorial of the ones that ended.

const PATH := "user://ashroot_save.json"
const TEST_PATH := "user://ashroot_autotest.json"
const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

signal changed

var data: Dictionary = {}
var _dirty := false
var _timer := 0.0
var _path := ""
## What load_game found: "none" (no save yet), "ok", "restored" (the save was missing or could not be read, the
## copy from just before it was used), "unreadable" (neither could be read, the world is new), "stranded"
## (the save was missing or could not be read, but the newest one lay whole in <name>.tmp, where a write that did
## not finish left it; it was used) or "from_launch" (the save and the copy from before both gave no world; the
## copy kept at launch was used: the save as it lay the last time the game started and read it whole, in
## <name>.launch, or in <name>.launch.tmp where a copy whose last steps failed left it).
var load_status := "none"
## Where the last save that could not be read was put, so that nothing overwrites it. "" if none was.
var last_set_aside := ""
## The saves that could not be read and could not be set aside either (another program may hold them open):
## they stay where they are, and write() sets them aside first, whether they read by then or not, and saves
## nothing until it can.
var left_in_place: Array = []
## The steps at which a write failed since the last write that went through cleanly, each written once to the
## play log; emptied once a write goes through cleanly.
var _trouble: Array = []
## A burn (wipe) is waiting for its write to go through; then the copies of the burned world are removed again.
var _burning := false
## The play log lines of failed steps that the log could not take when they failed (the copy at launch is made
## before PlayLog has opened its file); each is written as soon as the log takes it.
var _untold: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()


func _process(delta: float) -> void:
	if not _untold.is_empty():
		_tell_untold()
	if _dirty:
		_timer += delta
		if _timer > 2.0:
			write()


## A change waits up to two seconds to be written. Closing the window, or leaving any other way, writes it now.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE) and _dirty:
		write()


func fresh() -> Dictionary:
	return {
		"version": 1,
		"world": {
			"seed": int(Time.get_unix_time_from_system()) % 2000000000 + randi() % 9973,
			"created": int(Time.get_unix_time_from_system()),
			"sinkhole_open": false,
			"boss_dead": {},
			"chaos_lords": [],
			"pits": [],
			"monuments": [],
			"opened": {},
			"weapon": {"state": "buried", "floor": 0},
			"hub_tier": 0,
			"cycle": 0,
			"lives_begun": 0,
		},
		"bank": {"embers": 0, "spent_total": 0, "spent_window": 0, "deposited_total": 0},
		"stars": {"owned": ["core"]},
		"meta": {
			"deaths": 0, "hidden_resist": 0.0, "next_chaos": 0.0, "next_luck": 0.0,
			"triumphs": {"knight": 0, "nightfox": 0, "unwritten": 0},
			"playtime": {"knight": 0.0, "nightfox": 0.0, "unwritten": 0.0},
			"incarnations": {"knight": 0, "nightfox": 0, "unwritten": 0},
			"dive_best": 0, "dive_runs": 0, "seen_intro": false, "seen_rise": false,
		},
		"lives": [],
		"memorial": [],
		"tamed": [],
		"settings": {"heat": 0, "mode": 0, "master": 0.85, "music": 0.55, "sfx": 0.9, "shake": true,
			"fullscreen": true, "quality": 2, "touch": false, "bloom": 1.0, "look": 1.0, "invert_y": false, "follow": true,
			# effects: screen effects at all, full-strength flashes, film grain, a screen filter,
			# controller rumble, blood, floating damage numbers
			"post": true, "flash": true, "grain": 0.0, "filter": 0, "rumble": true, "blood": true, "numbers": true},
	}


## The file this run reads and writes. A self-test has its own and never touches the real save.
## Decided once: the last write happens while the game is shutting down.
func save_path() -> String:
	if _path == "":
		_path = TEST_PATH if G.autotest else PATH
	return _path


func load_game() -> void:
	data = fresh()
	load_status = "none"
	if G.autotest and not OS.get_cmdline_user_args().has("--at-keep-save"):
		return      # the self-test starts from a clean world, unless it is asked to start from its last save
	load_status = read_from(save_path())
	if load_status == "ok":
		keep_launch_copy(save_path())


## Read a save into `data` and say how it went: "none", "ok", "restored", "unreadable", "stranded" or
## "from_launch" (see load_status). A save that cannot be read is renamed to <name>.broken_<date>_<time>.json, and
## the copy of the save from just before it (<name>.bak) is used; if either cannot be renamed it is named in
## left_in_place, and write() will not write over it. Whenever the save path gives no world (no save, or one that
## cannot be read), a whole save in <name>.tmp is the newest and is used before <name>.bak. When the save, .tmp
## and .bak all give no world, the copy kept at launch is used if it is whole: <name>.launch.tmp first, then
## <name>.launch (see keep_launch_copy); one that is not whole is left where it is. A save that can be read is
## always used, whatever lies in <name>.tmp. Whatever world was read, its Chaos Lords are then governed
## (govern_lords): a save from before the governor may hold more on a floor than the game now allows.
func read_from(path: String) -> String:
	var status: String = _read_any(path)
	govern_lords()
	return status


## read_from's reading, before the lords are governed.
func _read_any(path: String) -> String:
	data = fresh()
	last_set_aside = ""
	left_in_place = []
	var backup := path + ".bak"
	var parsed = _parse(path)
	if parsed != null:
		_merge(data, parsed)
		return "ok"
	var damaged: bool = FileAccess.file_exists(path)
	if FileAccess.file_exists(path) and not _set_aside(path):
		left_in_place.append(path)
	# a whole save in .tmp was written by a write that did not finish, after .bak: it is the newer of the two
	var stranded = _parse(path + ".tmp")
	if stranded != null:
		_merge(data, stranded)
		return "stranded"
	if not damaged and not FileAccess.file_exists(backup):
		if _use_launch_copy(path):
			return "from_launch"
		return "none"
	parsed = _parse(backup)
	if parsed != null:
		_merge(data, parsed)
		return "restored"
	if FileAccess.file_exists(backup) and not _set_aside(backup):
		left_in_place.append(backup)
	# the save and the copy from before gave no world (one power cut can take both): the copy kept at launch is older
	if _use_launch_copy(path):
		return "from_launch"
	return "unreadable"


## Use the copy of the save kept at launch when nothing newer gave a world. True if one was whole and is now in
## `data`. A whole <name>.launch.tmp is the newest copy (keep_launch_copy removed the old <name>.launch and could not
## give the new one its name), so it comes first. A copy that cannot be read is passed over and left where it is:
## it is the game's own copy, and the next launch that reads a good save replaces it.
func _use_launch_copy(path: String) -> bool:
	for copy in [path + ".launch.tmp", path + ".launch"]:
		var launched = _parse(copy)
		if launched != null:
			_merge(data, launched)
			return true
	return false


## Keep a copy of the save as it lies on disk, as <name>.launch; load_game makes it once a launch, after a save
## that could be read: it is the save as it lay the last time the game started and read it whole. The copy from
## before (.bak) turns over at every write, about every two seconds in play, so a power cut in the middle of one can
## take it together with the save; this copy is not written again until the next launch. It is written beside the
## old one (<name>.launch.tmp) and checked; then the old one is removed and the new one takes its name (a rename
## goes only to a name that is free, see write). read_from reads <name>.launch.tmp too, so at every moment a whole
## copy lies under a name the next launch reads. Every step is checked: when one fails the play log is told (later,
## if it has no file yet), false is returned, and nothing more is done. A save that is no save is never copied
## (false, nothing told). Neither `data` nor the save changes.
func keep_launch_copy(path: String) -> bool:
	var copy := path + ".launch"
	var fresh_copy := copy + ".tmp"
	if not FileAccess.file_exists(path):
		return false
	var saved := FileAccess.open(path, FileAccess.READ)
	if saved == null:
		_write_failed("keep a copy of the save at launch: read the save (error %d)" % FileAccess.get_open_error())
		return false
	var text: String = saved.get_as_text()
	saved.close()
	if _world_in(text) == null:
		return false
	var f := FileAccess.open(fresh_copy, FileAccess.WRITE)
	if f == null:
		_write_failed("keep a copy of the save at launch: open the new copy (error %d)" % FileAccess.get_open_error())
		return false
	var stored: bool = f.store_string(text)
	f.close()
	if not stored or _parse(fresh_copy) == null:
		_write_failed("keep a copy of the save at launch: write the new copy whole")
		return false
	if FileAccess.file_exists(copy) and DirAccess.remove_absolute(copy) != OK:
		_write_failed("keep a copy of the save at launch: remove the old copy")
		return false
	if DirAccess.rename_absolute(fresh_copy, copy) != OK:
		_write_failed("keep a copy of the save at launch: put the new copy in its place")
		return false
	return true


## The world in a save file, or null when the file is missing, cut short or not a save.
func _parse(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return _world_in(f.get_as_text())


## The world in the text of a save file, or null when the text is cut short or not a save.
func _world_in(text: String):
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	if typeof(json.data) == TYPE_DICTIONARY and json.data.has("world"):
		return json.data
	return null


## Rename a save that cannot be read out of the way, to <name>.broken_<date>_<time>.json. True if it moved.
func _set_aside(path: String) -> bool:
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var stem: String = path.get_basename() if not path.ends_with(".bak") else path.trim_suffix(".bak").get_basename() + ".bak"
	var to := "%s.broken_%s.json" % [stem, stamp]
	var n := 2
	while FileAccess.file_exists(to):
		to = "%s.broken_%s_%d.json" % [stem, stamp, n]
		n += 1
	if DirAccess.rename_absolute(path, to) != OK:
		return false
	last_set_aside = to
	left_in_place.erase(path)
	return true


func _merge(base: Dictionary, incoming: Dictionary) -> void:
	## Keep new default keys while taking every saved value.
	for k in incoming:
		if base.has(k) and typeof(base[k]) == TYPE_DICTIONARY and typeof(incoming[k]) == TYPE_DICTIONARY:
			_merge(base[k], incoming[k])
		else:
			base[k] = incoming[k]


func mark() -> void:
	_dirty = true
	changed.emit()


## Write the save. The new save is written beside the old one (<name>.tmp) and checked before it takes its place,
## so a crash or a full disk in the middle cannot leave half a save; the save it replaces is kept as <name>.bak.
## Before anything is written, what must not be written over is moved: the saves read_from could not move
## (left_in_place), a newest save left in .tmp by a write that did not finish (put in its place), and a file at
## the save path that is not a save. Every rename goes to a name that is free, so that the order of steps does
## not rest on how a system renames onto a file. Every step is checked: when one fails nothing more is done, the
## change stays waiting and is tried again two seconds later, and the play log says so. Only a copy from before
## that cannot be moved does not stop the save: it is left as it is, and the new save replaces the old one.
func write() -> void:
	_dirty = true       # waiting until it is on disk: a write that fails is tried again
	_timer = 0.0
	var path := save_path()
	var fresh_copy := path + ".tmp"
	var backup := path + ".bak"
	for held in left_in_place.duplicate():
		if not FileAccess.file_exists(held):
			left_in_place.erase(held)
		elif not _set_aside(held):
			_write_failed("set aside a save that could not be read at launch")
			return
	if not FileAccess.file_exists(path) and _parse(fresh_copy) != null:
		if DirAccess.rename_absolute(fresh_copy, path) != OK:
			_write_failed("put the save left in .tmp in its place")
			return
	if FileAccess.file_exists(path) and _parse(path) == null and not _set_aside(path):
		_write_failed("set aside the save that could not be read")
		return
	var f := FileAccess.open(fresh_copy, FileAccess.WRITE)
	if f == null:
		_write_failed("open the new save (error %d)" % FileAccess.get_open_error())
		return
	var stored: bool = f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not stored or _parse(fresh_copy) == null:
		_write_failed("write the new save whole")      # the save on disk stays as it is
		return
	var noted := false
	if _parse(path) != null:
		# the copy from before makes room for this one; a copy that cannot be read is set aside, not removed
		var room := true
		if FileAccess.file_exists(backup):
			if _parse(backup) != null:
				room = DirAccess.remove_absolute(backup) == OK
			else:
				room = _set_aside(backup)
		if not room or DirAccess.rename_absolute(path, backup) != OK:
			# the copy from before cannot go: it is left as it is, and the new save replaces the old one without it
			_write_failed("keep the save from before")
			noted = true
			if DirAccess.remove_absolute(path) != OK:
				_write_failed("make room for the new save")
				return
	if DirAccess.rename_absolute(fresh_copy, path) != OK:
		_write_failed("put the new save in its place")
		return
	_dirty = false
	if not noted:
		_trouble.clear()
	if _burning:
		_burning = false
		_remove_burned_copies()


## A step of a write went wrong: the play log is told once for each step, not again until a write goes through
## cleanly, even when two steps fail by turns.
func _write_failed(step: String) -> void:
	if not _trouble.has(step):
		_trouble.append(step)
		var line := {"status": "not_written", "step": step}
		if not PlayLog.event("save_trouble", line):
			_untold.append(line)      # the log has no file yet (or cannot be written): told as soon as it takes it


## Write the lines the play log could not take when their steps failed; those it still cannot take wait.
func _tell_untold() -> void:
	var waiting: Array = []
	for line in _untold:
		if not PlayLog.event("save_trouble", line):
			waiting.append(line)
	_untold = waiting


## Burn the save: a new world, the settings kept. Burned is for good: the copies that hold the burned world (the
## copy from before, the copies kept at launch) are removed right after the write, whether or not it went through,
## and again by write() once the new world's write goes through, at whichever try that is. <name>.tmp goes before
## the write: until then one there can only hold a world from before the burn (a write that did not finish), which
## write() would put in the save's place and the next launch would read first. After the write it can only hold the
## new world with the settings kept (a write that stopped at its last step), so it stays: the next launch takes it
## up. When it cannot be removed, the play log is told and the burn goes on: the write that follows writes over it,
## or puts it in the save's place and moves it on to .bak, which goes with the other copies once the write is through.
func wipe() -> void:
	var keep: Dictionary = data["settings"].duplicate(true)
	data = fresh()
	data["settings"] = keep
	_burning = true
	var before := save_path() + ".tmp"
	if FileAccess.file_exists(before) and DirAccess.remove_absolute(before) != OK:
		_write_failed("remove the copies of the burned world")
	write()
	if _burning:      # the write did not go through: the copies go now, and again when a later write goes through
		_remove_burned_copies()
	changed.emit()


## Remove the copies of the burned world. One that cannot be removed (another program may hold it) is told to the
## play log and left; a burn tries at most twice (see wipe), so nothing loops. <name>.tmp is not among them: wipe
## removed it before the burn's write, so one there now holds the new world with the settings kept (a write that
## stopped at its last step), which the next launch takes up when no later write goes through; only when wipe could
## not remove it (the play log was told) can it still hold the burned world.
func _remove_burned_copies() -> void:
	for copy in [save_path() + ".bak", save_path() + ".launch", save_path() + ".launch.tmp"]:
		if FileAccess.file_exists(copy) and DirAccess.remove_absolute(copy) != OK:
			_write_failed("remove the copies of the burned world")


# --- shortcuts ----------------------------------------------------------------------------------
var world: Dictionary:
	get: return data["world"]
var bank: Dictionary:
	get: return data["bank"]
var meta: Dictionary:
	get: return data["meta"]
var settings: Dictionary:
	get: return data["settings"]


func mode() -> int:
	return int(settings.get("mode", 0))


func heat() -> int:
	return int(settings.get("heat", 0))


# --- lives --------------------------------------------------------------------------------------
func living() -> Array:
	return data["lives"].filter(func(l): return l.get("alive", false))


func living_of(being: String):
	for l in data["lives"]:
		if l.get("alive", false) and l["being"] == being:
			return l
	return null


func begin_life(being: String, beside: Dictionary = {}) -> Dictionary:
	## Rise from Ashes: a new level-one incarnation of the same being enters the unchanged world. With `beside` (the
	## life it wakes beside, a Chaos partner's lead) it takes that life's Chaos and Luck, and what the next life is
	## promised (next_chaos, next_luck, the spending window) is left for it.
	var info: Dictionary = G.BEINGS[being]
	meta["incarnations"][being] = int(meta["incarnations"].get(being, 0)) + 1
	world["lives_begun"] = int(world["lives_begun"]) + 1
	var n: int = int(meta["incarnations"][being])
	var life := {
		"id": "%s_%d_%d" % [being, n, int(Time.get_unix_time_from_system())],
		"being": being,
		"name": "%s %s" % [info["name"], G.roman(n)],
		"incarnation": n,
		"level": 1, "xp": 0.0,
		"hp": -1.0, "flasks": -1,
		"embers": 0,
		"floor": -1,          # -1 = on the surface
		"alive": true,
		"weapon": false,
		"kills": 0, "elite_kills": 0, "boss_kills": 0, "lords_slain": 0,
		"deeds": [],
		"born": int(Time.get_unix_time_from_system()),
		"playtime": 0.0,
		"mode": mode(),
		"chaos": float(meta.get("next_chaos", 0.0)),
		"luck": float(meta.get("next_luck", 0.0)),
		"deepest": 0,
		"embers_banked": 0,
	}
	if beside.is_empty():
		# the Chaos and Luck earned by spending are consumed by this life
		meta["next_chaos"] = 0.0
		meta["next_luck"] = 0.0
		bank["spent_window"] = 0
	else:
		life["chaos"] = float(beside.get("chaos", 0.0))
		life["luck"] = float(beside.get("luck", 0.0))
	# the being, not the life, owns its armour: its rising mends a little of what the last life left broken
	if Gear.has_set(being):
		Gear.rise_patch(Gear.state(being))
	data["lives"].append(life)
	mark()
	PlayLog.event("life_begin", {"being": being})
	return life


func end_life(life: Dictionary, cause: String, killer: String, where: String) -> Dictionary:
	## One life, one character: the record closes and moves to the Memorial.
	life["alive"] = false
	meta["deaths"] = int(meta["deaths"]) + 1
	# every death leaves the being very slightly harder to kill. Hidden, uncapped.
	meta["hidden_resist"] = float(meta["hidden_resist"]) + 0.0025
	var entry := {
		"name": life["name"], "being": life["being"], "incarnation": life["incarnation"],
		"level": life["level"], "kills": life["kills"], "elite_kills": life["elite_kills"],
		"boss_kills": life["boss_kills"], "lords_slain": life.get("lords_slain", 0),
		"deeds": life["deeds"].duplicate(), "cause": cause, "killer": killer, "where": where,
		"embers_lost": life["embers"], "embers_banked": life.get("embers_banked", 0),
		"playtime": life["playtime"], "mode": life["mode"], "deepest": life.get("deepest", 0),
		"born": life["born"], "ended": int(Time.get_unix_time_from_system()),
		"had_weapon": life.get("weapon", false),
	}
	data["memorial"].push_front(entry)
	data["lives"] = data["lives"].filter(func(l): return l["id"] != life["id"])
	mark()
	write()
	return entry


## Ashen Mercy (Tune.MERCY): meta["mercy"] = {"floor", "deaths"}, the row of deaths on one floor. A death on that floor
## adds one; a death on another floor starts the row again at 1 there (Dungeon.on_hero_death, Dungeon.hero_fell).
func note_mercy(floor_index: int) -> void:
	var row: Dictionary = meta.get("mercy", {})
	if not row.is_empty() and int(row.get("floor", -1)) == floor_index:
		row["deaths"] = int(row.get("deaths", 0)) + 1
	else:
		row = {"floor": floor_index, "deaths": 1}
	meta["mercy"] = row
	mark()


## A floor has been entered (Main.enter_floor): one deeper than the row's floor ends Ashen Mercy, as passing it.
func pass_floor(floor_index: int) -> void:
	var row: Dictionary = meta.get("mercy", {})
	if not row.is_empty() and int(row.get("floor", 0)) < floor_index:
		meta.erase("mercy")
		mark()


## How many steps of Ashen Mercy the next life has: the deaths in the row, at most Tune.MERCY's steps; 0 without one.
func mercy_steps() -> int:
	var row: Dictionary = meta.get("mercy", {})
	return mini(int(row.get("deaths", 0)), int(Tune.MERCY["steps"]))


func add_deed(life: Dictionary, deed: String) -> void:
	if not life["deeds"].has(deed):
		life["deeds"].append(deed)
		mark()


func add_triumph(being: String, n: int = 1) -> void:
	meta["triumphs"][being] = int(meta["triumphs"].get(being, 0)) + n
	mark()


# --- embers -------------------------------------------------------------------------------------
func deposit(life: Dictionary) -> int:
	## Banked embers are protected forever: nothing in the world can take them.
	var amount: int = int(life["embers"])
	if amount <= 0:
		return 0
	bank["embers"] = int(bank["embers"]) + amount
	bank["deposited_total"] = int(bank["deposited_total"]) + amount
	life["embers_banked"] = int(life.get("embers_banked", 0)) + amount
	life["embers"] = 0
	# the visit's tally of the floor it was banked on (the play log's floor_exit)
	if G.main != null and G.main.level != null and is_instance_valid(G.main.level) and G.main.level is Dungeon:
		var tally: Dictionary = (G.main.level as Dungeon).tally
		tally["embers_banked"] = int(tally.get("embers_banked", 0)) + amount
	mark()
	write()
	return amount


## Embers out of the bank; false when it holds too few. what names what they bought for the play log's spend line:
## "stars", "apothecary", "forge" (or "other").
func spend(amount: int, what: String = "other") -> bool:
	if int(bank["embers"]) < amount:
		return false
	bank["embers"] = int(bank["embers"]) - amount
	bank["spent_total"] = int(bank["spent_total"]) + amount
	# big spending stirs the world: the next life is both more chaotic and luckier. The forge is upkeep, not
	# ambition: what is spent there builds the town (spent_total) and stirs nothing
	if what != "forge":
		bank["spent_window"] = int(bank["spent_window"]) + amount
		meta["next_chaos"] = min(3.0, float(bank["spent_window"]) / 900.0)
		meta["next_luck"] = min(3.0, float(bank["spent_window"]) / 1300.0)
	var total: int = int(bank["spent_total"])
	var tier := 0
	for threshold in [400, 1600, 5000]:
		if total >= threshold:
			tier += 1
	world["hub_tier"] = max(int(world["hub_tier"]), tier)
	mark()
	PlayLog.event("spend", {"what": what, "cost": amount, "bank_after": int(bank["embers"]),
		"next_chaos": snappedf(float(meta["next_chaos"]), 0.01)})
	return true


# --- world memory -------------------------------------------------------------------------------
func boss_dead(id: String) -> bool:
	return bool(world["boss_dead"].get(id, false))


## A death to a foe that is not yet a lord (Dungeon.on_hero_death): the governor crowns it, or, when its floor
## already holds Tune.LORD's max_per_floor lords, gives the dead life's embers and one kill to the strongest of them.
## Returns the record that took the death: the new lord, the strongest, or {} when the life carried no embers (a
## lord fed nothing is not crowned: in Chaos every partner that falls would leave one).
func crown_or_feed(lord: Dictionary) -> Dictionary:
	if int(lord.get("embers", 0)) <= 0:
		return {}
	var floor_index: int = int(lord.get("floor", 0))
	if lords_on(floor_index).size() >= int(Tune.LORD["max_per_floor"]):
		var strongest: Dictionary = strongest_lord_on(floor_index)
		strongest["embers"] = int(strongest.get("embers", 0)) + int(lord.get("embers", 0))
		strongest["kills"] = int(strongest.get("kills", 1)) + 1
		mark()
		return strongest
	world["chaos_lords"].append(lord)
	mark()
	return lord


## The lord of a floor that holds the most embers, then the most kills; {} when the floor has none.
func strongest_lord_on(floor_index: int) -> Dictionary:
	var best: Dictionary = {}
	for l in lords_on(floor_index):
		if best.is_empty() or _stronger(l, best):
			best = l
	return best


func _stronger(a: Dictionary, b: Dictionary) -> bool:
	var ea: int = int(a.get("embers", 0))
	var eb: int = int(b.get("embers", 0))
	return ea > eb or (ea == eb and int(a.get("kills", 1)) > int(b.get("kills", 1)))


## A save from before the governor can hold more lords on a floor than Tune.LORD's max_per_floor: each such floor
## keeps its strongest, and the strongest of them takes the embers and kills of the others, so nothing is lost.
## The lords that stay keep their order in the save. Called whenever a save is read (read_from).
func govern_lords() -> void:
	var cap: int = int(Tune.LORD["max_per_floor"])
	var floors: Dictionary = {}
	for l in world["chaos_lords"]:
		floors[int(l.get("floor", 0))] = true
	for f in floors:
		var here: Array = lords_on(f)
		if here.size() <= cap:
			continue
		here.sort_custom(_stronger)
		var keep: Array = here.slice(0, cap)
		var strongest: Dictionary = keep[0]
		for l in here.slice(cap):
			strongest["embers"] = int(strongest.get("embers", 0)) + int(l.get("embers", 0))
			strongest["kills"] = int(strongest.get("kills", 1)) + int(l.get("kills", 1))
		var gone: Array = here.slice(cap)
		# by identity, not by value: a copy of a kept record (an old save can hold one) is removed, the kept one stays
		world["chaos_lords"] = world["chaos_lords"].filter(func(l): return not gone.any(func(g): return is_same(g, l)))
		mark()


func remove_chaos_lord(lord_id: String) -> void:
	world["chaos_lords"] = world["chaos_lords"].filter(func(l): return l["id"] != lord_id)
	mark()


func lords_on(floor_index: int) -> Array:
	return world["chaos_lords"].filter(func(l): return int(l["floor"]) == floor_index)


func pits_on(floor_index: int) -> Array:
	return world["pits"].filter(func(p): return int(p["floor"]) == floor_index)


func monuments_on(floor_index: int) -> Array:
	return world["monuments"].filter(func(m): return int(m["floor"]) == floor_index)


func is_opened(key: String) -> bool:
	return bool(world["opened"].get(key, false))


func set_opened(key: String) -> void:
	world["opened"][key] = true
	mark()
