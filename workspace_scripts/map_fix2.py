#!/usr/bin/env python3
"""map_fix2.py : five lines of tools/effects_map.txt that claimed a build an effect does not have (map_claims.py)."""
import sys

PATH = "/home/claude/ashroot/tools/effects_map.txt"
FIX = [
    ("+ Particle attraction :: particles drawn in to a point: `charge_up`, `implosion`, `spawn_in`, `soul_drain`",
     "+ Particle attraction :: particles drawn in to a point: `charge_up`, `implosion`, `spawn_in`"),
    ("+ Particle spirals :: a swirl that climbs: `fire_tornado`, `level_up`",
     "+ Particle spirals :: a swirl that climbs: `fire_tornado`"),
    ("+ Particle reconstruction :: motes gathering into a body: `spawn_in`, `necro_rise`, `revive`",
     "+ Particle reconstruction :: motes gathering into a body: `spawn_in`, `necro_rise`"),
    ("+ Lens flares :: a flare sprite on the hardest hits (`hit_crit`, `charge_up`); not a screen-space lens flare",
     "+ Lens flares :: a flare sprite on the hardest hits (`hit_crit`, `finisher`); not a screen-space lens flare"),
    ("+ Light beams :: the Ascended's turning beams, `holy_beam` (`FxBeam`)",
     "+ Light beams :: the Ascended's turning beams (`FxBeam`, `BeamSweep`)"),
]
src = open(PATH, encoding="utf-8").read()
for old, new in FIX:
    n = src.count(old + "\n")
    if n != 1:
        sys.exit("matches %d times: %s" % (n, old[:90]))
    src = src.replace(old + "\n", new + "\n")
open(PATH, "w", encoding="utf-8").write(src)
print("%d lines put right" % len(FIX))
