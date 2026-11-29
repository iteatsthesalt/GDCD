#!/usr/bin/env python3
"""map_fix1.py : lines of tools/effects_map.txt put right after the code audit (each must match exactly once)."""
import sys

PATH = "/home/claude/ashroot/tools/effects_map.txt"
FIX = [
    ("~ Fireballs :: fire bolts (the Horned Skull, the Warden's ring) with `fire_hit`",
     "~ Fireballs :: fire bolts (the Horned Skull's spit, the ring the Crimson Ascendant and the Ascended let go, a Burning elite's shots) with `fire_hit`; nothing the size of a thrown fireball"),
    ("~ Snow explosions :: `snow_puff` when fire and ice meet",
     "~ Snow explosions :: `snow_puff` under running feet in the snow; nothing bursts in snow as an attack"),
    ("~ Teleport dashes :: the Hierophant and other casters blink; heroes do not",
     "~ Teleport dashes :: the Red Hierophant steps out of the world and back in; the Nightfox's Gloamstep begins by vanishing; nobody dashes by teleport"),
    ("+ Spiral barrages :: the Warden's ring is let go one bolt after another",
     "+ Spiral barrages :: the ring of fire the Crimson Ascendant and the Ascended throw is let go one bolt after another"),
    ("+ Holy beams :: `holy_beam`: the Warden's judgment",
     "+ Holy beams :: `holy_beam`: the Pit Warden's and the Ascended's judgment"),
    ("x Motion blur :: Godot 4.7 has none built in; a radial blur stands in on dodges and blasts",
     "x Motion blur :: Godot 4.7 has none built in; a radial blur stands in on dodges and when a boss falls"),
    ("+ Loot rarity glows :: `loot_beam` over a flask or other rare drop (one rarity)",
     "+ Loot rarity glows :: `loot_beam` over a dropped flask (there is one rarity)"),
    ("+ Ice shards :: `ice_hit`, `st_shatter`",
     "+ Ice shards :: `ice_hit`, `st_shatter`; a Rimebound elite's shots are shards of ice"),
    ("+ Purification effects :: `st_cleanse`: a flask washes off what ails you",
     "+ Purification effects :: `st_cleanse`: a flask washes off what ails you, and so does resting at a well"),
    ("+ Elemental combinations :: water against fire, cold on the drenched, shock through the wet, fire in spores",
     "+ Elemental combinations :: water against fire (`steam`), cold on the drenched, shock through the wet, fire in spores"),
    ("~ Enemy mutation :: elite affixes",
     "~ Enemy mutation :: elite affixes; an elite's shots show what it carries (fire, shards of ice, spores)"),
    ("+ Shadow tendrils :: `tendrils`: the Ascended's grasp roots you where you stand",
     "+ Shadow tendrils :: `tendrils`: the Ascended's grasp roots you where you stand, and the patch holds whoever steps in for a moment after"),
    ("+ Dust :: `step_dust`, `land`, `dust_fall` off the roof, dust in the air of the mines and catacombs",
     "+ Dust :: `step_dust` under running feet, `land` as a roll ends, `dust_fall` off the roof, dust in the air of the mines and catacombs"),
    ("+ Water splashes :: `splash`, `rain_splash`",
     "+ Water splashes :: `splash` (a Sapphire Golem's drenching; a roll ending on wet ground), `rain_splash`"),
    ("+ Ripples :: `ripple`",
     "+ Ripples :: `ripple`: slow steps on wet ground, rain, drips"),
]
src = open(PATH, encoding="utf-8").read()
for old, new in FIX:
    n = src.count(old + "\n")
    if n != 1:
        sys.exit("matches %d times: %s" % (n, old[:90]))
    src = src.replace(old + "\n", new + "\n")
open(PATH, "w", encoding="utf-8").write(src)
print("%d lines put right" % len(FIX))
