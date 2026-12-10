extends RefCounted
## The numbers of the game's rules, in one place, for whoever balances it: how a foe grows with its floor's level
## (and, as the balance work goes on, the Chaos Lords, the sword, the rooms' budgets, armour upkeep, mercy, the
## marks and your own sparks). Change a number here and the game plays by it; docs/DESIGN.md's "Numbers" says the
## same rules in words, and tools/ci/docs_check.py holds it to this file.
##
## What does not live here: the tables of things. The beings are in G.BEINGS, the foes and their affixes in
## Enemy.TYPES and Enemy.AFFIXES, the stars in Stars, the armour in Gear.gd (which has its own document,
## docs/ARMOUR.md, and its own test). A number here is a rule that applies to all of them.
##
## No class_name (the project's .godot cache is shared by several working trees): a script that reads this one
## loads it by its path, const Tune := preload("res://src/core/Tune.gd"). The self-tests that hold the game to it
## are in src/core/BalanceRules.gd (tools/ci/balance_test.sh).

## How a foe grows (Enemy.setup). With n its floor level, h the Heat (0 to 4) and c the life's Chaos (0 to 3):
##   health  × (1 + hp_per_level × (n - 1)) × (1 + heat_hp × h)
##   damage  × (1 + dmg_per_level × (n - 1)) × (1 + chaos_dmg × c)
##   xp      × (1 + xp_per_level × (n - 1))
##   embers  × (1 + embers_per_level × (n - 1)) × (1 + heat_embers × h), rounded
## Elites, Chaos Lords and the corpses of the fallen multiply on top of this (Enemy.setup).
const FOE_SCALE := {"hp_per_level": 0.25, "dmg_per_level": 0.13, "xp_per_level": 0.2, "embers_per_level": 0.15,
	"heat_hp": 0.5, "heat_embers": 0.1, "chaos_dmg": 0.08}
