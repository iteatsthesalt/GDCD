#!/usr/bin/env python3
"""Which of the standard mixamorig bones each rig lacks (the game and tools/retarget.py look for these).

    rig_missing.py <rigged.glb> [...]
"""
import sys

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402

NEED = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End"]
for side in ("Left", "Right"):
    NEED += [f"{side}Shoulder", f"{side}Arm", f"{side}ForeArm", f"{side}Hand", f"{side}HandMiddle4",
             f"{side}UpLeg", f"{side}Leg", f"{side}Foot", f"{side}ToeBase", f"{side}Toe_End"]
for path in sys.argv[1:]:
    m = glbmesh.load(path)
    have = {n.split(":")[-1] for n in m["joint_names"]}
    miss = [n for n in NEED if n not in have]
    extra = sorted(n for n in have if n.startswith("Bone_"))
    print(f"{path.split('/')[-2][:13]}  missing {miss if miss else 'none'}  extra chains {len(extra)}  tris {len(m['tris'])}")
