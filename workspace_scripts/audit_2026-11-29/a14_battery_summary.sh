#!/bin/bash
# Audit step 14: today's battery in a few lines (reads the logs the battery wrote).
L=/home/claude/logs
echo "=== progress"; cat $L/battery5_progress.txt
echo "=== gear_regress: runs and verdicts"
grep -c '^== ' $L/battery5_gear.txt | sed 's/^/runs: /'
grep '^== ' $L/battery5_gear.txt | grep -v -e 'exit=0 script_errors=0 failed_lines=0' | head -5 | sed 's/^/NOT CLEAN: /'
grep -e ' all: ' -e ' hub: ' -e 'FX TEST rules:' -e 'census' -e 'FX TEST lab' -e 'weather' $L/battery5_gear.txt | sed 's/^ *//' | cut -c1-150
echo "=== effects scene totals from their own logs"
for f in reg_fxrules_knight reg_fxrules_nightfox reg_fxrules_unwritten reg_fxweather reg_fxlab reg_fxcensus; do
  [ -e $L/$f.log ] && echo "$f ($(date -r $L/$f.log '+%m-%d %H:%M')): ok_lines=$(grep -c -e '-> ok' $L/$f.log) failed_lines=$(grep -c 'FAILED' $L/$f.log) script_errors=$(grep -c 'SCRIPT ERROR' $L/$f.log)"
done
echo "=== self-play"
grep -e '^seed' $L/battery5_selfplay.txt | cut -c1-150
grep -e 'done: ' $L/battery5_selfplay.txt | sed 's/^ *//' | cut -c1-150
grep -e 'died:' $L/battery5_selfplay.txt | sed 's/^ *//' | cut -c1-150
echo "=== engine errors and warnings in today's self-play logs (unique)"
cat $L/at_71.log $L/at_72.log $L/at_73.log $L/at_75.log $L/at_76.log $L/at_77.log $L/at_85.log $L/at_86.log 2>/dev/null | grep -E '^(ERROR|WARNING|SCRIPT ERROR)' | sed -E 's/[0-9]+/N/g' | sort | uniq -c | sort -rn | head -8 | cut -c1-200
echo "=== static audits / effects audits"
grep -v '^###' $L/battery5_static.txt | cut -c1-160 | head -14
tail -2 $L/battery5_fxstrict.txt | cut -c1-160
tail -1 $L/battery5_claims.txt | cut -c1-160
echo "=== mutants"
echo "killed=$(grep -c 'MUTANT KILLED' $L/battery5_mutants.txt 2>/dev/null) restored=$(grep -c 'restored: yes' $L/battery5_mutants.txt 2>/dev/null)"
grep -e SURVIVED -e 'NO RESULT' -e 'NOT APPLY' -e 'restored: NO' $L/battery5_mutants.txt 2>/dev/null | head -5
echo "=== peak memory of a headless Godot during the battery (MB)"
awk '{for(i=1;i<=NF;i++) if ($i ~ /^hwm=/) {split($i,a,"="); if (a[2]>m) {m=a[2]; l=$0}}} END {print m, "|", l}' /home/claude/audit/mem_samples.txt
