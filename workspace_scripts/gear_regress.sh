#!/bin/bash
# Headless test battery after the armour work, one Godot at a time. For every run: the exit code, how many
# script errors and FAILED lines its log holds, and its closing lines.
#   gear_regress.sh            everything
#   gear_regress.sh gear       only the armour scenes
G=/home/claude/tools/godot_bin
L=/home/claude/logs
cd /home/claude/ashroot || exit 1
run() {
  local tag=$1 scene=$2 secs=$3; shift 3
  local log=$L/reg_${tag}.log
  timeout $((secs + 180)) $G --headless --path . -- --autotest --at-scene="$scene" --at-time="$secs" --at-speed=5 --at-seed=77 "$@" > "$log" 2>&1
  local code=$?
  local errs=$(grep -c "SCRIPT ERROR" "$log")
  local fails=$(grep -c "FAILED" "$log")
  echo "== $tag [$scene $*] exit=$code script_errors=$errs failed_lines=$fails"
  grep "FAILED" "$log" | cut -c1-300 | head -6 | sed 's/^/   !! /'
  grep "SCRIPT ERROR" -A2 "$log" | head -6 | cut -c1-200 | sed 's/^/   !! /'
  grep -e " all: " -e " hub: " -e "census" -e "scene done" -e "dumped" -e "wrote" "$log" | cut -c1-260 | tail -4 | sed 's/^/   /'
}
echo "regress start $(date +%H:%M:%S)"
bash /home/claude/scripts/check.sh 2>&1 | tail -6
for b in knight nightfox unwritten; do
  run gearrules_$b gearrules 300 --at-being=$b
  run gearhub_$b gearhub 200 --at-being=$b
done
run geardump geardump 60
if [ "$1" != "gear" ]; then
  run fxcensus fxcensus 400
  run fxrules_knight fxrules 900
  run fxrules_nightfox fxrules 500 --at-being=nightfox --at-only=hero,hooks
  run fxrules_unwritten fxrules 500 --at-being=unwritten --at-only=hero,hooks
  run fxweather fxweather 400
  run fxlab fxlab 300
  run fxdump fxdump 120
fi
echo "regress done $(date +%H:%M:%S)"
