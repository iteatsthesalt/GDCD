#!/usr/bin/env python3
"""Names of Meshy library animations by action id (from the saved library list).

    anim_id_names.py <id> [<id> ...]        or        anim_id_names.py kits   (every id the game's kits use)
"""
import json
import re
import sys

items = {int(it["action_id"]): it for it in json.load(open("/home/claude/research_notes/animation-library.json"))}
args = sys.argv[1:]
if args == ["kits"]:
    src = open("/home/claude/pipeline/char_pipeline.py").read()
    block = src[src.index("KITS = {"):src.index("CHARS = {")]
    for kit, body in re.findall(r'"([A-Z]+)": \{([^}]*)\}', block):
        print(kit)
        for clip, aid in re.findall(r'"(\w+)": (\d+)', body):
            it = items.get(int(aid), {})
            print(f"   {clip:8s} {int(aid):4d}  {it.get('name', '?'):34s} {it.get('category', '')} / {it.get('sub_category', '')}")
else:
    for a in args:
        it = items.get(int(a), {})
        print(f"{int(a):4d}  {it.get('name', '?'):34s} {it.get('category', '')} / {it.get('sub_category', '')}")
