#!/usr/bin/env python3
"""shot_traits.py : which enemy attacks loose shots that bounce, split, burst, chain, weave, come back, orbit, home or pierce."""
import re

src = open("/home/claude/ashroot/src/actors/Enemy.gd", encoding="utf-8").read()
for name, body in re.findall(r'^const (A_[A-Z0-9_]+) := (\{.*?\})\n(?=const|##|\n)', src, re.S | re.M):
    m = re.search(r'"proj": (\{[^}]*\})', body)
    if not m:
        continue
    traits = [t for t in ("blast", "split", "bounces", "chain", "weave", "back", "orbit", "homing", "pierce") if '"%s"' % t in m.group(1)]
    eff = re.search(r'"effect": "([a-z]+)"', m.group(1))
    n = re.search(r'"count": (\d+)', body)
    print("%-16s %-22s effect %-7s count %s" % (name, ",".join(traits) or "-", eff.group(1) if eff else "-", n.group(1) if n else "1"))
