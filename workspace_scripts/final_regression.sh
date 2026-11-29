#!/bin/bash
# Final headless self-play regression: one run at a time (two Godot processes at once ran this
# machine out of memory). Prints a short verdict per run, its test lines and its causes of death.
S=/home/claude/scripts/at_seeds.sh
L=/home/claude/logs
run() {
  local seed=$1 secs=$2; shift 2
  TAILN=1 bash $S "$secs" 5 "$seed" -- "$@" > $L/reg_$seed.out 2>&1
  local log=$L/at_$seed.log
  local errs=$(grep -c "SCRIPT ERROR" $log)
  local anim=$(grep -c "ANIM CHECK FAILED" $log)
  local fail=$(grep -c "FAILED\|button not found" $log)
  echo "seed $seed [$*] $(grep -o 'exit=[0-9]*' $L/reg_$seed.out) script_errors=$errs anim_failures=$anim other_failures=$fail"
  grep -h "camera test\|CAMERA CHECK\|smooth test\|bloom test\|pad test\|lunge test\|swap test\|AT. fall:\|sliders moved\|tame test: tamed\|done:" $log | sed 's/^\[AT\] *//' | cut -c1-150 | sed 's/^/     /'
  grep -h "banner:" $log | sed 's/^\[AT\] banner: //' | cut -c1-44 | awk '!seen[$0]++' | tr '\n' ';' | cut -c1-400 | sed 's/^/     places: /'
  echo
  python3 /home/claude/scripts/memorial_dump.py | tail -n +2 | cut -c1-110 | sed 's/^/     died:/'
}
if [ $# -gt 0 ]; then
  run "$@"
else
  run 71 240
  run 72 200 --at-chaos
  run 73 150 --at-dive
  run 75 260 --at-floor=5 --at-god
  run 76 240 --at-floor=3 --at-god --at-being=nightfox
  run 77 200 --at-being=unwritten --at-heat=2
  run 85 320 --at-floor=3 --at-god
  run 86 200 --at-floor=2 --at-god --at-chaos
fi
echo "regression done $(date +%H:%M:%S)"
