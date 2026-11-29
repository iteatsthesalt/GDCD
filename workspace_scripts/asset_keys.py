#!/usr/bin/env python3
"""Print the asset registry in brief: the ids in each section, with triangle counts for props."""
import json

d = json.load(open("/home/claude/ashroot/data/assets.json"))
for sec, items in d.items():
    if isinstance(items, dict):
        names = []
        for k, v in sorted(items.items()):
            t = v.get("tris") if isinstance(v, dict) else None
            names.append("%s:%dk" % (k, t // 1000) if t else k)
        print("%s (%d): %s" % (sec, len(items), " ".join(names)))
    else:
        print(sec, str(items)[:300])
