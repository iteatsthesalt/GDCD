#!/bin/bash
# Acceptance test of the deliverable: unzip into a clean folder, let Godot import it from nothing,
# then run the self-play test from that copy.
set -u
A=/home/claude/accept
rm -rf "$A"; mkdir -p "$A"
cd "$A" || exit 1
unzip -q /home/claude/dist/ASHROOT_godot_project.zip
echo "unzipped: $(find ASHROOT -type f | wc -l) files, $(du -sh ASHROOT | cut -f1)"
cd ASHROOT || exit 1
START=$(date +%s)
timeout 3000 /home/claude/tools/godot_bin --headless --path . --import > /home/claude/logs/accept_import.log 2>&1
echo "import exit=$? secs=$(( $(date +%s) - START ))"
echo "--- script errors during first import ---"
grep -E "SCRIPT ERROR|Parse Error|Failed to load script" -A1 /home/claude/logs/accept_import.log | grep -v "^--$" | sed 's/^ *//' | awk '!seen[$0]++' | head -20
echo "--- imported: $(ls .godot/imported | wc -l) files, cache $(du -sh .godot | cut -f1)"
timeout 400 /home/claude/tools/godot_bin --headless --path . -- --autotest --at-time=240 --at-speed=5 --at-seed=77 > /home/claude/logs/accept_run.log 2>&1
echo "run exit=$?"
echo "--- errors during play ---"
grep -E "SCRIPT ERROR|ERROR:" -A2 /home/claude/logs/accept_run.log | grep -v "^--$" | grep -v "resources still in use\|at: clear\|ObjectDB" | sed 's/^ *//' | awk '!seen[$0]++' | head -20
grep "\[AT\]" /home/claude/logs/accept_run.log | grep "banner:\|done:\|menus ok\|death screen" | tail -14
