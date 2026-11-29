#!/usr/bin/env python3
"""Audit step 6: numbers the docs state against the project's own data files."""
import json
import os
import re

R = "/home/claude/ashroot"
reg = json.load(open(f"{R}/data/assets.json"))
print("data/assets.json keys:", {k: (len(v) if hasattr(v, '__len__') else v) for k, v in reg.items()})
lib = json.load(open(f"{R}/tools/effects_library.json"))
effects = lib.get("effects", lib)
print("tools/effects_library.json: effects =", len(effects), "| top-level keys:", list(lib.keys())[:8] if isinstance(lib, dict) else "list")
defs = [f for f in os.listdir(f"{R}/src/fx/defs")] if os.path.isdir(f"{R}/src/fx/defs") else []
print("src/fx/defs files:", len(defs))
readme = open(f"{R}/README.md").read()
for pat in [r"Any of the (\d+) characters", r"about ([\d.]+ GB) of high-poly", r"defs/ \(the (\d+) effects\)", r"library of (\d+) named", r"\((\w+) tests\)", r"of \*\*(\d+) stars\*\*"]:
    print(f"README /{pat}/ ->", re.findall(pat, readme))
for doc in ["README.md", "CREDITS.md", "docs/DESIGN.md", "docs/MESHY_NOTES.md", "docs/ARMOUR.md", "docs/ASSETS.md", "tools/README.md"]:
    text = open(f"{R}/{doc}").read()
    hits = [w for w in ["Rootways", "26 characters", "five characters", "ten models", "three new foes", "26 of 26", "33 of 33", "eleven tests"] if w in text]
    if hits:
        print(f"stale wording in {doc}: {hits}")
shots = sorted(os.listdir(f"{R}/docs/screenshots")) if os.path.isdir(f"{R}/docs/screenshots") else []
print("docs/screenshots:", len(shots), "files; last:", shots[-3:])
refs = set(re.findall(r"screenshots/([\w.\-]+)", "".join(open(f"{R}/{d}").read() for d in ["README.md", "docs/ARMOUR.md", "docs/EFFECTS.md", "docs/MESHY_NOTES.md", "docs/DESIGN.md"])))
print("screenshot files the docs name that do not exist:", sorted(r for r in refs if r not in shots and "." in r)[:10])
save = open(f"{R}/src/autoload/Save.gd").read()
print("Save.gd: version field:", re.findall(r'"version":\s*(\d+)|SAVE_VERSION\s*:?=\s*(\d+)', save)[:3], "| migrate/upgrade code:", bool(re.search(r"migrat|upgrade", save, re.I)))
