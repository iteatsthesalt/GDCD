#!/bin/bash
# Everything that has to pass before the build is packaged, one Godot at a time, each with its own output file.
L=/home/claude/logs
rm -f $L/finish_checks.done
echo "start $(date +%H:%M:%S)" > $L/finish_checks.txt
bash /home/claude/scripts/gear_regress.sh > $L/gear_regress.out 2>&1
echo "gear_regress done $(date +%H:%M:%S)" >> $L/finish_checks.txt
bash /home/claude/scripts/mutants_gear.sh > $L/mutants_gear.out 2>&1
echo "mutants done $(date +%H:%M:%S)" >> $L/finish_checks.txt
bash /home/claude/scripts/final_regression.sh > $L/final_regression.out 2>&1
echo "self-play done $(date +%H:%M:%S)" >> $L/finish_checks.txt
bash /home/claude/scripts/static_audits.sh > $L/static_audits.out 2>&1
cd /home/claude || exit 1
python3 scripts/fx_strict.py > $L/fx_strict.out 2>&1
python3 scripts/map_claims.py > $L/map_claims.out 2>&1
echo "audits done $(date +%H:%M:%S)" >> $L/finish_checks.txt
bash /home/claude/scripts/gear_chain.sh p gearplay:unwritten > $L/chain_p.out 2>&1
echo "stills done $(date +%H:%M:%S)" >> $L/finish_checks.txt
date +%H:%M:%S > $L/finish_checks.done
