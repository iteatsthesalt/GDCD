#!/bin/bash
# The hero's damage taken, in its order: Sundered and the shatter of ice first, then the ward, then the armour on
# what got past it, then the safety nets (a blow that "never kills you", the Kindled Heart once per life); and a
# keg that does not burn through a dodge. Then bosses, time and the screen: a boss's death holds its slow motion
# (through a heavy killing blow's finisher too), its killing blow changes no phase while damage over time does, Leave to title wins over a fall through the
# sinkhole, and the last hero's death takes its screen effects with it. Then pits: a pit's corpse writes what it
# drains from you into the pit's record and is never stronger than a Chaos Lord fed to its cap, a hero held over a pit (frozen, stunned, frightened) falls, and the fall
# stops out of sight. Then the Chaos party: its lead stays through a swap, a partner that has ended stays ended, a
# partner woken takes the lead's Chaos and Luck and not the next life's, an old save gets the old pair; and the
# bot's pose check waits for a place to be built; and a menu that pauses the game stops the world under it.
#
#   tools/ci/fight_test.sh            one run of the scene "fightrules" (24 tests) as the knight. It is ok when Godot
#                                     exits 0, its log holds no script error and no line with FAILED, and it prints
#                                     "FIGHT TEST all: 24 run, 0 failed -> ok". One line for the run, then
#                                     "FIGHT TEST everything: 1 runs, <k> failed -> ok|FAILED"
#   tools/ci/fight_test.sh mutants    break each rule on purpose, one at a time (the lines of fight_mutants.txt),
#                                     and check that the test meant to notice says FAILED; every file is put back
#                                     afterwards. Ends "FIGHT TEST mutants: <k> of <n> killed -> ok|FAILED"
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
# Needs the models (branch `models`). About 2 minutes; the mutants about 6.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1
KEEP="$OUT/fight_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
. "$HERE/mutant_guard.sh"
guard_recover || exit 1      # a mutant that a run killed outright left in src/ is put back before anything runs

if [ "${1:-}" != "mutants" ]; then
  RUNS=0
  FAILS=0
  scene() {   # scene <scene> <game seconds> <being> <the summary line that must be there>
    local sc="$1" secs="$2" being="$3" want="$4" log rc errs fails verdict
    log="$OUT/logs/fight_${sc}_$being.log"
    timeout $((secs + 180)) "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene="$sc" --at-time="$secs" --at-speed=5 --at-seed=77 --at-being="$being" > "$log" 2>&1
    rc=$?
    errs=$(grep -c 'SCRIPT ERROR' "$log")
    fails=$(grep -c 'FAILED' "$log")
    RUNS=$((RUNS + 1))
    verdict=ok
    if [ "$rc" != 0 ] || [ "$errs" != 0 ] || [ "$fails" != 0 ] || ! grep -q -F "$want" "$log"; then
      verdict=FAILED
      FAILS=$((FAILS + 1))
    fi
    grep -o 'FIGHT TEST .*FAILED.*' "$log" | cut -c1-300 | head -6 | sed 's/^/   !! /'
    echo "FIGHT TEST $sc as $being: exit=$rc script_errors=$errs failed_lines=$fails, \"$want\" $(grep -q -F "$want" "$log" && echo printed || echo 'not printed') -> $verdict"
  }
  scene fightrules 600 knight 'FIGHT TEST all: 24 run, 0 failed -> ok'
  VERDICT=FAILED
  [ "$FAILS" = 0 ] && [ "$RUNS" = 1 ] && VERDICT=ok
  echo "FIGHT TEST everything: $RUNS runs, $FAILS failed -> $VERDICT"
  [ "$VERDICT" = ok ]
  exit $?
fi

KILLED=0
TOTAL=0
trap guard_put_back EXIT
trap 'guard_put_back; exit 130' INT TERM

# mutant <file> <scene> <test> <extra arguments> <sed expression>. The test "only:judged" runs only the test
# "only" and judges the line of "judged".
mutant() {
  local f="$1" sc="$2" t="$3" extra="$4" expr="$5" only judged log line
  only="${t%%:*}"
  judged="${t##*:}"
  TOTAL=$((TOTAL + 1))
  log="$OUT/logs/fight_mutant_$TOTAL.log"
  if ! guard_break "$f" "$expr"; then
    echo "[$judged] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  # $extra unquoted on purpose: it is zero or more arguments; a later --at-time= wins over the first
  # shellcheck disable=SC2086
  timeout 400 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene="$sc" --at-time=200 --at-speed=5 --at-seed=77 --at-being=knight --at-only="$only" $extra > "$log" 2>&1
  guard_put_back
  cmp -s "$f" "$KEEP" || echo "[$judged] NOT PUT BACK: $f"
  line=$(grep -o "FIGHT TEST $judged: .*" "$log" | tail -1)
  if echo "$line" | grep -q -e '-> FAILED'; then
    KILLED=$((KILLED + 1))
    echo "[$judged] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$judged] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$judged] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/fight_mutants.txt"
# the expression is the last field because it may hold a "|": read gives it the rest of the line
while IFS='|' read -r file sc test extra expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$sc" "$test" "$extra" "$expr"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "FIGHT TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
