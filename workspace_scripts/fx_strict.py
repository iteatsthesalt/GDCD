#!/usr/bin/env python3
"""fx_strict.py : a stricter look at which library effects the game plays.
direct  = FxLib.play / FxLib.emitter / ambience.attach / _want called with the id as a literal
table   = the id sits in a table as a value ("fx": "id", "slam": "id", [..."id"...]) or is chosen by an expression
For every effect with no direct play, the lines that name it are printed so they can be read."""
import glob
import os
import re

ROOT = "/home/claude/ashroot/src"
defs = []
for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")):
    for m in re.finditer(r'd\["([a-z0-9_]+)"\] = FxK\.fx\("([a-z]+)",\s*"([^"]*)",\s*"([^"]*)"', open(f, encoding="utf-8").read()):
        defs.append((m.group(1), m.group(2)))
alldefs = "".join(open(f, encoding="utf-8").read() for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")))
chains = {}
for m in re.finditer(r'd\["([a-z0-9_]+)"\] = (.*?)(?=\n\td\[|\n\treturn)', alldefs, re.S):
    for a in re.findall(r'FxK\.after\("([a-z0-9_]+)"', m.group(2)):
        chains.setdefault(a, []).append(m.group(1))
SKIP = ("/fx/defs/", "/core/FxTest.gd", "/core/FxRules.gd", "/core/FxShots.gd", "/core/AutoBot.gd", "/autoload/Sfx.gd")
lines = []
for f in glob.glob(ROOT + "/**/*.gd", recursive=True):
    if any(s in f for s in SKIP):
        continue
    for i, ln in enumerate(open(f, encoding="utf-8").read().split("\n")):
        if '"' in ln:
            lines.append((os.path.basename(f)[:-3], i + 1, ln.strip()))
n_direct = 0
weak = []
for eid, cat in defs:
    q = '"%s"' % eid
    direct = [l for l in lines if q in l[2] and re.search(r'(?:FxLib\.play|FxLib\.emitter|\.attach|_want|FxLib\.has)\([^"]*(?:"[a-z_]+" if [^"]* else )?%s' % re.escape(q), l[2])]
    # also: chosen by an expression on the same line as a play call
    loose = [l for l in lines if q in l[2] and l not in direct]
    played_expr = [l for l in loose if re.search(r'FxLib\.(?:play|emitter)\(', l[2]) or re.search(r'var \w+(?:: String)? :?= .*%s' % re.escape(q), l[2])]
    if direct or played_expr:
        n_direct += 1
        continue
    weak.append((eid, cat, loose, chains.get(eid, [])))
print("%d effects, %d named in a play call or picked for one; %d reach play only through a table, a chain or not at all:" % (len(defs), n_direct, len(weak)))
for eid, cat, loose, ch in weak:
    print("%s [%s]%s" % (eid, cat, "  (chained after %s)" % ", ".join(ch) if ch else ""))
    for l in loose[:4]:
        print("     %s:%d  %s" % (l[0], l[1], l[2][:150]))
