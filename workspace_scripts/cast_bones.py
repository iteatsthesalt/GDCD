#!/usr/bin/env python3
"""For each of the owner's built characters: bone count and whether the bones the tests and fits name are there.

    cast_bones.py <glb> [<glb> ...]
"""
import sys

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

WANT = ["Hips", "Spine2", "Head", "LeftHand", "RightHand", "LeftForeArm", "LeftHandMiddle1", "LeftFoot", "RightFoot"]
for path in sys.argv[1:]:
    m = glbmesh.load(path)
    names = [n.split(":")[-1] for n in m["joint_names"]]
    miss = [w for w in WANT if w not in names]
    print(f"{path.split('/')[-1]:28s} {len(names):3d} bones  missing: {', '.join(miss) or '-'}")
