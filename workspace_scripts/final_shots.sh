#!/bin/bash
# Last round of renders before packaging (software Vulkan: slow, run in the background).
#  1. High quality with volumetric fog forced off: what Godot 4.6+ shows by default.
#  2. The docs screenshots that predate the last HUD and effect fixes.
S=/home/claude/scripts
echo "=== q2 without volumetric fog (floor 1) $(date +%H:%M:%S)"
OUTDIR=/home/claude/shots/q2novol Q=2 bash $S/play_shots.sh floor --at-floor=1 --at-quick --no-volumetric-fog 2>&1 | tail -4
echo "=== q2 with volumetric fog (floor 1) $(date +%H:%M:%S)"
OUTDIR=/home/claude/shots/q2vol Q=2 bash $S/play_shots.sh floor --at-floor=1 --at-quick 2>&1 | tail -4
echo "=== docs shots $(date +%H:%M:%S)"
bash $S/shots_all.sh hub lab f2 F5
echo "=== done $(date +%H:%M:%S)"
