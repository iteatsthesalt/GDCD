#!/usr/bin/env python3
"""How wide a piece is, slice by slice along one axis: the grip of a blade is the narrow part between the
pommel and the guard; a pair (sword and shield in one model) shows as two lumps with a gap between.

    width_profile.py <file.glb> <axis x|y|z> [slices = 38] [keep: axis lo hi]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

m = glbmesh.load(sys.argv[1])
pos = m["pos"]
ax = "xyz".index(sys.argv[2])
n = int(sys.argv[3]) if len(sys.argv) > 3 else 38
if len(sys.argv) > 6:
    k = "xyz".index(sys.argv[4])
    pos = pos[(pos[:, k] >= float(sys.argv[5])) & (pos[:, k] < float(sys.argv[6]))]
others = [i for i in range(3) if i != ax]
lo, hi = pos[:, ax].min(), pos[:, ax].max()
print(f"{sys.argv[1].split('/')[-1]}: {len(pos)} verts, {'xyz'[ax]} {lo:+.3f}..{hi:+.3f}; per slice: "
      f"{'xyz'[others[0]]}-range and {'xyz'[others[1]]}-range (centre)")
edges = np.linspace(lo, hi, n + 1)
for a, b in zip(edges[:-1], edges[1:]):
    s = pos[(pos[:, ax] >= a) & (pos[:, ax] < b)]
    if len(s) == 0:
        print(f"{a:+.3f}..{b:+.3f}      -")
        continue
    u, v = s[:, others[0]], s[:, others[1]]
    print(f"{a:+.3f}..{b:+.3f} {len(s):6d}  {'xyz'[others[0]]} {u.min():+.3f}..{u.max():+.3f} ({(u.min() + u.max()) / 2:+.3f})"
          f"  {'xyz'[others[1]]} {v.min():+.3f}..{v.max():+.3f} ({(v.min() + v.max()) / 2:+.3f})")
