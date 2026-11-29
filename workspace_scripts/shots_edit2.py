#!/usr/bin/env python3
"""Photo parts for the later rules ("later") and a still of the Effects Lab panel with its facets ("fxlabshot")."""
import sys

ROOT = "/home/claude/ashroot/"
LATER = r'''

## The later rules: a guard broken, healing ground where a boss fell, elite shots, a well's blessing,
## spore-sickness, steam and a triumph.
static func later(bot) -> void:
	var hero: Hero = bot.main.hero
	var lvl: Dungeon = bot.main.level
	await _face(bot, FxRules._at(bot, Vector3(0, 0, 5)), FxRules._at(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var g := FxRules._foe(bot, "golem_amethyst", Vector3(0, 0, 1.6))
	g.face(Vector3(0, 0, 1), true)
	g.max_hp = 100000.0
	g.hp = 100000.0
	for i in 3:
		g.take_damage(5.0, hero, Vector3.ZERO, {"heavy": true})
	await _snap(bot, "later_guard_1", 0.12)
	await _snap(bot, "later_guard_2", 0.35)
	await FxRules._clear(bot)
	# three elites loose what they carry: ice, fire, spores (and a plain arrow beside them)
	await _face(bot, FxRules._at(bot, Vector3(0, 0, 6)), FxRules._at(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var n := 0
	for spec in [["archer", "frozen", Enemy.A_BOWSHOT], ["archer", "burning", Enemy.A_BOWSHOT], ["slinger", "spored", Enemy.A_SLING], ["archer", "", Enemy.A_BOWSHOT]]:
		var s := FxRules._foe(bot, String(spec[0]), Vector3(-4.5 + n * 3.0, 0, -3.0), {"affix": String(spec[1])} if String(spec[1]) != "" else {})
		s.face(Vector3(0, 0, 1), true)
		var p: Dictionary = ((spec[2] as Dictionary)["proj"] as Dictionary).duplicate()
		p["speed"] = 4.0
		s._shoot(Vector3(0.05 * (n - 1.5), 0, 1), p, 0.0)
		n += 1
	await _snap(bot, "later_shots_1", 0.5)
	await _snap(bot, "later_shots_2", 0.5)
	await FxRules._clear(bot)
	# rested at a well: Blessed and Warded
	await _face(bot, FxRules._at(bot, Vector3(0, 0, 3)), FxRules._at(bot, Vector3(0, 0, -4)))
	hero.refill()
	await _snap(bot, "later_well_1", 0.2)
	await _snap(bot, "later_well_2", 0.8)
	hero.drop_statuses()
	# steam, then a triumph
	var wet := FxRules._foe(bot, "goblin", Vector3(-1.6, 0, 0.5))
	wet.face(Vector3(0, 0, 1), true)
	wet.max_hp = 5000.0
	wet.hp = 5000.0
	wet.add_status("burn", 8.0, 1.0, hero)
	await bot._wait(0.5)
	wet.add_status("wet", 8.0, 0.0, hero)
	await _snap(bot, "later_steam", 0.25)
	var elite := FxRules._foe(bot, "skeleton", Vector3(1.6, 0, 0.5), {"affix": "runed"})
	elite.face(Vector3(0, 0, 1), true)
	await bot._wait(0.4)
	elite.take_damage(1e6, hero, Vector3.ZERO, {})
	await _snap(bot, "later_triumph_1", 0.25)
	await _snap(bot, "later_triumph_2", 0.5)
	await FxRules._clear(bot)
	# where a boss fell
	await _face(bot, FxRules._at(bot, Vector3(0, 0, 4)), FxRules._at(bot, Vector3(0, 0, -3)))
	hero.invulnerable = 60.0
	var w := FxRules._foe(bot, "warden", Vector3(0, 0, 0.5))
	w.face(Vector3(0, 0, 1), true)
	await bot._wait(0.3)
	w.invulnerable = 0.0
	w.take_damage(1e7, hero, Vector3.ZERO, {})
	await _snap(bot, "later_bossfall_1", 0.5)
	await bot._wait(3.2)
	hero.global_position = Vector3(w.global_position.x, 0.0, w.global_position.z) if is_instance_valid(w) else FxRules._at(bot, Vector3(0, 0, 0.5))
	hero.hp = hero.max_hp * 0.3
	await _snap(bot, "later_mending_ground", 0.9)
	bot.main.hud.boss_ref = null
	await FxRules._clear(bot)
	# spore-sickness
	await _face(bot, FxRules._at(bot, Vector3(0, 0, 3)), FxRules._at(bot, Vector3(0, 0, -4)))
	hero.invulnerable = 0.0
	lvl.add_zone(hero.global_position, 3.2, 8.0, 0.2, "poison", Color(0.4, 1.0, 0.5), "hero", null)
	hero.delirium = 0.5
	await _snap(bot, "later_spores_1", 1.2)
	await _snap(bot, "later_spores_2", 1.6)
	hero.delirium = 0.0
'''
EDITS = {
    "src/core/FxShots.gd": [
        ('\tvar parts := {"fight": fight, "art": art, "keg": keg, "status": status, "golems": golems, "boss": boss, "deaths": deaths}\n',
         '\tvar parts := {"fight": fight, "art": art, "keg": keg, "status": status, "golems": golems, "boss": boss, "deaths": deaths, "later": later}\n'),
        ("## chosen with --at-only=fight,art,keg,status,golems,boss,deaths.\n", "## chosen with --at-only=fight,art,keg,status,golems,boss,deaths,later.\n"),
    ],
    "src/core/AutoBot.gd": [
        ("\t\t\"fxdump\":\n",
         "\t\t\"fxlabshot\":\n"
         "\t\t\t# the Effects Lab with an effect picked: its six facets on the panel\n"
         "\t\t\tawait main.open_rig_lab(true)\n"
         "\t\t\tawait _frames(10)\n"
         "\t\t\tvar lab_panel: FxLabPanel = null\n"
         "\t\t\tfor m in main.modals:\n"
         "\t\t\t\tif m is FxLabPanel:\n"
         "\t\t\t\t\tlab_panel = m\n"
         "\t\t\tif lab_panel != null:\n"
         "\t\t\t\tfor pick_id in [\"fire_explosion\", \"slash\", \"cam_radial\", \"amb_rain\"]:\n"
         "\t\t\t\t\tlab_panel.pick(pick_id)\n"
         "\t\t\t\t\tawait _wait(0.35)\n"
         "\t\t\t\t\tawait shot(\"lab_%s\" % pick_id)\n"
         "\t\t\t\tlab_panel.search(\"decals fire\")\n"
         "\t\t\t\tawait _wait(0.3)\n"
         "\t\t\t\tawait shot(\"lab_search\")\n"
         "\t\t\"fxdump\":\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:100]))
        src = src.replace(old, new)
        total += 1
    if rel.endswith("FxShots.gd"):
        src = src.rstrip("\n") + "\n" + LATER
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
