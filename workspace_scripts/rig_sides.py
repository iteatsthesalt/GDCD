#!/usr/bin/env python3
"""Compare the left and right joints of a body's rest pose: how symmetric is the rig?

    rig_sides.py <being or path to a rigged glb>
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

CHARS = "/home/claude/pipeline/final_chars"
BODY = {"knight": "knight_body", "nightfox": "nightfox", "unwritten": "unwritten"}

arg = sys.argv[1]
path = arg if arg.endswith(".glb") else f"{CHARS}/{BODY.get(arg, arg)}.glb"
body = glbmesh.load(path)
names = body["joint_names"]
pos = {n.split(":")[-1]: body["joint_world"][i][:3, 3] for i, n in enumerate(names)}
mid = pos["Hips"][0]
print(path.split("/")[-1], "joints", len(names), "hips at", np.round(pos["Hips"], 3),
      "body x", round(float(body["pos"][:, 0].min()), 3), round(float(body["pos"][:, 0].max()), 3),
      "height", round(float(body["pos"][:, 1].max() - body["pos"][:, 1].min()), 3))
for n in sorted(pos):
    if not n.startswith("Left"):
        continue
    r = "Right" + n[4:]
    if r not in pos:
        continue
    a, b = pos[n], pos[r]
    mirrored = np.array([2 * mid - a[0], a[1], a[2]])
    print(f"  {n[4:]:12s} L {np.round(a, 3)}  R {np.round(b, 3)}  R - mirror(L about hips) {np.round(b - mirrored, 3)}")
