#!/usr/bin/env python3
"""Every bone of a rigged GLB: name, parent, rest position (metres), and how many vertices it mostly carries.

    rig_bones.py <file.glb> [only names containing this]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

m = glbmesh.load(sys.argv[1])
flt = sys.argv[2].lower() if len(sys.argv) > 2 else ""
names, parents = m["joint_names"], m["joint_parent"]
dom = np.bincount(m["dominant"], minlength=len(names))
lo, hi = m["pos"].min(axis=0), m["pos"].max(axis=0)
print(f"{sys.argv[1].split('/')[-2]}/{sys.argv[1].split('/')[-1]}: {len(names)} bones, {len(m['pos'])} verts, "
      f"x {lo[0]:+.2f}..{hi[0]:+.2f} y {lo[1]:+.2f}..{hi[1]:+.2f} z {lo[2]:+.2f}..{hi[2]:+.2f}")
for i, n in enumerate(names):
    if flt and flt not in n.lower():
        continue
    p = m["joint_world"][i][:3, 3]
    par = names[parents[i]] if parents[i] >= 0 else "-"
    print(f"{i:3d} {n:28s} <- {par:26s} {p[0]:+.3f} {p[1]:+.3f} {p[2]:+.3f}  verts {int(dom[i]):6d}")
