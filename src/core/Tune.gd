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

## The Chaos Lords (Save.crown_or_feed, Save.govern_lords, Dungeon.lord_fate, Enemy.setup, Enemy.crown). A floor holds
## at most max_per_floor lords: a death on a full floor feeds the strongest of them. With fed = embers held / fed_per,
## at most fed_cap, a lord makes, on top of the foe's growth by its level (FOE_SCALE):
##   health  × (hp_base + hp_fed × fed)       ×2.2 fed nothing, ×3.4 at 1,000 embers and more
##   damage  × (dmg_base + dmg_fed × fed)     ×1.3 to ×1.5
##   size    × scale, experience × xp
## A lord born of an elite keeps the affix and takes none of the elite's multipliers. In the session where it kills,
## the foe is crowned where it stands: its health × crown_hp, or × crown_hp_elite for an elite (which already has the
## elite's ×2.2).
const LORD := {"max_per_floor": 2, "hp_base": 2.2, "hp_fed": 0.6, "dmg_base": 1.3, "dmg_fed": 0.1,
	"fed_per": 500.0, "fed_cap": 2.0, "crown_hp": 1.5, "crown_hp_elite": 1.25, "scale": 1.25, "xp": 5.0}

## The Emberbrand (Hero.recompute, Dungeon.sword_here, Enemy.setup, Enemy.wake):
##   the hero's damage × mult while the sword is held
##   once lost, it waits on the floor where it was lost; any other floor entered holds it at chance + luck per point
##   of Luck, and surely after sure_after floors without it
##   the Pit Warden, made for a hero without it, has health × warden_hp and his one phase change at warden_phase of
##   his health (not his own 50%); he wakes at his full strength if a hero has drawn it by then
const SWORD := {"mult": 1.35, "chance": 0.35, "luck": 0.07, "sure_after": 2, "warden_hp": 0.75,
	"warden_phase": 0.35}
