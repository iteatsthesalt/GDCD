#!/usr/bin/env python3
"""Tuning after the first in-game stills: fire was white and blinding, hit pops and dust too big, the ward too loud,
and the Knight's art filled the screen. Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/FxK.gd": [
        ("\"grav\": 0.0, \"curve\": \"puff\", \"energy\": 3.2}", "\"grav\": 0.0, \"curve\": \"puff\", \"energy\": 2.0}"),
        ("static func pop(c, size: float = 1.2, life: float = 0.14,", "static func pop(c, size: float = 0.95, life: float = 0.14,"),
        ("\"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"energy\": 2.6, \"damp\": [0.0, 0.6], \"explode\": 0.6}",
         "\"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"energy\": 1.9, \"damp\": [0.0, 0.6], \"explode\": 0.6}"),
        ("\"grav\": 2.5, \"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"energy\": 2.6, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}",
         "\"grav\": 2.5, \"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"energy\": 1.15, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}"),
        ("\"grav\": 1.0, \"energy\": 2.8, \"curve\": \"grow\", \"spin\": 90.0,", "\"grav\": 1.0, \"energy\": 1.5, \"curve\": \"grow\", \"spin\": 90.0,"),
        ("\"radius\": radius, \"inner\": radius * 0.6, \"height\": 0.2, \"swirl\": radius * 9.0, \"pull\": radius * 5.0, \"energy\": 2.4,",
         "\"radius\": radius, \"inner\": radius * 0.6, \"height\": 0.2, \"swirl\": radius * 9.0, \"pull\": radius * 5.0, \"energy\": 1.7,"),
        ("const FIRE := Color(1.0, 0.55, 0.15)", "const FIRE := Color(1.0, 0.5, 0.12)"),
        ("const SMOKE := Color(0.09, 0.085, 0.08, 0.5)", "const SMOKE := Color(0.09, 0.085, 0.08, 0.68)"),
    ],
    "src/fx/FxParts.gd": [
        ("\t\treturn 1.0\n\treturn 2.4\n", "\t\treturn 1.0\n\treturn 2.0\n"),
        ("\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"energy\": 2.6, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})",
         "\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"energy\": 1.25, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})"),
        ("\"grav\": 1.2, \"spread\": 30.0, \"shape\": \"sphere\", \"radius\": size * 0.3, \"energy\": 3.0, \"damp\": [0.0, 0.4]})",
         "\"grav\": 1.2, \"spread\": 30.0, \"shape\": \"sphere\", \"radius\": size * 0.3, \"energy\": 2.2, \"damp\": [0.0, 0.4]})"),
    ],
    "src/fx/defs/FxWorld.gd": [
        ("\"dur\": 6.0, \"speed\": [0.05, 0.3], \"size\": [0.03, 0.07], \"color\": c,", "\"dur\": 6.0, \"speed\": [0.05, 0.3], \"size\": [0.012, 0.03], \"color\": c,"),
        ("amb(\"p_wisp\", Color(0.6, 0.85, 1.0), 5, 4.0, Vector3(12, 0.8, 12), {\"at\": Vector3(0, 1.2, 0), \"size\": [0.4, 0.7], \"grav\": 0.4, \"energy\": 1.3})",
         "amb(\"p_wisp\", Color(0.6, 0.85, 1.0, 0.5), 3, 5.0, Vector3(13, 0.8, 13), {\"at\": Vector3(0, 1.2, 0), \"size\": [0.5, 0.9], \"grav\": 0.3, \"energy\": 0.4})"),
    ],
    "src/actors/Actor.gd": [
        ("\t\t\tvar bubble := FxParts.shell(smooth, Vector3.ZERO, 1.0, 1.0, def[\"color\"], 0.0, 1.0, 1.6)\n",
         "\t\t\tvar bubble := FxParts.shell(smooth, Vector3.ZERO, 1.0, 1.0, def[\"color\"], 0.0, 1.0, 0.75)\n"),
        ("\t\t\tbubble.scale = Vector3.ONE * maxf(body_height * 0.62, radius * 1.6)\n",
         "\t\t\tbubble.scale = Vector3.ONE * maxf(body_height * 0.54, radius * 1.4)\n"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("\td[\"fire_tornado\"] = FxK.fx(\"fire\", \"Fire whirl\", \"the Knight's Cinderstorm turning\", [",
         "\td[\"cinderstorm\"] = FxK.fx(\"fire\", \"Cinderstorm\", \"the Knight's Ember Art: a ring of fire turning round him (played again every half second so that it follows)\", [\n"
         "\t\tFxK.w(FxK.swirl(FxK.FIRE, 30, 3.0, 0.5, 0.7, 1.6, 0.42, \"p_flame\"), {\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"energy\": 1.1}),\n"
         "\t\tFxK.w(FxK.swirl(FxK.HOT, 16, 3.1, 0.5, 0.8, 2.4, 0.07), {\"inner\": 2.6, \"pull\": 0.0, \"swirl\": 20.0}),\n"
         "\t\tFxK.ring(FxK.FIRE, 3.4, 0.5), FxK.flash(FxK.FIRE, 1.3, 7.0, 0.6), FxK.sound(\"fire_whoosh\", -9.0, 0.08, 1.1)])\n"
         "\td[\"fire_tornado\"] = FxK.fx(\"fire\", \"Fire whirl\", \"a standing whirl of fire where the first of the Pit Warden's meteors lands\", ["),
        ("\td[\"fire_pillar\"] = FxK.fx(\"fire\", \"Pillar of fire\", \"the Pit Warden's burning slam, the Knight's Cinderstorm\", [",
         "\td[\"fire_pillar\"] = FxK.fx(\"fire\", \"Pillar of fire\", \"the Pit Warden's burning slam, an Obsidian Golem's call landing\", ["),
        ("\td[\"fire_nova\"] = FxK.fx(\"fire\", \"Ring of fire\", \"burning foes bursting, fire spreading outward\", [",
         "\td[\"fire_nova\"] = FxK.fx(\"fire\", \"Ring of fire\", \"a Burning elite dying, the Warden's ring of fire bolts, the Cinderstorm going out\", ["),
    ],
    "src/actors/Hero.gd": [
        ("\t\t\"knight\":\n\t\t\tFxLib.play(level, \"fire_tornado\", global_position)\n\t\t\tFxLib.play(level, \"fire_nova\", global_position, {\"quiet\": true})\n",
         "\t\t\"knight\":\n\t\t\tFxLib.play(level, \"cinderstorm\", global_position)\n"),
        ("\t\t\t\tif _art_n % 3 == 0 and art_t > 0.6:\n\t\t\t\t\tFxLib.play(level, \"fire_tornado\", global_position, {\"quiet\": true})\n",
         "\t\t\t\tif art_t > 0.3:\n\t\t\t\t\tFxLib.play(level, \"cinderstorm\", global_position, {\"quiet\": _art_n % 3 != 0})\n"),
        ("\t\t\t\t# it goes out in one last pillar\n\t\t\t\tFxLib.play(level, \"fire_pillar\", global_position)\n",
         "\t\t\t\t# it goes out in one last ring\n\t\t\t\tFxLib.play(level, \"fire_nova\", global_position, {\"scale\": 1.25})\n"),
    ],
    "src/actors/Enemy.gd": [
        ("\t\tif l.get(\"crater\", false):\n\t\t\tFxLib.play(lvl, \"crater\", spot, {\"quiet\": true})\n",
         "\t\tif l.get(\"crater\", false):\n\t\t\tFxLib.play(lvl, \"crater\", spot, {\"quiet\": true})\n"
         "\t\t\tif first:\n\t\t\t\tFxLib.play(lvl, \"fire_tornado\", spot, {\"quiet\": true, \"scale\": 0.8})\n"),
        ("func _lob_one(spot: Vector3, l: Dictionary, mult: float, delay: float, c: Color) -> void:\n",
         "func _lob_one(spot: Vector3, l: Dictionary, mult: float, delay: float, c: Color, first: bool = false) -> void:\n"),
        ("\t\t_lob_one(spot, ld, mult, delay, c)\n", "\t\t_lob_one(spot, ld, mult, delay, c, i == 0)\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:90]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
