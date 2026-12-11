class_name LoadRules
extends RefCounted
## Self-tests for loading. A model nobody has read yet is read from disk the first time it is needed, and the
## game stands still while it is read: behind the loading screen that is a wait, in the middle of play it is
## a hitch the player feels. So once a place is on screen, nothing that can happen there may still need the
## disk (see Level.later_ids and Main.read_later). Each test prints one "LOAD TEST <name>: ... -> ok" line
## (or FAILED); see AutoBot's scene "loadrules". tools/ci/load_test.sh runs them, and then whole self-played
## floors whose play logs must hold no "model_read" line.

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("LOAD TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


static var _loads_mark := 0
static var _lines_mark := 0


## Every model read in play so far, by file name, oldest first: as the play log names them (it takes each
## read and writes a "model_read" line), then those it has not taken yet.
static func _read_so_far() -> Array:
	var out: Array = []
	for e in PlayLogRules._of(PlayLogRules.read_log(), "model_read"):
		out.append(String(e.get("file", "?")).get_file())
	for r in Assets.reads:
		out.append(String(r["file"]).get_file())
	return out


## From here on, every model read from disk counts (see _read_since).
static func _mark() -> void:
	_loads_mark = Assets.loads
	_lines_mark = _read_so_far().size()


## The models read from disk since the mark, by file name. The count the tests judge by is the loader's own
## (Assets.loads); if the names do not add up to it, the count is said here too.
static func _read_since() -> Array:
	var out: Array = _read_so_far().slice(_lines_mark)
	var n: int = Assets.loads - _loads_mark
	if out.size() != n:
		out.append("(%d reads counted)" % n)
	return out


static func _in_memory(id: String) -> bool:
	var path := ""
	if Assets.props.has(id):
		path = String(Assets.props[id]["path"])
	elif Assets.chars.has(id):
		path = String(Assets.chars[id]["path"])
	return path != "" and Assets._scenes.get(path) != null


static func _known(id: String) -> bool:
	return Assets.has_prop(id) or Assets.has_char(id)


static func _list(names: Array) -> String:
	return ("none" if names.is_empty() else ", ".join(names))


## Break the chest piece of this gear (its worn form at no durability): it is then not drawn, so not read.
static func _break_chest(st: Dictionary) -> void:
	if st.is_empty() or Gear.form(st, "chest") <= 0:
		return
	st["chest"]["dur"][Gear.form(st, "chest") - 1] = 0.0


## The being whose armour the tests break and mend: one whose chest is drawn on its body, so that mending it draws
## a piece again. The Knight's set is not drawn (his plate is his own body; GearRig.fits holds only his sword and
## shield), so when the scene runs as the Knight it is his partner, who stands beside him (see all).
static func _mender(bot) -> String:
	for b in [String(bot.being), String(bot.main._partner_of(String(bot.being)))]:
		if Gear.has_set(b):
			for row in GearRig.fits(b):
				if String(row.get("slot", "")) == "chest":
					return b
	return ""


static func all(bot) -> void:
	failed = 0
	ran = 0
	var main = bot.main
	main.close_all()
	tables(bot)
	main.life = Save.begin_life(bot.being)
	# the scene's being and its partner side by side (Chaos) on the floor and in the town: what each of them
	# carries must be read before the place is shown, and one of them has a drawn set to mend (see _mender)
	var was: int = Save.mode()
	Save.settings["mode"] = G.Mode.CHAOS
	# a piece of armour that is broken on the way in can be mended down there: that must not need the disk
	var mender := _mender(bot)
	var st: Dictionary = Gear.state(mender) if mender != "" else {}
	# a partner woken new rises with its broken pieces patched (Save.begin_life): it wakes first, so that the chest
	# broken now is still broken on the way in
	if mender != "" and Save.living_of(mender) == null:
		Save.begin_life(mender, main.life)
	_break_chest(st)
	await main.enter_floor(2)
	await bot._frames(4)
	later(bot, "floor")
	await quiet(bot, "floor", st, mender)
	await called(bot)
	loosed_ready(bot)
	main.diving = true
	main.dive_depth = 1
	await main._enter_dive_depth()
	await bot._frames(4)
	later(bot, "dive")
	await quiet(bot, "dive", {}, "")
	main.diving = false
	_break_chest(st)
	await main.enter_hub(false)
	await bot._frames(4)
	later(bot, "town")
	await quiet(bot, "town", st, mender)
	await skin_ready(bot, st, mender)
	# Chaos chosen at the Ordeal Board wakes the partner: for that, the town is entered again alone
	Save.settings["mode"] = was
	await main.enter_hub(false)
	await bot._frames(4)
	await wake(bot)
	await partner_ready(bot)
	await stand_ready(bot)
	lines(bot)
	await lab(bot)
	bot.say("LOAD TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])


## What a kind of foe is drawn with, what it can bring into a fight and what a breakable can loose are read
## from the same tables the fights use. These pin that reading to the tables.
static func tables(bot) -> void:
	var by_attack := 0
	var by_phase := 0
	var by_split := 0
	var chains := 0
	var wrong: Array = []
	for k in Enemy.TYPES:
		var def: Dictionary = Enemy.TYPES[k]
		var got: Array = Enemy.brings(String(k))
		for a in def.get("attacks", []):
			if (a as Dictionary).has("summon"):
				by_attack += 1
				if not got.has(String(a["summon"]["type"])):
					wrong.append("%s calls %s" % [k, a["summon"]["type"]])
		if def.has("phase_summon"):
			by_phase += 1
			if not got.has(String(def["phase_summon"]["type"])):
				wrong.append("%s calls %s at a phase" % [k, def["phase_summon"]["type"]])
		if def.has("split"):
			by_split += 1
			if not got.has(String(def["split"])):
				wrong.append("%s splits into %s" % [k, def["split"]])
		for b in got:
			if not Enemy.TYPES.has(b):
				wrong.append("%s brings %s, which is no kind" % [k, b])
				continue
			for c in Enemy.brings(String(b)):
				chains += 1
				if not got.has(c):
					wrong.append("%s brings %s which brings %s" % [k, b, c])
	_ok(bot, "brings", wrong.is_empty() and by_attack > 0 and by_phase > 0 and by_split > 0 and Enemy.brings("goblin").is_empty(),
		"%d calls by an attack, %d at a phase, %d splits, %d links of a chain; left out: %s; a goblin brings %s" % [by_attack, by_phase,
		by_split, chains, _list(wrong), _list(Enemy.brings("goblin"))])
	var bodies := 0
	var worn := 0
	var odd: Array = []
	for k in Enemy.TYPES:
		var def: Dictionary = Enemy.TYPES[k]
		var ids: Array = Enemy.model_ids(String(k))
		var body := String(def.get("static", def.get("model", "")))
		if body != "":
			bodies += 1
			if not ids.has(body):
				odd.append("%s lacks its body %s" % [k, body])
		if def.has("wears"):
			for row in GearRig.worn_rows(String(def["wears"])):
				worn += 1
				if not ids.has(String(row["asset"])):
					odd.append("%s lacks the %s it wears" % [k, row["asset"]])
		for id in ids:
			if not _known(String(id)):
				odd.append("%s names %s, which is no model" % [k, id])
	# a model is read by its id, and props are looked up first: an id that is both would read the wrong file
	for id in Assets.props:
		if Assets.chars.has(id):
			odd.append("%s is both a prop and a character" % id)
	var crab: Array = Enemy.model_ids("crab")
	_ok(bot, "models", odd.is_empty() and bodies > 0 and worn > 0 and crab.has("beast_crab") and crab.has("beast_crab_iri"),
		"%d kinds with a body, %d worn pieces; wrong: %s; a crab is drawn with %s" % [bodies, worn, _list(odd), _list(crab)])
	var loose := 0
	var bad: Array = []
	for k in Breakable.KINDS:
		var def: Dictionary = Breakable.KINDS[k]
		var want: Array = []
		if float(def.get("haunt", 0.0)) > 0.0:
			want.append(Breakable.HAUNTS)
		if float(def.get("rise", 0.0)) > 0.0:
			want.append(Breakable.RISES)
		loose += want.size()
		var got: Array = Breakable.looses(String(k))
		got.sort()
		want.sort()
		if got != want:
			bad.append("%s looses %s, not %s" % [k, _list(got), _list(want)])
	_ok(bot, "looses", bad.is_empty() and loose > 0, "%d things can come out of %d sorts of breakable; wrong: %s" % [loose,
		Breakable.KINDS.size(), _list(bad)])


## Everything the place says it can need later is in memory now, and the list names what it must: the whole
## armour of each hero there and, where there is danger, what drops, what effects are made of, what the foes
## there can bring and what the breakables there can loose, with what that can bring in turn.
static func later(bot, where: String) -> void:
	var level: Level = bot.main.level
	var ids: Array = level.later_ids()
	var absent: Array = []
	for id in ids:
		if not _in_memory(String(id)):
			absent.append(String(id))
	_ok(bot, "%s_read" % where, ids.size() > 0 and absent.is_empty(), "%d models can still be needed after the %s is built; not in memory: %s" % [
		ids.size(), where, _list(absent)])
	var must: Array = []
	var carried: Array = []
	for h in level.heroes:
		carried.append(String(h.being))
		for row in GearRig.fits(h.being):
			must.append(String(row["asset"]))
		if level is Hub:                                 # the set the Armourer's stand can show for that hero
			for row in GearRig.stand_rows(h.being):
				must.append(String(row["asset"]))
	var for_armour: int = must.size()
	if level.danger:
		must.append_array(["item_ember_token", "item_flask"])
		for fx in FxLib.ids():
			must.append_array(FxLib.deps(String(fx)).get("models", []))
		for e in level.enemies:
			for k in Enemy.brings(e.type_id):
				must.append_array(Enemy.model_ids(String(k)))
		for b in level.breakables:
			for k in Breakable.looses(b.kind):
				must.append_array(Enemy.model_ids(String(k)))
				for c in Enemy.brings(String(k)):          # what a loosed kind can bring in turn
					must.append_array(Enemy.model_ids(String(c)))
	var unnamed: Array = []
	for id in must:
		if not ids.has(id) and not unnamed.has(id):
			unnamed.append(String(id))
	_ok(bot, "%s_named" % where, must.size() > 0 and unnamed.is_empty(), "%d models it must name (%d of them %s %s); not named: %s" % [
		must.size(), for_armour, "carried by, or shown on the forge's stand for," if level is Hub else "carried by", _list(carried),
		_list(unnamed)])


## The things that happen in play, done one after another on a place that is on screen. None may read a
## model from disk. `st` is the gear of the hero of being `mender` if a piece of it was broken on the way in.
static func quiet(bot, where: String, st: Dictionary, mender: String) -> void:
	var main = bot.main
	var level: Level = main.level
	var hero: Hero = main.hero
	var at: Vector3 = hero.global_position
	var wearer: Hero = null
	for h in level.heroes:
		if is_instance_valid(h) and String(h.being) == mender:
			wearer = h
	var foe: Enemy = null
	if level.danger:
		foe = level.spawn_enemy("goblin", level.random_open_near(at, 3.0), {"awake": true})     # the test's own: read before the mark
	_mark()
	var did: Array = []
	var undrawn := false          # a mend that drew nothing proves nothing about reading armour
	if not st.is_empty():
		# the piece broken on the way in, mended here (a well, the Armourer)
		var before := 0
		var drawn := 0
		if wearer != null and wearer.gear_rig != null:
			before = wearer.gear_rig.count_drawn()
		Gear.repair(st, "chest")
		if wearer != null and wearer.gear_rig != null:
			wearer.gear_changed()
			drawn = wearer.gear_rig.count_drawn()
		undrawn = drawn <= before
		did.append("a mended piece of armour on the %s (pieces drawn: %d before, %d after)" % [
			mender if wearer != null else "%s, who is not there" % mender, before, drawn])
	if level.danger:
		level.drop_embers(at + Vector3(1.5, 0, 0), 30)
		var flask := Pickup.new()
		flask.setup("flask", 1)
		level.add_child(flask)
		flask.global_position = at + Vector3(-1.5, 0.4, 0)
		did.append("embers and a flask on the ground")
		var played := 0
		for fx in FxLib.ids():
			if not (FxLib.deps(String(fx)).get("models", []) as Array).is_empty():
				FxLib.play(level, String(fx), at + Vector3(0, 0, 2.5))
				played += 1
		did.append("%d effects made of models" % played)
		FxFall.drop(level, at + Vector3(2.0, 0, 2.0), 0.6, "meteor", Color(1.0, 0.5, 0.2))
		FxFall.drop(level, at + Vector3(-2.0, 0, 2.0), 0.6, "icicle", Color(0.6, 0.9, 1.0))
		did.append("a meteor and an icicle")
		foe.add_status("freeze", 1.0)
		foe.add_status("root", 1.0)
		did.append("a foe frozen and rooted")
		var brought := 0
		for e in level.enemies.duplicate():
			if not is_instance_valid(e) or e == foe:
				continue
			for k in Enemy.brings(e.type_id):
				level.spawn_enemy(String(k), level.random_open_near(at, 4.0), {"awake": false})
				brought += 1
		var loosed := 0
		var sorts: Array = []
		for b in level.breakables:
			if is_instance_valid(b) and not sorts.has(b.kind):
				sorts.append(b.kind)
				for k in Breakable.looses(b.kind):
					level.spawn_enemy(String(k), level.random_open_near(at, 4.0), {"awake": false})
					loosed += 1
		did.append("%d things brought by the foes there, %d loosed by its breakables" % [brought, loosed])
	await bot._wait(2.5)                                 # parts of an effect that come a moment later
	var read: Array = _read_since()
	var n: int = Assets.loads - _loads_mark
	_ok(bot, "%s_quiet" % where, n == 0 and did.size() > 0 and not undrawn, "%s: %d models read from disk (%s)%s" % ["; ".join(did), n, _list(read),
		" (the mend drew no piece again: it proves nothing)" if undrawn else ""])


## Foes that call others, split, or call at a phase, and breakables that loose things, put on a floor by the
## test (so this does not hang on what the floor happened to be built with): once the place has read what
## they can bring, bringing it reads nothing.
static func called(bot) -> void:
	var main = bot.main
	var level: Level = main.level
	var at: Vector3 = main.hero.global_position
	var kinds: Array = []
	for k in Enemy.TYPES:
		if not Enemy.brings(String(k)).is_empty():
			kinds.append(String(k))
	for k in kinds:
		level.spawn_enemy(String(k), level.random_open_near(at, 5.0), {"awake": false})
	for sort in Breakable.KINDS:
		if not Breakable.looses(String(sort)).is_empty():
			var b := Breakable.new().setup(level, String(sort), level.random_open_near(at, 5.0))
			level.add_child(b)                           # it puts itself on the level's list
	main.read_later()
	_mark()                                              # reading them was this test's doing; from here on, nothing
	var brought: Array = []
	for k in kinds:
		for b in Enemy.brings(String(k)):
			if not brought.has(b):
				brought.append(String(b))
	for sort in Breakable.KINDS:
		for b in Breakable.looses(String(sort)):
			if not brought.has(b):
				brought.append(String(b))
	for b in brought:
		level.spawn_enemy(String(b), level.random_open_near(at, 5.0), {"awake": false})
	await bot._wait(2.5)
	var read: Array = _read_since()
	var n: int = Assets.loads - _loads_mark
	_ok(bot, "called", n == 0 and brought.size() >= 3, "%d kinds that bring others put on the floor (%s); the %d kinds they bring (%s) then cost %d reads from disk (%s)" % [
		kinds.size(), _list(kinds), brought.size(), _list(brought), n, _list(read)])


## A breakable broken in the middle of play looses a ghost or a skeleton. What such a kind can bring in turn
## (Enemy.brings: a call, a split) must be among what the place read ahead, as what the foes there bring is
## (the tests "<place>_named" check that on each place). A ghost and a skeleton bring nothing today, so that check
## cannot fail on them: here the rule the place follows (Level.with_brought) is given, as if a breakable loosed
## them, every kind that does bring others, and what they bring must come with them.
static func loosed_ready(bot) -> void:
	var loosed: Array = []
	for sort in Breakable.KINDS:
		for k in Breakable.looses(String(sort)):
			if not loosed.has(k):
				loosed.append(String(k))
	var brought: Array = []
	for k in loosed:
		brought.append_array(Enemy.brings(String(k)))
	var bringers: Array = []
	var left_out: Array = []
	for k in Enemy.TYPES:
		if not Enemy.brings(String(k)).is_empty():
			bringers.append(String(k))
	var followed: Array = Level.with_brought(bringers)
	for k in bringers:
		for c in Enemy.brings(String(k)):
			if not followed.has(c) and not left_out.has(c):
				left_out.append(String(c))
	_ok(bot, "loosed_ready", bringers.size() > 0 and left_out.is_empty(),
		"kinds a breakable can loose: %s (they bring %s today); %d kinds that bring others, if loosed, would leave out: %s" % [
		_list(loosed), _list(brought), bringers.size(), _list(left_out)])


## Chaos chosen at the Ordeal Board wakes the second hero in the town at once. Its models are read then and
## there, which is a pause at a menu and not a hitch in a fight: so the play log writes that down as what it is
## (a "companion_wake" line with the files and the time), and not as models read in the middle of play.
static func wake(bot) -> void:
	var main = bot.main
	var was: int = Save.mode()
	_mark()
	var before: int = PlayLogRules._of(PlayLogRules.read_log(), "companion_wake").size()
	Save.settings["mode"] = G.Mode.CHAOS
	main.mode_changed()
	await bot._wait(1.0)
	var woke: Array = PlayLogRules._of(PlayLogRules.read_log(), "companion_wake")
	var line: Dictionary = woke[-1] if woke.size() > before else {}
	var hitches: Array = _read_so_far().slice(_lines_mark)
	var other = main.companion
	var there: bool = other != null and is_instance_valid(other)
	var files: Array = line.get("files", []) if line.get("files") is Array else []
	var good: bool = there and hitches.is_empty() and files.size() > 0 and line.has("load_ms")
	if good:
		good = String(line.get("being", "")) == String(other.being) and Assets.loads - _loads_mark == files.size()
	_ok(bot, "wake", good, "%s woke beside the hero; its line names %d files read; %d models written down as read in the middle of play (%s)" % [
		String(other.being) if there else "nobody", files.size(), hitches.size(), _list(hitches)])
	Save.settings["mode"] = was
	main.mode_changed()


## The second hero woken in a town that was built without it (Chaos chosen at the Ordeal Board), with a piece of
## its armour broken: that piece is not drawn on it, so drawing it did not read it. After the heroes are swapped
## (Tab, Main._swap) the woken hero is the one played, the Armourer's forge opens on it, and its Mend mends that
## piece. Waking it reads its whole armour all the same (Main.mode_changed), so the mend reads nothing from disk in
## the middle of play. The test swaps, then mends as the forge's Mend does: Gear.repair on the set of main.life's
## being, then Main.gear_changed.
static func partner_ready(bot) -> void:
	var main = bot.main
	var was: int = Save.mode()
	var partner: String = String(main._partner_of(String(bot.being)))
	var st: Dictionary = Gear.state(partner) if Gear.has_set(partner) else {}
	_break_chest(st)
	Save.settings["mode"] = G.Mode.NORMAL
	await main.enter_hub(false)                          # built alone: nothing of the partner's is read for it
	await bot._frames(4)
	Save.settings["mode"] = G.Mode.CHAOS
	main.mode_changed()
	await bot._wait(1.0)
	var other = main.companion
	var there: bool = other != null and is_instance_valid(other) and String(other.being) == partner
	_mark()
	var before := 0
	var drawn := 0
	if there and other.gear_rig != null:
		before = other.gear_rig.count_drawn()
	main._swap()
	var played: String = String(main.life.get("being", ""))
	if there and played == partner:
		Gear.repair(Gear.state(played), "chest")
		main.gear_changed("mend", "chest")
		if other.gear_rig != null:
			drawn = other.gear_rig.count_drawn()
	await bot._wait(1.0)
	var read: Array = _read_since()
	var n: int = Assets.loads - _loads_mark
	_ok(bot, "partner_ready", there and not st.is_empty() and played == partner and drawn > before and n == 0,
		"%s woke beside the hero in the town; after the swap the one played is %s, and the forge's Mend mends its broken chest (pieces drawn: %d before, %d after): %d models read from disk (%s)" % [
		partner if there else "nobody", played, before, drawn, n, _list(read)])
	if played == partner:
		main._swap()                                     # back to the hero the scene began with
	Save.settings["mode"] = was
	main.mode_changed()


## The asset of each row, in order.
static func _assets(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		out.append(String(row["asset"]))
	return out


## The stand beside the Armourer's anvil is built again in the set of the hero played (main.life) whenever the forge
## does something (Hub.forge_changed), and a being in plate of its own (the Knight) shows on it a set listed apart
## from what it wears (GearRig.stand_rows). The town built as the other being with that one beside it (Chaos); the
## heroes swapped (Tab); a worn piece of the hero now played mended as the forge's Mend does: the stand is built in
## that hero's set, and nothing may be read from disk. The stand shows the next form of every piece, so what the
## skins of those forms are made with (GearRig.skin: three textures of a piece's own for its second form, the
## being's clad texture for its third) must be read too, for both heroes, while the town is built: Assets.texture is
## not counted among the reads of models, so, as skin_ready does, this looks in its cache. The test begins a life in
## the scene's save when the being it builds the town as has none; it puts back main.life and the save's last life.
static func stand_ready(bot) -> void:
	var main = bot.main
	var was: int = Save.mode()
	var was_life: Dictionary = main.life
	var had_last: bool = Save.meta.has("last_life")
	var was_last = Save.meta.get("last_life")
	var shown := ""                                      # the being whose stand shows pieces it does not wear
	for b in [String(bot.being), String(main._partner_of(String(bot.being)))]:
		if Gear.has_set(b) and _assets(GearRig.stand_rows(b)) != _assets(GearRig.fits(b)):
			shown = b
	var built_as: String = String(main._partner_of(shown)) if shown != "" else String(bot.being)
	# being -> every texture the stand can come to show for it, written down here from the fit table and GearRig.CLAD
	var want := {}
	var absent: Array = []                               # named here, but no texture of the game
	for b in [shown, built_as]:
		var ids: Array = []
		if b != "":
			for row in GearRig.stand_rows(b):
				if Gear.SLOTS.has(String(row["slot"])):
					for part in ["albedo", "orm", "normal"]:
						var id := "skin_%s_t2_%s" % [String(row["asset"]), part]
						if not ids.has(id):
							ids.append(id)
			if GearRig.CLAD.has(b):
				ids.append(String(GearRig.CLAD[b]["tex"]))
		for id in ids:
			if not Assets.textures.has(id) and not absent.has(id):
				absent.append(String(id))
			Assets._tex_cache.erase(id)                  # read again by the town, or not before the press
		want[b] = ids
	main.life = Save.living_of(built_as) if Save.living_of(built_as) != null else Save.begin_life(built_as)
	Save.settings["mode"] = G.Mode.CHAOS
	await main.enter_hub(false)
	await bot._frames(4)
	var beside: String = String(main.companion.being) if main.companion != null and is_instance_valid(main.companion) else "nobody"
	var unread: Array = []
	for b in want:
		for id in want[b]:
			if not Assets._tex_cache.has(id) and not unread.has(id):
				unread.append(String(id))
	var counted: bool = shown != "" and (want[shown] as Array).size() > 0 and (want[built_as] as Array).size() > 0
	_mark()
	main._swap()
	var played: String = String(main.life.get("being", ""))
	var st: Dictionary = Gear.state(played) if Gear.has_set(played) else {}
	var mended := false
	if not st.is_empty() and Gear.form(st, "chest") > 0:
		st["chest"]["dur"][Gear.form(st, "chest") - 1] *= 0.5      # worn down, as a floor leaves it
		Gear.repair(st, "chest")
		main.gear_changed("mend", "chest")
		mended = true
	await bot._wait(1.0)
	var read: Array = _read_since()
	var n: int = Assets.loads - _loads_mark
	_ok(bot, "stand_ready", shown != "" and played == shown and mended and n == 0 and counted and absent.is_empty() and unread.is_empty(),
		"the town built as %s with %s beside it; after the swap the one played is %s, and the forge's Mend %s: %d models read from disk (%s); the stand can show %d textures for %s and %d for %s (not textures of the game: %s); not read before the press: %s" % [
		built_as, beside, played, "builds the stand again in its set" if mended else "HAD NOTHING TO MEND", n, _list(read),
		(want[shown] as Array).size(), shown if shown != "" else "nobody", (want[built_as] as Array).size(), built_as, _list(absent), _list(unread)])
	if played == shown:
		main._swap()
	Save.settings["mode"] = was
	main.mode_changed()
	main.life = was_life
	if had_last:
		Save.meta["last_life"] = was_last
	else:
		Save.meta.erase("last_life")


## A broken piece is not drawn on the way into a place, so the skin of its form is not made. Patched at an Ember
## Well it is drawn again in that skin, and what the skin is made with is read from disk the first time it is
## needed: it must be read before the place is shown, not at the well. The first form has nothing of its own (it
## is the piece's own material); the second is made with three textures of the piece's own (GearRig.skin), the
## third with the clad texture of the being (GearRig.CLAD). So the mender's chest goes in broken in its second
## form and another piece of it in its third. Assets.texture is not counted among the reads of models, so this
## looks in its cache. Run in Chaos, where the mender is there.
static func skin_ready(bot, st: Dictionary, mender: String) -> void:
	var main = bot.main
	var slots := {2: "chest", 3: ""}                     # form -> the slot that goes in broken in it
	if mender != "":
		for slot in Gear.SLOTS:
			for row in GearRig.fits(mender):
				if slot != "chest" and String(slots[3]) == "" and String(row.get("slot", "")) == slot:
					slots[3] = slot
	var want := {2: [], 3: []}                           # form -> the textures its patched look needs
	if mender != "":
		for row in GearRig.fits(mender):
			if String(row.get("slot", "")) == "chest":
				for part in ["albedo", "orm", "normal"]:
					want[2].append("skin_%s_t2_%s" % [String(row["asset"]), part])
		if GearRig.CLAD.has(mender):
			want[3].append(String(GearRig.CLAD[mender]["tex"]))
	var exist := 0
	for f in want:
		for id in want[f]:
			if Assets.textures.has(id):
				exist += 1
			Assets._tex_cache.erase(id)                  # read again by the place, or not before the well
	var was := {}
	if not st.is_empty():
		for f in slots:
			var slot := String(slots[f])
			if slot != "":
				was[slot] = [int(st[slot]["worn"]), float(st[slot]["dur"][f - 1])]
				st[slot]["dur"][f - 1] = 0.0             # this form, owned and broken, is the one worn
				st[slot]["worn"] = f
	await main.enter_floor(2)
	await bot._frames(4)
	var unread: Array = []
	for f in want:
		for id in want[f]:
			if not Assets._tex_cache.has(id):
				unread.append(String(id))
	var wearer: Hero = null
	for h in main.level.heroes:
		if is_instance_valid(h) and String(h.being) == mender:
			wearer = h
	var before := 0
	var drawn := 0
	var patched: Array = []
	if wearer != null and wearer.gear_rig != null and not st.is_empty():
		before = wearer.gear_rig.count_drawn()
		for i in was.size():                             # a well patches the worst piece: one, then the other
			Gear.patch(st)
		wearer.gear_changed()
		drawn = wearer.gear_rig.count_drawn()
		for f in slots:
			if String(slots[f]) != "" and int(wearer.gear_rig.shown.get(slots[f], 0)) == f:
				patched.append("the %s in form %d" % [slots[f], f])
	_ok(bot, "skin_ready", (want[2] as Array).size() == 3 and (want[3] as Array).size() == 1 and exist == 4 and unread.is_empty()
		and patched.size() == 2,
		"%d textures for the second form of the %s's chest, %d for the third form of its %s (%d of them exist); not read before the patch at the well: %s; drawn again after it: %s (pieces drawn: %d before, %d after)" % [
		(want[2] as Array).size(), mender if wearer != null else "%s, who is not there" % mender, (want[3] as Array).size(),
		String(slots[3]) if String(slots[3]) != "" else "nothing", exist, _list(unread), _list(patched), before, drawn])
	if not st.is_empty():
		for f in slots:
			var slot := String(slots[f])
			if was.has(slot):
				st[slot]["worn"] = int(was[slot][0])
				st[slot]["dur"][f - 1] = float(was[slot][1])
		if wearer != null:
			wearer.gear_changed()


## Every place entered wrote its line, with how long it took to build, how much of that was reading models
## and which: that is what a play log from the owner's PC is read for.
static func lines(bot) -> void:
	var events: Array = PlayLogRules.read_log()
	var seen: Array = []
	var bad: Array = []
	for kind in ["floor_enter", "dive_enter", "town_enter"]:
		for e in PlayLogRules._of(events, kind):
			seen.append(kind)
			var good: bool = e.has("build_ms") and e.has("load_ms") and e.get("files") is Array
			if good:
				good = float(e["build_ms"]) >= float(e["load_ms"]) and float(e["load_ms"]) >= 0.0 and (e["files"] as Array).size() > 0
			if not good:
				bad.append(kind)
	_ok(bot, "lines", bad.is_empty() and seen.has("floor_enter") and seen.has("dive_enter") and seen.has("town_enter"),
		"lines written for %s; malformed: %s" % [_list(seen), _list(bad)])


## The Rig Lab, a button on the title, is not play: it reads from disk every character it shows, one at a time,
## and those reads are not hitches in play. So the play log writes no "model_read" line for them; it writes that
## the title and then the lab were entered ("title_enter", "lab_enter"), so that the time there is not counted as
## the last place's.
static func lab(bot) -> void:
	var main = bot.main
	var titles: int = PlayLogRules._of(PlayLogRules.read_log(), "title_enter").size()
	var labs: int = PlayLogRules._of(PlayLogRules.read_log(), "lab_enter").size()
	main.show_title()
	await bot._frames(2)
	var loads_before: int = Assets.loads
	var lines_before: int = PlayLogRules._of(PlayLogRules.read_log(), "model_read").size()
	await main.open_rig_lab()
	var shown: Array = []
	if main.level is RigLab:
		var stage: RigLab = main.level
		shown.append(String(stage.ids[stage.index]))
		for i in [1, 2]:
			await bot._frames(2)
			stage.show_char(i)
			shown.append(String(stage.ids[stage.index]))
	await bot._frames(3)
	var events: Array = PlayLogRules.read_log()
	var written: int = PlayLogRules._of(events, "model_read").size() - lines_before
	var n: int = Assets.loads - loads_before
	var titled: bool = PlayLogRules._of(events, "title_enter").size() > titles
	var labbed: bool = PlayLogRules._of(events, "lab_enter").size() > labs
	_ok(bot, "lab", shown.size() == 3 and n >= 3 and written == 0 and titled and labbed,
		"%d characters shown in the Rig Lab (%s), %d models read from disk; written down as read in the middle of play: %d; title_enter %s; lab_enter %s" % [
		shown.size(), _list(shown), n, written, "written" if titled else "missing", "written" if labbed else "missing"])
