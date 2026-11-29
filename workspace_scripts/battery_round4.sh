#!/bin/bash
# Everything again, one Godot at a time, after the lunge fix in Enemy.gd and the brawl test.
L=/home/claude/logs
S=/home/claude/scripts
echo "battery4 start $(date +%H:%M:%S)" > $L/battery4_progress.txt
bash $S/gear_regress.sh > $L/battery4_gear.txt 2>&1
echo "gear_regress done $(date +%H:%M:%S)" >> $L/battery4_progress.txt
bash $S/final_regression.sh > $L/battery4_selfplay.txt 2>&1
echo "self-play done $(date +%H:%M:%S)" >> $L/battery4_progress.txt
bash $S/static_audits.sh > $L/battery4_static.txt 2>&1
python3 $S/fx_strict.py > $L/battery4_fxstrict.txt 2>&1
python3 $S/map_claims.py > $L/battery4_claims.txt 2>&1
echo "audits done $(date +%H:%M:%S)" >> $L/battery4_progress.txt
bash $S/mutants_gear.sh > $L/battery4_mutants.txt 2>&1
echo "battery4 done $(date +%H:%M:%S)" >> $L/battery4_progress.txt
