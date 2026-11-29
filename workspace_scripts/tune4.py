#!/usr/bin/env python3
"""tune4.py : after the fourth round of stills. Fire reads as orange now but is thin in a lit room:
more of it, and a little hotter. Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/FxK.gd": [
        ("\"shape\": \"sphere\", \"radius\": radius, \"mode\": \"glow\", \"energy\": 0.8, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}\n",
         "\"shape\": \"sphere\", \"radius\": radius, \"mode\": \"glow\", \"energy\": 1.25, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}\n"),
        ("\t\t\"grav\": 1.0, \"mode\": \"glow\", \"energy\": 0.85, \"curve\": \"grow\", \"spin\": 90.0,",
         "\t\t\"grav\": 1.0, \"mode\": \"glow\", \"energy\": 1.5, \"curve\": \"grow\", \"spin\": 90.0,"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("\t\tFxK.w(FxK.swirl(FxK.FIRE, 30, 3.0, 0.5, 0.7, 1.6, 0.42, \"p_flame\"), {\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"mode\": \"glow\", \"energy\": 0.8}),\n",
         "\t\tFxK.w(FxK.swirl(FxK.FIRE, 46, 3.0, 0.5, 0.7, 1.8, 0.62, \"p_flame\"), {\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"mode\": \"glow\", \"energy\": 1.3}),\n"),
    ],
    "src/ui/FxLabPanel.gd": [
        ("\t_cost.text = \"Cost %d  (%s)   ·   %d parts   ·   played %d times this session\" % [c2, \"light\" if c2 < 40 else (\"medium\" if c2 < 110 else \"heavy\"),\n"
         "\t\t(e[\"parts\"] as Array).size(), int(FxLib.played.get(picked, 0))]\n",
         "\tvar times := int(FxLib.played.get(picked, 0))\n"
         "\t_cost.text = \"Cost %d  (%s)   ·   %d %s   ·   played %s this session\" % [c2, \"light\" if c2 < 40 else (\"medium\" if c2 < 110 else \"heavy\"),\n"
         "\t\t(e[\"parts\"] as Array).size(), \"part\" if (e[\"parts\"] as Array).size() == 1 else \"parts\", \"once\" if times == 1 else \"%d times\" % times]\n"),
    ],
    "src/core/FxRules.gd": [
        ("class_name FxRules\n## Self-tests", "class_name FxRules\nextends RefCounted\n## Self-tests"),
    ],
    "src/core/FxShots.gd": [
        ("class_name FxShots\n## Stills", "class_name FxShots\nextends RefCounted\n## Stills"),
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
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
