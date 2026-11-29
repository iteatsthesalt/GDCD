#!/usr/bin/env python3
"""Small text updates after the owner's characters moved to Meshy's own rigs and three more joined the game."""
import re

ROOT = "/home/claude/ashroot/"


def edit(path, pairs):
    src = open(ROOT + path).read()
    for old, new in pairs:
        if src.count(old) != 1:
            raise SystemExit(f"{path}: found {src.count(old)} times: {old[:80]!r}")
        src = src.replace(old, new)
    open(ROOT + path, "w").write(src)
    print("edited", path)


edit("docs/MESHY_NOTES.md", [
    ("On top of those are seven models the owner made with the Meshy Agent (two of them\ncharacters).",
     "On top of those are ten models the owner made on the Meshy website (five of them\ncharacters, on rigs Meshy's website made)."),
    ("The user's seven Agent-made models cost none of these.",
     "The owner's ten website-made models cost none of these: the Agent has its own credits, and rigging on the\n"
     "website left the website's balance (1,071) as it was. That balance is not the API's: the command line still\n"
     "reported 2."),
])
print("credits and intro updated")
for path in ("README.md", "CREDITS.md", "docs/DESIGN.md", "tools/README.md"):
    src = open(ROOT + path).read()
    hits = [m.start() for m in re.finditer(r"rig_fit|Agent|Armourer's collection|23 characters|Lava-Scaled", src)]
    print(path, "mentions:", len(hits))
