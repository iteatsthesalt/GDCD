#!/usr/bin/env python3
"""The box of one slab of a piece model: where its points lie between two heights (or along another axis).

    piece_slab.py <file.glb> <axis x|y|z> <from> <to> [<axis> <from> <to> ...]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

m = glbmesh.load(sys.argv[1])
pos = m["pos"]
keep = np.ones(len(pos), dtype=bool)
args = sys.argv[2:]
said = []
for i in range(0, len(args), 3):
    ax = "xyz".index(args[i])
    lo, hi = float(args[i + 1]), float(args[i + 2])
    keep &= (pos[:, ax] >= lo) & (pos[:, ax] <= hi)
    said.append(f"{args[i]} {lo:+.2f}..{hi:+.2f}")
p = pos[keep]
if not len(p):
    print("nothing there")
    sys.exit(0)
lo, hi, mid = p.min(axis=0), p.max(axis=0), p.mean(axis=0)
print(", ".join(said), f"points {len(p)}")
for k, name in enumerate("xyz"):
    print(f"   {name} {lo[k]:+.3f}..{hi[k]:+.3f}  mean {mid[k]:+.3f}")
