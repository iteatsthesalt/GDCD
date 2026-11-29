#!/bin/bash
# Run one armour self-test scene headless and print its result lines.
#   gear_one.sh <scene> [being = knight] [only = all its tests] [secs = 300]
G=/home/claude/tools/godot_bin
L=/home/claude/logs
SCENE=$1
BEING=${2:-knight}
ONLY=$3
SECS=${4:-300}
cd /home/claude/ashroot || exit 1
log=$L/one_${SCENE}_${BEING}.log
args="--at-being=$BEING"
[ -n "$ONLY" ] && args="$args --at-only=$ONLY"
timeout $((SECS + 180)) $G --headless --path . -- --autotest --at-scene="$SCENE" --at-time="$SECS" --at-speed=5 --at-seed=77 $args > "$log" 2>&1
echo "== $SCENE as $BEING ${ONLY:+only $ONLY} exit=$? script_errors=$(grep -c 'SCRIPT ERROR' "$log") failed_lines=$(grep -c 'FAILED' "$log")"
grep -e "GEAR TEST" -e "FX TEST" "$log" | cut -c1-${WIDE:-900}
grep "SCRIPT ERROR" -A3 "$log" | head -n 12 | cut -c1-240
