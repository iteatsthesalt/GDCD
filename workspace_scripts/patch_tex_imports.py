#!/usr/bin/env python3
"""Tiling ground / wall textures are used in 3D: give them mipmaps and VRAM compression, and mark the
normal maps as normal maps. (Godot only auto-detects this inside the editor.)"""
import glob, os, re

n = 0
for p in sorted(glob.glob("/home/claude/ashroot/assets/tex/*.jpg.import")):
    s = open(p).read()
    is_normal = p.endswith("_normal.jpg.import")
    s2 = re.sub(r"compress/mode=\d", "compress/mode=2", s)
    s2 = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s2)
    s2 = re.sub(r"compress/normal_map=\d", "compress/normal_map=%d" % (1 if is_normal else 2), s2)
    s2 = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", s2)
    if s2 != s:
        open(p, "w").write(s2)
        n += 1
print("patched", n, "texture import files")
