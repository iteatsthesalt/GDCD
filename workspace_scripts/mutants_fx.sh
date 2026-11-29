#!/bin/bash
# The mutation round for the effects-pass rule tests: each line breaks one rule and runs the test that should catch it.
M=/home/claude/scripts/mutate_fx.sh
bash $M src/actors/Actor.gd 's/^\t\tdmg \*= 1\.5$/\t\tdmg *= 1.0/' fxrules rules
bash $M src/actors/Actor.gd 's/dmg \*= float(cur\["n"\]) \* (1\.5 if moved else 1\.0)/dmg *= (1.5 if moved else 1.0)/' fxrules dots
bash $M src/actors/Enemy.gd 's/if statuses\.has("silence") and _is_cast(a):/if false and _is_cast(a):/' fxrules control
bash $M src/world/Breakable.gd 's/^const BLAST := 3\.7 /const BLAST := 1.2 /' fxrules kegs
bash $M src/world/Level.gd 's/if is_instance_valid(z) and z\.effect == "poison" and G\.flat_dist/if is_instance_valid(z) and z.effect == "none" and G.flat_dist/' fxrules kegs:spores
bash $M src/actors/Projectile.gd 's/^\t\tif bounces > 0:$/\t\tif bounces > 99:/' fxrules shots
bash $M src/actors/Enemy.gd 's/if affix != "deathless" or _risen or statuses\.has("burn") or state == St\.DEAD:/if affix != "deathless" or _risen or state == St.DEAD:/' fxrules deaths
bash $M src/actors/Hero.gd 's/^\tif statuses\.has("silence"):$/\tif false:/' fxrules hero
bash $M src/fx/FxLib.gd 's/if (part\.get("blood", false) and not gore) or (part\.get("noblood", false) and gore):/if false:/' fxrules switches
bash $M src/fx/BeamSweep.gd 's/^\tif _t < WARM:$/\tif _t < 0.0:/' fxrules bosses
bash $M src/world/Breakable.gd 's/^\t_unblock()$/\tpass/' fxrules place
bash $M src/world/Ambience.gd 's/level\.cold = bool(w\.get("cold", false))/level.cold = false/' fxweather weather
bash $M src/ui/FxLabPanel.gd 's/if hay\.find(word) < 0:/if false:/' fxlab lab
echo "mutation round done"
