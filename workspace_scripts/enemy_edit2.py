#!/usr/bin/env python3
"""Enemy.gd: delayed callbacks must not capture the enemy itself (it may be freed by then). Each must match once."""
import sys

path = "/home/claude/ashroot/src/actors/Enemy.gd"
src = open(path, encoding="utf-8").read()
edits = [
    ("\t\t\tvar dmg := base_dmg * mult\n\t\t\tvar me = self\n\t\t\tfor i in steps:\n",
     "\t\t\tvar dmg := base_dmg * mult\n\t\t\tvar me_id := get_instance_id()     # not the object: it may be gone before the last burst\n\t\t\tfor i in steps:\n"),
    ("\t\t\t\t\t\tlvl.hit_breakables(at, half + 0.6, dmg, me if is_instance_valid(me) else null))\n",
     "\t\t\t\t\t\tlvl.hit_breakables(at, half + 0.6, dmg, instance_from_id(me_id)))\n"),
    ("\tvar lvl := level\n\tvar me = self\n\tvar tw := lvl.create_tween()\n\ttw.tween_interval(delay)\n",
     "\tvar lvl := level\n\tvar me_id := get_instance_id()         # not the object: whoever threw it may be dead and gone when it lands\n\tvar tw := lvl.create_tween()\n\ttw.tween_interval(delay)\n"),
    ("\t\tvar src = me if is_instance_valid(me) else null\n\t\tfor t in lvl.in_radius(lvl.targets_for(\"enemy\" if side == \"hero\" else \"hero\"), spot, r):\n",
     "\t\tvar src = instance_from_id(me_id)\n\t\tfor t in lvl.in_radius(lvl.targets_for(\"enemy\" if side == \"hero\" else \"hero\"), spot, r):\n"),
]
for old, new in edits:
    n = src.count(old)
    if n != 1:
        sys.exit("edit matches %d times: %r" % (n, old[:80]))
    src = src.replace(old, new)
open(path, "w", encoding="utf-8").write(src)
print("applied %d edits" % len(edits))
