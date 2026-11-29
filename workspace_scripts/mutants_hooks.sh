#!/bin/bash
# The mutation round for the "hooks" rule test: each line breaks one of the later rules and runs the test.
# usage: mutants_hooks.sh [first] [last]   (1-based; default all)
M=/home/claude/scripts/mutate_fx.sh
FIRST=${1:-1}
LAST=${2:-99}
N=0
run() {
  N=$((N + 1))
  if [ $N -ge $FIRST ] && [ $N -le $LAST ]; then
    echo "-- mutant $N"
    bash $M "$1" "$2" fxrules hooks
  fi
}
run src/actors/Enemy.gd 's/^\treturn 5 if is_boss else 3$/\treturn 5 if is_boss else 2/'
run src/actors/Enemy.gd 's/^\treturn 5 if is_boss else 3$/\treturn 3 if is_boss else 3/'
run src/actors/Enemy.gd 's/^\t\t\t_guard_cd = 8\.0 if is_boss else 5\.0$/\t\t\t_guard_cd = 0.0/'
run src/actors/Enemy.gd 's/^\t\t_guard_t = GUARD_MEMORY$/\t\t_guard_t = 99.0/'
run src/actors/Enemy.gd 's/^\tif poise >= 1\.0 and alive and state != St\.COWED and _guard_cd <= 0\.0/\tif poise >= 0.0 and alive and state != St.COWED and _guard_cd <= 0.0/'
run src/actors/Enemy.gd 's/level\.add_zone(global_position, 3\.2, 8\.0, mend, "heal"/level.add_zone(global_position, 3.2, 8.0, mend, "slow"/'
run src/actors/Hero.gd 's/^\tadd_status("regen", 5\.0, max_hp \* 0\.012, self) .*$/\tpass/'
run src/actors/Hero.gd 's/^\t\tadd_status("shield", 45\.0, max_hp \* 0\.25, self)$/\t\tadd_status("shield", 45.0, max_hp * 0.05, self)/'
run src/world/Zone.gd 's/(a as Hero)\.breathe_spores(0\.16)/(a as Hero).breathe_spores(0.0)/'
run src/actors/Enemy.gd 's/^\t\t\th\.add_status("fear", 2\.5, 0\.0, self)$/\t\t\tpass/'
run src/actors/Hero.gd 's/^\t\te\.add_status("silence", 4\.0, 0\.0, self) .*$/\t\tpass/'
run src/world/Ambience.gd 's/if not is_instance_valid(b) or b\.broken or b\.volatile:/if not is_instance_valid(b) or b.broken:/'
run src/world/Ambience.gd 's/if G\.flat_dist(f, pos) < 10\.0:/if G.flat_dist(f, pos) < 100.0:/'
run src/world/Level.gd 's/if is_instance_valid(z) and z\.effect == "wet" and G\.flat_dist/if is_instance_valid(z) and z.effect == "none" and G.flat_dist/'
run src/fx/FxLib.gd 's/turn = atan2((o\["dir"\] as Vector3)\.x, (o\["dir"\] as Vector3)\.z) + PI/turn = atan2((o["dir"] as Vector3).x, (o["dir"] as Vector3).z) + 0.4/'
run src/world/Breakable.gd 's/"prop": "cave_rubble", "size": 2\.0, "axis": "w", "r": 0\.9, "hp": 30\.0/"prop": "cave_rubble", "size": 2.0, "axis": "w", "r": 0.9, "hp": 5.0/'
echo "mutation round done ($FIRST..$LAST)"
