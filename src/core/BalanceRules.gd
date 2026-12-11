extends RefCounted
## Self-tests for the balance numbers: each rule that src/core/Tune.gd holds is what the game uses. Each prints one
## "BALANCE TEST <name>: ... -> ok" line (or FAILED); see AutoBot's scene "balancerules" and
## tools/ci/balance_test.sh. No class_name: AutoBot loads it by its path.
##
##   tune_foe   a goblin of floor level 4, at Heat 0 and Chaos 0, has the health, damage, experience and embers that
##              Tune.FOE_SCALE gives it (24 × 1.75 = 42 health, 7 × 1.39 = 9.73 damage)
##
## The Chaos Lord governor (Tune.LORD; Save.crown_or_feed, Save.govern_lords, Dungeon.lord_fate, Enemy.setup and
## Enemy.crown):
##   lords_capped      three deaths on one floor: two lords, and the third's embers feed the strongest
##   no_champion_lord  a champion or a boss hoards, it is never crowned; a full floor feeds, else a new lord
##   lord_strength     a lord's health and damage over a plain foe's of its level, fed 0, 1, 2 and past the cap
##   elite_lord_affix  a lord born of an elite keeps the affix's name and blow, and only the lord's strength
##   crown_in_session  the foe that kills is crowned at once: health ×1.5, or ×1.25 for an elite
##   old_lords_merged  a save read with four lords on a floor keeps the strongest two, which take the rest
##   champ_hoard       a champion drops the hoard of the lives it took on top of its own embers
##   no_empty_lord     a death that carried nothing crowns no lord and feeds none
##   lord_marked       a floor with lords marks their rooms for the map and names them in one toast on the way in;
##                     a slain lord's mark goes
##   lords_apart       as many lords as rooms they may stand in: each stands in a room of its own
##   feed_named        a death on a full floor says, in plain words, which foe killed and which lord takes the embers
##   twin_lords_merged two copies of one record in an old save: one stays, the other is merged into the strongest
##
## The Emberbrand (Tune.SWORD; Hero.recompute, Dungeon.sword_here, Enemy.setup and Enemy.wake):
##   sword_ratio         the Knight's damage at level 1 is 18.7, ×1.35 with the sword
##   sword_here          a lost sword waits on the floor where it was lost, surely after two dry floors, else 35% + 7%
##                       a point of Luck
##   warden_gate         the Warden made for a hero without the sword: health ×0.75, his phase at 35%, a line on
##                       his bar
##   warden_wakes_armed  made weaker, he wakes at full strength once the hero has drawn the sword
##   warden_floor_built  made with his floor, before the hero comes in: the life about to enter says
##   warden_wakes_hurt   hurt in his sleep, he keeps his share of health when he wakes at full strength
##   bar_note_clear      the boss bar's line about him is drawn clear of his statuses' row, inside the window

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


# --- 2. the Chaos Lord governor: Tune.LORD ---------------------------------------------------------------------

## A function the governor adds, looked for by name: a test that runs before it exists says FAILED for that
## reason (a call of a function that is not there would be a script error and stop the scene). The new functions
## are called through untyped handles for the same reason.
static func _missing(bot, test: String, obj: Object, fn: String) -> bool:
	if obj.has_method(fn):
		return false
	_ok(bot, test, false, "%s has no function %s" % [str(obj.get_script().resource_path.get_file()), fn])
	return true


## A lord's record, as Dungeon.on_hero_death writes it.
static func _lord(kind: String, floor_index: int, embers: int, kills: int = 1, affix: String = "") -> Dictionary:
	return {"id": "lord_test_%s_%d" % [kind, embers], "floor": floor_index, "type": kind, "affix": affix,
		"name": "Test %s" % kind, "embers": embers, "level": 2, "victim": "Test I", "kills": kills}


## A foe of this kind beside the hero, made with these options, outside every room.
static func _foe(level: Dungeon, kind: String, opts: Dictionary = {}) -> Enemy:
	var at: Vector3 = level.living_heroes()[0].global_position + Vector3(6.0, 0.0, 0.0)
	var o: Dictionary = {"room": -1, "level": level.level_scale}
	o.merge(opts, true)
	return level.spawn_enemy(kind, at, o)


static func _gone(level: Dungeon, foes: Array) -> void:
	for e in foes:
		level.enemies.erase(e)
		(e as Node).queue_free()


## The embers lying on the floor, not yet picked up.
static func _embers_lying(level: Dungeon) -> int:
	var n := 0
	for p in level.pickups:
		if is_instance_valid(p) and p.kind == "ember" and not p.collected:
			n += int(p.amount)
	return n


static func lords_capped(bot) -> void:
	var t := "lords_capped"
	if _missing(bot, t, Save, "crown_or_feed"):
		return
	var save = Save
	var was: Array = Save.world["chaos_lords"]
	Save.world["chaos_lords"] = []
	save.crown_or_feed(_lord("goblin", 1, 100))
	var second: Dictionary = save.crown_or_feed(_lord("skeleton", 1, 300))
	var third: Dictionary = save.crown_or_feed(_lord("golem_emerald", 1, 50))
	var here: Array = Save.lords_on(1)
	var said: Array = here.map(func(l): return "%s %d embers %d kills" % [l["type"], int(l["embers"]), int(l["kills"])])
	Save.world["chaos_lords"] = was
	# the rule written out: the third death finds two lords on the floor and feeds the strongest, the skeleton lord
	# of 300: 300 + 50 = 350 embers, 1 + 1 = 2 kills; the goblin lord keeps its 100, and no golem lord is made
	var skel: Array = here.filter(func(l): return l["type"] == "skeleton")
	var gob: Array = here.filter(func(l): return l["type"] == "goblin")
	var good: bool = here.size() == 2 and skel.size() == 1 and gob.size() == 1 and third == skel[0] \
		and int(skel[0]["embers"]) == 350 and int(skel[0]["kills"]) == 2 and int(gob[0]["embers"]) == 100
	_ok(bot, t, good, "deaths with 100, 300 and 50 embers on floor 1 by a goblin, a skeleton and a golem: %d lords (%s)"
		% [here.size(), ", ".join(said)] + "; want 2: the skeleton 350 embers 2 kills, the goblin 100")


static func no_champion_lord(bot) -> void:
	var t := "no_champion_lord"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	if _missing(bot, t, level, "lord_fate"):
		return
	var d = level
	var champ := _foe(level, "champion_gloom")
	var warden := _foe(level, "warden")
	var gob := _foe(level, "goblin")
	var fates: Array = [d.lord_fate(champ, 0), d.lord_fate(warden, 0), d.lord_fate(gob, 2), d.lord_fate(gob, 1)]
	_gone(level, [champ, warden, gob])
	_ok(bot, t, fates == ["hoard", "hoard", "feed", "crown"], ("the fate of a death to the Gloom Champion %s, to the"
		+ " Warden %s, to a goblin with two lords on the floor %s, with one %s; want hoard, hoard, feed, crown")
		% fates)


static func lord_strength(bot) -> void:
	var t := "lord_strength"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var plain := _foe(level, "goblin")
	var foes: Array = [plain]
	var said: Array = []
	var good := true
	# the rule written out: fed = embers / 500, at most 2; health ×(2.2 + 0.6 fed), damage ×(1.3 + 0.1 fed)
	var want := {0: [2.2, 1.3], 500: [2.8, 1.4], 1000: [3.4, 1.5], 2000: [3.4, 1.5]}
	for embers in want:
		var l := _foe(level, "goblin", {"lord": _lord("goblin", 1, embers)})
		foes.append(l)
		var hp_r: float = l.max_hp / plain.max_hp
		var dmg_r: float = l.base_dmg / plain.base_dmg
		good = good and absf(hp_r - want[embers][0]) < 0.01 and absf(dmg_r - want[embers][1]) < 0.01
		said.append("%d embers: health ×%.2f (%.1f), damage ×%.2f (%.1f)" % [embers, hp_r, want[embers][0], dmg_r,
			want[embers][1]])
	_gone(level, foes)
	_ok(bot, t, good, "goblin lords of floor level %d over a plain goblin: %s" % [level.level_scale, "; ".join(said)])


static func elite_lord_affix(bot) -> void:
	var t := "elite_lord_affix"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var plain := _foe(level, "goblin")
	var l := _foe(level, "goblin", {"lord": _lord("goblin", 1, 0, 1, "burning"), "affix": "burning"})
	var aff: Dictionary = Enemy.AFFIXES["burning"]
	var hp_r: float = l.max_hp / plain.max_hp
	var good: bool = l.display_name.contains(String(aff["label"])) and l.on_hit_effect == String(aff["on_hit"]) \
		and l.affix == "burning" and absf(hp_r - 2.2) < 0.01
	_ok(bot, t, good, "a goblin lord born of a Burning elite, fed nothing: named '%s', its blow '%s' (%s), health ×%.2f"
		% [l.display_name, l.on_hit_effect, aff["on_hit"], hp_r] + " over a plain goblin (2.2: the lord's own, not the"
		+ " elite's on top)")
	_gone(level, [plain, l])


static func crown_in_session(bot) -> void:
	var t := "crown_in_session"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var gob := _foe(level, "goblin")
	var elite := _foe(level, "goblin", {"affix": "burning"})
	if _missing(bot, t, gob, "crown"):
		_gone(level, [gob, elite])
		return
	var g = gob
	var el = elite
	var gob_hp: float = gob.max_hp
	var elite_hp: float = elite.max_hp
	g.crown(_lord("goblin", 1, 100))
	el.crown(_lord("goblin", 1, 120, 1, "burning"))
	var r_gob: float = gob.max_hp / gob_hp
	var r_elite: float = elite.max_hp / elite_hp
	var good: bool = gob.is_lord and elite.is_lord and absf(r_gob - 1.5) < 0.01 and absf(r_elite - 1.25) < 0.01 \
		and is_equal_approx(gob.hp, gob.max_hp) and is_equal_approx(elite.hp, elite.max_hp)
	_ok(bot, t, good, ("crowned where it killed: a goblin's health ×%.2f (1.5), a Burning goblin's ×%.2f (1.25),"
		+ " lords %s %s") % [r_gob, r_elite, gob.is_lord, elite.is_lord])
	_gone(level, [gob, elite])


static func old_lords_merged(bot) -> void:
	var t := "old_lords_merged"
	var path := "user://balance_lords_test.json"
	var original: Dictionary = Save.data
	var copy: Dictionary = original.duplicate(true)
	# a save from before the governor: four lords on floor 1, one on floor 2
	copy["world"]["chaos_lords"] = [_lord("goblin", 1, 100, 1), _lord("skeleton", 1, 400, 3),
		_lord("bat", 1, 0, 1), _lord("golem_emerald", 1, 250, 2), _lord("slinger", 2, 30, 1)]
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(copy))
	f.close()
	var status: String = Save.read_from(path)
	var lords: Array = Save.world["chaos_lords"].duplicate(true)
	Save.data = original
	DirAccess.remove_absolute(path)
	var one: Array = lords.filter(func(l): return int(l["floor"]) == 1)
	var two: Array = lords.filter(func(l): return int(l["floor"]) == 2)
	var said: Array = lords.map(func(l): return "%s on %d: %d embers %d kills" % [l["type"], int(l["floor"]),
		int(l["embers"]), int(l["kills"])])
	# the rule written out: the skeleton (400) and the golem (250) stay; the goblin's 100 and the bat's 0 embers and
	# their 2 kills go to the strongest, the skeleton: 500 embers, 5 kills; floor 1 still holds 750 and 7 in all
	var skel: Array = one.filter(func(l): return l["type"] == "skeleton")
	var golem: Array = one.filter(func(l): return l["type"] == "golem_emerald")
	var good: bool = status == "ok" and one.size() == 2 and skel.size() == 1 and golem.size() == 1 \
		and int(skel[0]["embers"]) == 500 and int(skel[0]["kills"]) == 5 and int(golem[0]["embers"]) == 250 \
		and int(golem[0]["kills"]) == 2 and two.size() == 1 and int(two[0]["embers"]) == 30
	_ok(bot, t, good, "a save read (%s) with four lords on floor 1 and one on floor 2: %s; want the skeleton 500 embers"
		% [status, "; ".join(said)] + " 5 kills and the golem 250 and 2 on floor 1, the slinger 30 on floor 2")


static func champ_hoard(bot) -> void:
	var t := "champ_hoard"
	var hero: Hero = await _fresh(bot)
	var level: Dungeon = bot.main.level
	# the hoard is the floor's, whatever the cycle: lives taken in one cycle, the champion felled in the next (an
	# optional champion can outlive the cycle that fed it)
	var key := "champ_hoard_f%d" % level.floor_index
	var cycle_was: int = int(Save.world.get("cycle", 0))
	var opened_key := "champ_f%d_c%d" % [level.floor_index, cycle_was + 1]
	if not Save.world.has("boss_hoard"):
		Save.world["boss_hoard"] = {}
	var hoards: Dictionary = Save.world["boss_hoard"]
	var hoard_was = hoards.get(key)
	var opened_was = Save.world["opened"].get(opened_key)
	hoards[key] = 120
	var champ := _foe(level, "champion_gloom")
	var own: int = champ.ember_drop + champ.held_embers
	var before: int = _embers_lying(level)
	Save.world["cycle"] = cycle_was + 1
	level.on_enemy_death(champ, hero)
	Save.world["cycle"] = cycle_was
	var dropped: int = _embers_lying(level) - before
	var left: int = int(hoards.get(key, 0))
	# put the world back: the hoard and the opened mark this death wrote
	if hoard_was == null:
		hoards.erase(key)
	else:
		hoards[key] = hoard_was
	if opened_was == null:
		Save.world["opened"].erase(opened_key)
	else:
		Save.world["opened"][opened_key] = opened_was
	_gone(level, [champ])
	_ok(bot, t, dropped - own == 120 and left == 0, ("a Gloom Champion with 120 in its hoard (%s, written in cycle %d)"
		+ " dies in cycle %d: %d embers dropped, its own %d, so %d more (120); %d left in the hoard (0)")
		% [key, cycle_was, cycle_was + 1, dropped, own, dropped - own, left])


static func no_empty_lord(bot) -> void:
	var t := "no_empty_lord"
	if _missing(bot, t, Save, "crown_or_feed"):
		return
	var save = Save
	var was: Array = Save.world["chaos_lords"]
	Save.world["chaos_lords"] = []
	var first: Dictionary = save.crown_or_feed(_lord("goblin", 1, 0))
	var on_empty: int = Save.lords_on(1).size()
	save.crown_or_feed(_lord("skeleton", 1, 300))
	save.crown_or_feed(_lord("bat", 1, 200))
	var fed: Dictionary = save.crown_or_feed(_lord("slinger", 1, 0))
	var here: Array = Save.lords_on(1)
	Save.world["chaos_lords"] = was
	var skel: Array = here.filter(func(l): return l["type"] == "skeleton")
	var good: bool = first.is_empty() and on_empty == 0 and fed.is_empty() and here.size() == 2 and skel.size() == 1 \
		and int(skel[0]["embers"]) == 300 and int(skel[0]["kills"]) == 1
	_ok(bot, t, good, ("a death carrying 0 embers on an empty floor: %d lords after; on a full floor: the strongest %s"
		+ "; want no lord, and the skeleton still 300 embers 1 kill") % [on_empty, ", ".join(skel.map(
			func(l): return "%d embers %d kills" % [int(l["embers"]), int(l["kills"])]))])


static func lord_marked(bot) -> void:
	var t := "lord_marked"
	var was: Array = Save.world["chaos_lords"]
	# named as G.chaos_lord_name names a lord: each name holds a comma of its own
	var gob_lord: Dictionary = _lord("goblin", 1, 200)
	gob_lord["name"] = "Vorgath, Goblin Scout the Kindled"
	var sling_lord: Dictionary = _lord("slinger", 1, 100)
	sling_lord["name"] = "Malrim, Goblin Slinger the Gorged"
	Save.world["chaos_lords"] = [gob_lord, sling_lord]
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var marks: Array = level.rooms.filter(func(r): return r.has("lord")).map(func(r): return String(r["lord"]))
	marks.sort()
	var want_toast: String = ("Vorgath, Goblin Scout the Kindled and Malrim, Goblin Slinger the Gorged wait in %s."
		% level.title)
	var toasts: Array = (bot.main.hud._toasts as Array).map(func(x): return String(x[0]))
	var toasted: int = toasts.count(want_toast)
	# the goblin lord slain: its room's mark goes, unless the slinger lord stands in the same room
	var lords: Array = level.enemies.filter(func(e): return is_instance_valid(e) and e.is_lord)
	var gob: Array = lords.filter(func(e): return e.type_id == "goblin")
	var after: Array = []
	if gob.size() == 1:
		gob[0].alive = false
		level.on_enemy_death(gob[0], bot.main.hero)
		after = level.rooms.filter(func(r): return r.has("lord")).map(func(r): return String(r["lord"]))
		_gone(level, gob)
	# the floor entered again with the one lord left: one name, "waits"
	await _fresh(bot)
	var want_one: String = "Malrim, Goblin Slinger the Gorged waits in %s." % (bot.main.level as Dungeon).title
	var toasted_one: int = (bot.main.hud._toasts as Array).map(func(x): return String(x[0])).count(want_one)
	Save.world["chaos_lords"] = was
	var good: bool = marks == ["Malrim, Goblin Slinger the Gorged", "Vorgath, Goblin Scout the Kindled"] \
		and toasted == 1 and gob.size() == 1 and after == ["Malrim, Goblin Slinger the Gorged"] and toasted_one == 1
	_ok(bot, t, good, ("two lords on floor 1: rooms marked %s (the goblin's and the slinger's); the toast '%s' shown"
		+ " %d times (1); the goblin lord slain, rooms marked %s (the slinger's); entered again, '%s' shown %d times"
		+ " (1)") % [str(marks), want_toast, toasted, str(after), want_one, toasted_one])


static func feed_named(bot) -> void:
	var t := "feed_named"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	if _missing(bot, t, level, "feed_words"):
		return
	var d = level
	var killer := _foe(level, "goblin", {"affix": "burning"})
	var strongest: Dictionary = _lord("slinger", 1, 300, 2, "charged")
	strongest["name"] = "Urkarn, Goblin Slinger the Gorged"
	var said: String = d.feed_words(killer, 40, strongest)
	_gone(level, [killer])
	# the killer by the name it shows (its affix's label too), and the lord that takes the embers by its shown name
	var want := "The Burning Goblin Scout that killed you gives the 40 embers you carried to Charged Urkarn, Goblin" \
		+ " Slinger the Gorged."
	_ok(bot, t, said == want, "a death to a Burning goblin on a full floor: '%s'; want '%s'" % [said, want])


## A save from before the governor can hold the same record twice (a copy, not the same one): the governor keeps
## one of them and gives the other's embers and kill to the strongest; it never takes a kept record away because
## another, removed one reads the same.
static func twin_lords_merged(bot) -> void:
	var t := "twin_lords_merged"
	var was: Array = Save.world["chaos_lords"]
	var twin: Dictionary = _lord("bat", 1, 100, 1)
	Save.world["chaos_lords"] = [_lord("skeleton", 1, 400, 1), twin, twin.duplicate(true)]
	Save.govern_lords()
	var here: Array = Save.lords_on(1)
	Save.world["chaos_lords"] = was
	var said: Array = here.map(func(l): return "%s %d embers %d kills" % [l["type"], int(l["embers"]), int(l["kills"])])
	# the rule written out: the skeleton (400) and one bat (100) stay; the other bat's 100 and 1 kill go to the
	# skeleton: 500 embers, 2 kills
	var skel: Array = here.filter(func(l): return l["type"] == "skeleton")
	var bats: Array = here.filter(func(l): return l["type"] == "bat")
	var good: bool = here.size() == 2 and skel.size() == 1 and bats.size() == 1 and int(skel[0]["embers"]) == 500 \
		and int(skel[0]["kills"]) == 2 and int(bats[0]["embers"]) == 100
	_ok(bot, t, good, "a skeleton lord of 400 and two copies of one bat lord of 100 on floor 1, governed: %s; want the"
		% ", ".join(said) + " skeleton 500 embers 2 kills and one bat 100")


static func lords_apart(bot) -> void:
	var t := "lords_apart"
	await _fresh(bot)
	var rooms: Array = (bot.main.level as Dungeon).rooms.filter(
		func(r): return r["kind"] == "normal" or r["kind"] == "chest")
	# as many lords as the floor has rooms they may stand in (a save from before the governor, as it is read, before
	# govern_lords: the floor is built from the save as it holds it)
	var was: Array = Save.world["chaos_lords"]
	var many: Array = []
	for i in rooms.size():
		many.append(_lord("goblin", 1, 10 + i))
	Save.world["chaos_lords"] = many
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var lords: Array = level.enemies.filter(func(e): return is_instance_valid(e) and e.is_lord)
	var used: Dictionary = {}
	for e in lords:
		used[e.room] = true
	Save.world["chaos_lords"] = was
	_ok(bot, t, lords.size() == rooms.size() and used.size() == rooms.size(), ("%d lords on a floor of %d rooms"
		+ " they may stand in: %d stand, in %d rooms (each in its own)") % [many.size(), rooms.size(), lords.size(),
			used.size()])


# --- 3. the Emberbrand and the Warden that waits for it: Tune.SWORD --------------------------------------------

static func sword_ratio(bot) -> void:
	var t := "sword_ratio"
	var hero: Hero = await _fresh(bot)
	hero.life["level"] = 1
	hero.recompute()
	var bare: float = hero.base_dmg
	hero.life["weapon"] = true
	hero.recompute()
	var armed: float = hero.base_dmg
	hero.life["weapon"] = false
	hero.recompute()
	# the rule's own numbers, written out: the Knight's 18.7 at level 1, ×1.35 with the sword
	var good: bool = absf(bare - 18.7) < 0.001 and absf(armed / bare - 1.35) < 0.001
	_ok(bot, t, good, "the Knight at level 1, no star or piece giving damage (%.2f): %.3f without the sword (18.7),"
		% [float(hero.bonus.get("dmg_pct", 0.0)), bare] + " %.3f with it: ×%.3f (1.35)" % [armed, armed / bare])


static func sword_here(bot) -> void:
	var t := "sword_here"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	if _missing(bot, t, level, "sword_here"):
		return
	var d = level
	# [the lost sword's record, the floor entered, Luck, the roll, whether it waits there]
	var cases: Array = [
		[{"state": "lost", "floor": 3, "misses": 0}, 3, 0.0, 0.99, true],          # the floor where it was lost
		[{"state": "lost", "floor": 3, "misses": 2}, 5, 0.0, 0.99, true],          # two dry floors: sure
		[{"state": "lost", "floor": 3, "misses": 1}, 5, 0.0, 0.5, false],          # 0.5 is not under 35%
		[{"state": "lost", "floor": 3, "misses": 1}, 5, 0.0, 0.3, true],           # 0.3 is
		[{"state": "lost", "floor": 3, "misses": 0}, 5, 1.0, 0.4, true],           # 35% + 7% of one Luck: 0.42
		[{"state": "lost", "misses": 0}, 0, 0.0, 0.99, false],                     # an old record: no floor of its own
	]
	var said: Array = []
	var good := true
	for c in cases:
		var got: bool = d.sword_here(c[0], c[1], c[2], c[3])
		good = good and got == c[4]
		said.append("floor %s, misses %d, entering %d, Luck %.0f, roll %.2f: %s (%s)" % [str(c[0].get("floor", "none")),
			int(c[0]["misses"]), c[1], c[2], c[3], got, c[4]])
	_ok(bot, t, good, "; ".join(said))


static func warden_gate(bot) -> void:
	var t := "warden_gate"
	var hero: Hero = await _fresh(bot)
	var level: Dungeon = bot.main.level
	var soft := _foe(level, "warden")
	hero.life["weapon"] = true
	hero.recompute()
	var full := _foe(level, "warden")
	hero.life["weapon"] = false
	hero.recompute()
	var r: float = soft.max_hp / full.max_hp
	var soft_ph = soft.get("phases")
	var full_ph = full.get("phases")
	var soft_note = soft.get("bar_note")
	var full_note = full.get("bar_note")
	_gone(level, [soft, full])
	# the rule's own numbers, written out: health ×0.75, the meteors from 35% instead of 50%
	var good: bool = absf(r - 0.75) < 0.001 and soft_ph == [0.35] and full_ph == [0.5] \
		and soft_note == "The Warden underestimates you." and full_note == ""
	_ok(bot, t, good, ("the Warden made for a hero without the Emberbrand: health ×%.3f of his with it (0.75), phases"
		+ " %s ([0.35]) and %s ([0.5]), the bar's line '%s' and '%s' (only without)") % [r, str(soft_ph), str(full_ph),
			str(soft_note), str(full_note)])


## The Warden is made with his floor, before the hero walks in, and the first floor's hero draws the sword on the way
## to him: he wakes at his full strength when a living hero then holds it.
static func warden_wakes_armed(bot) -> void:
	var t := "warden_wakes_armed"
	var hero: Hero = await _fresh(bot)
	var level: Dungeon = bot.main.level
	var w := _foe(level, "warden")
	var made_hp: float = w.max_hp
	hero.life["weapon"] = true
	hero.recompute()
	var full := _foe(level, "warden")
	var full_hp: float = full.max_hp
	_gone(level, [full])
	w.wake(0.0)
	var r: float = w.max_hp / full_hp
	var whole: bool = is_equal_approx(w.hp, w.max_hp)
	var ph = w.get("phases")
	var note = w.get("bar_note")
	hero.life["weapon"] = false
	hero.recompute()
	_gone(level, [w])
	var good: bool = absf(made_hp / full_hp - 0.75) < 0.001 and absf(r - 1.0) < 0.001 and whole and ph == [0.5] \
		and note == ""
	_ok(bot, t, good, ("the Warden made while the hero had no sword (health ×%.3f), woken once he drew it:"
		+ " health ×%.3f of an armed hero's Warden (1.0), unhurt %s, phases %s ([0.5]), the bar's line '%s' ('')")
		% [made_hp / full_hp, r, whole, str(ph), str(note)])


## A weaker Warden already hurt in his sleep (a blow on a sleeper wakes him through the same door) keeps the share of
## his health he had when the lift gives him his full strength.
static func warden_wakes_hurt(bot) -> void:
	var t := "warden_wakes_hurt"
	var hero: Hero = await _fresh(bot)
	var level: Dungeon = bot.main.level
	var w := _foe(level, "warden")
	w.hp = w.max_hp * 0.6
	hero.life["weapon"] = true
	hero.recompute()
	var full := _foe(level, "warden")
	var full_hp: float = full.max_hp
	_gone(level, [full])
	w.wake(0.0)
	var share: float = w.hp / w.max_hp
	var r: float = w.max_hp / full_hp
	hero.life["weapon"] = false
	hero.recompute()
	_gone(level, [w])
	_ok(bot, t, absf(share - 0.6) < 0.001 and absf(r - 1.0) < 0.001, ("the weaker Warden at 60%% of his health,"
		+ " woken once the hero drew the sword: health ×%.3f of an armed hero's Warden (1.0),"
		+ " %.0f%% of it left (60%%)")
		% [r, share * 100.0])


## The boss bar's line about the weaker Warden is drawn clear of the row of his statuses, even with every status on
## him, and inside the window. The row's place is the HUD's own: the bar w = min(900, half the canvas) wide in the
## middle, its top 118 px above the bottom; the row 26 px under that, 26 px pictures 6 px apart, a 5 px timer
## underneath (Hud._draw_boss, Hud._status_row).
static func bar_note_clear(bot) -> void:
	var t := "bar_note_clear"
	await _fresh(bot)
	var level: Dungeon = bot.main.level
	var hud = bot.main.hud
	var w := _foe(level, "warden")
	for id in Status.ORDER:
		w.add_status(id, 30.0, 1.0, w)
	var shown: int = Status.ORDER.filter(func(id): return w.statuses.has(id)).size()
	hud.boss_ref = w
	hud.record_texts = true
	await bot._frames(3)
	var drawn: Array = (hud.texts as Array).filter(func(x): return String(x[0]) == "The Warden underestimates you.")
	var sz: Vector2 = hud.size
	hud.record_texts = false
	hud.boss_ref = null
	w.statuses.clear()
	_gone(level, [w])
	var bw: float = minf(900.0, sz.x * 0.5)
	var row := Rect2(sz.x * 0.5 - bw * 0.5, sz.y - 118.0 + 26.0, shown * 32.0 - 6.0, 31.0)
	var note: Rect2 = drawn[0][1] if drawn.size() == 1 else Rect2()
	var good: bool = drawn.size() == 1 and not note.intersects(row) and Rect2(Vector2.ZERO, sz).encloses(note)
	_ok(bot, t, good, "the weaker Warden with %d statuses on a %dx%d canvas: the statuses' row %s, the bar's line drawn"
		% [shown, int(sz.x), int(sz.y), str(row)] + " %d times at %s; want once, clear of the row and inside" % [
			drawn.size(), str(note)])


## The Warden as his floor makes him, before any hero has come in: the life about to enter says whether it holds the
## sword.
static func warden_floor_built(bot) -> void:
	var t := "warden_floor_built"
	var said: Array = []
	var notes: Array = []
	for armed in [true, false]:
		await _fresh(bot)
		var main = bot.main
		main.life = Save.begin_life("knight")
		main.life["weapon"] = armed
		await main.enter_floor(0)
		await bot._frames(30)
		var boss = (main.level as Dungeon).boss
		var note: String = String(boss.bar_note) if boss != null and is_instance_valid(boss) else "(no Warden)"
		notes.append(note)
		said.append("a life %s the sword: the bar's line '%s'" % ["with" if armed else "without", note])
	_ok(bot, t, notes == ["", "The Warden underestimates you."], "the first floor built for %s; want '' with it and"
		% "; ".join(said) + " 'The Warden underestimates you.' without")


static func all(bot) -> void:
	failed = 0
	ran = 0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1]
	var tests := {"tune_foe": tune_foe, "lords_capped": lords_capped, "no_champion_lord": no_champion_lord,
		"lord_strength": lord_strength, "elite_lord_affix": elite_lord_affix, "crown_in_session": crown_in_session,
		"old_lords_merged": old_lords_merged, "champ_hoard": champ_hoard, "no_empty_lord": no_empty_lord,
		"lord_marked": lord_marked, "lords_apart": lords_apart, "feed_named": feed_named,
		"twin_lords_merged": twin_lords_merged, "sword_ratio": sword_ratio, "sword_here": sword_here,
		"warden_gate": warden_gate, "warden_wakes_armed": warden_wakes_armed, "warden_floor_built": warden_floor_built,
		"warden_wakes_hurt": warden_wakes_hurt, "bar_note_clear": bar_note_clear}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	bot.say("BALANCE TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])
