#!/bin/bash
# Every picture the docs use, rendered one scene after another with the software renderer.
# (One Godot process at a time: a software render takes over 3 GB.)
S=/home/claude/scripts/play_shots.sh
export Q=2
find /home/claude/shots/title /home/claude/shots/hub /home/claude/shots/stars /home/claude/shots/lab /home/claude/shots/floor /home/claude/shots/fight -name "*.png" -delete 2>/dev/null
echo "=== title $(date +%H:%M:%S)";  bash $S title 2>&1 | tail -3
echo "=== hub $(date +%H:%M:%S)";    bash $S hub 2>&1 | tail -3
echo "=== stars $(date +%H:%M:%S)";  bash $S stars 2>&1 | tail -3
echo "=== lab $(date +%H:%M:%S)";    bash $S lab 2>&1 | tail -3
echo "=== fight f0 $(date +%H:%M:%S)"; OUTDIR=/home/claude/shots/fight bash $S fight --at-floor=0 2>&1 | tail -3
echo "=== fight f3 $(date +%H:%M:%S)"; OUTDIR=/home/claude/shots/fight bash $S fight --at-floor=3 --at-being=nightfox 2>&1 | tail -3
echo "=== floor 1 $(date +%H:%M:%S)"; bash $S floor --at-floor=1 2>&1 | tail -3
echo "=== floor 2 $(date +%H:%M:%S)"; bash $S floor --at-floor=2 --at-quick 2>&1 | tail -3
echo "=== floor 4 $(date +%H:%M:%S)"; bash $S floor --at-floor=4 --at-quick 2>&1 | tail -3
echo "=== floor 5 $(date +%H:%M:%S)"; bash $S floor --at-floor=5 2>&1 | tail -3
echo "=== done $(date +%H:%M:%S)"
ls /home/claude/shots/title /home/claude/shots/hub /home/claude/shots/stars /home/claude/shots/lab /home/claude/shots/fight /home/claude/shots/floor | grep -c png
