#!/bin/bash
# The saved world: what is written comes back, a save that cannot be read is never overwritten, the save
# before it is restored, a save left whole in .tmp by a write that did not finish is found, a write that
# fails is tried again, and a game started a second time plays on.
#
#   tools/ci/save_test.sh            the self-tests of src/core/SaveRules.gd (scene "saverules"), then the
#                                    game is started twice in a row: the second start reads the first one's
#                                    save, keeps a copy of it (launch_made), continues its life in the same
#                                    world (seed_kept), without a script error
#   tools/ci/save_test.sh mutants    break each rule on purpose, one at a time, and check that the test meant
#                                    to notice says FAILED; every file is put back afterwards (a line for
#                                    launch_made or seed_kept starts the game twice instead of the self-tests)
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
# Nothing here touches the real save: a self-test reads and writes its own file.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>: the scene, without a window
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=saverules --at-time=600 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

# launch_twice <log of the first> <log of the second>: the game twice in a row, the second from the first one's save.
# Both play a life that cannot end (--at-god): the first must leave a living life in its save, which a death in its
# last second would not, and the second must play that life on to its end. What a life that ended leaves in the
# world (a lord, a pit, a monument) is the self-test world_memory's, from a save that holds all three. The second
# prints SAVE TEST launch_made for the copy it keeps at launch, and at its end SAVE TEST seed_kept: its --at-seed
# seeds only the bot's own choices, the world keeps the seed of the save.
launch_twice() {
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=200 --at-speed=5 --at-seed=91 --at-god > "$1" 2>&1
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=200 --at-speed=5 --at-seed=92 --at-god --at-keep-save > "$2" 2>&1
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/saverules.log"
  run "$LOG"
  RC=$?
  ERRS=$(grep -c 'SCRIPT ERROR' "$LOG")
  echo "exit=$RC script_errors=$ERRS log=$LOG"
  grep -o 'SAVE TEST .*' "$LOG"
  BAD=0
  grep -q 'SAVE TEST all: .* -> ok' "$LOG" || BAD=1
  [ "$ERRS" = 0 ] || BAD=1
  # twice in a row
  A="$OUT/logs/save_launch_1.log"
  B="$OUT/logs/save_launch_2.log"
  launch_twice "$A" "$B"
  E1=$(grep -c 'SCRIPT ERROR' "$A")
  E2=$(grep -c 'SCRIPT ERROR' "$B")
  CONT=$(grep -o 'continued a saved life: .*' "$B" | head -1)
  DONE=$(grep -c ' done: ' "$B")
  MADE=$(grep -o 'SAVE TEST launch_made: .*' "$B" | head -1)
  KEPT=$(grep -o 'SAVE TEST seed_kept: .*' "$B" | head -1)
  echo "${MADE:-SAVE TEST launch_made: the second run printed no line -> FAILED}"
  echo "${KEPT:-SAVE TEST seed_kept: the second run printed no line -> FAILED}"
  VERDICT=ok
  if [ "$E1" != 0 ] || [ "$E2" != 0 ] || [ -z "$CONT" ] || [ "$DONE" = 0 ] || ! echo "$MADE" | grep -q -- '-> ok$' || ! echo "$KEPT" | grep -q -- '-> ok$'; then
    VERDICT=FAILED
    BAD=1
  fi
  echo "SAVE TEST two_launches: first run $E1 script errors; second run read its save, ${CONT:-continued no life}, $E2 script errors, finished $DONE -> $VERDICT"
  [ "$BAD" = 0 ] && echo "SAVE TEST everything: -> ok" || echo "SAVE TEST everything: -> FAILED"
  exit $BAD
fi

KEEP="$OUT/save_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
BROKEN=""
KILLED=0
TOTAL=0
put_back() {
  if [ -n "$BROKEN" ]; then
    cp "$KEEP" "$BROKEN"
    BROKEN=""
  fi
}
trap put_back EXIT
trap 'put_back; exit 130' INT TERM

mutant() {   # mutant <file> <sed expression> <test that must fail>
  local f="$1" expr="$2" t="$3" log line
  TOTAL=$((TOTAL + 1))
  log="$OUT/logs/save_mutant_$TOTAL.log"
  cp "$f" "$KEEP"
  BROKEN="$f"
  sed -i -e "$expr" "$f"
  if cmp -s "$f" "$KEEP"; then
    BROKEN=""
    echo "[$t] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  if [ "$t" = launch_made ] || [ "$t" = seed_kept ]; then
    launch_twice "$OUT/logs/save_mutant_${TOTAL}_first.log" "$log"     # only a second launch can notice it
  else
    run "$log"
  fi
  put_back
  cmp -s "$f" "$KEEP" || echo "[$t] NOT PUT BACK: $f"
  line=$(grep -o "SAVE TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/save_mutants.txt"
while IFS='|' read -r file test expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$expr" "$test"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "SAVE TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
