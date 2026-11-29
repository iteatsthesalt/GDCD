#!/usr/bin/env python3
"""Count what is in the game's asset registry, the way the documents state it."""
import json

d = json.load(open("/home/claude/ashroot/data/assets.json"))
chars, props, tex = d["chars"], d["props"], d["textures"]
user_c = [k for k, v in chars.items() if v.get("by") == "user"]
user_p = [k for k, v in props.items() if v.get("by") == "user"]
print("characters", len(chars), "of which the owner's", len(user_c), "-> pipeline", len(chars) - len(user_c))
print("props", len(props), "of which the owner's", len(user_p), "-> pipeline", len(props) - len(user_p))
print("armour pieces", len([k for k in props if k.startswith("arm_")]))
print("second-form skins", len([k for k in tex if k.startswith("skin_") and k.endswith("_albedo")]))
print("tiling textures", len([k for k in tex if k.startswith("tex_") and not k.endswith("_n")]),
      "of which armour materials", len([k for k in tex if k.startswith("tex_arm_") and not k.endswith("_n")]))
print("gear icons", len([k for k in tex if k.startswith("icon_arm_")]))
print("textures in all", len(tex))
print("triangles: characters", f"{sum(v.get('tris', 0) for v in chars.values()):,}", "props", f"{sum(v.get('tris', 0) for v in props.values()):,}")
