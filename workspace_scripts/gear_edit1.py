#!/usr/bin/env python3
"""Small one-line changes for the separate-armour work, applied to the staged scripts.
Each replacement must match exactly once; the script stops if one does not."""
import sys

STAGE = "/home/claude/stage/"
EDITS = [
    ("src/actors/Enemy.gd", '"corpse": {"name": "Reanimated Corpse", "model": "knight",',
     '"corpse": {"name": "Reanimated Corpse", "model": "knight_body",'),
    ("src/world/RigLab.gd", 'const FIRST := ["knight", "nightfox", "unwritten"]',
     'const FIRST := ["knight_body", "nightfox", "unwritten"]'),
    ("src/autoload/G.gd", '"title": "The Ashen Knight", "name": "Aldric", "kind": "Human", "model": "knight",',
     '"title": "The Ashen Knight", "name": "Aldric", "kind": "Human", "model": "knight_body",'),
    ("src/world/Dungeon.gd", 'if G.BEINGS.has(being) else "knight"})', 'if G.BEINGS.has(being) else "knight_body"})'),
]


def main():
    bad = 0
    for rel, old, new in EDITS:
        path = STAGE + rel
        src = open(path).read()
        if new in src and old not in src:
            print("already", rel)
            continue
        if src.count(old) != 1:
            print("NOT FOUND ONCE", rel, src.count(old))
            bad += 1
            continue
        open(path, "w").write(src.replace(old, new))
        print("ok", rel)
    return bad


if __name__ == "__main__":
    sys.exit(main())
