#!/usr/bin/env python3
"""Audit step 12: what the saved Meshy account listings say about the owner's models that are not in the game."""
import json
import re

WANT = re.compile(r"voidfang|abyss|wyrm|stormblood|dragon|beastfolk|crab", re.I)
for path in ["/home/claude/logs/meshy_account_tasks.json", "/home/claude/logs/meshy_animated.json"]:
    try:
        data = json.load(open(path))
    except Exception as e:  # noqa: BLE001
        print(path, "unreadable:", e)
        continue
    print("==", path, type(data).__name__, len(data) if hasattr(data, "__len__") else "")
    found = []

    def walk(o, trail=""):
        if isinstance(o, dict):
            text = " ".join(str(o.get(k, "")) for k in ("name", "prompt", "title", "object_prompt"))
            if WANT.search(text):
                found.append({k: o.get(k) for k in ("id", "type", "kind", "name", "prompt", "status", "created_at", "finished_at", "rig_type", "mode") if k in o})
            for k, v in o.items():
                walk(v, trail + "/" + str(k))
        elif isinstance(o, list):
            for v in o:
                walk(v, trail)

    walk(data)
    seen = set()
    for f in found:
        key = json.dumps(f, sort_keys=True)
        if key in seen:
            continue
        seen.add(key)
        s = {k: (str(v)[:70] if v is not None else None) for k, v in f.items()}
        print("  ", s)
