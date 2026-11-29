#!/usr/bin/env python3
"""List animation library entries for chosen sub-categories, compactly (data only)."""
import json
import sys

items = json.load(open("/home/claude/research_notes/animation-library.json"))
subs = set(sys.argv[1:])
for it in items:
    if it.get("sub_category") in subs:
        free = "F" if it.get("is_free") else " "
        print(f"{it.get('action_id'):>4} {free} {it.get('sub_category')[:10]:<10} {it.get('name')[:34]:<34} {str(it.get('description') or '')[:70]}")
