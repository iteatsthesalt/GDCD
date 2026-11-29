#!/usr/bin/env python3
"""From the saved account listing: the models (and optionally pictures) the game's pipeline does not know,
newest first, with when they were made. Usage: meshy_unknown.py [resource ...]"""
import json
import re
import sys
import time

doc = json.load(open("/home/claude/logs/meshy_account_tasks.json"))
known = set()
for path in ("/home/claude/pipeline/state.json", "/home/claude/pipeline/char_state.json", "/home/claude/pipeline/manifest.json"):
    known.update(re.findall(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", open(path).read()))
want = sys.argv[1:] or ["text-to-3d", "image-to-3d", "remesh", "rigging"]
for res in want:
    rows = doc["tasks"].get(res, [])
    new = [r for r in rows if r["id"] not in known]
    print(f"== {res}: {len(new)} of {len(rows)} not known")
    if rows:
        print("   fields:", ", ".join(rows[0]["keys"]))
    for r in new[:60]:
        when = time.strftime("%Y-%m-%d %H:%M", time.localtime((r["created"] or 0) / 1000.0)) if r["created"] else "?"
        print(f"   {when}  {r['id']}  {r['status']:<9} model={int(r['has_model'])} {r['mode']!s:<10} {r['prompt'][:90]!r}")
