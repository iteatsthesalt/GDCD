#!/usr/bin/env python3
"""Package the Godot project for delivery.

  make_dist.py single            -> dist/ASHROOT_godot_project.zip
  make_dist.py parts <max_mb>    -> dist/ASHROOT_part1_game.zip, _part2_characters.zip, _part3_props_a.zip ...

Left out: the .godot import cache (rebuilt on first open) and the textures Godot extracts from the GLBs
(they are inside the .glb files). Every archive unpacks into the same ASHROOT/ folder.
"""
import os, sys, zipfile

SRC = "/home/claude/ashroot"
OUT = "/home/claude/dist"
TOP = "ASHROOT"
os.makedirs(OUT, exist_ok=True)


def wanted(rel):
    parts = rel.split("/")
    if parts[0] in (".godot",) or rel.endswith(".translation") or "__pycache__" in parts:
        return False
    if rel.startswith("assets/chars/") or rel.startswith("assets/props/"):
        return rel.endswith(".glb") or rel.endswith(".glb.import")
    return True


def collect():
    files = []
    for dp, dn, fn in os.walk(SRC):
        dn[:] = [d for d in dn if d not in (".godot", "__pycache__")]
        for f in fn:
            full = os.path.join(dp, f)
            rel = os.path.relpath(full, SRC)
            if wanted(rel):
                files.append((rel, os.path.getsize(full)))
    return sorted(files)


def write_zip(name, files):
    path = os.path.join(OUT, name)
    if os.path.exists(path):
        os.remove(path)
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for rel, _ in files:
            z.write(os.path.join(SRC, rel), f"{TOP}/{rel}")
    print(f"{name}: {len(files)} files, {os.path.getsize(path) / 1e6:.1f} MB")
    return path


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "single"
    files = collect()
    total = sum(s for _, s in files)
    print(f"{len(files)} files, {total / 1e6:.1f} MB uncompressed")
    if mode == "single":
        write_zip("ASHROOT_godot_project.zip", files)
        return
    limit = float(sys.argv[2]) * 1e6 if len(sys.argv) > 2 else 450e6
    game = [f for f in files if not (f[0].endswith(".glb") and (f[0].startswith("assets/chars/") or f[0].startswith("assets/props/")))]
    chars = [f for f in files if f[0].endswith(".glb") and f[0].startswith("assets/chars/")]
    props = [f for f in files if f[0].endswith(".glb") and f[0].startswith("assets/props/")]
    n = 1
    write_zip(f"ASHROOT_part{n}_game.zip", game)
    for label, group in (("characters", chars), ("props", props)):
        chunk, size, idx = [], 0, 0
        chunks = []
        for f in group:
            if chunk and size + f[1] * 0.93 > limit:
                chunks.append(chunk)
                chunk, size = [], 0
            chunk.append(f)
            size += f[1] * 0.93
        if chunk:
            chunks.append(chunk)
        for i, c in enumerate(chunks):
            n += 1
            suffix = "" if len(chunks) == 1 else "_" + "abcdefgh"[i]
            write_zip(f"ASHROOT_part{n}_{label}{suffix}.zip", c)


if __name__ == "__main__":
    main()
