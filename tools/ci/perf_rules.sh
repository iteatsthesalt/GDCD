#!/bin/bash
# The load probe's own rules: the six self-tests of src/core/PerfProbe.gd (scene "perfrules"), run without a
# window. They are being, models, arrival, fps_views, phase and hint; "PERF TEST rules" is their summary.
#
#   tools/ci/perf_rules.sh            run the scene once; prints its PERF TEST lines, then
#                                     "PERF TEST everything: -> ok|FAILED". Exits 0 only when "PERF TEST rules"
#                                     says ok, the log holds no script error and no line of the engine about
#                                     something leaked or still in use at exit, and Godot's own exit status is 0
#   tools/ci/perf_rules.sh mutants    break each rule on purpose, one at a time (the lines of perf_rules_mutants.txt),
#                                     and check that the test meant to notice says FAILED; every file is put back
#                                     afterwards. Ends "PERF TEST mutants: <k> of <n> killed -> ok|FAILED"
#
# The scene needs no renderer and takes well under a minute. GODOT names the Godot 4.7.2 binary (default: godot).
# One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>: the scene, without a window
  timeout 600 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=perfrules --at-time=300 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/perfrules.log"
  run "$LOG"
  RC=$?
  ERRS=$(grep -a -c 'SCRIPT ERROR' "$LOG")
  # the engine's words when something was not freed as the game left
  LEFT=$(grep -a -c -e 'leaked at exit' -e 'still in use at exit' "$LOG")
  echo "exit=$RC script_errors=$ERRS left_at_exit=$LEFT log=$LOG"
  grep -a -o 'PERF TEST .*' "$LOG"
  BAD=0
  # the summary says ok only when all six gave their line, each ok
  grep -a -q 'PERF TEST rules: 6 of 6 run, 0 failed -> ok$' "$LOG" || BAD=1
  # a script error stops only the function it happened in: the rest may still say ok, the run does not
  [ "$ERRS" = 0 ] || BAD=1
  [ "$LEFT" = 0 ] || BAD=1
  [ "$RC" = 0 ] || BAD=1
  [ "$BAD" = 0 ] && echo "PERF TEST everything: -> ok" || echo "PERF TEST everything: -> FAILED"
  exit $BAD
fi

KEEP="$OUT/perf_rules_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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
  log="$OUT/logs/perf_rules_mutant_$TOTAL.log"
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
  line=$(grep -a -o "PERF TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -a -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/perf_rules_mutants.txt"
while IFS='|' read -r file test expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$expr" "$test"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "PERF TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
