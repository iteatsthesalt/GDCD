#!/usr/bin/env python3
"""Every character the game ships, with its triangle count and animation kit (from data/assets.json)."""
import json

chars = json.load(open("/home/claude/ashroot/data/assets.json"))["chars"]
for cid, c in sorted(chars.items(), key=lambda kv: kv[1].get("tris", 0)):
    print(f"{cid:20s} {c.get('tris', 0):>9,}  {c.get('kit', '')}  {c.get('by', '')}")
