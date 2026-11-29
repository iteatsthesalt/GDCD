#!/usr/bin/env python3
"""The build of every rigged character: height, shoulder and hip width, how the arms hang in the rest pose.
Used to choose which rig is closest to a model that has none.

    rig_shapes.py [name ...]      (default: every file in pipeline/final_chars)
"""
import glob
import os
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

CHARS = "/home/claude/pipeline/final_chars"
names = sys.argv[1:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(f"{CHARS}/*.glb"))
print(f"{'name':20s} {'height':>6s} {'shoulder':>8s} {'hip':>6s} {'arm deg':>8s} {'arm len':>8s} {'leg len':>8s} {'hips y':>7s} {'span x':>7s} {'depth z':>8s}")
for n in names:
    m = glbmesh.load(f"{CHARS}/{n}.glb")
    pos = {x.split(":")[-1]: m["joint_world"][i][:3, 3] for i, x in enumerate(m["joint_names"])}
    h = m["pos"][:, 1].max() - m["pos"][:, 1].min()
    arm = pos["LeftHand"] - pos["LeftArm"]
    deg = np.degrees(np.arctan2(abs(arm[0]), -arm[1]))
    arm_len = np.linalg.norm(pos["LeftForeArm"] - pos["LeftArm"]) + np.linalg.norm(pos["LeftHand"] - pos["LeftForeArm"])
    leg_len = np.linalg.norm(pos["LeftLeg"] - pos["LeftUpLeg"]) + np.linalg.norm(pos["LeftFoot"] - pos["LeftLeg"])
    span = m["pos"][:, 0].max() - m["pos"][:, 0].min()
    depth = m["pos"][:, 2].max() - m["pos"][:, 2].min()
    print(f"{n:20s} {h:6.2f} {(pos['LeftArm'][0] - pos['RightArm'][0]) / h:8.3f} {(pos['LeftUpLeg'][0] - pos['RightUpLeg'][0]) / h:6.3f} "
          f"{deg:8.1f} {arm_len / h:8.3f} {leg_len / h:8.3f} {pos['Hips'][1] / h:7.3f} {span / h:7.3f} {depth / h:8.3f}")
