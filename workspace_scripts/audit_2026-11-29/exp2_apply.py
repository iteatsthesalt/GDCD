#!/usr/bin/env python3
"""Experiment 2 (the leftover TEST COPY only): set every model texture to VRAM compression, as Task 3 of the
implementation plan would, so the gain can be measured before it is planned.

    exp2_apply.py [root = /home/claude/accept/ASHROOT]
"""
import glob
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/accept/ASHROOT"
if "/accept/" not in root and "/exp" not in root:
    raise SystemExit("refusing to touch anything but a sandbox copy")
n = normals = 0
for folder in ("chars", "props"):
    for p in sorted(glob.glob(f"{root}/assets/{folder}/*.import")):
        if p.endswith(".glb.import"):
            continue
        s = open(p).read()
        is_normal = re.search(r"_normal\.(jpg|png)\.import$", p) is not None
        s2 = re.sub(r"compress/mode=\d", "compress/mode=2", s)
        s2 = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s2)
        s2 = re.sub(r"compress/normal_map=\d", "compress/normal_map=%d" % (1 if is_normal else 2), s2)
        s2 = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", s2)
        if s2 != s:
            open(p, "w").write(s2)
            n += 1
            normals += is_normal
print(f"set {n} model textures to VRAM compression ({normals} marked as normal maps) under {root}")
