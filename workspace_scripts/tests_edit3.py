#!/usr/bin/env python3
"""Makes the haunting check in the "hooks" rule test exact (no dice): a keg alone is never moved, a crate is."""
import sys

PATH = "/home/claude/ashroot/src/core/FxRules.gd"
OLD = '''	var moved_keg := 0
	var moved := 0
	for i in 8:
		var got = amb.haunt(hero.global_position)
		if got != null:
			moved += 1
			if got.volatile:
				moved_keg += 1
	var haunted: bool = moved >= 1 and moved_keg == 0 and int(amb.counts.get("haunts", 0)) == n0 + moved and int(FxLib.played.get("poltergeist", 0)) == pol0 + moved
'''
NEW = '''	var everything: Array = lvl.breakables
	lvl.breakables = [keg]
	var moved_keg := 1 if amb.haunt(hero.global_position) != null else 0
	lvl.breakables = [keg, crate]
	var moved := 1 if amb.haunt(hero.global_position) == crate else 0
	lvl.breakables = everything
	var haunted: bool = moved == 1 and moved_keg == 0 and int(amb.counts.get("haunts", 0)) == n0 + 1 and int(FxLib.played.get("poltergeist", 0)) == pol0 + 1
'''
src = open(PATH, encoding="utf-8").read()
if src.count(OLD) != 1:
    sys.exit("matches %d times" % src.count(OLD))
open(PATH, "w", encoding="utf-8").write(src.replace(OLD, NEW))
print("haunting check made exact")
