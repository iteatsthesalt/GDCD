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

# the Chaos Lords of docs/DESIGN.md's "Hidden rules": how many a floor, and the health a lord fed nothing has, are
# Tune.LORD's max_per_floor and hp_base
checked += 1
lord_held = [re.findall(r'"%s": ([0-9.]+)' % key, tune) for key in ("max_per_floor", "hp_base")]
design = read("docs/DESIGN.md")
lord_said = [re.findall(r"at most (\d+) lords a\s+floor", design),
             re.findall(r"Its health multiplier is\s+×([0-9.]+), rising", design)]
lord_ok = all(len(h) == 1 for h in lord_held) and all(len(s) == 1 for s in lord_said) \
    and [float(s[0]) for s in lord_said] == [float(h[0]) for h in lord_held]
if not lord_ok:
    stale += 1
    print("DOCS TEST chaos lords: docs/DESIGN.md says at most %s lords a floor, health ×%s; src/core/Tune.gd's LORD"
          " holds max_per_floor %s, hp_base %s -> FAILED"
          % tuple(", ".join(x) or "nothing" for x in lord_said + lord_held))

# the Emberbrand of docs/DESIGN.md: its damage in "Numbers", its chance a floor and the dry floors after which it is
# sure in "Hidden rules", are Tune.SWORD's mult, chance and sure_after
checked += 1
WORDS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9}
sword_held = [re.findall(r'"%s": ([0-9.]+)' % key, tune) for key in ("mult", "chance", "luck", "sure_after")]
sword_said = [re.findall(r"\| Emberbrand \| ×([0-9.]+) damage", design),
              re.findall(r"rolls (\d+)% \+ \d+% per point of Luck", design),
              re.findall(r"rolls \d+% \+ (\d+)% per point of Luck", design),
              re.findall(r"guaranteed after (\w+) dry floors", design)]
sword_ok = all(len(h) == 1 for h in sword_held) and all(len(s) == 1 for s in sword_said) \
    and float(sword_said[0][0]) == float(sword_held[0][0]) \
    and [float(s[0]) for s in sword_said[1:3]] == [round(float(h[0]) * 100, 6) for h in sword_held[1:3]] \
    and WORDS.get(sword_said[3][0], -1) == int(float(sword_held[3][0]))
if not sword_ok:
    stale += 1
    print("DOCS TEST emberbrand: docs/DESIGN.md says ×%s damage, %s%% + %s%% a point of Luck a floor, sure after %s"
          " dry floors; src/core/Tune.gd's SWORD holds mult %s, chance %s, luck %s, sure_after %s -> FAILED"
          % tuple(", ".join(x) or "nothing" for x in sword_said + sword_held))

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
