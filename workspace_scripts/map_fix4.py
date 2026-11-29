#!/usr/bin/env python3
"""map_fix4.py : six more lines of tools/effects_map.txt checked against the code and put right."""
import sys

PATH = "/home/claude/ashroot/tools/effects_map.txt"
FIX = [
    ("~ Particle collisions :: thrown chunks land and lie on the floor; sprite particles pass through things (CPU particles, so the game also runs on the Compatibility renderer)",
     "~ Particle collisions :: thrown chunks land and lie on the floor; sprite particles pass through things (they are CPU particles, which do not collide)"),
    ("= Dynamic lighting :: the hero's lantern, lamps, fixtures; now a light in most effects",
     "= Dynamic lighting :: the hero's lantern, lamps, fixtures; now a light in about sixty of the effects, and one on every shot"),
    ("+ Pulsating lights :: glowing fungus and ground fields breathe (`FxFlicker.pulse`)",
     "+ Pulsating lights :: glowing fungus breathes (`FxFlicker`)"),
    ("x Strobe effects :: left out on purpose (photosensitivity). Lightning is two soft flashes, and softer still with Flashes switched off",
     "x Strobe effects :: left out on purpose (photosensitivity). Lightning is two brief lifts of the town's light; with Flashes switched off the light does not flicker at all"),
    ("+ Blood decals :: `d_blood` marks from bleeding, heavy hits and the Hierophant's rain",
     "+ Blood decals :: `d_blood` marks from blows on flesh, from bleeding and from the Hierophant's rain"),
    ("+ Freezing effects :: three chills freeze; a frozen body stands in a block of ice",
     "+ Freezing effects :: three chills freeze; ice grows up round a frozen body, which stops mid-motion"),
]
src = open(PATH, encoding="utf-8").read()
for old, new in FIX:
    n = src.count(old + "\n")
    if n != 1:
        sys.exit("matches %d times: %s" % (n, old[:90]))
    src = src.replace(old + "\n", new + "\n")
open(PATH, "w", encoding="utf-8").write(src)
print("%d lines put right" % len(FIX))
