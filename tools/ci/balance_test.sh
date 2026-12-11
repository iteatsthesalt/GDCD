#!/bin/bash
# The balance numbers: each rule that src/core/Tune.gd holds is what the game uses (src/core/BalanceRules.gd,
# scene "balancerules"). Forty-nine tests: a foe's health, damage, experience and embers by its floor level
# (Tune.FOE_SCALE), and the Chaos Lord governor (Tune.LORD): at most two lords a floor, no champion or boss lords, a
# lord's strength, a lord born of an elite, the crowning where it kills, old saves merged (two copies of one record
# too), a champion's hoard across cycles, no lord from a death that carried nothing, a lord's room marked and named
# on entering its floor, each lord in a room of its own, and the words of a death that feeds a lord; and the
# Emberbrand (Tune.SWORD): its damage, where a lost one waits, and the weaker Pit Warden for a hero without it (made
# beside the hero, woken after the hero drew it, woken hurt, made with his floor, and the boss bar's line about it
# drawn clear of his statuses); and the rooms' budgets (Tune.ENCOUNTER, Tune.ROLES): every room within its budget,
# at most one brute room on a floor of level 2 or 3, no pack never chosen, a role for every foe, rooms neither empty
# nor past 12 foes at the extremes, and the floor built as Dungeon.plan_rooms plans it; and armour upkeep
# (Tune.UPKEEP): wear scaled back by the floor's level, the forge's spending stirs no Chaos, a new life finds its
# broken pieces at 30%, a rest at a well patches the worst piece (the partner's too) and names it, the well's
# buttons say what they will do, and a toast names each hero's broken piece in the town, in plain words; and deaths
# you can read and Ashen Mercy (Tune.SELF_HARM, Tune.MERCY): a keg or spore cloud the hero's own fire lit by itself
# costs him half and never kills him (nor does its burning ground), every death names what hurt (burns and who laid
# them, the ground, a keg, a spike trap, a Volatile corpse) and the play log says whether a foe was behind each blow
# and whether a death named anything, and a row of deaths on one floor gives the next lives resist and flasks, ends
# on a deeper floor or with the cycle, and is told on the rise screen; and every mark works on everyone
# (Tune.MARKS): what cannot bleed is Fractured, what cannot be poisoned is Withered by the Unwritten's burst, a ghost
# shrugs off both, flesh still bleeds, and the Nightfox's own tune (her health, her roll, the lifesteal star); and
# the wells' champions (Tune.CHAMPION): the Crimson Ascendant's health and damage by his row, and twenty-four duels
# the bot fights against him from 60% health and one flask at level 5, 14 or more won; and twenty-four duels at
# level 1, from 60% health and one flask, against the body of a level-20 life that fell with 2,218 embers, 18 or
# more won (a pit's corpse capped at the fed lord's strength).
#
#   tools/ci/balance_test.sh            one run of the scene "balancerules" (49 tests) as the knight. It is ok when
#                                       Godot exits 0, its log holds no script error and no line with FAILED, and it
#                                       prints "BALANCE TEST all: 49 run, 0 failed -> ok". One line for the run, then
#                                       "BALANCE TEST everything: 1 runs, <k> failed -> ok|FAILED"
#   tools/ci/balance_test.sh mutants    break each rule on purpose, one at a time (the lines of balance_mutants.txt),
#                                       and check that the test meant to notice says FAILED; every file is put back
#                                       afterwards. Ends "BALANCE TEST mutants: <k> of <n> killed -> ok|FAILED"
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
# Needs the models (branch `models`). About a minute and a half (the duels are most of it); the mutants under a
# minute each, a duel's about as long as the whole run.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1
KEEP="$OUT/balance_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
. "$HERE/mutant_guard.sh"
guard_recover || exit 1      # a mutant that a run killed outright left in src/ is put back before anything runs

if [ "${1:-}" != "mutants" ]; then
  RUNS=0
  FAILS=0
  scene() {   # scene <scene> <game seconds> <being> <the summary line that must be there>
    local sc="$1" secs="$2" being="$3" want="$4" log rc errs fails verdict
    log="$OUT/logs/balance_${sc}_$being.log"
    timeout $((secs + 180)) "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene="$sc" --at-time="$secs" \
      --at-speed=5 --at-seed=77 --at-being="$being" > "$log" 2>&1
    rc=$?
    errs=$(grep -c 'SCRIPT ERROR' "$log")
    fails=$(grep -c 'FAILED' "$log")
    RUNS=$((RUNS + 1))
    verdict=ok
    if [ "$rc" != 0 ] || [ "$errs" != 0 ] || [ "$fails" != 0 ] || ! grep -q -F "$want" "$log"; then
      verdict=FAILED
      FAILS=$((FAILS + 1))
    fi
    grep -o 'BALANCE TEST .*FAILED.*' "$log" | cut -c1-300 | head -6 | sed 's/^/   !! /'
    echo "BALANCE TEST $sc as $being: exit=$rc script_errors=$errs failed_lines=$fails, \"$want\"" \
      "$(grep -q -F "$want" "$log" && echo printed || echo 'not printed') -> $verdict"
  }
  scene balancerules 900 knight 'BALANCE TEST all: 49 run, 0 failed -> ok'
  VERDICT=FAILED
  [ "$FAILS" = 0 ] && [ "$RUNS" = 1 ] && VERDICT=ok
  echo "BALANCE TEST everything: $RUNS runs, $FAILS failed -> $VERDICT"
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
  log="$OUT/logs/balance_mutant_$TOTAL.log"
  if ! guard_break "$f" "$expr"; then
    echo "[$judged] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  # $extra unquoted on purpose: it is zero or more arguments; a later --at-time= wins over the first
  # shellcheck disable=SC2086
  timeout 400 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene="$sc" --at-time=200 --at-speed=5 \
    --at-seed=77 --at-being=knight --at-only="$only" $extra > "$log" 2>&1
  guard_put_back
  cmp -s "$f" "$KEEP" || echo "[$judged] NOT PUT BACK: $f"
  line=$(grep -o "BALANCE TEST $judged: .*" "$log" | tail -1)
  if echo "$line" | grep -q -e '-> FAILED'; then
    KILLED=$((KILLED + 1))
    echo "[$judged] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$judged] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$judged] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/balance_mutants.txt"
# the expression is the last field because it may hold a "|": read gives it the rest of the line
while IFS='|' read -r file sc test extra expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$sc" "$test" "$extra" "$expr"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "BALANCE TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
