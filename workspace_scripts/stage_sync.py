#!/usr/bin/env python3
"""Keep a staging copy of the game's scripts so they can be edited while Godot is busy rendering.

    stage_sync.py pull     copy every .gd from the game into the stage (never over a staged file that is newer)
    stage_sync.py diff     list staged files that differ from the game
    stage_sync.py push     copy every staged .gd that differs into the game (and data files listed below)
"""
import filecmp
import os
import shutil
import sys

GAME = "/home/claude/ashroot"
STAGE = "/home/claude/stage"
EXTRA = ["data/armour_fit.json"]


def gd_files(root):
    out = []
    for base, _dirs, files in os.walk(os.path.join(root, "src")):
        for f in files:
            if f.endswith(".gd"):
                out.append(os.path.relpath(os.path.join(base, f), root))
    return sorted(out)


def main():
    mode = sys.argv[1]
    if mode == "pull":
        n = 0
        for rel in gd_files(GAME):
            dst = os.path.join(STAGE, rel)
            if os.path.exists(dst) and not filecmp.cmp(os.path.join(GAME, rel), dst, shallow=False):
                print("kept staged", rel)
                continue
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copy2(os.path.join(GAME, rel), dst)
            n += 1
        print("pulled", n)
        return
    changed = []
    for rel in gd_files(STAGE) + [e for e in EXTRA if os.path.exists(os.path.join(STAGE, e))]:
        src = os.path.join(STAGE, rel)
        dst = os.path.join(GAME, rel)
        if not os.path.exists(dst) or not filecmp.cmp(src, dst, shallow=False):
            changed.append(rel)
    for rel in changed:
        print("new    " if not os.path.exists(os.path.join(GAME, rel)) else "changed", rel)
        if mode == "push":
            os.makedirs(os.path.dirname(os.path.join(GAME, rel)), exist_ok=True)
            shutil.copy2(os.path.join(STAGE, rel), os.path.join(GAME, rel))
    print(mode, len(changed))


if __name__ == "__main__":
    main()
