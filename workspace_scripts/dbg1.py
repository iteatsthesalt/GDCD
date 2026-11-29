#!/usr/bin/env python3
"""Temporary: more detail in the grasp check's failure line (on / off)."""
import sys

PATH = "/home/claude/ashroot/src/core/FxRules.gd"
OLD = '\t\tbad.append("grasp: held %s, rooting patches %d (want 1), still there after it should be gone %d" % [str(held), patches, patches_after])\n'
NEW = ('\t\tbad.append("grasp: held %s, rooting patches %d (want 1), still there after it should be gone %d" % [str(held), patches, patches_after])\n'
       '\t\tbad.append("DBG zones %s hero hp %.0f/%.0f alive %s cc %.1f inv %.1f pos %s grasper %s team %s linger %s" % [str(lvl.zones.map(func(z): return z.effect if is_instance_valid(z) else "?")), hero.hp, hero.max_hp, str(hero.alive), hero.cc_immune, hero.invulnerable, str(hero.global_position), str(is_instance_valid(grasper)), grasper.team if is_instance_valid(grasper) else "-", str(Enemy.A_ASC_GRASP["lob"]["linger"])])\n')
src = open(PATH, encoding="utf-8").read()
if sys.argv[1:] == ["off"]:
    if src.count(NEW) != 1:
        sys.exit("debug line not found")
    src = src.replace(NEW, OLD)
else:
    if src.count(OLD) != 1 or src.count(NEW) != 0:
        sys.exit("cannot switch on")
    src = src.replace(OLD, NEW)
open(PATH, "w", encoding="utf-8").write(src)
print("debug", "off" if sys.argv[1:] == ["off"] else "on")
