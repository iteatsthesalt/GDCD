#!/bin/bash
# The Knight's body: the self-tests of src/core/KnightRules.gd, run without a window. He is one of the owner's
# own knights, in plate of his own, carrying the owner's sword and shield (see GearRig.gd).
#
#   tools/ci/knight_test.sh            run the tests; exits 0 when "KNIGHT TEST all" says ok and no script erred
#   tools/ci/knight_test.sh mutants    break each rule on purpose, one at a time, and check that the test
#                                      meant to notice says FAILED; every file is put back afterwards
#
# GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time. Needs the models (branch `models`).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>
  timeout 600 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=knightrules --at-time=300 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/knightrules.log"
  run "$LOG"
  RC=$?
  ERRORS=$(grep -c 'SCRIPT ERROR' "$LOG")
  echo "exit=$RC script_errors=$ERRORS log=$LOG"
  grep -o 'KNIGHT TEST .*' "$LOG"
  [ "$ERRORS" = 0 ] && grep -q 'KNIGHT TEST all: 7 run, 0 failed -> ok' "$LOG"
  exit $?
fi

if ! git -C "$ASHROOT" diff --quiet -- src; then
  echo "src/ has changes that are not committed: a mutant left behind by a run that was killed? Not starting."
  exit 1
fi
KEEP="$OUT/knight_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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
  log="$OUT/logs/knight_mutant_$TOTAL.log"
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
  line=$(grep -o "KNIGHT TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

# which model he is: the foe's copy of the same knight has no player clips
mutant src/autoload/G.gd 's/"model": "user_claude_hero", "height": 1.85,/"model": "user_claude_knight", "height": 1.85,/' body
# how tall he stands: without the being's height he is the 1.70 m he was rigged at
mutant src/actors/Hero.gd 's/^\tset_model(Assets\.character(info\["model"\], float(info\.get("height", -1\.0))))$/\tset_model(Assets.character(info["model"]))/' hero
# his plate is his own: the set's rows are for the stand, not for his body
mutant src/actors/GearRig.gd 's/^\t\t\t\tfor row in fits(being):$/\t\t\t\tfor row in stand_rows(being):/' plate
# what he carries: the shield, and the blade's own two points for the ribbon
mutant src/actors/GearRig.gd 's/^\t\telif slot == "shield" and _shield == null:$/\t\telif slot == "shield" and false:/' arms
mutant src/actors/GearRig.gd 's/^\t\t\tif _blade != null and row\.has("blade"):$/\t\t\tif false:/' arms
# a cut part is the half its row names: his sword and his shield are the two halves of the owner's one model
mutant src/actors/GearRig.gd 's/var above := String(cut\.get("keep", "above")) == "above"/var above := true/' arms
# the Armourer's stand shows the set although he does not wear it as models
mutant src/actors/GearRig.gd 's/^\treturn _stands\.get(being_id, worn)$/\treturn worn/' stand
# no kind names a model that is gone: the corpse's body was the old knight's
mutant src/actors/Enemy.gd 's/"corpse": {"name": "Reanimated Corpse", "model": "user_claude_hero",/"corpse": {"name": "Reanimated Corpse", "model": "knight_body",/' named
# a being's portrait is named after its model
mutant src/autoload/G.gd 's/"kind": "Beast", "model": "nightfox",/"kind": "Beast", "model": "user_gearblade",/' portrait

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && VERDICT=ok
echo "KNIGHT TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
