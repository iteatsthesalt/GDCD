#!/usr/bin/env python3
"""status_usage.py : where does the game put each status on something? (Tests and the Lab do not count.)"""
import glob
import os
import re

ROOT = "/home/claude/ashroot/src"
status_src = open(ROOT + "/actors/Status.gd", encoding="utf-8").read()
ids = re.findall(r'^\t"([a-z]+)": \{"name": "([^"]+)"', status_src, re.M)
SKIP = ("/core/FxTest.gd", "/core/FxRules.gd", "/core/FxShots.gd", "/core/AutoBot.gd", "/ui/FxLabPanel.gd", "/world/RigLab.gd", "/ui/RigLabPanel.gd")
code = {}
for f in glob.glob(ROOT + "/**/*.gd", recursive=True):
    if any(s in f for s in SKIP):
        continue
    code[f] = open(f, encoding="utf-8").read()
for sid, name in ids:
    hits = []
    pats = [r'add_status\("%s"' % sid, r'"effect": "%s"' % sid, r'"on_hit": "%s"' % sid, r'inflict\([^)]*"%s"' % sid,
            r'add_zone\([^)]*"%s"' % sid, r'"element": "%s"' % sid, r'"status": "%s"' % sid]
    for f, src in code.items():
        n = sum(len(re.findall(p, src)) for p in pats)
        if n:
            hits.append("%s x%d" % (os.path.basename(f)[:-3], n))
    print("%-9s %-13s %s" % (sid, name, ", ".join(sorted(hits)) if hits else "NO SOURCE FOUND"))
