#!/bin/bash
# probe_foe.sh <kind> : one foe's wind-ups sampled every 0.05 s while it fights a hero who stands still
# (GearRules.probe, a diagnostic outside the battery).
cd /home/claude/ashroot || exit 1
LOG=/home/claude/logs/probe_$1.log
timeout 300 /home/claude/tools/godot_bin --headless --path . -- --autotest --at-scene=gearrules --at-time=60 --at-speed=2 \
  --at-seed=77 --at-only=probe --probe="$1" > "$LOG" 2>&1
echo "exit=$? script_errors=$(grep -c 'SCRIPT ERROR' "$LOG")"
grep -o 'PROBE.*' "$LOG" | cut -c1-220 | head -${2:-60}
