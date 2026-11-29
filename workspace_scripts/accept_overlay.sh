#!/bin/bash
# Final check of the delivered archive. The folder below was unpacked from the previous archive
# and imported from nothing (accept.sh); the final archive differs from that one only in a few
# text files (zip_compare.py). Unpack the final archive over it, let Godot re-scan, and play.
set -u
A=/home/claude/accept
Z=/home/claude/dist/ASHROOT_godot_project.zip
G=/home/claude/tools/godot_bin
L=/home/claude/logs
cd "$A" || exit 1
unzip -q -o "$Z"
echo "unpacked over the accepted copy: $(find ASHROOT -path ASHROOT/.godot -prune -o -type f -print | wc -l) files outside the cache"
n=0
for f in $(cd /home/claude/ashroot && find src scenes data -type f -name '*.gd' -o -name '*.tscn' -o -name '*.json' | sort) project.godot README.md; do
  if ! cmp -s "/home/claude/ashroot/$f" "ASHROOT/$f"; then echo "DIFFERS from the working project: $f"; n=$((n+1)); fi
done
echo "scripts, scene, data, project file compared with the working project: differences=$n"
cd ASHROOT || exit 1
START=$(date +%s)
timeout 1500 $G --headless --path . --import > $L/accept2_import.log 2>&1
echo "re-scan exit=$? secs=$(( $(date +%s) - START ))"
grep -E "SCRIPT ERROR|Parse Error|Failed to load script" -A1 $L/accept2_import.log | grep -v "^--$" | sed 's/^ *//' | awk '!seen[$0]++' | head -10
play() {
  local name=$1 secs=$2; shift 2
  timeout $((secs / 5 + 200)) $G --headless --path . -- --autotest --at-time=$secs --at-speed=5 "$@" > $L/accept2_$name.log 2>&1
  echo "--- $name [$*] exit=$? script_errors=$(grep -c 'SCRIPT ERROR' $L/accept2_$name.log) failed_checks=$(grep -c 'FAILED\|button not found' $L/accept2_$name.log)"
  grep -E "SCRIPT ERROR|ERROR:" -A2 $L/accept2_$name.log | grep -v "^--$" | grep -v "resources still in use\|at: clear\|ObjectDB\|texture_2d_get\|Parameter \"t\" is null" | sed 's/^ *//' | awk '!seen[$0]++' | head -12
  grep "\[AT\]" $L/accept2_$name.log | grep "menus ok\|sliders moved\|bloom test\|pad test\|lunge test\|swap test\|tame test: tamed\|DESTROYED\|FELLED\|SLAIN\|REGROWS\|done:" | sed 's/^\[AT\] *//' | cut -c1-150 | sed 's/^/     /'
}
play normal 240 --at-seed=77
play chaos 200 --at-seed=86 --at-floor=2 --at-god --at-chaos
play endgame 200 --at-seed=75 --at-floor=5 --at-god
echo "overlay acceptance done $(date +%H:%M:%S)"
