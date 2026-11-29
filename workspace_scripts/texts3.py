#!/usr/bin/env python3
"""texts3.py : five more "where the game uses it" lines made exact (to be applied when no render is running)."""
import glob
import re
import sys

USE = {
    "overcharge": "a jolt of shock leaping to two or more others at once",
    "crater": "where each of the Pit Warden's meteors comes down",
    "breath": "your breath when it snows",
    "amb_ash": "ashfall over Lastlight",
    "amb_snow": "snow over Lastlight",
}
done = set()
for f in sorted(glob.glob("/home/claude/ashroot/src/fx/defs/*.gd")):
    src = open(f, encoding="utf-8").read()

    def fix(m):
        eid = m.group(1)
        if eid not in USE:
            return m.group(0)
        done.add(eid)
        return 'd["%s"] = %s"%s"' % (eid, m.group(2), USE[eid])
    new = re.sub(r'd\["([a-z0-9_]+)"\] = (FxK\.fx\("[a-z]+",\s*"[^"]*",\s*)"[^"]*"', fix, src)
    if new != src:
        open(f, "w", encoding="utf-8").write(new)
missed = sorted(set(USE) - done)
if missed:
    sys.exit("NOT FOUND: " + ", ".join(missed))
print("%d texts set" % len(done))
