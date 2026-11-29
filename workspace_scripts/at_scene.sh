#!/bin/bash
# Run one self-test scene headless and show its test lines and any errors.
# usage: at_scene.sh <scene> [seconds=120] [extra args...]
cd /home/claude/ashroot || exit 1
SCENE="$1"
SECS="${2:-120}"
shift
shift
LOG=/home/claude/logs/scene_${SCENE}.log
timeout $((SECS + 120)) /home/claude/tools/godot_bin --headless --path . -- --autotest --at-scene="$SCENE" --at-time="$SECS" --at-speed=5 --at-seed=77 "$@" > "$LOG" 2>&1
echo "exit=$? log=$LOG"
grep -E "SCRIPT ERROR|ERROR:|Parse Error" -A2 "$LOG" | grep -v "^--$" | grep -v "resources still in use\|at: clear\|ObjectDB" | sed 's/^ *//' | awk '!seen[$0]++' | head -30
grep "FX TEST\|GEAR TEST\|GEAR SHOT\|scene done" "$LOG" | cut -c1-900 | tail -40
