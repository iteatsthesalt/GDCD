#!/usr/bin/env python3
"""The self-play bot reports which library effects the run really played (for the coverage table)."""
import sys

PATH = "/home/claude/ashroot/src/core/AutoBot.gd"
OLD = "\tif t >= limit:\n\t\tsay(\"done: lives=%d deaths=%d bank=%d stars=%d"
NEW = ("\tif t >= limit:\n"
       "\t\tvar fx_ids: Array = FxLib.played.keys()\n"
       "\t\tfx_ids.sort()\n"
       "\t\tvar fx_plays := 0\n"
       "\t\tvar fx_bits: Array = []\n"
       "\t\tfor fid in fx_ids:\n"
       "\t\t\tfx_plays += int(FxLib.played[fid])\n"
       "\t\t\tfx_bits.append(\"%s=%d\" % [fid, int(FxLib.played[fid])])\n"
       "\t\tsay(\"effects: %d plays of %d different effects (library %d); guards broken %d; asked for but unknown %d\" % [fx_plays, fx_ids.size(), FxLib.all().size(),\n"
       "\t\t\tEnemy.guards_broken, FxLib.missing.size()])\n"
       "\t\tsay(\"fxplayed: \" + \",\".join(fx_bits))\n"
       "\t\tsay(\"done: lives=%d deaths=%d bank=%d stars=%d")
src = open(PATH, encoding="utf-8").read()
if src.count(OLD) != 1:
    sys.exit("matches %d times" % src.count(OLD))
open(PATH, "w", encoding="utf-8").write(src.replace(OLD, NEW))
print("bot reports effects played")
