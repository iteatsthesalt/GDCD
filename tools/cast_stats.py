#!/usr/bin/env python3
"""The figures the docs give for the owner's twelve further characters, read from the files themselves:
the website model's triangles (when its link was still live), the game model's triangles, bones and clips.

    cast_stats.py            a line per character
    cast_stats.py --md       the same as rows of a markdown table (name and place columns left for the docs)
"""
import json
import os
import struct
import sys

sys.path.insert(0, "/home/claude/scripts")
from build_cast2 import CAST, SRC, UA  # noqa: E402


def gltf(path):
    with open(path, "rb") as f:
        head = f.read(20)
        _, _, _, clen, _ = struct.unpack("<IIIII", head)
        return json.loads(f.read(clen))


def tris(doc):
    n = 0
    for mesh in doc.get("meshes", []):
        for p in mesh["primitives"]:
            if p.get("mode", 4) != 4:
                continue
            if "indices" in p:
                n += doc["accessors"][p["indices"]]["count"] // 3
            else:
                n += doc["accessors"][p["attributes"]["POSITION"]]["count"] // 3
    return n


rows = []
for gid, (rig_id, src_id, donor, target) in CAST.items():
    out = gltf(f"{UA}/{gid}.glb")
    src = f"{SRC}/{src_id}/model.glb" if src_id else ""
    src_tris = tris(gltf(src)) if src and os.path.exists(src) else None
    bones = max((len(s["joints"]) for s in out.get("skins", [])), default=0)
    clips = [a.get("name", "?") for a in out.get("animations", [])]
    rows.append((gid, src_tris, tris(out), bones, clips, donor))

for gid, st, t, b, clips, donor in rows:
    if "--md" in sys.argv:
        src = f"{st:,} triangles" if st else "(link expired: the rigged copy)"
        print(f"| {gid} | {src}; humanoid rig, {b} bones | {t:,} triangles, {len(clips)} clips ({donor}'s) | |")
    else:
        print(f"{gid:20s} website {st if st else '-':>7} game {t:7,} tris {b:3d} bones {len(clips):2d} clips from {donor}: {' '.join(clips)}")
