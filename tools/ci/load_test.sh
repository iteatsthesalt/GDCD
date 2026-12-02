#!/bin/bash
# Loading: once a place is on screen, nothing that happens there reads a model from disk (the game stands
# still while it does, and in the middle of play that is a hitch).
#
#   tools/ci/load_test.sh            the self-tests of src/core/LoadRules.gd (scene "loadrules"), then every
#                                    floor self-played once, the Dive and the two-hero mode: each run ends
#                                    with a "LOAD TEST play" line counting the models read in play (0 = ok)
#   tools/ci/load_test.sh quick      the self-tests only (about a minute)
#   tools/ci/load_test.sh mutants    break each rule on purpose, one at a time, and check that the test meant
#                                    to notice says FAILED; every file is put back afterwards
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>: the scene, without a window
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=loadrules --at-time=600 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

BAD=0
PLAYS=0
play() {   # play <name> <args...>: one self-played run; its own "LOAD TEST play" line is the verdict
  local name="$1" log line errs
  shift
  log="$OUT/logs/load_play_$name.log"
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=300 --at-speed=5 "$@" > "$log" 2>&1
  errs=$(grep -c 'SCRIPT ERROR' "$log")
  line=$(grep -o 'LOAD TEST play: .*' "$log" | tail -1)
  PLAYS=$((PLAYS + 1))
  echo "$name: ${line:-no LOAD TEST play line} ($errs script errors)"
  echo "$line" | grep -q -e '-> ok$' || BAD=1
  [ "$errs" = 0 ] || BAD=1
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/loadrules.log"
  run "$LOG"
  RC=$?
  ERRS=$(grep -c 'SCRIPT ERROR' "$LOG")
  echo "exit=$RC script_errors=$ERRS log=$LOG"
  grep -o 'LOAD TEST .*' "$LOG"
  grep -q 'LOAD TEST all: .* -> ok' "$LOG" || BAD=1
  [ "$ERRS" = 0 ] || BAD=1
  if [ "${1:-}" != "quick" ]; then
    play floor0 --at-seed=811 --at-god --at-floor=0 --at-being=knight
    play floor1 --at-seed=812 --at-god --at-floor=1 --at-being=nightfox
    play floor2 --at-seed=813 --at-god --at-floor=2 --at-being=unwritten
    play floor3 --at-seed=814 --at-god --at-floor=3 --at-being=knight
    play floor4 --at-seed=815 --at-god --at-floor=4 --at-being=nightfox
    play floor5 --at-seed=816 --at-god --at-floor=5 --at-being=unwritten
    play dive --at-seed=817 --at-dive
    play two_heroes --at-seed=818 --at-chaos --at-god
    [ "$BAD" = 0 ] && V=ok || V=FAILED
    echo "LOAD TEST plays: $PLAYS self-played runs -> $V"
  fi
  [ "$BAD" = 0 ] && echo "LOAD TEST everything: -> ok" || echo "LOAD TEST everything: -> FAILED"
  exit $BAD
fi

KEEP="$OUT/load_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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
  log="$OUT/logs/load_mutant_$TOTAL.log"
  cp "$f" "$KEEP"
  BROKEN="$f"
  sed -i -e "$expr" "$f"
  if cmp -s "$f" "$KEEP"; then
    BROKEN=""
    echo "[$t] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  if [ "$t" = play ]; then
    # the first floor: nothing there is built with a skeleton, so the bot's own test skeleton has to be read
    timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time=150 --at-speed=5 --at-seed=811 --at-god --at-floor=0 > "$log" 2>&1
  else
    run "$log"
  fi
  put_back
  cmp -s "$f" "$KEEP" || echo "[$t] NOT PUT BACK: $f"
  line=$(grep -o "LOAD TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/load_mutants.txt"
while IFS='|' read -r file test expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$expr" "$test"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "LOAD TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
