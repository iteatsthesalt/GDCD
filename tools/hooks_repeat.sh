#!/bin/bash
# hooks_repeat.sh <runs> [extra args] : the effects tests up to and including "hooks", several times, as the Knight,
# with the hero traced; one line a run (did hooks pass, and what the trace said at the fallen boss).
cd /home/claude/ashroot || exit 1
N=${1:-4}; shift
for i in $(seq 1 "$N"); do
  LOG=/home/claude/logs/hooks_rep_$i.log
  timeout 900 /home/claude/tools/godot_bin --headless --path . -- --autotest --at-scene=fxrules --at-time=900 --at-speed=5 \
    --at-seed=$((76 + i)) --fx-hero-trace "$@" > "$LOG" 2>&1
  echo "run $i: $(grep -o 'FX TEST rules: [0-9]* run, [0-9]* failed' "$LOG" | tail -1) | $(grep -o 'FX HERO at the fallen boss.*' "$LOG" | cut -c27-200)"
  grep -o 'FX HERO after [a-z]*: alive=false.*' "$LOG" | head -2 | sed 's/^/    /'
done
