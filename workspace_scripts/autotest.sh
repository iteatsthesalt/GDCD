#!/bin/bash
# Headless self-play test. Usage: autotest.sh <seconds> [extra user args...]
# Prints the bot log plus any script errors (deduplicated).
T=${1:-60}
shift
LOG=/home/claude/logs/autotest.log
cd /home/claude/ashroot || exit 1
timeout $((T + 120)) /home/claude/tools/godot_bin --headless --path . -- --autotest --at-time=$T "$@" > $LOG 2>&1
echo "exit=$?"
echo "--- errors (unique) ---"
grep -E "SCRIPT ERROR|ERROR:|WARNING:" -A2 $LOG | grep -v "^--$" | grep -v "texture_2d_get\|Parameter \"t\" is null" | sed 's/^ *//' | awk '!seen[$0]++' | head -${LINES_ERR:-60}
echo "--- bot log ---"
grep "\[AT\]" $LOG | tail -${LINES_LOG:-40}
