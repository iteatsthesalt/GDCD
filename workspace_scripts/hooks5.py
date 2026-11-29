#!/usr/bin/env python3
"""Fifth hooks batch: the Ascended's grasp leaves a short rooting patch (so root fields exist in play), with its test."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/actors/Enemy.gd": [
        ("\t\"lob\": {\"air\": 0.85, \"radius\": 2.0, \"linger\": 0.0, \"dps\": 0.0, \"effect\": \"root\", \"count\": 1, \"drop\": \"none\", \"fx\": \"tendrils\"}}\n",
         "\t\"lob\": {\"air\": 0.85, \"radius\": 2.0, \"linger\": 2.0, \"dps\": 0.0, \"effect\": \"root\", \"count\": 1, \"drop\": \"none\", \"fx\": \"tendrils\"}}\n"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("\"the Ascended's grasp coming up out of the floor to hold you\"", "\"the Ascended's grasp coming up out of the floor to hold you (the patch stays a moment and holds whoever steps in)\""),
    ],
    "src/core/FxRules.gd": [
        ("\t# an elite's shots show what it carries, unless the shot already has an effect of its own\n",
         "\t# the Ascended's grasp holds whoever it catches and leaves a rooting patch for a moment\n"
         "\thero.cc_immune = 0.0\n"
         "\thero.invulnerable = 0.0\n"
         "\tvar grasper := _foe(bot, \"ascended\", Vector3(0, 0, -7))\n"
         "\tgrasper.target = hero\n"
         "\tgrasper._atk = Enemy.A_ASC_GRASP\n"
         "\tgrasper._lock_pos = hero.global_position\n"
         "\tgrasper._lob(Enemy.A_ASC_GRASP[\"lob\"], 1.0)\n"
         "\tawait bot._wait(1.1)\n"
         "\tvar held: bool = hero.has_status(\"root\")\n"
         "\tvar patches := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == \"root\").size()\n"
         "\tawait bot._wait(2.6)\n"
         "\tvar patches_after := lvl.zones.filter(func(z): return is_instance_valid(z) and z.effect == \"root\" and not z._ending).size()\n"
         "\tif not held or patches != 1 or patches_after != 0:\n"
         "\t\tbad.append(\"grasp: held %s, rooting patches %d (want 1), still there after it should be gone %d\" % [str(held), patches, patches_after])\n"
         "\tawait _clear(bot)\n"
         "\t# an elite's shots show what it carries, unless the shot already has an effect of its own\n"),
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
