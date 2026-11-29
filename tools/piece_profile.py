#!/usr/bin/env python3
"""Print how wide a piece model is at each height, to find where it can be cut (a waist, a knee).

    piece_profile.py <asset id | file.glb> [slices]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

OUT = "/home/claude/pipeline/out"

asset = sys.argv[1]
n = int(sys.argv[2]) if len(sys.argv) > 2 else 40
m = glbmesh.load(asset if asset.endswith(".glb") else f"{OUT}/{asset}/model.glb")
pos, tris = m["pos"], m["tris"]
cen = pos[tris].mean(axis=1)
lo, hi = pos[:, 1].min(), pos[:, 1].max()
print(asset, "tris", len(tris), "verts", len(pos), "y", round(float(lo), 3), round(float(hi), 3))
edges = np.linspace(lo, hi, n + 1)
for i in range(n - 1, -1, -1):
    sel = (cen[:, 1] >= edges[i]) & (cen[:, 1] < edges[i + 1])
    if not sel.any():
        print(f"{edges[i]:+.3f}..{edges[i + 1]:+.3f}  -")
        continue
    c = cen[sel]
    xw = c[:, 0].max() - c[:, 0].min()
    zw = c[:, 2].max() - c[:, 2].min()
    bar = "#" * int(xw * 40)
    print(f"{edges[i]:+.3f}..{edges[i + 1]:+.3f}  x {xw:.3f}  z {zw:.3f}  n {int(sel.sum()):6d}  {bar}")
