#!/bin/bash
# The balance gate: the balance audit's ten self-played runs, one after another, then the gate over their play logs
# (python3 tools/playlog_report.py --gate; docs/DESIGN.md "The balance gate").
#
#   tools/ci/balance_runs.sh               the ten runs, then the gate (about 35 minutes)
#   tools/ci/balance_runs.sh check <dir>   only the gate, over the play logs (*.jsonl) in that folder
#
# Each run has selfplay_test.sh's command line of one run (speed 5, --at-debug, the bot's own arguments) and a
# wall-clock limit of game seconds/2 + 300. After it, the play log the bot names at its start ("[AT] play log:
# <path>") is copied to <CI_OUT>/balance/<tag>.jsonl, and one line says how the run went: "BALANCE RUN <tag>: exit
# <rc>, <secs> s -> ok|FAILED" (FAILED on a script error, no "done:" line, no play log, a play log not written
# since the run began (every run names the same file: an earlier run's is never kept), or a copy that failed). A tag's
# beginning (nat_, jump_ or heat_) is the run's kind for the gate. Then the gate: one line a limit of
# tools/ci/balance_limits.txt and "BALANCE RUN all: <n> limits, <k> failed -> ok|FAILED". When a run failed,
# a last line "BALANCE RUN runs: <k> of 10 failed -> FAILED" follows. Exits 0 when every run and the gate are ok.
# GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time. Needs the models (branch `models`).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
LIMITS="$ASHROOT/tools/ci/balance_limits.txt"
cd "$ASHROOT" || exit 1

judge() {   # judge <dir>: the gate over the play logs in that folder
  local logs=()
  shopt -s nullglob
  logs=("$1"/*.jsonl)
  shopt -u nullglob
  python3 tools/playlog_report.py --gate "$LIMITS" "${logs[@]}"
}

if [ "${1:-}" = "check" ]; then
  if [ $# -ne 2 ] || [ ! -d "$2" ]; then
    echo "usage: tools/ci/balance_runs.sh [check <dir>]"
    exit 2
  fi
  judge "$2"
  exit $?
fi
if [ $# -gt 0 ]; then
  echo "usage: tools/ci/balance_runs.sh [check <dir>]"
  exit 2
fi

KEEP="$OUT/balance"
mkdir -p "$OUT/logs" "$KEEP"
rm -f "$KEEP"/*.jsonl          # a log of an earlier campaign is not this one's
RUNS=0
FAILS=0
play() {   # play <tag> <seed> <game seconds> [arguments]
  local tag="$1" seed="$2" secs="$3" log rc began took errs done_line playlog verdict=ok
  shift 3
  log="$OUT/logs/balance_$tag.log"
  # every run writes the same test play log: only one written after this mark is this run's own
  touch "$KEEP/.run_began"
  sleep 1
  began=$(date +%s)
  timeout $((secs / 2 + 300)) "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-time="$secs" --at-speed=5 --at-seed="$seed" --at-debug "$@" > "$log" 2>&1
  rc=$?
  took=$(( $(date +%s) - began ))
  errs=$(grep -c 'SCRIPT ERROR' "$log")
  done_line=$(grep -o ' done: .*' "$log" | tail -1)
  playlog=$(grep -m1 -o '\[AT\] play log: .*' "$log" | sed 's/^\[AT\] play log: //')
  if [ -z "$playlog" ] || [ ! -f "$playlog" ]; then
    verdict=FAILED
    echo "   !! no play log to copy (the bot named: ${playlog:-nothing})"
  elif [ ! "$playlog" -nt "$KEEP/.run_began" ]; then
    verdict=FAILED
    echo "   !! the play log $playlog was not written by this run (an earlier run's): not kept"
  elif ! cp "$playlog" "$KEEP/$tag.jsonl"; then
    verdict=FAILED
    rm -f "$KEEP/$tag.jsonl"          # a part copied is not the run's log
    echo "   !! the play log could not be copied to $KEEP/$tag.jsonl"
  fi
  if [ "$errs" != 0 ] || [ -z "$done_line" ]; then
    verdict=FAILED
    grep -A2 'SCRIPT ERROR' "$log" | cut -c1-200 | head -6 | sed 's/^/   !! /'
    [ -n "$done_line" ] || echo "   !! no done: line"
  fi
  RUNS=$((RUNS + 1))
  [ "$verdict" = ok ] || FAILS=$((FAILS + 1))
  echo "BALANCE RUN $tag: exit $rc, $took s -> $verdict"
}

# the balance audit's campaign (docs/reviews_2026-12-10/balance.md, section 0): six natural runs of 900 game
# seconds, three that jump to a deep floor, one hotter
play nat_k201 201 900
play nat_n203 203 900 --at-being=nightfox
play nat_u205 205 900 --at-being=unwritten
play nat_k202 202 900
play nat_n204 204 900 --at-being=nightfox
play nat_u206 206 900 --at-being=unwritten
play jump_k207 207 600 --at-floor=3
play jump_n208 208 600 --at-floor=4 --at-being=nightfox
play jump_u209 209 600 --at-floor=5 --at-being=unwritten
play heat_k210 210 600 --at-heat=2

rm -f "$KEEP/.run_began"
judge "$KEEP"
GATE=$?
if [ "$FAILS" != 0 ]; then
  echo "BALANCE RUN runs: $FAILS of $RUNS failed -> FAILED"
  exit 1
fi
exit $GATE
