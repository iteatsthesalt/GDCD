#!/bin/bash
# Run the self-play test over several seeds. Usage: at_seeds.sh <game-seconds> <speed> <seed>... [-- extra args]
T=$1; SP=$2; shift 2
EXTRA=""
SEEDS=()
while [ $# -gt 0 ]; do
  if [ "$1" == "--" ]; then shift; EXTRA="$*"; break; fi
  SEEDS+=("$1"); shift
done
cd /home/claude/ashroot || exit 1
for S in "${SEEDS[@]}"; do
  LOG=/home/claude/logs/at_$S.log
  timeout $((T / SP + 180)) /home/claude/tools/godot_bin --headless --path . -- --autotest --at-time=$T --at-speed=$SP --at-seed=$S --at-debug $EXTRA > $LOG 2>&1
  echo "=== seed $S exit=$? ==="
  grep -E "SCRIPT ERROR|ERROR:" -A2 $LOG | grep -v "^--$" | grep -v "texture_2d_get\|Parameter \"t\" is null\|resources still in use\|at: clear\|ObjectDB instances" | sed 's/^ *//' | awk '!seen[$0]++' | head -24
  grep "\[AT\]" $LOG | grep -v "hero_state" | tail -${TAILN:-6}
done
