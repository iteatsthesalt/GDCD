#!/usr/bin/env python3
"""The grasp check waits for the grasp to land instead of trusting one long frame (spawning a boss stalls a frame)."""
import sys

PATH = "/home/claude/ashroot/src/core/FxRules.gd"
OLD = ('\tgrasper._lob(Enemy.A_ASC_GRASP["lob"], 1.0)\n'
       '\tawait bot._wait(1.1)\n'
       '\tvar held: bool = hero.has_status("root")\n')
NEW = ('\tawait bot._ticks(3)             # the frame that loaded the boss is a long one: let it pass\n'
       '\tgrasper._lob(Enemy.A_ASC_GRASP["lob"], 1.0)\n'
       '\tvar grasp_t := 0.0\n'
       '\twhile grasp_t < 2.5 and not hero.has_status("root"):\n'
       '\t\tawait bot._wait(0.1)\n'
       '\t\tgrasp_t += 0.1\n'
       '\tvar held: bool = hero.has_status("root") and grasp_t >= 0.6\n')
src = open(PATH, encoding="utf-8").read()
if src.count(OLD) != 1:
    sys.exit("matches %d times" % src.count(OLD))
open(PATH, "w", encoding="utf-8").write(src.replace(OLD, NEW))
print("grasp check waits for the landing")
