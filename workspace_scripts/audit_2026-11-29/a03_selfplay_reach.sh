#!/bin/bash
# Audit step 3: what the self-play runs are, and how deep each one gets.
S=/home/claude/scripts
L=/home/claude/logs
echo "=== final_regression.sh"
cat $S/final_regression.sh | cut -c1-220
echo
echo "=== at_seeds / helpers it calls"
ls $S | grep -i -e at_seed -e selfplay -e at_run | head
echo
echo "=== AutoBot options (--at-*)"
grep -o -e '--at-[a-z-]*' /home/claude/ashroot/src/core/AutoBot.gd /home/claude/ashroot/src/core/Main.gd | sed 's/.*://' | sort | uniq -c | sort -rn | head -40
echo
echo "=== banners reached, per self-play log from the 16 Nov battery (files at_*.log)"
for f in $(ls $L/at_*.log 2>/dev/null | head -20); do
  echo "$(basename $f) ($(date -r $f '+%m-%d %H:%M')): $(grep -o 'banner: [A-Z][A-Z ]*' $f | sed 's/banner: //' | awk '!s[$0]++' | paste -sd'>' | cut -c1-230)"
  grep -o 'done: .*' $f | tail -1 | cut -c1-160 | sed 's/^/     /'
done
