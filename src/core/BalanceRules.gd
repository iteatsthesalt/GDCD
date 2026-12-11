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
##
## The rooms' budgets (Tune.ENCOUNTER, Tune.ROLES; Dungeon.pack_threat, Dungeon.room_budget, Dungeon.plan_rooms),
## each over the room dists [1, 1, 2, 2, 3, 3, 4, 4] and 200 seeds:
##   budget_rooms        every floor of cycles 0 and 1, Normal: a room's threat is floor_share (0.6) to 1.15 × its
##                       budget (1.25 × for the brute room of a floor of level 2 or 3)
##   brute_once          level 1: no brute room; levels 2 and 3: at most one a floor, and the mine at level 2 has one
##                       on some floors
##   no_dead_packs       every pack of every biome is chosen on some floor of its biome in cycles 0 and 1
##   roles_complete      every foe of the packs and the fills has a role: fodder, line, ranged or brute
##   budget_extremes     Chaos mode at Chaos 3, the floors of cycles 0 and 1 and the Dive at depth 10: 1 to 12 foes a
##                       room; level 1 in Normal: every room holds a whole pack
##   foe_cap             a deep Dive room of the mine (level 17, Chaos mode, Chaos 3): never more than 12 foes
##   floor_follows_plan  the floor the hero stands on: each room's foes are what Dungeon.plan_rooms gives for it
##
## Armour upkeep (Tune.UPKEEP; Gear.take_blow, Gear.rise_patch, Hero.rest, Save.spend, Main.enter_hub):
##   wear_by_depth   one blow wears ×1 / (1 + 0.13 × 9) at level 10 against level 1; a hero's real blow on a floor of
##                   level 4 wears ×1 / (1 + 0.13 × 3)
##   forge_no_chaos  200 spent at the forge raises no Chaos, Luck or spending window; 200 on the stars does; both
##                   count to the town's tiers
##   rise_patched    a new life finds every broken piece it wears at 30%, the others as they were; a partner too
##   rest_patches    a rest at a well patches the worst piece as the Patch button does and fills health; not in the
##                   Dive; the well's Rest button says it patches
##   broken_toast    the town entered with the helm and the cuirass broken: one toast names the helm, in its words,
##                   none the cuirass
##   pair_toast      the pauldrons broken: "Ashen Pauldrons are broken: what they gave (blows stagger 15% longer)
##                   is gone until the Armourer mends them."
##   well_words      the well's Rest promises a patch only when a piece is worn, its toast names the piece patched,
##                   and the Patch button says all is whole (and is off) once the rest made it so
##   partner_rest    in Chaos the well's Rest patches the partner's worst piece too, and names it
##   chaos_toast     in Chaos the town's toast names the partner's broken piece, not only the lead's
##
## Deaths you can read and Ashen Mercy (Tune.SELF_HARM, Tune.MERCY; Level.ignite, Breakable.explode, Zone.detonate,
## Actor.blame, Save.note_mercy, Save.mercy_steps, Hero.recompute, Main.enter_floor, Main.begin_life):
##   own_spark     a keg lit by the hero's own automatic spark costs him half of what one he strikes on purpose does
##                 (at 10% health he lives, at 1 or more), and at 2% health, held 2 s in the burning ground it leaves,
##                 he is still at 1 or more; a spore cloud so lit, half too
##   named_deaths  the burns of a Horned Skull since freed are "burns from the Horned Skull", on the play log's line
##                 too (foe false; the skull's own blow foe true); spikes, burning ground, his own keg, a burn laid by
##                 nothing and a Volatile corpse are "a spike trap", "burning ground", "your own spark", "burns" and
##                 "the corpse of the Volatile Goblin Scout", never "the dark" or "poison, fire or folly"; a life the
##                 spikes end is "a spike trap" on the Memorial (death line named true), one that nothing it can name
##                 ends is "a blow from nowhere" (named false)
##   mercy_streak  a death on floor 1 starts a row there; three deaths on floor 1: +0.15 resist and +3 flasks to a
##                 recomputed hero, none in the Dive; a fourth gives no more
##   mercy_ends    entering floor 1 again keeps the streak, entering floor 2 ends it; a death on floor 0 starts it
##                 again at 1 there; a row on the Root Throne ends when its cycle is finished
##   mercy_said    with two deaths on floor 1 the rise lines hold "The ash remembers: +10% resist, +2 flasks until you
##                 pass Gloomvein Mines."; with one on floor 0, "+5% resist, +1 flask until you pass the Fall.";
##                 without a streak, no such line
##
## Every mark works on everyone, and the Nightfox's own tune (Tune.MARKS; Hero._strike, Hero._wound, Hero._try_dodge,
## Actor.take_damage, Enemy.dmg_out_mult, G.BEINGS, Stars.MINOR_VALUE):
##   fracture_mark       a skeleton struck by a Nightfox crit is Fractured, not bleeding; a blow of 100 on it deals 110
##   wither_mark         an Emerald Golem in the Unwritten's burst is Withered, not poisoned; its blow on a goblin then
##                       deals 0.85 of what it did before
##   ghost_shrugs        a ghost struck by a Nightfox crit and by the burst has no bleed, fracture, poison or wither,
##                       while the same crit fractures a skeleton and the same burst withers a golem
##   flesh_still_bleeds  a goblin struck by a Nightfox crit bleeds and is not Fractured (a pin)
##   nightfox_tune       the Nightfox has 100 health at level 1 and a roll untouchable for 0.48 s (the Knight's 0.42);
##                       the lifesteal star gives 2.0 a kill
##
## The wells' champions (Tune.CHAMPION; Enemy.setup):
##   crimson_tune        the Crimson Ascendant at level 4 has 500 × 1.75 × 0.8 = 700 health and 22 × 1.39 × 0.85 =
##                       25.993 damage; the Gloom Champion, which has no row, 537.5 and 21.47 at level 2
##   crimson_duel        twenty-four duels, the bot fighting: a hero of level 5 who comes to him at 60% health with
##                       one flask beats him and lives in at least 14, and he deals at least half the hero's health on
##                       average
##   corpse_duel         twenty-four duels, the bot fighting: a hero of level 1 at 60% health with one flask beats
##                       the body of a level-20 life that fell with 2,218 embers (capped: Enemy.setup) in at least 18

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
		"warden_wakes_hurt": warden_wakes_hurt, "bar_note_clear": bar_note_clear, "budget_rooms": budget_rooms,
		"brute_once": brute_once, "no_dead_packs": no_dead_packs, "roles_complete": roles_complete,
		"budget_extremes": budget_extremes, "foe_cap": foe_cap, "floor_follows_plan": floor_follows_plan,
		"wear_by_depth": wear_by_depth, "forge_no_chaos": forge_no_chaos, "rise_patched": rise_patched,
		"rest_patches": rest_patches, "broken_toast": broken_toast, "pair_toast": pair_toast, "well_words": well_words,
		"partner_rest": partner_rest, "chaos_toast": chaos_toast, "own_spark": own_spark, "named_deaths": named_deaths,
		"mercy_streak": mercy_streak, "mercy_ends": mercy_ends, "mercy_said": mercy_said,
		"fracture_mark": fracture_mark, "wither_mark": wither_mark, "ghost_shrugs": ghost_shrugs,
		"flesh_still_bleeds": flesh_still_bleeds, "nightfox_tune": nightfox_tune, "crimson_tune": crimson_tune,
		"crimson_duel": crimson_duel, "corpse_duel": corpse_duel}
	for t in tests:
		if only == "" or only.split(",").has(t):
			await (tests[t] as Callable).call(bot)
	bot.say("BALANCE TEST all: %d run, %d failed -> %s" % [ran, failed, "ok" if failed == 0 else "FAILED"])


# --- 4. the rooms' budgets and the foes' roles: Tune.ENCOUNTER and Tune.ROLES (Dungeon.plan_rooms) -----------

## The rooms' dists every test below plans for (two rooms of each), and how many world seeds it tries.
const _DISTS := [1, 1, 2, 2, 3, 3, 4, 4]
const _SEEDS := 200


## Dungeon's script, its static functions called through an untyped handle: a test that runs before they exist
## says FAILED for that reason, and is not a script error.
static func _dungeon():
	return load("res://src/world/Dungeon.gd")


## A table of Tune, or {} while it is not there.
static func _tune(table: String) -> Dictionary:
	var tune: Script = Tune          # as a Script (Tune.X would be a parse error while X is not there)
	return tune.get_script_constant_map().get(table, {})


## Says FAILED, naming what is missing, when the budget's functions or tables are not there yet.
static func _budget_lacks(bot, test: String) -> bool:
	var names: Array = (_dungeon() as Script).get_script_method_list().map(func(m): return String(m["name"]))
	var lacks: Array = []
	for fn in ["pack_threat", "room_budget", "plan_rooms"]:
		if not names.has(fn):
			lacks.append("Dungeon.gd has no function " + fn)
	for table in ["ENCOUNTER", "ROLES"]:
		if _tune(table).is_empty():
			lacks.append("Tune.gd has no " + table)
	if lacks.is_empty():
		return false
	_ok(bot, test, false, "; ".join(lacks))
	return true


## Every floor of the first two cycles: [biome, floor level, its name for the line].
static func _floors() -> Array:
	var out: Array = []
	for cycle in 2:
		for i in G.FLOORS.size():
			var f: Dictionary = G.FLOORS[i]
			out.append([String(f["biome"]), int(f["level"]) + 4 * cycle, "F%d cycle %d" % [i, cycle]])
	return out


## A room holds a brute pack when one of its foes has the role "brute".
static func _brute(foes: Array) -> bool:
	var roles: Dictionary = _tune("ROLES")
	for t in foes:
		if String(roles.get(String(t), "")) == "brute":
			return true
	return false


static func budget_rooms(bot) -> void:
	var t := "budget_rooms"
	if _budget_lacks(bot, t):
		return
	var d = _dungeon()
	# the least share of its budget a room holds: Tune.ENCOUNTER's floor_share (0.6)
	var share: float = float(_tune("ENCOUNTER").get("floor_share", 0.0))
	var hi := 0.0
	var lo := 99.0
	var rooms := 0
	var bad: Array = []
	for f in _floors():
		for s in _SEEDS:
			var plans: Array = d.plan_rooms(f[0], f[1], _DISTS, s * 7919 + 13, false, 0.0)
			if plans.size() != _DISTS.size():
				bad.append("%s seed %d: %d rooms planned for %d" % [f[2], s, plans.size(), _DISTS.size()])
				continue
			for i in plans.size():
				var budget: float = d.room_budget(f[1], _DISTS[i], false, 0.0)
				var r: float = d.pack_threat(plans[i]) / budget
				# the rule's own numbers, written out: at most 1.15 × the budget (1.25 × for the one brute room of a
				# floor of level 2 or 3); at least floor_share × it
				var top: float = 1.25 if f[1] < 4 and _brute(plans[i]) else 1.15
				rooms += 1
				hi = maxf(hi, r)
				lo = minf(lo, r)
				if (r > top + 0.0001 or r < share - 0.0001) and bad.size() < 3:
					bad.append("%s level %d dist %d: %s, %.2f × its budget %.2f" % [f[2], f[1], _DISTS[i],
						str(plans[i]), r, budget])
	_ok(bot, t, bad.is_empty() and share > 0.0 and rooms == _floors().size() * _SEEDS * _DISTS.size(), ("%d rooms"
		+ " of the floors of cycles 0 and 1, Normal, %d seeds: threat from %.2f to %.2f × the budget (%.2f to 1.15,"
		+ " 1.25 for a brute room below level 4)%s") % [rooms, _SEEDS, lo, hi, share, "" if bad.is_empty() else "; "
			+ "; ".join(bad)])


static func brute_once(bot) -> void:
	var t := "brute_once"
	if _budget_lacks(bot, t):
		return
	var d = _dungeon()
	var said: Array = []
	var good := true
	var f2_brutes := 0
	for biome in ["mine", "cata", "root"]:
		for level in [1, 2, 3]:
			var floors_with := 0
			var most := 0
			for s in _SEEDS:
				var n := 0
				for foes in d.plan_rooms(biome, level, _DISTS, s * 7919 + 13, false, 0.0):
					if _brute(foes):
						n += 1
				most = maxi(most, n)
				floors_with += 1 if n > 0 else 0
			# level 1: never; levels 2 and 3: at most one brute room a floor
			good = good and (most == 0 if level == 1 else most <= 1)
			if biome == "mine" and level == 2:
				f2_brutes = floors_with
			said.append("%s level %d: %d of %d floors with a brute room, at most %d a floor" % [biome, level,
				floors_with, _SEEDS, most])
	# the mine at level 2 (the second floor) does meet its golem, on some floors
	good = good and f2_brutes >= 1
	_ok(bot, t, good, "; ".join(said) + " (want none at level 1, at most one a floor, some on the mine at level 2)")


static func no_dead_packs(bot) -> void:
	var t := "no_dead_packs"
	if _budget_lacks(bot, t):
		return
	var d = _dungeon()
	var fill: Dictionary = _tune("ENCOUNTER").get("fill", {})
	var seen: Dictionary = {}          # "biome #i" of every pack chosen
	for f in _floors():
		var pool: Array = d.ENCOUNTERS[f[0]]
		for s in _SEEDS:
			for foes in d.plan_rooms(f[0], f[1], _DISTS, s * 7919 + 13, false, 0.0):
				# a room is its pack, then the biome's fill foe: every pack it can be is marked
				for i in pool.size():
					var pack: Array = pool[i]
					var rest: Array = foes.slice(pack.size())
					if foes.slice(0, pack.size()) == pack and rest.all(func(x): return x == fill.get(f[0], "")):
						seen["%s #%d" % [f[0], i]] = true
	var dead: Array = []
	var packs := 0
	for biome in d.ENCOUNTERS:
		for i in (d.ENCOUNTERS[biome] as Array).size():
			packs += 1
			if not seen.has("%s #%d" % [biome, i]):
				dead.append("%s #%d %s" % [biome, i, str(d.ENCOUNTERS[biome][i])])
	_ok(bot, t, dead.is_empty() and packs > 0, "%d of %d packs chosen on a floor of their biome (cycles 0 and 1, %d"
		% [packs - dead.size(), packs, _SEEDS] + " seeds)%s" % ("" if dead.is_empty() else "; never: " + "; ".join(dead)))


static func roles_complete(bot) -> void:
	var t := "roles_complete"
	var roles: Dictionary = _tune("ROLES")
	var fill: Dictionary = _tune("ENCOUNTER").get("fill", {})
	var kinds: Dictionary = {}
	for biome in Dungeon.ENCOUNTERS:
		for pack in Dungeon.ENCOUNTERS[biome]:
			for k in pack:
				kinds[String(k)] = true
	for biome in fill:
		kinds[String(fill[biome])] = true
	var without: Array = []
	for k in kinds:
		if not ["fodder", "line", "ranged", "brute"].has(String(roles.get(k, ""))):
			without.append(k)
	_ok(bot, t, without.is_empty() and not fill.is_empty(), "%d kinds in the packs and the fill (%d fill kinds), %d"
		% [kinds.size(), fill.size(), kinds.size() - without.size()] + " with a role of fodder, line, ranged or brute"
		+ ("" if without.is_empty() else "; none for: " + ", ".join(without)))


static func budget_extremes(bot) -> void:
	var t := "budget_extremes"
	if _budget_lacks(bot, t):
		return
	var d = _dungeon()
	var cases: Array = _floors()
	# the Dive at depth 10 is of the mine; its level is round(0.8 × the hero's level) + 9 (Dungeon.setup_dive)
	for hero_level in [1, 10]:
		cases.append(["mine", maxi(1, int(round(hero_level * 0.8)) + 9), "the Dive at depth 10, hero level %d"
			% hero_level])
	var fewest := 99
	var most := 0
	var bad: Array = []
	for c in cases:
		for s in _SEEDS:
			for foes in d.plan_rooms(c[0], c[1], _DISTS, s * 7919 + 13, true, 3.0):
				fewest = mini(fewest, foes.size())
				most = maxi(most, foes.size())
				if (foes.is_empty() or foes.size() > 12) and bad.size() < 3:
					bad.append("%s (level %d): %d foes" % [c[2], c[1], foes.size()])
	# the other end: the least budget, each biome at level 1 in Normal at Chaos 0, where a near room of the root has
	# no pack within its budget and takes the cheapest; every room still holds a whole pack of its biome
	var packless := 0
	for biome in ["mine", "cata", "root"]:
		for s in _SEEDS:
			for foes in d.plan_rooms(biome, 1, _DISTS, s * 7919 + 13, false, 0.0):
				var whole := false
				for pack in d.ENCOUNTERS[biome]:
					whole = whole or foes.slice(0, pack.size()) == pack
				if not whole:
					packless += 1
					if bad.size() < 3:
						bad.append("%s at level 1: %s, no whole pack" % [biome, str(foes)])
	_ok(bot, t, bad.is_empty() and most > 0, ("Chaos mode at Chaos 3, the floors of cycles 0 and 1 and the Dive at"
		+ " depth 10 (levels 10 and 17), %d seeds: %d to %d foes a room (want 1 to 12); level 1 in Normal: %d rooms"
		+ " without a whole pack (0)%s") % [_SEEDS, fewest, most, packless, "" if bad.is_empty() else "; "
			+ "; ".join(bad)])


static func foe_cap(bot) -> void:
	var t := "foe_cap"
	if _budget_lacks(bot, t):
		return
	var d = _dungeon()
	var most := 0
	var at_cap := 0
	var rooms := 0
	# a deep Dive room of the mine: level 17, Chaos mode at Chaos 3, far from the way in, where the goblins of the
	# fill would pass a dozen
	for s in _SEEDS:
		for foes in d.plan_rooms("mine", 17, [4, 4, 4, 4, 4, 4, 4, 4], s * 7919 + 13, true, 3.0):
			rooms += 1
			most = maxi(most, foes.size())
			at_cap += 1 if foes.size() == 12 else 0
	# the cap is reached in some rooms (it is what holds them), and never passed
	_ok(bot, t, rooms > 0 and most <= 12 and at_cap > 0, "%d mine rooms at level 17, Chaos mode, Chaos 3, dist 4:"
		% rooms + " at most %d foes (12), %d rooms at the cap" % [most, at_cap])


static func floor_follows_plan(bot) -> void:
	var t := "floor_follows_plan"
	await _fresh(bot)
	if _budget_lacks(bot, t):
		return
	var level: Dungeon = bot.main.level
	var d = _dungeon()
	var cycle := int(Save.world.get("cycle", 0))
	# the floor's own seed, written out: the world seed + floor × 7919 + cycle × 104729 + 31337
	var plan_seed: int = int(Save.world["seed"]) + level.floor_index * 7919 + cycle * 104729 + 31337
	var ids: Array = []
	var dists: Array = []
	for r in level.rooms:
		var kind: String = r["kind"]
		# the boss, the den and an unbeaten well's champion are not the plan's, nor floor 0's first rooms
		if kind == "start" or kind == "boss" or kind == "den":
			continue
		if kind == "well" and not Save.is_opened("champ_f%d_c%d" % [level.floor_index, cycle]):
			continue
		if level.floor_index == 0 and int(r["dist"]) <= 1:
			continue
		ids.append(int(r["id"]))
		dists.append(int(r["dist"]))
	var plans: Array = d.plan_rooms(level.biome, level.level_scale, dists, plan_seed, Save.mode() == G.Mode.CHAOS,
		level.chaos())
	var foes := 0
	var wrong: Array = []
	for i in ids.size():
		var got: Array = []
		for e in level.rooms[ids[i]]["enemies"]:
			if is_instance_valid(e) and not (e as Enemy).is_lord:          # a Chaos Lord is the world's, not the plan's
				got.append((e as Enemy).type_id)
		foes += got.size()
		if got != plans[i] and wrong.size() < 2:
			wrong.append("room %d (dist %d): %s, the plan %s" % [ids[i], dists[i], str(got), str(plans[i])])
	_ok(bot, t, wrong.is_empty() and ids.size() > 0 and foes > 0, "floor %d (level %d, %s): %d rooms, %d foes as"
		% [level.floor_index, level.level_scale, level.biome, ids.size(), foes] + " Dungeon.plan_rooms gives them%s"
		% ("" if wrong.is_empty() else "; " + "; ".join(wrong)))


# --- 5. armour upkeep: Tune.UPKEEP (Gear.take_blow, Gear.rise_patch, Hero.rest, Save.spend, Main.enter_hub) ------

## Gear's script, its static functions called through an untyped handle: a test that runs before take_blow takes a
## depth_k says FAILED for that reason, and is not a script error.
static func _gear():
	return load("res://src/core/Gear.gd")


## How many arguments one of Gear's functions takes.
static func _gear_args(fn: String) -> int:
	for m in (_gear() as Script).get_script_method_list():
		if String(m["name"]) == fn:
			return (m["args"] as Array).size()
	return 0


## The same blow and roll wear by 1 / (1 + 0.13 × (n - 1)) at floor level n: at the depth_k of level 10 against that of
## level 1, the ratio 1 / (1 + 0.13 × 9); and a hero's real blow on a floor of level 4 wears by the same rule.
static func wear_by_depth(bot) -> void:
	var t := "wear_by_depth"
	var depth: float = float(_tune("UPKEEP").get("wear_depth", 0.0))
	var args: int = _gear_args("take_blow")
	if depth <= 0.0 or args < 7:
		_ok(bot, t, false, "Tune.gd's UPKEEP wear_depth %.2f, Gear.take_blow takes %d arguments (want a depth_k, the"
			% [depth, args] + " seventh)")
		return
	var g = _gear()
	var w1: float = g.take_blow("knight", Gear.fresh(), 20.0, false, 0.0, "", 1.0 / (1.0 + depth * 0.0))["wear"]
	var w10: float = g.take_blow("knight", Gear.fresh(), 20.0, false, 0.0, "", 1.0 / (1.0 + depth * 9.0))["wear"]
	# the rule's own numbers, written out: 1 / (1 + 0.13 × 9) = 0.4608
	var ratio_ok: bool = w1 > 0.0 and absf(w10 / w1 - 1.0 / (1.0 + 0.13 * 9.0)) < 0.001
	# a hero's real blow on the chest, on the Crimson Ossuary (floor 2, level 4)
	await _fresh(bot)
	var main = bot.main
	await main.enter_floor(2)
	await bot._frames(30)
	var hero: Hero = main.hero
	var level: Dungeon = main.level
	hero.gear_aim = "chest"
	hero.drop_statuses()          # no ward or mark between the blow and the armour
	hero.set_state(Hero.St.IDLE)          # landing on a floor below the first is a cinematic, which takes no blow
	hero.invulnerable = 0.0
	hero.hp = hero.max_hp
	var share: float = Gear.soak_share(hero.being, hero.gear, "chest")
	var d0: float = Gear.dur(hero.gear, "chest")
	var dealt: float = hero.take_damage(10.0, null, Vector3.ZERO, {})
	var worn: float = d0 - Gear.dur(hero.gear, "chest")
	hero.gear_aim = ""
	var came: float = 10.0 * (1.0 - hero.resist)
	var heavy: float = Gear.HEAVY_WEAR if came >= hero.max_hp * 0.2 else 1.0
	# the rule's own numbers, written out: at level 4, × 1 / (1 + 0.13 × 3) = 0.7194
	var want: float = (came * share * Gear.WEAR + Gear.WEAR_FLAT) * heavy / (1.0 + 0.13 * 3.0)
	var good: bool = ratio_ok and level.level_scale == 4 and absf(worn - want) < 0.05
	_ok(bot, t, good, ("one blow of 20 on a new chest wears %.3f at the depth_k of level 1, %.3f at level 10: ×%.4f"
		+ " (0.4608); a blow of 10 on the chest of %s on a floor of level %d (4), %.2f of it dealt, wore %.3f"
		+ " (%.3f)") % [w1, w10, w10 / w1 if w1 > 0.0 else 0.0, hero.display_name, level.level_scale, dealt, worn,
			want])


## The forge is upkeep, not ambition: what is spent there builds the town (spent_total) and stirs no Chaos or Luck;
## the same spent on the stars does.
static func forge_no_chaos(bot) -> void:
	var t := "forge_no_chaos"
	var bank_was: Dictionary = Save.bank.duplicate(true)
	var meta_was := [Save.meta.get("next_chaos", 0.0), Save.meta.get("next_luck", 0.0)]
	var tier_was = Save.world.get("hub_tier", 0)
	Save.bank["embers"] = 1000
	Save.bank["spent_window"] = 0
	Save.meta["next_chaos"] = 0.0
	Save.meta["next_luck"] = 0.0
	var total0: int = int(Save.bank["spent_total"])
	Save.spend(200, "forge")
	var forged := [float(Save.meta["next_chaos"]), float(Save.meta["next_luck"]), int(Save.bank["spent_window"])]
	Save.spend(200, "stars")
	var starred := [float(Save.meta["next_chaos"]), float(Save.meta["next_luck"]), int(Save.bank["spent_window"])]
	var grew: int = int(Save.bank["spent_total"]) - total0
	for k in bank_was:
		Save.bank[k] = bank_was[k]
	Save.meta["next_chaos"] = meta_was[0]
	Save.meta["next_luck"] = meta_was[1]
	Save.world["hub_tier"] = tier_was
	# the rule's own numbers, written out: 200 on the stars is Chaos 200 / 900, Luck 200 / 1300
	var good: bool = forged == [0.0, 0.0, 0] and absf(starred[0] - 200.0 / 900.0) < 0.0001 \
		and absf(starred[1] - 200.0 / 1300.0) < 0.0001 and starred[2] == 200 and grew == 400
	_ok(bot, t, good, ("200 spent at the forge: Chaos %.3f, Luck %.3f, the window %d (0, 0, 0); then 200 on the stars:"
		+ " Chaos %.3f (0.222), Luck %.3f (0.154), the window %d (200); spent in all %d more (400)") % [forged[0],
			forged[1], forged[2], starred[0], starred[1], starred[2], grew])


## A new life of a being finds every broken piece it wears put back together at 30% of its durability, and the
## pieces that were not broken as they were; a Chaos partner that wakes beside it too.
static func rise_patched(bot) -> void:
	var t := "rise_patched"
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase("knight")
		(Save.meta["gear"] as Dictionary).erase("nightfox")
	var st: Dictionary = Gear.state("knight")
	st["chest"]["dur"][0] = 0.0
	st["head"]["dur"][0] = 40.0
	var fox: Dictionary = Gear.state("nightfox")
	fox["limbs"]["dur"][0] = 0.0
	var lives_was: Array = (Save.data["lives"] as Array).duplicate()
	var born_was: Dictionary = (Save.meta["incarnations"] as Dictionary).duplicate()
	var begun_was = Save.world["lives_begun"]
	var promised := [Save.meta.get("next_chaos", 0.0), Save.meta.get("next_luck", 0.0), Save.bank["spent_window"]]
	var lead: Dictionary = Save.begin_life("knight")
	Save.begin_life("nightfox", lead)
	var got := [Gear.dur(st, "chest"), Gear.dur(st, "head"), Gear.dur(st, "shoulders"), Gear.dur(st, "limbs"),
		Gear.dur(fox, "limbs")]
	# the two lives were only for the test: the save is put back as it was
	Save.data["lives"] = lives_was
	Save.meta["incarnations"] = born_was
	Save.world["lives_begun"] = begun_was
	Save.meta["next_chaos"] = promised[0]
	Save.meta["next_luck"] = promised[1]
	Save.bank["spent_window"] = promised[2]
	(Save.meta["gear"] as Dictionary).erase("knight")
	(Save.meta["gear"] as Dictionary).erase("nightfox")
	# the rule's own numbers, written out: 0.3 × the chest's 130 = 39, 0.3 × the claws' 90 = 27
	var want := [39.0, 40.0, 100.0, 90.0, 27.0]
	var good := true
	for i in want.size():
		good = good and absf(float(got[i]) - float(want[i])) < 0.001
	_ok(bot, t, good, ("a new life of the Knight with the chest broken and the helm at 40: chest %.1f (39), helm %.1f"
		+ " (40), pauldrons %.1f (100), greaves %.1f (90); the Nightfox waking beside it with its claws broken: %.1f"
		+ " (27)") % got)


## Resting at a well patches the worst piece as the well's Patch does, and fills health; in the Dive (whose armour
## is a copy) it patches nothing. The well's Rest button says it patches.
static func rest_patches(bot) -> void:
	var t := "rest_patches"
	var hero: Hero = await _fresh(bot)
	if _missing(bot, t, hero, "rest"):
		return
	var h = hero
	hero.gear["chest"]["dur"][0] = Gear.dur_max("chest", 1) * 0.1          # 13 of 130: the worst piece
	hero.gear_changed()
	hero.hp = hero.max_hp * 0.5
	var want: Dictionary = hero.gear.duplicate(true)
	var slot: String = Gear.patch(want)
	h.rest()
	var chest: float = Gear.dur(hero.gear, "chest")
	var full: bool = is_equal_approx(hero.hp, hero.max_hp)
	hero.gear["chest"]["dur"][0] = 13.0
	hero.dive = true
	h.rest()
	var dived: float = Gear.dur(hero.gear, "chest")
	hero.dive = false
	# the well's screen says so on its Rest
	bot.main.open_well(hero, bot.main.level)
	await bot._frames(2)
	var says := ""
	for b in bot.main.modals[-1].find_children("*", "Button", true, false):
		if String((b as Button).text).begins_with("Rest"):
			says = String((b as Button).text)
	bot.main.close_all()
	await bot._frames(2)
	# the rule's own numbers, written out: 13 + half of 130 = 78
	var good: bool = slot == "chest" and absf(chest - Gear.dur(want, "chest")) < 0.001 and absf(chest - 78.0) < 0.001 \
		and full and absf(dived - 13.0) < 0.001 and says.contains("patch the worst armour")
	_ok(bot, t, good, ("the chest at 13 of 130, health at half: after a rest the chest %.1f (78, as the well's Patch"
		+ " leaves it: %.1f), health full %s; in the Dive the chest %.1f after a rest (13); the well's button '%s'")
		% [chest, Gear.dur(want, "chest"), full, dived, says])


## Coming into the town with pieces broken, the player is told of the first: which, what it gave and who mends it.
static func broken_toast(bot) -> void:
	var t := "broken_toast"
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	var st: Dictionary = Gear.state(hero.being)
	st["head"]["dur"][0] = 0.0
	st["chest"]["dur"][0] = 0.0
	var piece: String = Gear.worn_name(hero.being, st, "head")
	var other: String = Gear.worn_name(hero.being, st, "chest")
	(main.hud._toasts as Array).clear()
	await main.enter_hub(false)
	await bot._frames(2)
	var said: Array = (main.hud._toasts as Array).map(func(x): return String(x[0]))
	var named: Array = said.filter(func(s): return String(s).contains(piece))
	var also: Array = said.filter(func(s): return String(s).contains(other))
	Gear.repair_all(st)
	# the words written out: the Knight's first-form helm gives +12 health
	var want := "Ashen Helm is broken: what it gave (+12 health) is gone until the Armourer mends it."
	_ok(bot, t, named == [want] and also.is_empty(), ("the town entered with the %s and the %s broken: the toasts %s;"
		+ " want one naming the first (Gear.SLOTS order), \"%s\", and none the second") % [piece, other, str(said),
			want])


## A piece spoken of as a pair, whose gift is a clause: the toast still reads as a sentence.
static func pair_toast(bot) -> void:
	var t := "pair_toast"
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	var st: Dictionary = Gear.state(hero.being)
	st["shoulders"]["dur"][0] = 0.0
	(main.hud._toasts as Array).clear()
	await main.enter_hub(false)
	await bot._frames(2)
	var said: Array = (main.hud._toasts as Array).map(func(x): return String(x[0]))
	Gear.repair_all(st)
	# the words written out: the Knight's first-form pauldrons make blows stagger 15% longer
	var want := "Ashen Pauldrons are broken: what they gave (blows stagger 15% longer) is gone until the Armourer" \
		+ " mends them."
	_ok(bot, t, said.has(want), "the town entered with the pauldrons broken: the toasts %s; want \"%s\""
		% [str(said), want])


## Chaos for one test: a new Knight life on floor 1, as _fresh gives it, with its partner woken new beside it in its
## set as new. Returns what _solo needs to put back: the mode and the expedition's ended partners.
static func _paired(bot) -> Array:
	var keep := [Save.mode(), (Save.meta.get("party_ended", []) as Array).duplicate()]
	var partner: String = String(bot.main._partner_of("knight"))
	Save.settings["mode"] = G.Mode.CHAOS
	Save.meta["party_ended"] = []
	Save.data["lives"] = (Save.data["lives"] as Array).filter(func(l): return String(l["being"]) != partner)
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(partner)
	await _fresh(bot)
	return keep


## Back to one hero: the mode and the ended partners as they were, and the partner's life of the test gone.
static func _solo(bot, keep: Array) -> void:
	var partner: String = String(bot.main._partner_of("knight"))
	Save.settings["mode"] = keep[0]
	Save.meta["party_ended"] = keep[1]
	Save.data["lives"] = (Save.data["lives"] as Array).filter(func(l): return String(l["being"]) != partner)
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(partner)


## The well's screen: what its Rest and Patch say and do, as the player sees them. Its buttons by their first word.
static func _well_buttons(bot) -> Dictionary:
	var out := {}
	for b in bot.main.modals[-1].find_children("*", "Button", true, false):
		var word: String = String((b as Button).text).split(" ")[0]
		if word == "Rest" or word == "Patch":
			out[word] = b
	return out


## The well's words follow the armour: with everything whole the Rest promises no patch and Patch says all is whole;
## with a piece worn the Rest promises one, its toast names the piece it patched, and when that made everything
## whole the Patch button says so and is off.
static func well_words(bot) -> void:
	var t := "well_words"
	var hero: Hero = await _fresh(bot)
	var main = bot.main
	main.open_well(hero, main.level)
	await bot._frames(2)
	var b: Dictionary = _well_buttons(bot)
	var whole := [String(b["Rest"].text), String(b["Patch"].text), bool(b["Patch"].disabled)]
	main.close_all()
	await bot._frames(2)
	hero.gear["chest"]["dur"][0] = 120.0          # 120 of 130: the only piece worn, and a rest makes it whole
	hero.gear_changed()
	main.open_well(hero, main.level)
	await bot._frames(2)
	b = _well_buttons(bot)
	var worn_rest: String = String(b["Rest"].text)
	(main.hud._toasts as Array).clear()
	(b["Rest"] as Button).pressed.emit()
	await bot._frames(2)
	var said: Array = (main.hud._toasts as Array).map(func(x): return String(x[0]))
	var after := [String(b["Patch"].text), bool(b["Patch"].disabled)]
	main.close_all()
	await bot._frames(2)
	# the words written out
	var plain := "Rest  ·  refill health and flasks (once per visit)"
	var promise := "Rest  ·  refill health and flasks, patch the worst armour (once per visit)"
	var all_whole := "Patch armour  ·  everything you wear is whole"
	var good: bool = whole == [plain, all_whole, true] and worn_rest == promise \
		and said.has("Rested. Ashen Cuirass patched.") and after == [all_whole, true]
	_ok(bot, t, good, ("all whole: Rest '%s', Patch '%s' (off %s); the cuirass at 120 of 130: Rest '%s'; after the"
		+ " rest the toasts %s (want 'Rested. Ashen Cuirass patched.'), Patch '%s' (off %s)") % [whole[0], whole[1],
			whole[2], worn_rest, str(said), after[0], after[1]])


## In Chaos the well's Rest rests the partner too: its worst piece is patched and named.
static func partner_rest(bot) -> void:
	var t := "partner_rest"
	var keep: Array = await _paired(bot)
	var main = bot.main
	var hero: Hero = main.hero
	var p = main.companion
	if p == null or not is_instance_valid(p):
		_solo(bot, keep)
		_ok(bot, t, false, "no partner woke beside the Knight in Chaos")
		return
	p.gear["chest"]["dur"][0] = Gear.dur_max("chest", 1) * 0.1          # 13 of 130
	p.gear_changed()
	var piece: String = Gear.worn_name(p.being, p.gear, "chest")
	main.open_well(hero, main.level)
	await bot._frames(2)
	(main.hud._toasts as Array).clear()
	(_well_buttons(bot)["Rest"] as Button).pressed.emit()
	await bot._frames(2)
	var said: Array = (main.hud._toasts as Array).map(func(x): return String(x[0]))
	var chest: float = Gear.dur(p.gear, "chest")
	main.close_all()
	await bot._frames(2)
	_solo(bot, keep)
	# the rule's own numbers, written out: 13 + half of 130 = 78
	var want := "Rested. %s patched." % piece
	_ok(bot, t, absf(chest - 78.0) < 0.001 and said.has(want), ("the partner (%s) with its chest at 13 of 130: after"
		+ " the well's Rest %.1f (78); the toasts %s (want \"%s\")") % [p.being, chest, str(said), want])


## In Chaos the town's toast names the partner's broken piece too, not only the lead's.
static func chaos_toast(bot) -> void:
	var t := "chaos_toast"
	var keep: Array = await _paired(bot)
	var main = bot.main
	var p = main.companion
	if p == null or not is_instance_valid(p):
		_solo(bot, keep)
		_ok(bot, t, false, "no partner woke beside the Knight in Chaos")
		return
	var partner: String = String(p.being)
	var st: Dictionary = Gear.state(partner)
	st["limbs"]["dur"][0] = 0.0
	# the words written out: the Nightfox's first-form claws give +6% damage
	var want := "Moonsteel Claws are broken: what they gave (+6% damage) is gone until the Armourer mends them."
	(main.hud._toasts as Array).clear()
	await main.enter_hub(false)
	await bot._frames(2)
	var said: Array = (main.hud._toasts as Array).map(func(x): return String(x[0]))
	var named: Array = said.filter(func(s): return String(s).contains(Gear.worn_name(partner, st, "limbs")))
	_solo(bot, keep)
	_ok(bot, t, partner == "nightfox" and named == [want], ("Chaos, the lead whole and the partner (%s) with its %s"
		+ " broken: the toasts %s; want one, \"%s\"") % [partner, Gear.worn_name(partner, st, "limbs"), str(said), want])


# --- 6. deaths you can read, and Ashen Mercy: Tune.SELF_HARM and Tune.MERCY ------------------------------------

## How many arguments a function of this object takes (0 when it has none of that name).
static func _args(obj: Object, fn: String) -> int:
	for m in obj.get_method_list():
		if String(m["name"]) == fn:
			return (m["args"] as Array).size()
	return 0


## One keg beside the hero, 1.2 m off, made to go up at once once it is lit: by the hero's own automatic spark
## (Level.ignite with auto) or struck by him on purpose (light_fuse). The hero starts at hp. Returns what the blast
## did to him: [the damage of the blow, his health after it, alive]. With hold, he is held where he stood for that
## many seconds after the blast (as against a wall), in the burning ground it leaves, before his health is read.
static func _keg_on(bot, hero: Hero, at: Vector3, hp: float, auto: bool, hold: float = 0.0) -> Array:
	var level = bot.main.level
	hero.global_position = at
	hero.velocity = Vector3.ZERO
	hero.knock = Vector3.ZERO
	hero.drop_statuses()
	hero.set_state(Hero.St.IDLE)          # a floor below the first is landed on in a cinematic, which takes no blow
	hero.invulnerable = 0.0
	hero.hp = hp
	var keg: Breakable = level.breakable("keg", at + Vector3(1.2, 0.0, 0.0))
	var others: Array = (level.breakables as Array).filter(func(b): return b != keg)
	level.breakables = [keg]          # no other keg or crate of the floor goes up with it
	var blows: Array = []
	var seen := func(_a, amount, _s) -> void:
		if hero.get("last_hit_opts") is Dictionary and bool(hero.get("last_hit_opts").get("keg", false)):
			blows.append(float(amount))
	hero.damaged.connect(seen)
	if auto:
		level.ignite(keg.global_position, 0.5, hero, true)
	else:
		keg.light_fuse(hero)
	if keg.fuse >= 0.0:
		keg.explode()
	await bot._frames(2)
	var held := 0.0
	while held < hold and hero.alive:
		hero.global_position = at
		hero.knock = Vector3.ZERO
		hero.velocity = Vector3.ZERO
		await bot._ticks(1)
		held += bot.get_physics_process_delta_time()
	hero.damaged.disconnect(seen)
	level.breakables = others.filter(func(b): return is_instance_valid(b))
	var after := [blows[0] if not blows.is_empty() else 0.0, hero.hp, hero.alive]
	hero.drop_statuses()          # the burn a blast on purpose leaves is not this test's
	for z in (level.zones as Array).duplicate():          # nor the burning ground: the next blast starts clean
		if is_instance_valid(z) and z.effect == "burn" and G.flat_dist(z.global_position, at) < 4.0:
			z.end()
	return after


## A spore cloud on the hero, lit at once by him: by his own automatic spark or not. Returns the blast's blow on him.
static func _cloud_on(bot, hero: Hero, at: Vector3, auto: bool) -> float:
	var level = bot.main.level
	hero.global_position = at
	hero.drop_statuses()
	hero.set_state(Hero.St.IDLE)
	hero.invulnerable = 0.0
	hero.hp = hero.max_hp
	level.add_zone(at, 2.0, 20.0, 4.0, "poison", Color(0.5, 1.0, 0.35), "all", null)
	var blows: Array = []
	var seen := func(_a, amount, _s) -> void:
		if not bool(hero.get("last_hit_opts").get("dot", false)):
			blows.append(float(amount))
	hero.damaged.connect(seen)
	if auto:
		level.ignite(at, 0.5, hero, true)
	else:
		level.ignite(at, 0.5, hero)
	await bot._frames(2)
	hero.damaged.disconnect(seen)
	hero.drop_statuses()
	return blows[0] if not blows.is_empty() else 0.0


## Your own spark: a keg the hero lit by itself (the Emberbrand's hit, the Cinderstorm) hurts him by Tune.SELF_HARM's
## own_spark of what a keg he strikes on purpose does, and never kills him, nor does the burning ground it leaves him
## in; a spore cloud so lit, the same half.
static func own_spark(bot) -> void:
	var t := "own_spark"
	var hero: Hero = await _fresh(bot)
	var level = bot.main.level
	var half: float = float(_tune("SELF_HARM").get("own_spark", 0.0))
	if half <= 0.0 or _args(level, "ignite") < 4:
		_ok(bot, t, false, "Tune.gd's SELF_HARM own_spark %.2f, Level.ignite takes %d arguments (want auto, the fourth)"
			% [half, _args(level, "ignite")])
		return
	hero.bare()          # no armour piece takes a share: every blast below is the same blast
	var at: Vector3 = hero.global_position
	var struck: Array = await _keg_on(bot, hero, at, hero.max_hp, false)
	var low: Array = await _keg_on(bot, hero, at, hero.max_hp * 0.1, true)
	# held 2 s: the ground ticks him every half second, and a burn it set on him would have ticked too by then
	var nearly: Array = await _keg_on(bot, hero, at, hero.max_hp * 0.02, true, 2.0)
	var cloud: float = await _cloud_on(bot, hero, at, false)
	var cloud_own: float = await _cloud_on(bot, hero, at, true)
	hero.hp = hero.max_hp
	var ratio: float = float(low[0]) / float(struck[0]) if float(struck[0]) > 0.0 else 0.0
	var cloud_ratio: float = cloud_own / cloud if cloud > 0.0 else 0.0
	# the rule's own number, written out: half, within 5% of it
	var good: bool = absf(ratio - 0.5) <= 0.025 and bool(low[2]) and float(low[1]) >= 1.0 and bool(nearly[2]) \
		and float(nearly[1]) >= 1.0 and absf(cloud_ratio - 0.5) <= 0.025
	_ok(bot, t, good, ("a keg struck on purpose costs the hero at full health %.1f; lit by his own spark beside him at"
		+ " 10%% health %.1f (x%.3f, want 0.5), leaving him alive %s at %.1f (1 or more); at 2%% health, held 2 s in"
		+ " its burning ground, alive %s at %.1f (1 or more); a spore cloud lit %.1f, by his own spark %.1f (x%.3f,"
		+ " want 0.5)") % [struck[0], low[0], ratio, low[2], low[1], nearly[2], nearly[1], cloud, cloud_own,
			cloud_ratio])


## The play log's lines of one kind written since it held `since` lines.
static func _log_since(since: int, kind: String) -> Array:
	var out: Array = []
	for line in FileAccess.get_file_as_string(PlayLog.path).split("\n", false).slice(since):
		var e = JSON.parse_string(line)
		if e is Dictionary and String(e.get("kind", "")) == kind:
			out.append(e)
	return out


static func _log_size() -> int:
	return FileAccess.get_file_as_string(PlayLog.path).split("\n", false).size()


## The hero, as a test that hurts him on purpose needs him: landed, unwarded, at full health.
static func _ready_to_hurt(hero: Hero) -> void:
	hero.set_state(Hero.St.IDLE)          # landed: a cinematic takes no blow
	hero.invulnerable = 0.0
	hero.drop_statuses()
	hero.hp = hero.max_hp


## The words a death leaves (Actor.blame), in plain English: the burns of a foe that is gone still name it ("burns
## from the Horned Skull"); spikes, burning ground, the hero's own keg, a burn laid by nothing and a Volatile corpse
## each name something. The play log says whether a foe was behind each blow (hit_taken's foe) and whether a death
## named something to blame (death's named): a death to nothing it can name is "a blow from nowhere", named false.
static func named_deaths(bot) -> void:
	var t := "named_deaths"
	var hero: Hero = await _fresh(bot)
	if _missing(bot, t, hero, "blame"):
		return
	var h = hero
	var level: Dungeon = bot.main.level
	_ready_to_hurt(hero)
	var ticks: Array = []
	var seen := func(_a, _amount, source) -> void:
		var o: Dictionary = h.last_hit_opts
		if String(o.get("status", "")) == "burn" or String(o.get("cause", "")) == "volatile":
			ticks.append(String(h.blame(source, o)))
	hero.damaged.connect(seen)
	# a Horned Skull strikes once, lays a burn, and is freed before it ticks; the play log's lines say so
	var log_was: int = _log_size()
	var skull: Enemy = _foe(level, "skull")
	hero.take_damage(1.0, skull)
	hero.add_status("burn", 1.2, 0.4, skull)
	_gone(level, [skull])
	await bot._wait(1.0)
	var from_skull: String = ticks[0] if not ticks.is_empty() else "(no tick)"
	var hits: Array = _log_since(log_was, "hit_taken")
	var blows: Array = hits.filter(func(e): return not e.has("dot") and String(e.get("by", "")) == "Horned Skull")
	var burns: Array = hits.filter(func(e): return e.has("dot") and String(e.get("by", "")).contains("Horned Skull"))
	var blow: Dictionary = blows[0] if not blows.is_empty() else {}
	var tick: Dictionary = burns[0] if not burns.is_empty() else {}
	# a burn laid by nothing
	hero.drop_statuses()
	ticks.clear()
	hero.add_status("burn", 1.2, 0.4, null)
	await bot._wait(1.0)
	var from_nothing: String = ticks[0] if not ticks.is_empty() else "(no tick)"
	# a Volatile goblin dies beside him, and its corpse goes off
	_ready_to_hurt(hero)
	ticks.clear()
	var at: Vector3 = hero.global_position
	var bomb: Enemy = level.spawn_enemy("goblin", at + Vector3(1.5, 0.0, 0.0), {"room": -1,
		"level": level.level_scale, "affix": "volatile"})
	var corpse_want: String = "the corpse of the " + String(bomb.display_name)
	bomb.take_damage(1.0e6, hero)
	var waited := 0.0
	while waited < 1.6:
		hero.global_position = at          # held where the blast will find him
		await bot._ticks(1)
		waited += bot.get_physics_process_delta_time()
	var from_corpse: String = ticks[0] if not ticks.is_empty() else "(no blow)"
	hero.damaged.disconnect(seen)
	var said := {"spikes": String(h.blame(null, {"cause": "spikes"})),
		"burning ground": String(h.blame(null, {"dot": true, "zone": "burn"})),
		"his own keg": String(h.blame(hero, {"keg": true})), "a burn laid by nothing": from_nothing}
	# a life the spikes end, and one that nothing it can name ends: the Memorial's records and the death lines
	var mercy_was = Save.meta.get("mercy", null)
	var deaths_from: int = _log_size()
	_ready_to_hurt(hero)
	hero.take_damage(1.0e6, null, Vector3.ZERO, {"cause": "spikes"})
	said["the Memorial"] = String((Save.data["memorial"] as Array)[0].get("killer", ""))
	hero = await _fresh(bot)
	_ready_to_hurt(hero)
	hero.take_damage(1.0e6, null)
	var nowhere: String = String((Save.data["memorial"] as Array)[0].get("killer", ""))
	var deaths: Array = _log_since(deaths_from, "death").map(func(e): return [String(e.get("killer", "")),
		e.get("named", "missing")])
	if mercy_was == null:
		Save.meta.erase("mercy")
	else:
		Save.meta["mercy"] = mercy_was
	var unnamed: Array = said.keys().filter(func(k): return ["the dark", "poison, fire or folly", ""].has(said[k]))
	var good: bool = from_skull == "burns from the Horned Skull" and String(tick.get("by", "")) == from_skull \
		and tick.get("foe", "missing") == false and blow.get("foe", "missing") == true and unnamed.is_empty() \
		and said.values() == ["a spike trap", "burning ground", "your own spark", "burns", "a spike trap"] \
		and from_corpse == corpse_want and nowhere == "a blow from nowhere" \
		and deaths == [["a spike trap", true], ["a blow from nowhere", false]]
	_ok(bot, t, good, ("a burn laid by a Horned Skull since freed: '%s' (want 'burns from the Horned Skull'); the play"
		+ " log's lines: its blow foe %s (true), its tick '%s', foe %s (false); a Volatile corpse: '%s' (want '%s');"
		+ " %s;"
		+ " a death to nothing named: '%s'; the death lines %s (want the spikes named true, 'a blow from nowhere'"
		+ " named false)") % [from_skull, str(blow.get("foe", "missing")), String(tick.get("by", "")),
			str(tick.get("foe", "missing")), from_corpse, corpse_want, str(said), nowhere, str(deaths)])


## Save's Ashen Mercy, through an untyped handle: a test that runs before it exists says FAILED, not a script error.
static func _mercy_lacks(bot, test: String) -> bool:
	if _tune("MERCY").is_empty():
		_ok(bot, test, false, "Tune.gd has no MERCY")
		return true
	for fn in ["note_mercy", "mercy_steps"]:
		if _missing(bot, test, Save, fn):
			return true
	return false


## Ashen Mercy: three deaths on floor 1 in a row (the first a real one, which the floor notes) give a recomputed hero
## +5% resist and +1 flask each, not in the Dive; a fourth gives no more (Tune.MERCY's steps).
static func mercy_streak(bot) -> void:
	var t := "mercy_streak"
	var hero: Hero = await _fresh(bot)
	if _mercy_lacks(bot, t):
		return
	var sv = Save
	var was = Save.meta.get("mercy", null)
	Save.meta.erase("mercy")
	hero.set_state(Hero.St.IDLE)          # landed: a cinematic takes no blow
	hero.invulnerable = 0.0
	hero.drop_statuses()
	hero.take_damage(1.0e6, null)
	var died: Dictionary = (Save.meta.get("mercy", {}) as Dictionary).duplicate()
	hero = await _fresh(bot)
	Save.meta.erase("mercy")
	hero.recompute()
	var none := [hero.resist, hero.max_flasks]
	Save.meta["mercy"] = died.duplicate()          # the row as the death left it; died stays as it was seen
	for i in 2:
		sv.note_mercy(1)
	var steps3: int = sv.mercy_steps()
	hero.recompute()
	var three := [hero.resist, hero.max_flasks]
	hero.dive = true
	hero.recompute()
	var dived := [hero.resist, hero.max_flasks]
	hero.dive = false
	sv.note_mercy(1)
	var steps4: int = sv.mercy_steps()
	if was == null:
		Save.meta.erase("mercy")
	else:
		Save.meta["mercy"] = was
	hero.recompute()
	# the rule's own numbers, written out: 3 × 5% = 0.15 resist, 3 × 1 flask
	var good: bool = died == {"floor": 1, "deaths": 1} and steps3 == 3 \
		and absf(float(three[0]) - float(none[0]) - 0.15) < 0.0001 and int(three[1]) - int(none[1]) == 3 \
		and steps4 == 3 and dived == none
	_ok(bot, t, good, ("the hero killed on floor 1: %s (floor 1, deaths 1); two more noted: steps %d (3), resist %.4f"
		+ " over %.4f (+0.15), flasks %d over %d (+3); in the Dive resist %.4f, flasks %d (as with none); a fourth"
		+ " death: steps %d (3)") % [str(died), steps3, three[0], none[0], three[1], none[1], dived[0], dived[1],
			steps4])


## Ashen Mercy ends when a deeper floor is entered, and not on the floor of the streak; a death on another floor
## starts it again at 1 there; a row on the Root Throne ends when its cycle is finished.
static func mercy_ends(bot) -> void:
	var t := "mercy_ends"
	await _fresh(bot)
	if _mercy_lacks(bot, t):
		return
	var sv = Save
	var main = bot.main
	var was = Save.meta.get("mercy", null)
	Save.meta.erase("mercy")
	sv.note_mercy(1)
	sv.note_mercy(1)
	await main.enter_floor(1)
	await bot._frames(5)
	var same: int = sv.mercy_steps()
	await main.enter_floor(2)
	await bot._frames(5)
	var deeper: int = sv.mercy_steps()
	sv.note_mercy(1)
	sv.note_mercy(1)
	sv.note_mercy(0)
	var other: Dictionary = (Save.meta.get("mercy", {}) as Dictionary).duplicate()
	# the Root Throne emptied: a row of deaths there is passed with it (Main._finish_cycle); the cycle and the
	# triumphs it gives are put back
	var cycle_was: int = int(Save.world.get("cycle", 0))
	var triumphs_was: Dictionary = (Save.meta["triumphs"] as Dictionary).duplicate()
	Save.meta["mercy"] = {"floor": G.FLOORS.size() - 1, "deaths": 2}
	await main._finish_cycle()
	await bot._frames(5)
	var throne: int = sv.mercy_steps()
	Save.world["cycle"] = cycle_was
	Save.meta["triumphs"] = triumphs_was
	if was == null:
		Save.meta.erase("mercy")
	else:
		Save.meta["mercy"] = was
	var good: bool = same == 2 and deeper == 0 and int(other.get("deaths", -1)) == 1 \
		and int(other.get("floor", -1)) == 0 and throne == 0
	_ok(bot, t, good, ("two deaths on floor 1, floor 1 entered again: steps %d (2); floor 2 entered: steps %d (0); two"
		+ " on floor 1, then one on floor 0: %s (deaths 1, floor 0); two on the Root Throne, then its cycle finished:"
		+ " steps %d (0)") % [same, deeper, str(other), throne])


## The rise screen tells the new life what Ashen Mercy gives it, and until when; without a streak it says nothing.
static func mercy_said(bot) -> void:
	var t := "mercy_said"
	await _fresh(bot)
	if _mercy_lacks(bot, t):
		return
	var main = bot.main
	var was = Save.meta.get("mercy", null)
	var heard := []
	for streak in [{"floor": 1, "deaths": 2}, {"floor": 0, "deaths": 1}, {}]:
		Save.meta["mercy"] = streak
		main.begin_life("knight")
		await bot._frames(2)
		var top = main.modals[-1] if not main.modals.is_empty() else null
		var lines: Array = top.get("lines") if top != null and top.get("lines") is Array else []
		heard.append(lines.filter(func(l): return String(l).begins_with("The ash remembers")))
		main.close_all()
		await bot._frames(2)
	if was == null:
		Save.meta.erase("mercy")
	else:
		Save.meta["mercy"] = was
	# the rule's own numbers, written out: 2 × 5% resist, 2 × 1 flask, floor 1 is Gloomvein Mines; one step, one
	# flask, and floor 0's "The Fall" is "the Fall" in the middle of a sentence
	var want := "The ash remembers: +10% resist, +2 flasks until you pass Gloomvein Mines."
	var want_one := "The ash remembers: +5% resist, +1 flask until you pass the Fall."
	_ok(bot, t, heard == [[want], [want_one], []], ("the rise lines with two deaths on floor 1 %s (want \"%s\"); with"
		+ " one on floor 0 %s (want \"%s\"); with no streak %s") % [str(heard[0]), want, str(heard[1]), want_one,
			str(heard[2])])


# --- 7. every mark works on everyone, and the Nightfox's own tune: Tune.MARKS (Hero._strike, Actor.take_damage,
# Enemy.dmg_out_mult, Hero._try_dodge), G.BEINGS and Stars.MINOR_VALUE ------------------------------------------

## Says FAILED, naming what is missing, while Tune.gd has no MARKS.
static func _marks_lack(bot, test: String) -> bool:
	if _tune("MARKS").is_empty():
		_ok(bot, test, false, "Tune.gd has no MARKS")
		return true
	return false


## A new life of that being, landed, whose next blow is a plain one (no attack under way, nothing from hiding) that
## crits when crit is 1 and never when it is 0.
static func _striker(bot, being: String, crit: float) -> Hero:
	var hero: Hero = await _fresh(bot, being)
	_ready_to_hurt(hero)
	hero._atk = {}
	hero._from_hiding = false
	hero.crit = crit
	return hero


## A foe of that kind beside the hero that no blow of these tests kills, with nothing on it.
static func _sturdy(level: Dungeon, kind: String) -> Enemy:
	var e: Enemy = _foe(level, kind)
	e.max_hp = 100000.0
	e.hp = e.max_hp
	e.drop_statuses()
	return e


## What the statuses on a body are, for a test's line.
static func _on(a: Actor) -> String:
	return "[%s]" % ", ".join(a.statuses.keys())


## The Unwritten's burst (the heavy blow that silences) landing on a foe, without a crit: its curse would change what
## the foe deals.
static func _burst(hero: Hero, e: Enemy) -> void:
	hero._atk = {"burst": true}
	hero._strike(e, 1.0, true)
	hero._atk = {}


## A bone foe cannot bleed: a Nightfox crit on a skeleton leaves it Fractured instead, and a blow of 100 on it then
## deals 110 (Tune.MARKS fracture_taken).
static func fracture_mark(bot) -> void:
	var t := "fracture_mark"
	var hero: Hero = await _striker(bot, "nightfox", 1.0)
	if _marks_lack(bot, t):
		return
	var level: Dungeon = bot.main.level
	var skel := _sturdy(level, "skeleton")
	hero._strike(skel, 1.0, false)
	var marks := _on(skel)
	var fractured := skel.has_status("fracture") and not skel.has_status("bleed")
	var dealt: float = skel.take_damage(100.0, null)
	_gone(level, [skel])
	# the rule's own numbers, written out: 100 × (1 + 0.10) = 110
	_ok(bot, t, fractured and absf(dealt - 110.0) < 0.5, ("a skeleton struck by a Nightfox crit has %s (want fracture,"
		+ " no bleed); a blow of 100 on it then deals %.1f (110)") % [marks, dealt])


## Stone cannot be poisoned: the Unwritten's burst on an Emerald Golem leaves it Withered instead, and its next blow on
## a sturdy goblin deals 0.85 of what the same blow did before (Tune.MARKS wither_dealt).
static func wither_mark(bot) -> void:
	var t := "wither_mark"
	var hero: Hero = await _striker(bot, "unwritten", 0.0)
	if _marks_lack(bot, t):
		return
	var level: Dungeon = bot.main.level
	var golem := _sturdy(level, "golem_emerald")
	var dummy := _sturdy(level, "goblin")
	golem._atk = {}
	golem._hurt(dummy, 1.0)
	var before: float = dummy.max_hp - dummy.hp
	dummy.drop_statuses()
	dummy.hp = dummy.max_hp
	_burst(hero, golem)
	var marks := _on(golem)
	var withered := golem.has_status("wither") and not golem.has_status("poison")
	golem._hurt(dummy, 1.0)
	var after: float = dummy.max_hp - dummy.hp
	_gone(level, [golem, dummy])
	var share: float = after / before if before > 0.0 else 0.0
	# the rule's own numbers, written out: 1 - 0.15 = 0.85
	_ok(bot, t, withered and absf(share - 0.85) < 0.005, ("an Emerald Golem in the Unwritten's burst has %s (want"
		+ " wither, no poison); its blow on a goblin dealt %.2f before and %.2f after: %.3f of it (0.85)") % [marks,
			before, after, share])


## A ghost is the point: it shrugs off bleeding and poison and their marks alike. A Nightfox crit and the Unwritten's
## burst leave neither bleed nor fracture, neither poison nor wither on it, while the same crit on a skeleton and the
## same burst on a golem do leave their marks (so the test cannot pass while there are no marks at all).
static func ghost_shrugs(bot) -> void:
	var t := "ghost_shrugs"
	var hero: Hero = await _striker(bot, "nightfox", 1.0)
	if _marks_lack(bot, t):
		return
	var level: Dungeon = bot.main.level
	var ghost := _sturdy(level, "ghost")
	var skel := _sturdy(level, "skeleton")
	hero._strike(ghost, 1.0, false)
	hero._strike(skel, 1.0, false)
	var clawed := _on(ghost)
	var bone := skel.has_status("fracture")
	_gone(level, [ghost, skel])
	hero = await _striker(bot, "unwritten", 0.0)
	level = bot.main.level
	ghost = _sturdy(level, "ghost")
	var golem := _sturdy(level, "golem_emerald")
	_burst(hero, ghost)
	_burst(hero, golem)
	var burst := _on(ghost)
	var stone := golem.has_status("wither")
	_gone(level, [ghost, golem])
	var none := ["bleed", "fracture", "poison", "wither"]
	var good := none.all(func(id): return not clawed.contains(id) and not burst.contains(id))
	_ok(bot, t, good and bone and stone, ("a ghost struck by a Nightfox crit has %s, in the Unwritten's burst %s (want"
		+ " no bleed, fracture, poison or wither); the same crit fractures a skeleton: %s, the same burst withers a"
		+ " golem: %s") % [clawed, burst, bone, stone])


## Flesh bleeds as before: a Nightfox crit on a goblin leaves it bleeding, not Fractured (a pin).
static func flesh_still_bleeds(bot) -> void:
	var t := "flesh_still_bleeds"
	var hero: Hero = await _striker(bot, "nightfox", 1.0)
	var level: Dungeon = bot.main.level
	var gob := _sturdy(level, "goblin")
	hero._strike(gob, 1.0, false)
	var marks := _on(gob)
	var good := gob.has_status("bleed") and not gob.has_status("fracture")
	_gone(level, [gob])
	_ok(bot, t, good, "a goblin struck by a Nightfox crit has %s (want bleed, no fracture)" % marks)


## The Nightfox's own tune: 100 health at level 1, a roll untouchable for 0.48 s (the Knight's 0.42), and the
## lifesteal star 2.0 health a kill.
static func nightfox_tune(bot) -> void:
	var t := "nightfox_tune"
	var fox: Hero = await _striker(bot, "nightfox", 0.0)
	if _marks_lack(bot, t):
		return
	fox.life["level"] = 1
	fox.recompute()
	var hp: float = fox.max_hp
	fox.stamina = fox.max_stamina
	fox._try_dodge()
	var fox_roll: float = fox.invulnerable
	_ready_to_hurt(fox)
	var knight: Hero = await _striker(bot, "knight", 0.0)
	knight.stamina = knight.max_stamina
	knight._try_dodge()
	var knight_roll: float = knight.invulnerable
	_ready_to_hurt(knight)
	var ls: float = float(Stars.MINOR_VALUE["lifesteal"])
	var good: bool = absf(hp - 100.0) < 0.01 and absf(fox_roll - 0.48) < 0.001 and absf(knight_roll - 0.42) < 0.001
	good = good and absf(ls - 2.0) < 0.001
	_ok(bot, t, good, ("the Nightfox at level 1: health %.1f (100), her roll untouchable %.2f s (0.48), the Knight's"
		+ " %.2f s (0.42); the lifesteal star %.1f a kill (2.0)") % [hp, fox_roll, knight_roll, ls])



# --- 8. the wells' champions: Tune.CHAMPION (Enemy.setup) -------------------------------------------------------

## Says FAILED, naming what is missing, while Tune.gd has no CHAMPION.
static func _champion_lacks(bot, test: String) -> bool:
	if _tune("CHAMPION").is_empty():
		_ok(bot, test, false, "Tune.gd has no CHAMPION")
		return true
	return false


## The Crimson Ascendant on his own floor (the Crimson Ossuary, level 4), at Heat 0 and Chaos 0, has the health and
## damage that FOE_SCALE and his row of Tune.CHAMPION give him; the Gloom Champion of Gloomvein (level 2), which has
## no row, has its own.
static func crimson_tune(bot) -> void:
	var t := "crimson_tune"
	await _fresh(bot)
	if _champion_lacks(bot, t):
		return
	var main = bot.main
	var level: Dungeon = main.level
	var heat_was = Save.settings.get("heat", 0)
	var chaos_was = main.life.get("chaos", 0.0)
	Save.settings["heat"] = 0
	main.life["chaos"] = 0.0
	var asc := _foe(level, "champion_crimson", {"level": 4})
	var gloom := _foe(level, "champion_gloom", {"level": 2})
	Save.settings["heat"] = heat_was
	main.life["chaos"] = chaos_was
	var row: Dictionary = (_tune("CHAMPION") as Dictionary).get("champion_crimson", {})
	_gone(level, [asc, gloom])
	# the rule's own numbers, written out: 500 × 1.75 × 0.8 = 700 health, 22 × 1.39 × 0.85 = 25.993 damage; the Gloom
	# Champion 430 × 1.25 = 537.5 and 19 × 1.13 = 21.47
	var good: bool = absf(asc.max_hp - 700.0) < 0.01 and absf(asc.base_dmg - 25.993) < 0.01
	good = good and absf(gloom.max_hp - 537.5) < 0.01 and absf(gloom.base_dmg - 21.47) < 0.01
	_ok(bot, t, good, ("the Crimson Ascendant at level 4: health %.2f (700), damage %.3f (25.993), his row %s;"
		+ " the Gloom Champion at level 2: health %.2f (537.5), damage %.2f (21.47)") % [asc.max_hp, asc.base_dmg,
			str(row), gloom.max_hp, gloom.base_dmg])


## How many duels crimson_duel fights with each being, and the most game seconds one may take.
const _DUELS := 8
const _DUEL_LIMIT := 60.0


## One duel of crimson_duel: a new life of that being at level 5 with the Emberbrand, in its whole set as new, on
## floor 1 with every other foe gone, at 60% of its health with one flask (as the campaign's heroes come to his well:
## the room is the floor's last fight for many); the Crimson Ascendant of level 4 woken 7 m ahead and the bot at the
## controls until one of them falls, then 3.5 s for the burns to run out. What it says: the hero won and lived, the
## time, what the Ascendant dealt (blows and burns) as a share of the hero's health, and the Ascendant's health.
static func _duel(bot, being: String, seed_n: int) -> Dictionary:
	var main = bot.main
	if main.hero == null or not is_instance_valid(main.hero) or not main.hero.alive:
		await bot._wait(0.5)
	main.close_all()
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(being)
	Save.meta.erase("mercy")          # a duel lost is not a row of deaths that helps the next
	main.life = Save.begin_life(being)
	main.life["level"] = 5
	main.life["weapon"] = true
	main.life["chaos"] = 0.0
	await main.enter_floor(1)
	await bot._frames(30)
	var hero: Hero = main.hero
	var level: Dungeon = main.level
	_gone(level, level.enemies.filter(func(e): return is_instance_valid(e)))
	_ready_to_hurt(hero)
	hero.hp = hero.max_hp * 0.6
	hero.flasks = 1
	var asc: Enemy = level.spawn_enemy("champion_crimson", hero.global_position + hero.facing * 7.0,
		{"room": -1, "level": 4, "awake": true})
	var his_name: String = asc.display_name          # a champion that falls is freed a moment later
	var foe_hp: float = asc.max_hp
	var since := _log_size()
	G.rng.seed = seed_n
	var was_passive: bool = bot.passive          # the scene's own setting, put back when the fight is over
	bot.passive = false
	var t := 0.0
	while t < _DUEL_LIMIT and hero.alive and is_instance_valid(asc) and asc.alive:
		await bot._wait(0.1)
		t += 0.1
	bot.passive = was_passive
	await bot._wait(3.5)
	var his := 0.0
	for h in _log_since(since, "hit_taken"):
		if String(h.get("by", "")) == his_name:
			his += float(h["amount"])
	var won: bool = not is_instance_valid(asc) or not asc.alive
	var r := {"won": won, "lived": hero.alive, "t": t, "his": his / hero.max_hp, "foe_hp": foe_hp}
	if not won:
		_gone(level, [asc])
	return r


## One duel of corpse_duel: a new life of that being at level 1 with the Emberbrand (as Sable II to V drew it on the
## Fall), at full health with a new life's flasks and no embers, in its whole set as new, on floor 1 with every other
## foe gone; 7 m ahead, awake, the body of a level-20 Nightfox that fell carrying 2,218 embers, made at level 1 (the
## Fall's level), as Dungeon._world_memory raises it; the bot at the controls until one of them falls. What it says:
## the hero won and lived, the time, and the corpse's health and damage.
static func _corpse_duel(bot, being: String, seed_n: int) -> Dictionary:
	var main = bot.main
	if main.hero == null or not is_instance_valid(main.hero) or not main.hero.alive:
		await bot._wait(0.5)
	main.close_all()
	if Save.meta.has("gear"):
		(Save.meta["gear"] as Dictionary).erase(being)
	Save.meta.erase("mercy")          # a duel lost is not a row of deaths that helps the next
	main.life = Save.begin_life(being)
	main.life["level"] = 1
	main.life["weapon"] = true
	main.life["chaos"] = 0.0
	main.life["embers"] = 0
	await main.enter_floor(1)
	await bot._frames(30)
	var hero: Hero = main.hero
	var level: Dungeon = main.level
	_gone(level, level.enemies.filter(func(e): return is_instance_valid(e)))
	_ready_to_hurt(hero)
	hero.hp = hero.max_hp * 0.6          # as it comes to the pit's room after the floor's first fights
	hero.flasks = 1
	var at: Vector3 = level.random_open_near(hero.global_position + hero.facing * 7.0, 1.0)
	var pit := {"floor": 0, "x": at.x, "z": at.z, "being": "nightfox", "name": "Sable I", "level": 20, "embers": 2218}
	var body: Enemy = level.spawn_enemy("corpse", at, {"room": -1, "level": 1, "awake": true, "corpse": pit,
		"model": G.BEINGS["nightfox"]["model"]})
	var foe_hp: float = body.max_hp
	var foe_dmg: float = body.base_dmg
	G.rng.seed = seed_n
	var was_passive: bool = bot.passive
	bot.passive = false
	var t := 0.0
	while t < _DUEL_LIMIT and hero.alive and is_instance_valid(body) and body.alive:
		await bot._wait(0.1)
		t += 0.1
	bot.passive = was_passive
	await bot._wait(1.0)
	var won: bool = not is_instance_valid(body) or not body.alive
	var r := {"won": won, "lived": hero.alive, "t": t, "foe_hp": foe_hp, "foe_dmg": foe_dmg}
	if not won:
		_gone(level, [body])
	return r


## The body of a rich life that fell on the Fall is a fight the next life wins, not a wall: the Knight, the Nightfox
## and the Unwritten at level 1, from 60% health with one flask, eight duels each, the bot fighting, against the body
## of the level-20 Nightfox that fell with 2,218 embers (play log jump_n208, 11 December). The hero wins and lives in
## at least 18 of the 24 (measured on 12 December, capped at the fed lord's ×3.4 health and ×1.5 damage: 24 of 24;
## 24 of 24 from full health; 24 of 24 without the Emberbrand. Uncapped, ×14.4 and ×5.4: 8 of 24 from 60%, 16 of 24
## from full health). With 0.95 a duel it fails falsely under 0.1% of the time; with the uncapped 0.33 it passes
## falsely under 0.01%.
static func corpse_duel(bot) -> void:
	var t := "corpse_duel"
	var world: Dictionary = Save.world.duplicate(true)
	var meta: Dictionary = Save.meta.duplicate(true)
	var heat_was = Save.settings.get("heat", 0)
	Save.settings["heat"] = 0
	var said: Array = []
	var lived := 0
	var n := 0
	var foe := []
	var times: Array = []
	for being in ["knight", "nightfox", "unwritten"]:
		var won_b := 0
		for i in _DUELS:
			var r: Dictionary = await _corpse_duel(bot, being, 2000 + i)
			n += 1
			won_b += 1 if r["won"] and r["lived"] else 0
			times.append(snappedf(float(r["t"]), 0.1))
			foe = [r["foe_hp"], r["foe_dmg"]]
		lived += won_b
		said.append("%s %d" % [being, won_b])
	Save.settings["heat"] = heat_was
	Save.world = world
	Save.meta = meta
	var ended: bool = times.all(func(s): return s < _DUEL_LIMIT)
	_ok(bot, t, n == 3 * _DUELS and ended and lived >= 18, ("%d duels at level 1, from 60%% health and one flask,"
		+ " against the body of a level-20 life with 2,218 embers (health %.0f, damage %.1f): the hero won and lived"
		+ " in %d (want 18 or more; %s); seconds %s")
		% [n, float(foe[0]), float(foe[1]), lived, ", ".join(said), str(times)])


## The Crimson Ascendant is a hard optional fight, not a near-certain death: the Knight, the Nightfox and the Unwritten
## at level 5 (the level the campaign's heroes reach his floor at) come to him at 60% health with one flask, the bot
## fighting, eight duels each. The hero beats him and lives through his burns in at least 14 of the 24 (measured: 20
## to 22, 84 of 96 in four runs; on the numbers before his row of Tune.CHAMPION 6 to 9, 31 of 96 in four runs), and he
## still deals, on average, at least half the hero's health (0.78 to 0.85 measured; 0.96 to 1.06 before his row). The
## bot rolls its dice on G.rng, seeded for each duel, but frames are not of a fixed length: the duels are not
## repeatable. By the binomial, with 0.80 to 0.84 lived a duel the test fails falsely 0.06% to 0.4% of the time; on
## the old numbers (0.26 to 0.32 a duel) it passes falsely 0.08% to 0.7% of the time.
static func crimson_duel(bot) -> void:
	var t := "crimson_duel"
	var world: Dictionary = Save.world.duplicate(true)
	var meta: Dictionary = Save.meta.duplicate(true)
	var heat_was = Save.settings.get("heat", 0)
	Save.settings["heat"] = 0
	var lived := 0
	var his := 0.0
	var times: Array = []
	var foe_hp := 0.0
	var n := 0
	for being in ["knight", "nightfox", "unwritten"]:
		for i in _DUELS:
			var r: Dictionary = await _duel(bot, being, 1000 + i)
			n += 1
			lived += 1 if r["won"] and r["lived"] else 0
			his += float(r["his"])
			times.append(snappedf(float(r["t"]), 0.1))
			foe_hp = float(r["foe_hp"])
	Save.settings["heat"] = heat_was
	Save.world = world
	Save.meta = meta
	var mean_his: float = his / maxi(n, 1)
	# every duel ended inside its limit (somebody fell: a hero left standing idle would be the one), and he was there
	var ended: bool = times.all(func(s): return s < _DUEL_LIMIT)
	_ok(bot, t, n == 3 * _DUELS and ended and lived >= 14 and mean_his >= 0.5, ("%d duels at level 5, from 60%% health"
		+ " and one flask, against the Crimson Ascendant of %.0f health: the hero won and lived in %d (want 14 or"
		+ " more); he dealt %.2f of the hero's health on average (want 0.5 or more); seconds %s") % [n, foe_hp, lived,
			mean_his, str(times)])
