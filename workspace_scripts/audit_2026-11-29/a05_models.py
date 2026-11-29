#!/usr/bin/env python3
"""Audit step 5: every model and texture the game ships, read from the files' headers only (cheap on disk).

Triangles, bones and clips per GLB; pixel sizes of every texture Godot extracted beside them; what those
textures weigh in video memory uncompressed (how a 'lossless' import is uploaded) and block-compressed.
"""
import glob
import json
import os
import struct
import sys

from PIL import Image

ROOT = "/home/claude/ashroot"


def gltf(path):
    with open(path, "rb") as f:
        f.read(12)
        clen = struct.unpack("<I", f.read(4))[0]
        f.read(4)
        return json.loads(f.read(clen))


def tris(doc):
    n = 0
    for mesh in doc.get("meshes", []):
        for p in mesh["primitives"]:
            if p.get("mode", 4) != 4:
                continue
            acc = p["indices"] if "indices" in p else p["attributes"]["POSITION"]
            n += doc["accessors"][acc]["count"] // 3
    return n


rows = []
for kind in ("chars", "props"):
    for path in sorted(glob.glob(f"{ROOT}/assets/{kind}/*.glb")):
        d = gltf(path)
        bones = max((len(s["joints"]) for s in d.get("skins", [])), default=0)
        rows.append((kind, os.path.basename(path)[:-4], tris(d), bones, len(d.get("animations", [])),
                     len(d.get("images", [])), os.path.getsize(path) / 1e6))

for kind in ("chars", "props"):
    k = [r for r in rows if r[0] == kind]
    t = sorted(r[2] for r in k)
    print(f"{kind}: {len(k)} models, {sum(t):,} triangles in all; median {t[len(t) // 2]:,}, largest {t[-1]:,}; "
          f"{sum(r[6] for r in k):,.0f} MB; clips in all {sum(r[4] for r in k)}; rigged {sum(1 for r in k if r[3])}")
print("\nfifteen heaviest models by triangles:")
for r in sorted(rows, key=lambda r: -r[2])[:15]:
    print(f"  {r[2]:>9,}  {r[0]}/{r[1]}  ({r[3]} bones, {r[4]} clips, {r[6]:.0f} MB)")
print("\ntriangle bands (models):")
bands = [(0, 10_000), (10_000, 30_000), (30_000, 60_000), (60_000, 120_000), (120_000, 10**9)]
for lo, hi in bands:
    print(f"  {lo:>7,} to {hi if hi < 10**9 else 'up':>7}: {sum(1 for r in rows if lo <= r[2] < hi)}")

# textures: every image file beside the models and in assets/tex
by_res = {}
px_total = 0
count = 0
for folder in ("chars", "props", "tex"):
    for path in glob.glob(f"{ROOT}/assets/{folder}/**/*", recursive=True):
        if not path.lower().endswith((".jpg", ".jpeg", ".png", ".webp")):
            continue
        try:
            w, h = Image.open(path).size
        except Exception as e:  # noqa: BLE001
            print("unreadable", path, e)
            continue
        count += 1
        px_total += w * h
        key = (folder, f"{w}x{h}")
        by_res[key] = by_res.get(key, 0) + 1
print(f"\ntextures: {count} files, {px_total / 1e6:,.0f} megapixels")
for (folder, res), n in sorted(by_res.items(), key=lambda kv: (kv[0][0], -kv[1])):
    if n >= 3:
        print(f"  {folder:6s} {res:>11s}  x{n}")
mip = 4 / 3
print(f"video memory if every texture were loaded at once: uncompressed RGBA8 {px_total * 4 * mip / 2**30:.1f} GiB; "
      f"block-compressed at 1 byte a pixel {px_total * 1 * mip / 2**30:.1f} GiB")
if "--csv" in sys.argv:
    with open("/home/claude/audit/models.csv", "w") as f:
        f.write("kind,id,tris,bones,clips,images,mb\n")
        for r in rows:
            f.write(",".join(str(x) for x in r) + "\n")
