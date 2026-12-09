#!/bin/bash
# The effects: every effect of the library played once and counted, their rules on a hero and on the hooks of
# a fight, the town's weather and the Effects Lab.
#
#   tools/ci/fx_test.sh    six runs: the scene "fxcensus"; "fxrules" as the knight in full, and as the nightfox
#                          and the unwritten with --at-only=hero,hooks; "fxweather"; "fxlab". A run is ok when
#                          Godot exits 0 and its log holds no script error and no line with FAILED; the census
#                          must also print its "FX TEST census" line ending "-> ok". One line a run
#                          ("FX TEST run <name>: ... -> ok|FAILED"), then
#                          "FX TEST everything: 6 runs, <k> failed -> ok|FAILED"
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
# Needs the models (branch `models`). About a minute.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

RUNS=0
FAILS=0
run() {   # run <name> <scene> <game seconds> [arguments]
  local name="$1" sc="$2" secs="$3" log rc errs fails census="" verdict=ok
  shift 3
  log="$OUT/logs/fx_$name.log"
  timeout $((secs + 180)) "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene="$sc" --at-time="$secs" --at-speed=5 --at-seed=77 "$@" > "$log" 2>&1
  rc=$?
  errs=$(grep -c 'SCRIPT ERROR' "$log")
  fails=$(grep -c 'FAILED' "$log")
  RUNS=$((RUNS + 1))
  [ "$rc" = 0 ] && [ "$errs" = 0 ] && [ "$fails" = 0 ] || verdict=FAILED
  if [ "$sc" = fxcensus ]; then
    census=$(grep -o 'FX TEST census: .*' "$log" | tail -1)
    echo "   ${census:-no FX TEST census line}" | cut -c1-300
    echo "$census" | grep -q -e '-> ok$' || verdict=FAILED
  fi
  [ "$verdict" = ok ] || FAILS=$((FAILS + 1))
  grep 'FAILED' "$log" | cut -c1-300 | head -6 | sed 's/^/   !! /'
  grep -A2 'SCRIPT ERROR' "$log" | cut -c1-200 | head -6 | sed 's/^/   !! /'
  echo "FX TEST run $name: $sc $* exit=$rc script_errors=$errs failed_lines=$fails -> $verdict"
}

run census fxcensus 400
run rules_knight fxrules 900
run rules_nightfox fxrules 500 --at-being=nightfox --at-only=hero,hooks
run rules_unwritten fxrules 500 --at-being=unwritten --at-only=hero,hooks
run weather fxweather 400
run lab fxlab 300

VERDICT=FAILED
[ "$FAILS" = 0 ] && [ "$RUNS" = 6 ] && VERDICT=ok
echo "FX TEST everything: $RUNS runs, $FAILS failed -> $VERDICT"
[ "$VERDICT" = ok ]
