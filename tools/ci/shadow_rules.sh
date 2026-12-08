#!/bin/bash
# What casts shadows at each graphics setting: the self-tests of src/core/ShadowRules.gd, run without a window.
#
#   tools/ci/shadow_rules.sh            run the tests; exits 0 when "SHADOW TEST all" says ok and the run had no
#                                       script error
#   tools/ci/shadow_rules.sh mutants    break each rule on purpose, one at a time, and check that the test
#                                       meant to notice says FAILED; every file is put back afterwards
#
# GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>
  timeout 600 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=shadowrules --at-time=300 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/shadowrules.log"
  run "$LOG"
  CODE=$?
  ERRORS=$(grep -c 'SCRIPT ERROR' "$LOG")
  echo "exit=$CODE script_errors=$ERRORS log=$LOG"
  grep -o 'SHADOW TEST .*' "$LOG"
  # a script error stops only the function it happened in: the rest may still say ok, the run does not
  [ "$ERRORS" = 0 ] || exit 1
  grep -q 'SHADOW TEST all: .* -> ok' "$LOG"
  exit $?
fi

KEEP="$OUT/shadow_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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
  log="$OUT/logs/shadow_mutant_$TOTAL.log"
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
  line=$(grep -o "SHADOW TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | grep -o '([^()]*) -> FAILED$')"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

# the plans and the lamp kinds
mutant src/world/Level.gd 's/"sun_passes": 0, \(.*\)"lantern": "off"/"sun_passes": 0, \1"lantern": "dual"/' plans
# High with the lantern dark: every light still follows the plan, so only the plan itself can notice
mutant src/world/Level.gd 's/^\treturn {"sun_passes": 2, \(.*\)"lantern": "dual", "lamps": "dual"}$/\treturn {"sun_passes": 2, \1"lantern": "off", "lamps": "dual"}/' plans
# High's sun shadow cut to 16 m (still twice its first pass): the lights follow the plan, so again only the plan
# can notice
mutant src/world/Level.gd 's/^\treturn {"sun_passes": 2, "sun_reach": 30\.0, \("sun_near": 8\.0, "lantern": "dual", "lamps": "dual"}\)$/\treturn {"sun_passes": 2, "sun_reach": 16.0, \1/' plans
# a rule that stops with an error prints no line: the suite must not say ok without it
mutant src/core/ShadowRules.gd 's/^\tvar level: Level = bot\.main\.level$/\tvar level: Level = null/' all
mutant src/world/Level.gd 's/^\tlight\.shadow_enabled = kind != "off"$/\tlight.shadow_enabled = true/' kinds
# the sun
mutant src/world/Level.gd 's/^\tsun\.shadow_enabled = .*$/\tsun.shadow_enabled = true/' town_low
mutant src/world/Level.gd 's/^\tsun\.directional_shadow_max_distance = .*$/\tsun.directional_shadow_max_distance = 60.0/' town_medium
mutant src/world/Level.gd 's/if int(plan\["sun_passes"\]) >= 4 else/if int(plan["sun_passes"]) >= 2 else/' floor_high
mutant src/world/Level.gd 's/^\tfill\.shadow_enabled = false$/\tfill.shadow_enabled = true/' floor_low
# the sun's first pass: planned in front of the hero, or left at the engine's own split (3 m)
mutant src/world/Level.gd 's/"sun_near": 8\.0/"sun_near": 2.0/g' hero_pass
mutant src/world/Level.gd '/^\tsun\.directional_shadow_split_1 = /d' hero_pass
# a floor's shaft of light made to cast
mutant src/world/Dungeon.gd 's/^\tshaft\.shadow_enabled = false$/\tshaft.shadow_enabled = true/' floor_low
# the lantern
mutant src/actors/Hero.gd 's/^\tLevel\.apply_omni_shadow(lantern, .*$/\tLevel.apply_omni_shadow(lantern, "dual")/' floor_medium
# the lamps: one that did not ask must not cast, in the town or on a floor
mutant src/world/Hub.gd 's/\["lamps"\]) if shadows else "off")$/["lamps"]))/' town_high
mutant src/world/Hub.gd 's/^\t\t_lamp(tower, \(.*\), true)$/\t\t_lamp(tower, \1, false)/' town_grown_high
mutant src/world/Level.gd 's/^\tapply_omni_shadow(l, \(.*\)\["lamps"\]) if shadows else "off")$/\tapply_omni_shadow(l, \1["lamps"]))/' floor_high

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && VERDICT=ok
echo "SHADOW TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
