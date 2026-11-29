#!/usr/bin/env python3
"""Audit step 9: is what was delivered (the archive and its four parts) the same as the workspace today?

Compares every entry's CRC-32 in the archive's directory with the file on disk (the archive is not unpacked),
and checks the four parts together list the same entries with the same checksums.
"""
import glob
import os
import zipfile
import zlib

ROOT = "/home/claude/ashroot"
DIST = "/home/claude/dist"


def crc_of(path):
    c = 0
    with open(path, "rb") as f:
        while True:
            b = f.read(1 << 20)
            if not b:
                return c & 0xFFFFFFFF
            c = zlib.crc32(b, c)


z = zipfile.ZipFile(f"{DIST}/ASHROOT_godot_project.zip")
single = {i.filename: i.CRC for i in z.infolist() if not i.is_dir()}
same = differ = missing = 0
bad = []
for name, crc in single.items():
    rel = name.split("/", 1)[1]
    p = os.path.join(ROOT, rel)
    if not os.path.exists(p):
        missing += 1
        bad.append(("missing on disk", rel))
    elif crc_of(p) == crc:
        same += 1
    else:
        differ += 1
        bad.append(("differs", rel))
print(f"single archive: {len(single)} files; identical to the workspace: {same}; differ: {differ}; not on disk: {missing}")
for kind, rel in bad[:15]:
    print("  ", kind, rel)
parts = {}
for p in sorted(glob.glob(f"{DIST}/ASHROOT_part*_of_4.zip")):
    for i in zipfile.ZipFile(p).infolist():
        if not i.is_dir():
            parts[i.filename] = i.CRC
    print(f"  {os.path.basename(p)}: {os.path.getsize(p) / 2**20:.1f} MiB")
print(f"four parts together: {len(parts)} files; same names and checksums as the single archive: {parts == single}")
# files in the workspace that the archive leaves out, by kind (expected: the import cache and textures Godot extracts)
in_zip = {n.split('/', 1)[1] for n in single}
left = {}
for dirpath, dirs, files in os.walk(ROOT):
    if "/.godot" in dirpath or dirpath.endswith("/.godot"):
        continue
    for f in files:
        rel = os.path.relpath(os.path.join(dirpath, f), ROOT)
        if rel not in in_zip:
            ext = rel.rsplit(".", 1)[-1] if "." in f else "(none)"
            key = (rel.split("/")[0], ext)
            left[key] = left.get(key, 0) + 1
print("in the workspace but not in the archive (folder, kind: count):", sorted(left.items(), key=lambda kv: -kv[1])[:10])
