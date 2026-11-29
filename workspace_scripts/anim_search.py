#!/usr/bin/env python3
"""Search the bundled Meshy animation library snapshot (data only)."""
import json
import sys

lib = json.load(open("/home/claude/research_notes/animation-library.json"))
items = lib if isinstance(lib, list) else lib.get("animations") or lib.get("items") or lib.get("result") or []
if len(sys.argv) > 1 and sys.argv[1] == "--stats":
    print(type(lib).__name__, list(lib.keys())[:10] if isinstance(lib, dict) else len(lib))
    print("count", len(items))
    print(json.dumps(items[0], indent=1)[:900])
    cats = {}
    for it in items:
        key = (it.get("category") or it.get("category_name"), it.get("sub_category") or it.get("subCategory") or it.get("subcategory"))
        cats[key] = cats.get(key, 0) + 1
    for k, v in sorted(cats.items(), key=lambda kv: str(kv[0])):
        print(v, k)
    sys.exit(0)
words = [w.lower() for w in sys.argv[1:]]
for it in items:
    name = str(it.get("name") or "")
    desc = str(it.get("description") or "")
    blob = (name + " " + str(it.get("key") or "") + " " + desc).lower()
    if any(w in blob for w in words):
        sub = it.get("sub_category") or it.get("subCategory") or it.get("subcategory")
        print(f"{it.get('action_id')}\t{name}\t[{it.get('category')}/{sub}]\t{desc[:90]}")
