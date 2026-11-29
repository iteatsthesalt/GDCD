#!/bin/bash
# Only the two brawl mutants (the full round is mutants_gear.sh).
M=/home/claude/scripts/mutate_gear.sh
bash $M src/actors/Enemy.gd 's/vel = _short_of_target(_lock_dir \* float(_atk\["lunge"\]) \/ max(first \* 0\.45, 0\.05), delta)/vel = _lock_dir * float(_atk["lunge"]) \/ max(first * 0.45, 0.05)/' gearrules brawl --at-time=230
bash $M src/actors/Enemy.gd 's/^\tset_state(St\.WINDUP)$/\tpass/' gearrules brawl --at-time=230
