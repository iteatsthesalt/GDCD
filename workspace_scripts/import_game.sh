#!/bin/bash
# Headless import of the project (new assets, new class_name scripts). Reports what it did.
# usage: import_game.sh <log name>
cd /home/claude/ashroot || exit 1
LOG=/home/claude/logs/${1:-import}.log
START=$(date +%s)
timeout 2400 /home/claude/tools/godot_bin --headless --path . --import > "$LOG" 2>&1
echo "import exit=$? secs=$(( $(date +%s) - START ))"
echo "fx texture imports: $(ls assets/tex/fx/*.import 2>/dev/null | wc -l)"
echo "script errors:"
grep -E "SCRIPT ERROR|Parse Error|Failed to load script" -A1 "$LOG" | grep -v "^--$" | sed 's/^ *//' | awk '!seen[$0]++' | head -20
