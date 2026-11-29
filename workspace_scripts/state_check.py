#!/usr/bin/env python3
"""Show which pipeline assets are not finished, and the knight's concept task."""
import json

state = json.load(open("/home/claude/pipeline/state.json"))
manifest = json.load(open("/home/claude/pipeline/manifest.json"))
ids = [a["id"] for a in manifest["assets"]]
open_ = [(i, state.get(i, {}).get("step"), state.get(i, {}).get("failed")) for i in ids
         if not state.get(i, {}).get("done")]
print("assets", len(ids), "not done", len(open_))
for row in open_:
    print("  ", row)
k = state.get("knight", {})
for t in k.get("tasks") or []:
    if t:
        print("knight", t.get("op"), t.get("task_id"), t.get("status"))
