#!/usr/bin/env python3
"""fx_usage.py : which library effects does the game itself play, and which are only defined?
An effect counts as used when its id appears in quotes in game code outside the effect definitions and the test
scripts, or when another used effect chains to it ("after"), or a table names it (zones, deaths, statuses, shots)."""
import glob
import os
import re

ROOT = "/home/claude/ashroot/src"
defs = {}
for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")):
    for m in re.finditer(r'd\["([a-z0-9_]+)"\] = FxK\.fx\("([a-z]+)",\s*"([^"]*)",\s*"([^"]*)"', open(f, encoding="utf-8").read()):
        defs[m.group(1)] = {"cat": m.group(2), "name": m.group(3), "use": m.group(4), "file": os.path.basename(f)}
SKIP = ("/fx/defs/", "/core/FxTest.gd", "/core/FxRules.gd", "/core/FxShots.gd", "/core/AutoBot.gd")
code = {}
for f in glob.glob(ROOT + "/**/*.gd", recursive=True):
    if any(s in f for s in SKIP):
        continue
    code[f] = open(f, encoding="utf-8").read()
alldefs = "".join(open(f, encoding="utf-8").read() for f in glob.glob(ROOT + "/fx/defs/*.gd"))
used = {}
for eid in defs:
    where = [os.path.basename(f) for f, src in code.items() if '"%s"' % eid in src]
    if where:
        used[eid] = sorted(set(where))
# chained effects
changed = True
while changed:
    changed = False
    for m in re.finditer(r'd\["([a-z0-9_]+)"\] = (.*?)(?=\n\td\[|\n\treturn)', alldefs, re.S):
        if m.group(1) in used:
            for a in re.findall(r'FxK\.after\("([a-z0-9_]+)"', m.group(2)):
                if a in defs and a not in used:
                    used[a] = ["after " + m.group(1)]
                    changed = True
# statuses name their effect in a table ("fx": "st_burn"), "hit_" + material and DEATHS are built from strings
for eid in defs:
    if eid in used:
        continue
    if eid.startswith("hit_") and eid[4:] in ("flesh", "bone", "stone", "metal", "ghost", "goo", "plant", "chitin"):
        used[eid] = ["hit_ + material()"]
unused = [e for e in defs if e not in used]
print("%d effects defined, %d played by the game, %d only defined" % (len(defs), len(used), len(unused)))
for e in unused:
    print("  UNUSED %-16s [%s] %s -- %s" % (e, defs[e]["cat"], defs[e]["name"], defs[e]["use"][:90]))
if os.environ.get("SHOW_USED"):
    for e in sorted(used):
        print("  used %-16s %s" % (e, ", ".join(used[e])))
