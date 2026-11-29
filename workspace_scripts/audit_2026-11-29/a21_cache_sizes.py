#!/usr/bin/env python3
"""Test copy only: how big is the import cache with model textures in GPU formats, once the old
lossless copies (left behind by the in-place re-import) are not counted?"""
import os

D = "/home/claude/accept/ASHROOT/.godot/imported"
files = os.listdir(D)
size = {f: os.path.getsize(os.path.join(D, f)) for f in files}
s3tc = [f for f in files if f.endswith(".s3tc.ctex")]
orphans = []
for f in s3tc:
    old = f[: -len(".s3tc.ctex")] + ".ctex"
    if old in size:
        orphans.append(old)
total = sum(size.values())
orphan_mb = sum(size[f] for f in orphans) / 1048576
new_mb = sum(size[f] for f in s3tc if f[: -len(".s3tc.ctex")] + ".ctex" in size) / 1048576
print("cache now: %.0f MB in %d files" % (total / 1048576, len(files)))
print("GPU-format textures that replaced a lossless one: %d, %.0f MB" % (len(orphans), new_mb))
print("their old lossless copies still on disk: %.0f MB" % orphan_mb)
print("cache a fresh import would make: about %.0f MB (was %.0f MB)" % (total / 1048576 - orphan_mb, total / 1048576 - new_mb))
