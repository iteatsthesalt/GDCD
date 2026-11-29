#!/bin/bash
# The pictures that had to be taken again: the fight (at 30 pictures a second, so the sword trail
# is sampled as it would be in play), a room with a named elite (label size), and the last floor.
S=/home/claude/scripts/play_shots.sh
export Q=2
mkdir -p /home/claude/shots/fight30
find /home/claude/shots/fight30 -name "*.png" -delete 2>/dev/null
find /home/claude/shots/floor -name "*f5*.png" -delete 2>/dev/null
find /home/claude/shots/floor -name "*f2*.png" -delete 2>/dev/null
echo "=== fight f0 at 30 fps $(date +%H:%M:%S)"; FPS=30 OUTDIR=/home/claude/shots/fight30 bash $S fight --at-floor=0 2>&1 | tail -3
echo "=== floor 2 $(date +%H:%M:%S)"; bash $S floor --at-floor=2 --at-quick 2>&1 | tail -3
echo "=== floor 5 $(date +%H:%M:%S)"; bash $S floor --at-floor=5 2>&1 | tail -3
echo "=== done $(date +%H:%M:%S)"
