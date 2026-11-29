#!/usr/bin/env python3
"""Print size facts about props/chars from data/assets.json.
usage: asset_info.py <substring> [...]   (no args: list all ids)"""
import json
import os
import sys

ROOT = "/home/claude/ashroot"
d = json.load(open(os.path.join(ROOT, "data/assets.json")))
pats = sys.argv[1:]
for kind in ("props", "chars"):
    for k, v in sorted(d.get(kind, {}).items()):
        if pats and not any(p in k for p in pats):
            continue
        b = v.get("aabb")
        extra = {kk: vv for kk, vv in v.items() if kk not in ("aabb", "path", "anims", "bones")}
        path = v.get("path", "")
        fs = os.path.join(ROOT, path.replace("res://", ""))
        mb = os.path.getsize(fs) / 1e6 if os.path.exists(fs) else -1
        if b:
            sx, sy, sz = b[3] - b[0], b[4] - b[1], b[5] - b[2]
            print("%-7s %-28s size x=%.3f y=%.3f z=%.3f  (x:y:z = 1 : %.3f : %.3f)  %.1f MB  %s" % (
                kind, k, sx, sy, sz, sy / sx, sz / sx, mb, extra))
        else:
            print("%-7s %-28s %.1f MB %s" % (kind, k, mb, extra))
