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
## elite's ×2.2). A pit's corpse (Enemy.setup) is never stronger than a lord fed to fed_cap: its health and damage
## multipliers stop at hp_base + hp_fed × fed_cap and dmg_base + dmg_fed × fed_cap.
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

## The rooms' budgets (Dungeon.pack_threat, Dungeon.room_budget, Dungeon.plan_rooms, read by Dungeon._spawn_all).
## A pack's threat is the sum of its foes' base health × the sum of their base damage / 1000 (Enemy.TYPES). A room of
## floor level n, dist steps from the way in, in Chaos mode m (0 or 1) at Chaos c has the budget
##   (base + per_level × (n - 1) + per_dist × min(dist, dist_cap)) × (1 + chaos_mode × m) × (1 + chaos_point × c)
## It takes a pack of its biome whose threat is at most over × the budget, drawn with weight equal to its threat (the
## cheapest pack when none fits); then the biome's fill foe joins while the threat stays within the budget, up to
## max_foes in the room. Brute packs (ROLES) are held back below brute_until: from brute_from on, the first room of a
## floor at dist brute_dist or more rolls brute_chance once, and on success takes a brute pack of threat up to
## brute_over × its budget. Below brute_from there are no brutes. floor_share is the least share of its budget a
## room holds, but for a room held at max_foes (BalanceRules' budget_rooms reads it and holds every floor of cycles 0
## and 1 to it).
const ENCOUNTER := {"base": 3.0, "per_level": 1.0, "per_dist": 1.2, "dist_cap": 4, "over": 1.15,
	"floor_share": 0.6, "brute_from": 2, "brute_until": 4, "brute_dist": 3, "brute_chance": 0.5, "brute_over":
	1.25, "chaos_mode": 0.3, "chaos_point": 0.1, "max_foes": 12, "fill": {"mine": "goblin", "cata": "imp",
	"root": "slime"}}

## Armour upkeep (Gear.take_blow, Gear.rise_patch, Hero._gear_soak, Save.begin_life). The wear of a blow on a floor
## of level n is × 1 / (1 + wear_depth × (n - 1)), the inverse of FOE_SCALE's dmg_per_level, so a piece lasts about
## as many blows on every floor (1 in the town, of level 1). wear_depth is its own copy of that number: change it
## together with FOE_SCALE's dmg_per_level, or a piece no longer lasts as many blows deeper down. A being that rises
## again finds every broken piece it wears put back together at rise_patch of its durability.
const UPKEEP := {"rise_patch": 0.3, "wear_depth": 0.13}

## Your own spark (Level.ignite, Breakable.explode, Zone.detonate). A keg or a spore cloud that the hero's sword or
## Cinderstorm lit by itself hurts the hero who lit it by own_spark of what it would, and never kills him. A keg he
## strikes on purpose hurts him in full.
const SELF_HARM := {"own_spark": 0.5}

## Ashen Mercy (Save.note_mercy, Save.mercy_steps, Hero.recompute, Main.begin_life, Main.enter_floor). Each death in a
## row on one floor is a step, up to steps: every life after it has + resist × steps damage resistance (under the
## 80% cap) and + flasks × steps flasks, outside the Dive, until a hero enters a deeper floor. A death on another
## floor starts the row again there. The rise screen says so.
const MERCY := {"resist": 0.05, "flasks": 1, "steps": 3}

## The marks for what shrugs off bleeding and poison (Hero._strike, Actor.take_damage, Enemy.dmg_out_mult, Status.DEFS
## "fracture" and "wither"). A hero's blow that would make a foe bleed, on a foe that cannot bleed, leaves it
## Fractured for fracture_s: it takes × (1 + fracture_taken). The Unwritten's burst, which poisons, on a foe that
## cannot be poisoned leaves it Withered for wither_s: it deals × (1 - wither_dealt). A ghost shrugs off both marks.
## Status.DEFS says them in words ("a tenth more", "15% less"): change those with these. The Nightfox's roll is
## untouchable for nightfox_roll_s (every other being's for 0.42 s): her perfect dodge is her guard.
const MARKS := {"fracture_taken": 0.10, "fracture_s": 4.0, "wither_dealt": 0.15, "wither_s": 4.0,
	"nightfox_roll_s": 0.48}

## The wells' champions (Enemy.setup). A champion with a row here has, on top of its growth by its level (FOE_SCALE),
## its health × hp and its damage × dmg (its burns too: they are made from its damage); one without a row has its own.
## The Crimson Ascendant of the Crimson Ossuary (level 4) was the top killer of the campaign: a hero of level 5 who
## came to him at 60% health with one flask lived in 31 of 96 duels; with his row, in 84 of 96 (docs/DESIGN.md,
## BalanceRules' crimson_duel).
const CHAMPION := {"champion_crimson": {"hp": 0.8, "dmg": 0.85}}

## Each foe of the packs and the fills by its part in a fight: fodder dies in a blow or two, the line holds you,
## the ranged hurt from afar, a brute is the heavy one a room is built round (Dungeon.plan_rooms holds them back early).
const ROLES := {
	"goblin": "fodder", "slime": "fodder", "bat": "fodder", "imp": "fodder", "mosscap": "fodder",
	"slinger": "ranged", "archer": "ranged", "cultist": "ranged", "skull": "ranged", "sporepod": "ranged",
	"wraith_archer": "ranged", "flame_warden": "ranged", "abbot": "ranged",
	"golem_emerald": "brute", "golem_topaz": "brute", "golem_obsidian": "brute", "golem_amethyst": "brute",
	"golem_sapphire": "brute", "golem_frost": "brute", "slime_behemoth": "brute", "demon_lava": "brute",
	"barkhulk": "brute", "claude_knight": "brute", "valkyrie": "brute",
	"gloomtaken": "line", "crimsontaken": "line", "gearblade": "line", "skeleton": "line", "drixelax": "line",
	"beastfolk": "line", "mossbound": "line", "myc_warden": "line", "sillaex": "line",
}
