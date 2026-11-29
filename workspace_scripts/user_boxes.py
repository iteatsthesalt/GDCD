#!/usr/bin/env python3
"""Sizes of the owner's un-rigged pieces and the joint positions of the two bodies that wear them.

    user_boxes.py            every piece's box, and both bodies' main joints (rest pose, metres)
    user_boxes.py <glb> x    how one piece is spread along x (to find the gap between a pair)
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

UA = "/home/claude/pipeline/user_assets"
PIECES = ["user_samurai_armour", "user_samurai_boots", "user_katana", "user_lava_sword", "user_lava_shield"]
BODIES = ["user_samurai_meshy", "user_demon_meshy"]
JOINTS = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
          "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightLeg", "RightFoot"]


def spread(path, axis):
    m = glbmesh.load(path)
    v = m["pos"][:, axis]
    hist, edges = np.histogram(v, bins=40)
    for h, a, b in zip(hist, edges[:-1], edges[1:]):
        print(f"{a:+.3f}..{b:+.3f} {h:7d} " + "#" * int(60 * h / max(hist.max(), 1)))


def main():
    if len(sys.argv) > 2:
        spread(sys.argv[1], "xyz".index(sys.argv[2]))
        return
    for name in PIECES:
        m = glbmesh.load(f"{UA}/{name}.glb")
        lo, hi = m["pos"].min(axis=0), m["pos"].max(axis=0)
        print(f"{name:22s} tris {len(m['tris']):7d}  x {lo[0]:+.3f}..{hi[0]:+.3f}  y {lo[1]:+.3f}..{hi[1]:+.3f}  z {lo[2]:+.3f}..{hi[2]:+.3f}")
    for name in BODIES:
        m = glbmesh.load(f"{UA}/{name}.glb")
        lo, hi = m["pos"].min(axis=0), m["pos"].max(axis=0)
        print(f"\n{name}: x {lo[0]:+.3f}..{hi[0]:+.3f}  y {lo[1]:+.3f}..{hi[1]:+.3f}  z {lo[2]:+.3f}..{hi[2]:+.3f}  joints {len(m['joint_names'])}")
        for j in JOINTS:
            try:
                i = glbmesh.joint(m, j)
            except KeyError:
                print(f"   {j:14s} -")
                continue
            p = m["joint_world"][i][:3, 3]
            print(f"   {j:14s} {p[0]:+.3f} {p[1]:+.3f} {p[2]:+.3f}   ({m['joint_names'][i]})")
        print("   all:", ", ".join(m["joint_names"])[:900])


if __name__ == "__main__":
    main()
