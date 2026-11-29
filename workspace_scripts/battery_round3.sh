#!/bin/bash
# Everything, one Godot at a time, after the owner's twelve further characters went in.
L=/home/claude/logs
S=/home/claude/scripts
echo "battery start $(date +%H:%M:%S)" > $L/battery3_progress.txt
bash $S/gear_regress.sh > $L/battery3_gear.txt 2>&1
echo "gear_regress done $(date +%H:%M:%S)" >> $L/battery3_progress.txt
bash $S/final_regression.sh > $L/battery3_selfplay.txt 2>&1
echo "self-play done $(date +%H:%M:%S)" >> $L/battery3_progress.txt
bash $S/static_audits.sh > $L/battery3_static.txt 2>&1
python3 $S/fx_strict.py > $L/battery3_fxstrict.txt 2>&1
python3 $S/map_claims.py > $L/battery3_claims.txt 2>&1
echo "battery done $(date +%H:%M:%S)" >> $L/battery3_progress.txt
