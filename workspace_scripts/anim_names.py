#!/usr/bin/env python3
"""Print 'id:name' pairs for given sub-categories, optionally filtered by substring (data only)."""
import json
import sys

items = json.load(open("/home/claude/research_notes/animation-library.json"))
sub = sys.argv[1]
flt = sys.argv[2].lower() if len(sys.argv) > 2 else ""
out = [f"{it['action_id']}:{it['name']}" for it in items
       if it.get("sub_category") == sub and flt in it["name"].lower()]
print(f"[{sub} '{flt}' n={len(out)}] " + "  ".join(out))
