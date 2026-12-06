#!/bin/bash
# The saved world: what is written comes back, a save that cannot be read is never overwritten, the save
# before it is restored, a save left whole in .tmp by a write that did not finish is found, a write that
# fails is tried again, and a game started a second time plays on.
#
#   tools/ci/save_test.sh            the self-tests of src/core/SaveRules.gd (scene "saverules"), then the
#                                    game is started twice in a row: the second start reads the first one's
#                                    save and continues its life, without a script error
#   tools/ci/save_test.sh mutants    break each rule on purpose, one at a time, and check that the test meant
#                                    to notice says FAILED; every file is put back afterwards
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
  # twice in a row: a mortal life first (it leaves the Memorial something), then the game again from its save
  A="$OUT/logs/save_launch_1.log"
  B="$OUT/logs/save_launch_2.log"
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=200 --at-speed=5 --at-seed=91 --at-god > "$A" 2>&1
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=200 --at-speed=5 --at-seed=92 --at-god --at-keep-save > "$B" 2>&1
  E1=$(grep -c 'SCRIPT ERROR' "$A")
  E2=$(grep -c 'SCRIPT ERROR' "$B")
  CONT=$(grep -o 'continued a saved life: .*' "$B" | head -1)
  DONE=$(grep -c ' done: ' "$B")
  VERDICT=ok
  if [ "$E1" != 0 ] || [ "$E2" != 0 ] || [ -z "$CONT" ] || [ "$DONE" = 0 ]; then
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
  run "$log"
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
