#!/usr/bin/env python3
"""Print the rows of the armour fit table the game reads (short form)."""
import json
import sys

path = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/ashroot/data/armour_fit.json"
d = json.load(open(path))
print("keys:", list(d.keys()))
for being, rows in d["beings"].items():
    for r in rows:
        short = {}
        for k, v in r.items():
            short[k] = [round(x, 3) for x in v] if k in ("basis", "origin") else v
        print(being, short)
