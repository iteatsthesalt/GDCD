#!/bin/bash
# Mutation round for the armour tests: each line breaks one rule; the named test must fail.
M=/home/claude/scripts/mutate_gear.sh
# the rules by themselves
bash $M src/core/Gear.gd 's/^const WEAR := 2\.0/const WEAR := 1.0/' gearrules rules
bash $M src/core/Gear.gd 's/\["chest", 40\], \["shoulders", 25\]/["chest", 30], ["shoulders", 35]/' gearrules rules
bash $M src/core/Gear.gd 's/"gift": "hp", "amounts": \[12\.0, 20\.0, 30\.0\]/"gift": "hp", "amounts": [2.0, 20.0, 30.0]/' gearrules gifts
bash $M src/core/Gear.gd 's/"Spurs", "Ribs"\]/"Spurs"]/' gearrules words
bash $M src/core/Gear.gd 's/^const TEMPER_NEED := \[30, 70\]/const TEMPER_NEED := [20, 70]/' gearrules forge
bash $M src/core/Gear.gd 's/^const PATCH := 0\.5/const PATCH := 0.2/' gearrules forge
# a hero taking blows
bash $M src/actors/Hero.gd 's/or opts\.get("dot", false) or opts\.get("fell", false):/or opts.get("fell", false):/' gearrules soak
bash $M src/actors/Hero.gd 's/^\t\tgear_rig\.break_off(slot, away, level\.fx, global_position\.y)$/\t\tpass/' gearrules breaks
bash $M src/actors/Hero.gd 's/FxLib\.play(level, "gear_crack", gear_rig\.where(slot)/FxLib.play(level, "gear_mend", gear_rig.where(slot)/' gearrules breaks
# what is drawn
bash $M src/actors/GearRig.gd 's/^\t\txf\.basis\.x = -xf\.basis\.x .*$/\t\tpass/' gearrules rig
bash $M src/actors/GearRig.gd 's/^\tvar twin := bool(row\.get("mirrored", false))$/\tvar twin := false/' gearrules rig
bash $M src/actors/GearRig.gd 's/var above := String(cut\.get("keep", "above")) == "above"/var above := true/' gearrules rig
# temper, the whole set, the well
bash $M src/core/Gear.gd 's/^const TEMPER_ELITE := 3/const TEMPER_ELITE := 1/' gearrules temper
bash $M src/core/Gear.gd 's/"every piece takes a tenth more of each blow", "soak": 0\.10/"every piece takes a tenth more of each blow", "soak": 0.0/' gearrules play
# the user's Demon as a foe
bash $M src/actors/Enemy.gd 's/"demon_lava": "stone"/"demon_lava": "flesh"/' gearrules demon
bash $M src/world/Dungeon.gd 's/^\t\t\["demon_lava", "skull", "skull"\],$//' gearrules demon
# the town: forge, Armourer, collection
bash $M src/core/Gear.gd 's/^const REFORGE_COST := \[150, 400\]/const REFORGE_COST := [100, 400]/' gearhub forge_screen
bash $M src/world/Hub.gd 's/^\t\t_forge_stand = GearRig\.stand(being, forms)$/\t\t_forge_stand = Node3D.new()/' gearhub forge_stands
bash $M src/world/Hub.gd 's/^\t\tarmourer\.play("idle")$/\t\tpass/' gearhub armourer
bash $M src/world/Hub.gd 's/^\tif Assets\.has_prop("user_lava_sword"):$/\tif false:/' gearhub collection
# the owner's pieces worn by the owner's characters, and the three further enemies
bash $M src/world/Hub.gd 's/armourer_wears = GearRig\.wear(armourer, "user_samurai")/armourer_wears = []/' gearhub armourer
bash $M src/actors/Enemy.gd 's/worn_pieces = GearRig\.wear(m, String(def\["wears"\]))/worn_pieces = []/' gearrules demon
bash $M src/actors/GearRig.gd 's/holder\.transform = (skel_in \* m\.skel\.get_bone_global_rest(bone))\.affine_inverse() \* placement(row, inst)/holder.transform = placement(row, inst)/' gearhub armourer
bash $M src/world/Dungeon.gd 's/^\t\t\["barkhulk", "sporepod", "sporepod"\],$//' gearrules cast
bash $M src/actors/Enemy.gd 's/"imp": {"name": "Cinder Imp", "model": "user_imp"/"imp": {"name": "Cinder Imp", "model": "goblin"/' gearrules cast
bash $M src/actors/GearRig.gd 's/var image := mirror_mesh(mi\.mesh, local, tag)/var image := mirror_mesh(mi.mesh, local)/' gearrules rig
# twelve more of the owner's characters: Codex in the town, eleven foes, two of them with the owner's weapons
bash $M src/world/Hub.gd 's/^\tif Assets\.has_char("user_codex"):$/\tif false:/' gearhub codex
bash $M src/world/Hub.gd 's/^\t\tcodex\.play("idle")$/\t\tpass/' gearhub codex
bash $M src/world/Hub.gd 's/func(_h): G\.main\.talk("Codex", codex_lines())/func(_h): pass/' gearhub codex
bash $M src/actors/Enemy.gd 's/"model": "user_mossbound", "wears": "user_mossbound", /"model": "user_mossbound", /' gearrules cast
bash $M src/actors/Enemy.gd 's/"wears": "user_claude_knight"/"wears": "user_mossbound"/' gearrules cast
bash $M src/world/Dungeon.gd 's/^\t\t\["claude_knight", "skull", "skull"\],$//' gearrules cast
bash $M src/actors/Enemy.gd 's/"model": "user_valkyrie"/"model": "gloom_champion"/' gearrules cast
# the further foes fight: a lunge that runs through its target again, and wind-ups that never start
bash $M src/actors/Enemy.gd 's/vel = _short_of_target(_lock_dir \* float(_atk\["lunge"\]) \/ max(first \* 0\.45, 0\.05), delta)/vel = _lock_dir * float(_atk["lunge"]) \/ max(first * 0.45, 0.05)/' gearrules brawl --at-time=230
bash $M src/actors/Enemy.gd 's/^\tset_state(St\.WINDUP)$/\tpass/' gearrules brawl --at-time=230
echo "armour mutation round done $(date +%H:%M:%S)"
