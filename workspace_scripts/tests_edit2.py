#!/usr/bin/env python3
"""Adds the "hooks" rule test (guard, mending, the well's ward, spore-sickness, dread, what the place does back)."""
import sys

PATH = "/home/claude/ashroot/src/core/FxRules.gd"
TEST = r'''# --- 11. the later rules: guard, mending, the well, spore-sickness, dread, what the place does back --------------
static func hooks(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	var bad: Array = []
	# guard: light blows never count; two heavy ones are not enough; the third breaks it and leaves it Sundered
	var golem := _foe(bot, "golem_emerald", Vector3(0, 0, -3))
	golem.max_hp = 100000.0
	golem.hp = 100000.0
	var g0 := Enemy.guards_broken
	var p0 := int(FxLib.played.get("poise_break", 0))
	for i in 6:
		golem.take_damage(5.0, hero, Vector3.ZERO, {"stagger": 0.2})
	var by_light := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"crit": true})
	var by_two := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"stagger": 0.6})
	var by_three := Enemy.guards_broken - g0
	var sundered: bool = golem.has_status("weak") and golem.state == Enemy.St.STAGGER
	# it rests: three more straight away do nothing; and a count is forgotten after six seconds
	for i in 3:
		golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var at_once := Enemy.guards_broken - g0
	golem._guard_tick(5.1)
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem._guard_tick(Enemy.GUARD_MEMORY + 0.1)
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var forgot := Enemy.guards_broken - g0
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	golem.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var second := Enemy.guards_broken - g0
	# a goblin flinches at every blow: it has no guard to break
	var gob := _foe(bot, "goblin", Vector3(3, 0, -3))
	gob.max_hp = 100000.0
	gob.hp = 100000.0
	for i in 4:
		gob.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	var small := Enemy.guards_broken - g0 - second
	var shown := int(FxLib.played.get("poise_break", 0)) - p0
	if by_light != 0 or by_two != 0 or by_three != 1 or not sundered or at_once != 1 or forgot != 1 or second != 2 or small != 0 or shown != 2:
		bad.append("guard: broken by light blows %d, by two %d, by three %d (sundered and staggered %s), again at once %d, after forgetting %d, second time %d, a goblin %d, shown %d" % [
			by_light, by_two, by_three, str(sundered), at_once, forgot, second, small, shown])
	await _clear(bot)
	# a boss needs five; and where it falls the ground mends whoever stands on it
	hero.invulnerable = 30.0
	var boss := _foe(bot, "warden", Vector3(0, 0, -5), {}, true)
	await bot._wait(0.4)
	boss.invulnerable = 0.0
	var b0 := Enemy.guards_broken
	for i in 4:
		boss.take_damage(1.0, hero, Vector3.ZERO, {"heavy": true})
	var by_four := Enemy.guards_broken - b0
	boss.take_damage(1.0, hero, Vector3.ZERO, {"heavy": true})
	var by_five := Enemy.guards_broken - b0
	var fell: Vector3 = boss.global_position
	boss.invulnerable = 0.0
	boss.take_damage(1e7, hero, Vector3.ZERO, {})
	await bot._ticks(3)
	var mends := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == "heal" and G.flat_dist(z.global_position, fell) < 1.0).size()
	hero.global_position = Vector3(fell.x, 0.0, fell.z)
	hero.hp = hero.max_hp * 0.4
	var h0 := hero.hp
	await bot._wait(1.4)
	var mended := hero.hp - h0
	var want := maxf(14.0, hero.max_hp * 0.07) * 0.5
	if by_four != 0 or by_five != 1 or mends != 1 or mended < want - 0.01:
		bad.append("boss: guard broken by four %d, by five %d; healing ground where it fell %d, gave back %.1f (want at least %.1f)" % [by_four, by_five, mends, mended, want])
	await bot._wait(3.2)
	bot.main.hud.boss_ref = null
	await _clear(bot)
	# a flask goes on mending after the swallow
	hero.hp = hero.max_hp * 0.3
	hero.flasks = maxi(hero.flasks, 1)
	hero._drink()
	var drunk := hero.hp
	var mending: bool = hero.has_status("regen")
	await bot._wait(2.3)
	var more := hero.hp - drunk
	if not mending or more < hero.max_hp * 0.02 or more > hero.max_hp * 0.07:
		bad.append("flask: mending %s, gave %.1f more over two seconds (max health %.0f)" % [str(mending), more, hero.max_hp])
	await bot._still(hero)
	# resting at a well: whatever ails you is gone, and you leave Blessed and Warded
	hero.drop_statuses()
	hero.add_status("poison", 6.0, 1.0)
	hero.hp = 1.0
	hero.refill()
	var ward := hero.shield
	var rested: bool = hero.has_status("bless") and hero.has_status("shield") and not hero.has_status("poison") and hero.hp >= hero.max_hp
	var striker := _foe(bot, "goblin", Vector3(0, 0, -3))
	var hp1 := hero.hp
	hero.take_damage(10.0, striker, Vector3.ZERO, {})
	var soaked: bool = hero.hp == hp1 and hero.shield < ward and hero.shield > 0.0
	if not rested or not _near(ward, hero.max_hp * 0.25, 0.5) or not soaked:
		bad.append("well: blessed, warded, cleansed and whole %s; ward %.1f of %.0f; the ward took a blow %s" % [str(rested), ward, hero.max_hp, str(soaked)])
	await _clear(bot)
	# too long in a spore cloud and the air swims; out of it, it passes
	hero.delirium = 0.0
	var d0 := int(FxLib.played.get("delirium", 0))
	var a0 := int(FxLib.played.get("apparition", 0))
	var cloud: Zone = lvl.add_zone(hero.global_position, 3.0, 9.0, 0.5, "poison", Color(0.4, 1.0, 0.5), "hero", null)
	await bot._wait(1.2)
	var early_sick: bool = hero._delirious
	await bot._wait(3.2)
	var sick: bool = hero._delirious and hero.delirium >= 0.55
	var seen := int(FxLib.played.get("apparition", 0)) - a0
	if is_instance_valid(cloud):
		cloud.queue_free()
	hero.drop_statuses()
	await bot._wait(4.5)
	var passed: bool = not hero._delirious and hero.delirium < 0.3
	if early_sick or not sick or int(FxLib.played.get("delirium", 0)) != d0 + 1 or not passed or (hero.human and seen < 1):
		bad.append("spores: sick after a second %s, after four %s (%.2f), shown %d, phantoms %d, passed %s" % [str(early_sick), str(sick), hero.delirium,
			int(FxLib.played.get("delirium", 0)) - d0, seen, str(passed)])
	await _clear(bot)
	# the thing that killed the last of you wakes: for a moment your legs will not hold
	hero.cc_immune = 0.0
	var lord := _foe(bot, "skeleton", Vector3(0, 0, -5), {"lord": {"embers": 0, "name": "The Test Lord"}})
	await bot._ticks(2)
	lord.wake(0.0)
	var dread: bool = hero.has_status("fear")
	await bot._wait(1.9)
	# the Unwritten's burst takes their words
	var mute := _foe(bot, "skeleton_mage", Vector3(0, 0, 1.2))
	mute.max_hp = 100000.0
	mute.hp = 100000.0
	var kept: Dictionary = hero._atk
	hero._atk = Hero.ATTACKS["unwritten"]["heavy"]
	hero._strike(mute, 1.0, true)
	hero._atk = kept
	var hushed: bool = mute.has_status("silence")
	if not dread or hero.has_status("fear") or not hushed:
		bad.append("dread: afraid as the lord woke %s, over in two seconds %s; a burst silences %s" % [str(dread), str(not hero.has_status("fear")), str(hushed)])
	await _clear(bot)
	# the place: something unseen shifts a crate but never a keg; braziers flare when the room shakes;
	# a puddle is wet underfoot; a footprint points the way the foot went; rubble takes more than one blow
	var amb: Ambience = lvl.ambience
	var crate := lvl.breakable("crate", _at(bot, Vector3(7, 0, 0)))
	crate.set_meta("test", true)
	var keg := lvl.breakable("keg", _at(bot, Vector3(-5, 0, 0)))
	keg.set_meta("test", true)
	await bot._ticks(2)
	var n0 := int(amb.counts.get("haunts", 0))
	var pol0 := int(FxLib.played.get("poltergeist", 0))
	var moved_keg := 0
	var moved := 0
	for i in 8:
		var got = amb.haunt(hero.global_position)
		if got != null:
			moved += 1
			if got.volatile:
				moved_keg += 1
	var haunted: bool = moved >= 1 and moved_keg == 0 and int(amb.counts.get("haunts", 0)) == n0 + moved and int(FxLib.played.get("poltergeist", 0)) == pol0 + moved
	var f0 := int(amb.counts.get("flares", 0))
	var flame_at: Vector3 = hero.global_position + Vector3(3, 2, 0)
	lvl.flames.append(flame_at)
	lvl.flames.append(hero.global_position + Vector3(40, 2, 0))
	amb.shaken(hero.global_position, 1.0)
	lvl.flames.resize(lvl.flames.size() - 2)
	var flared := int(amb.counts.get("flares", 0)) - f0
	var dry: Dictionary = lvl.ground_at(hero.global_position)
	var pool: Zone = lvl.add_zone(hero.global_position, 2.0, 5.0, 0.0, "wet", Color(0.5, 0.7, 1.0), "all", null)
	var wet: Dictionary = lvl.ground_at(hero.global_position)
	var beyond: Dictionary = lvl.ground_at(hero.global_position + Vector3(4, 0, 0))
	var puddle: bool = String(wet.get("sound", "")) == "wet" and wet.get("splash", false) and String(dry.get("sound", "")) != "wet" and String(beyond.get("sound", "")) != "wet"
	if is_instance_valid(pool):
		pool.queue_free()
	FxLib.play(lvl, "footprint", hero.global_position + Vector3(1, 0, 1), {"dir": Vector3(1, 0, 0), "quiet": true})
	var mark: Decal = FxParts._marks.back() if not FxParts._marks.is_empty() else null
	var pointed: bool = mark != null and _near(wrapf(mark.rotation.y, 0.0, TAU), PI * 1.5, 0.01) and _near(mark.size.z, mark.size.x * 1.25, 0.01) and _near(mark.size.y, 0.3, 0.01)
	var pile := lvl.breakable("rubble", _at(bot, Vector3(-3, 0, 3)))
	pile.set_meta("test", true)
	await bot._ticks(2)
	var r0 := int(FxLib.played.get("break_rubble", 0))
	pile.hit(12.0, hero)
	var stood: bool = is_instance_valid(pile) and not pile.broken
	pile.hit(12.0, hero)
	pile.hit(12.0, hero)
	await bot._ticks(3)
	var broke: bool = stood and not is_instance_valid(pile) and int(FxLib.played.get("break_rubble", 0)) == r0 + 1
	if not haunted or flared != 1 or not puddle or not pointed or not broke:
		bad.append("place: haunting moved %d things (%d of them kegs) and counted %s; %d braziers flared (want 1 of the 2); puddle wet underfoot %s; footprint aimed %s; rubble stood one blow and broke on the third %s" % [
			moved, moved_keg, str(haunted), flared, str(puddle), str(pointed), str(broke)])
	_ok(bot, "hooks", bad.is_empty(), "guard breaks on the third heavy blow (fifth on a boss), rests and forgets; the ground mends where a boss fell (+%.0f); a flask goes on mending (+%.0f); a well leaves you blessed and warded (%.0f); spore-sickness comes and passes (%d phantoms); a lord's waking frightens; a burst silences; haunting, flaring braziers, puddles, aimed footprints, rubble%s" % [
		mended, more, ward, seen, "" if bad.is_empty() else " | " + "; ".join(bad)])
	await _clear(bot)


'''
src = open(PATH, encoding="utf-8").read()
anchor = "## Everything that runs in a dungeon.\n"
if src.count(anchor) != 1:
    sys.exit("anchor matches %d times" % src.count(anchor))
src = src.replace(anchor, TEST + anchor)
old = '"switches": switches, "bosses": bosses, "place": place}'
if src.count(old) != 1:
    sys.exit("tests table matches %d times" % src.count(old))
src = src.replace(old, '"switches": switches, "bosses": bosses, "place": place, "hooks": hooks}')
open(PATH, "w", encoding="utf-8").write(src)
print("hooks test added")
