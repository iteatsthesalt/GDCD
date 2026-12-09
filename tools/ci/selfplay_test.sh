#!/bin/bash
# The game played by its own bot, the whole of it: eight self-played runs, one after another, over the floors,
# the Dive, the two-hero mode, a hotter game and each of the three beings.
#
#   tools/ci/selfplay_test.sh                              the eight runs (about 7 minutes)
#   tools/ci/selfplay_test.sh <seed> <seconds> [arguments]  one run: that seed, that many game seconds, and the
#                                                          arguments of the bot (say --at-god --at-floor=3)
#
# Every run is played at speed 5 with --at-debug. A run is ok when Godot exits 0, its log holds no script error,
# no "ANIM CHECK FAILED", no other line with FAILED or "button not found", and its "done:" line is there. One
# line a run, "SELFPLAY TEST seed <n>: ... -> ok|FAILED", then "SELFPLAY TEST all: <n> run, <k> failed ->
# ok|FAILED". Exits 0 when every run is ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a
# time. Needs the models (branch `models`).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

RUNS=0
FAILS=0
play() {   # play <seed> <game seconds> [arguments]
  local seed="$1" secs="$2" log rc errs anim other done_line verdict=ok
  shift 2
  log="$OUT/logs/selfplay_$seed.log"
  timeout $((secs / 5 + 180)) "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time="$secs" --at-speed=5 --at-seed="$seed" --at-debug "$@" > "$log" 2>&1
  rc=$?
  errs=$(grep -c 'SCRIPT ERROR' "$log")
  anim=$(grep -c 'ANIM CHECK FAILED' "$log")
  other=$(grep -v 'ANIM CHECK FAILED' "$log" | grep -c -e 'FAILED' -e 'button not found')
  done_line=$(grep -o ' done: .*' "$log" | tail -1 | cut -c2-)
  RUNS=$((RUNS + 1))
  if [ "$rc" != 0 ] || [ "$errs" != 0 ] || [ "$anim" != 0 ] || [ "$other" != 0 ] || [ -z "$done_line" ]; then
    verdict=FAILED
    FAILS=$((FAILS + 1))
    grep -e 'FAILED' -e 'button not found' "$log" | cut -c1-300 | head -6 | sed 's/^/   !! /'
    grep -A2 'SCRIPT ERROR' "$log" | cut -c1-200 | head -6 | sed 's/^/   !! /'
  fi
  echo "SELFPLAY TEST seed $seed: $secs s $* exit=$rc script_errors=$errs anim_failures=$anim other_failures=$other ${done_line:-no done: line} -> $verdict"
}

if [ $# -gt 0 ]; then
  if [ $# -lt 2 ]; then
    echo "usage: tools/ci/selfplay_test.sh [<seed> <seconds> [arguments]]"
    exit 2
  fi
  play "$@"
else
  play 71 240
  play 72 200 --at-chaos
  play 73 150 --at-dive
  play 75 260 --at-floor=5 --at-god
  play 76 240 --at-floor=3 --at-god --at-being=nightfox
  play 77 200 --at-being=unwritten --at-heat=2
  play 85 320 --at-floor=3 --at-god
  play 86 200 --at-floor=2 --at-god --at-chaos
fi

VERDICT=FAILED
[ "$FAILS" = 0 ] && [ "$RUNS" -gt 0 ] && VERDICT=ok
echo "SELFPLAY TEST all: $RUNS run, $FAILS failed -> $VERDICT"
[ "$VERDICT" = ok ]
