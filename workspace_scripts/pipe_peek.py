#!/usr/bin/env python3
"""Show how the Meshy pipeline tracks one asset (state + output files) and the tail of its status file.
usage: pipe_peek.py <asset_id> [<asset_id> ...]
"""
import json
import os
import sys

ROOT = "/home/claude/pipeline"
state = json.load(open(os.path.join(ROOT, "state.json")))
print("state keys:", list(state.keys())[:8])
assets = state.get("assets", state)
for aid in sys.argv[1:]:
    st = assets.get(aid)
    print("==", aid, "->", json.dumps(st)[:700] if st is not None else "not in state")
    out = os.path.join(ROOT, "out", aid)
    if os.path.isdir(out):
        for f in sorted(os.listdir(out)):
            print("   ", f, os.path.getsize(os.path.join(out, f)))
try:
    lines = open(os.path.join(ROOT, "status.txt")).read().splitlines()
    print("-- status.txt (%d lines), first 6 and last 4:" % len(lines))
    for ln in lines[:6] + lines[-4:]:
        print("  ", ln[:160])
except OSError as e:
    print("no status file:", e)
