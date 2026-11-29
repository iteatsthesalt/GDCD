#!/usr/bin/env python3
"""fx_sites.py [group ...] : for every library effect, its "use" text and the places in game code that name it
(file:function), so the text can be checked against what the game really does."""
import glob
import os
import re
import sys

ROOT = "/home/claude/ashroot/src"
defs = []
for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")):
    for m in re.finditer(r'd\["([a-z0-9_]+)"\] = FxK\.fx\("([a-z]+)",\s*"([^"]*)",\s*"([^"]*)"', open(f, encoding="utf-8").read()):
        defs.append((m.group(1), m.group(2), m.group(3), m.group(4)))
alldefs = "".join(open(f, encoding="utf-8").read() for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")))
chains = {}
for m in re.finditer(r'd\["([a-z0-9_]+)"\] = (.*?)(?=\n\td\[|\n\treturn)', alldefs, re.S):
    for a in re.findall(r'FxK\.after\("([a-z0-9_]+)"', m.group(2)):
        chains.setdefault(a, []).append(m.group(1))
SKIP = ("/fx/defs/", "/core/FxTest.gd", "/core/FxRules.gd", "/core/FxShots.gd", "/core/AutoBot.gd")
files = {}
for f in glob.glob(ROOT + "/**/*.gd", recursive=True):
    if any(s in f for s in SKIP):
        continue
    files[f] = open(f, encoding="utf-8").read().split("\n")
want = set(sys.argv[1:])
for eid, cat, name, use in defs:
    if want and cat not in want:
        continue
    sites = []
    for f, lines in files.items():
        func = "(top)"
        for ln in lines:
            fm = re.match(r'(?:static )?func ([A-Za-z0-9_]+)', ln)
            if fm:
                func = fm.group(1)
            elif re.match(r'const ([A-Z_]+)', ln):
                func = re.match(r'const ([A-Z_]+)', ln).group(1)
            if '"%s"' % eid in ln:
                s = "%s:%s" % (os.path.basename(f)[:-3], func)
                if s not in sites:
                    sites.append(s)
    for c in chains.get(eid, []):
        sites.append("after " + c)
    print("%-16s [%s] %s\n    USE: %s\n    AT:  %s" % (eid, cat, name, use, ", ".join(sites) if sites else "-"))
