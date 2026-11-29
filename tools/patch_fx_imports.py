#!/usr/bin/env python3
"""Effect textures are used in 3D: give the ground marks and the shader noise mipmaps so they do not
shimmer at a distance. (Godot only switches this on by itself inside the editor.) Run after the
first import has written the .import files, then import again."""
import glob
import os
import re

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
n = 0
for p in sorted(glob.glob(os.path.join(GAME, "assets", "tex", "fx", "*.png.import"))):
    base = os.path.basename(p)
    if not (base.startswith("d_") or base.startswith("n_") or base.startswith("p_smoke") or base.startswith("p_slash") or base.startswith("p_beam")):
        continue
    s = open(p).read()
    s2 = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s)
    s2 = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", s2)
    if s2 != s:
        open(p, "w").write(s2)
        n += 1
print("patched", n, "effect texture import files")
