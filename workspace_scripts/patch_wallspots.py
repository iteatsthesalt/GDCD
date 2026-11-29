#!/usr/bin/env python3
"""Make every wall-hugging prop sit flush against its wall: _wall_spot() is given the prop's block radius,
taken from the place(..., block_r) call that follows it."""
import re

p = "/home/claude/ashroot/src/world/Dungeon.gd"
lines = open(p).read().split("\n")
n = 0
for i, line in enumerate(lines):
    m = re.search(r"_wall_spot\(rid, ([0-9.]+)\)", line)
    if not m:
        continue
    block = None
    for j in range(i + 1, min(i + 5, len(lines))):
        pm = re.search(r"place\(.*,\s*([0-9.]+)\)\s*$", lines[j])
        if pm:
            block = pm.group(1)
            break
    if block and block != m.group(1):
        lines[i] = line.replace(m.group(0), "_wall_spot(rid, %s)" % block)
        n += 1
        print(i + 1, m.group(1), "->", block, "|", lines[j].strip()[:70])
open(p, "w").write("\n".join(lines))
print("patched", n)
