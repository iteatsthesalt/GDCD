#!/usr/bin/env python3
"""Do the documents still say what the game's data says?

  python3 tools/ci/docs_check.py

Every number below is counted from the data and compared with the sentence that states it. A sentence that
has been reworded so that it no longer matches counts as stale too: fix the sentence or the pattern here.
Prints one "DOCS TEST" line a claim that is wrong, then "DOCS TEST numbers: <n> claims checked, <k> stale ->
ok|FAILED". Exit 0 when nothing is stale.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read()


assets = json.loads(read("data/assets.json"))
chars = assets["chars"]
props = assets["props"]
own_chars = [k for k in chars if k.startswith("user_")]
own_props = [k for k in props if k.startswith("user_")]
effects = len(json.loads(read("tools/effects_library.json"))["effects"])

# (file, what the sentence is about, pattern with one group, the number the data gives)
CLAIMS = [
    ("README.md", "characters in the Rig Lab", r"Any of the (\d+) characters", len(chars)),
    ("README.md", "effects in src/fx/defs", r"defs/ \(the (\d+) effects\)", effects),
    ("README.md", "effects in the library", r"library of (\d+) named", effects),
    ("docs/MESHY_NOTES.md", "characters made through the pipeline", r"(\d+) rigged and animated characters", len(chars) - len(own_chars)),
    ("docs/MESHY_NOTES.md", "props made through the pipeline", r"characters, (\d+) props", len(props) - len(own_props)),
    ("docs/MESHY_NOTES.md", "the owner's own models", r"are (\d+) models the owner made", len(own_chars) + len(own_props)),
    ("docs/MESHY_NOTES.md", "the owner's own characters", r"\((\d+) of them\s+characters", len(own_chars)),
]

checked = 0
stale = 0
for rel, what, pattern, want in CLAIMS:
    checked += 1
    found = re.findall(pattern, read(rel))
    if found != [str(want)]:
        stale += 1
        said = "says %s" % ", ".join(found) if found else "no longer has the sentence /%s/" % pattern
        print("DOCS TEST %s: %s %s; the data says %d -> FAILED" % (what, rel, said, want))

# the foes' scaling row of docs/DESIGN.md says the health and damage per floor level that Tune.FOE_SCALE holds
tune = read("src/core/Tune.gd")
checked += 1
held = [re.findall(r'"%s": ([0-9.]+)' % key, tune) for key in ("hp_per_level", "dmg_per_level")]
row = re.findall(r"\| Enemy scaling \| health ×\(1 \+ ([0-9.]+) per floor level\), "
                 r"damage ×\(1 \+ ([0-9.]+) per floor level\)", read("docs/DESIGN.md"))
want = tuple(h[0] for h in held) if all(len(h) == 1 for h in held) else None
if want is None or len(row) != 1 or [float(x) for x in row[0]] != [float(x) for x in want]:
    stale += 1
    print("DOCS TEST foe scaling: docs/DESIGN.md %s; src/core/Tune.gd's FOE_SCALE holds %s -> FAILED" % (
        "says health %s, damage %s a level" % row[0] if len(row) == 1 else "no longer has the row /Enemy scaling/",
        "health %s, damage %s a level" % want if want else "no hp_per_level or dmg_per_level"))

# the asset list is written by tools/make_asset_table.py: every model must have its row
table = read("docs/ASSETS.md")
checked += 1
missing = [k for k in list(chars) + list(props) if "| `%s` |" % k not in table]
if missing:
    stale += 1
    print("DOCS TEST asset list: docs/ASSETS.md has no row for %d models (%s); run tools/make_asset_table.py -> FAILED" % (
        len(missing), ", ".join(missing[:6])))

print("DOCS TEST numbers: %d claims checked, %d stale -> %s" % (checked, stale, "ok" if stale == 0 else "FAILED"))
sys.exit(0 if stale == 0 else 1)
