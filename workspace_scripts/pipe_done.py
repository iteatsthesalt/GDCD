#!/usr/bin/env python3
"""Exit 0 when every named asset in the Meshy pipeline is done or failed.
usage: pipe_done.py [--report] <asset_id> ...
"""
import json
import os
import sys

args = sys.argv[1:]
report = False
if args and args[0] == "--report":
    report = True
    args = args[1:]
try:
    state = json.load(open("/home/claude/pipeline/state.json"))
except (OSError, ValueError):
    sys.exit(1)
ok = True
total = 0
for aid in args:
    st = state.get(aid) or {}
    fin = bool(st.get("done")) or bool(st.get("failed"))
    ok = ok and fin
    total += int(st.get("credits") or 0)
    if report:
        glb = "/home/claude/pipeline/out/%s/model.glb" % aid
        size = os.path.getsize(glb) if os.path.exists(glb) else 0
        print("%-18s done=%s failed=%s credits=%s glb=%.1f MB" % (aid, st.get("done"), st.get("failed"), st.get("credits"), size / 1e6))
if report:
    print("credits for these:", total)
sys.exit(0 if ok else 1)
