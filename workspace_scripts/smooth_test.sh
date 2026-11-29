#!/bin/bash
# smooth_test.sh <fps> [extra user args]
# The motion test: draw <fps> pictures a second against 60 physics steps and measure whether the
# hero glides or hops. Add --at-nosmooth to see what it measures with the smoothing turned off.
FPS="${1:-144}"; shift
cd /home/claude/ashroot || exit 1
LOG=/home/claude/logs/smooth_$FPS.log
timeout 300 /home/claude/tools/godot_bin --headless --fixed-fps "$FPS" --path . -- --autotest --at-scene=smooth --at-time=120 --at-seed=5 "$@" > "$LOG" 2>&1
echo "exit=$? fps=$FPS args=$*"
grep -h "smooth test\|SCRIPT ERROR\|scene done" "$LOG" | sed 's/^\[AT\] *//' | cut -c1-400
grep -hE "^(ERROR|SCRIPT ERROR)" -A2 "$LOG" | grep -v "resources still in use\|at: clear\|^--$" | head -8
