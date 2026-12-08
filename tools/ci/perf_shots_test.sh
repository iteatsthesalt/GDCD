#!/bin/bash
# The load probe's runner, tools/ci/perf_shots.sh, on its own: what it refuses, how it names its logs, and how it
# reads the probe's logs. No Godot: every case works on logs this script writes itself.
#
#   tools/ci/perf_shots_test.sh
#
# Prints one "PERFSHOTS TEST <case>: ... -> ok|FAILED" line a case, then
# "PERFSHOTS TEST all: <n> run, <k> failed -> ok|FAILED", and exits 0 when that says ok. The cases:
#   quality_word     a quality that is not 0, 1 or 2 ("High") starts no run, writes no log and says FAILED
#   seed_word        a seed that is not a whole number ("twelve") starts no run, writes no log and says FAILED
#   heaviest_picks   over three logs of two places, each place's line names its largest triangle count and video
#                    memory and the log each came from
#   heaviest_over    a log with a place over the triangle cap: the verdict is FAILED, exit 1
#   seed_in_name     the log a run at seed 12 would write has "_seed12" in its name; at seed 11 it has none
#   compare_equal    "compare" on two logs whose fields are equal: ok, exit 0
#   compare_differs  "compare" on two logs whose draws differ: FAILED, the field named, exit 1
#
# The runner is given a GODOT that is not Godot (/bin/false) and a CI_OUT in a scratch folder, so that nothing it
# does can start a probe run or write into the project's logs. Needs bash and the tools the runner itself uses.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNNER="$HERE/perf_shots.sh"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/perf_shots_test.XXXXXX")" || exit 1
trap 'rm -rf "$SCRATCH"' EXIT
export GODOT=/bin/false
export CI_OUT="$SCRATCH/ci"
RUN=0
FAILED=0

case_line() {   # case_line <name> <0 when good> <what was seen>
  RUN=$((RUN + 1))
  if [ "$2" = 0 ]; then
    echo "PERFSHOTS TEST $1: $3 -> ok"
  else
    FAILED=$((FAILED + 1))
    echo "PERFSHOTS TEST $1: $3 -> FAILED"
  fi
}

# probe_log <file> <prefix> <place:triangles:MB>...: a made-up log of the probe, each line behind the bot's prefix
# as in a real log; the triangles split into view and shadow, the caps those of the probe today
probe_log() {
  local file="$1" prefix="$2"
  shift 2
  {
    echo "$prefix PERF setup: made up for tools/ci/perf_shots_test.sh"
    local entry place tris mb
    for entry in "$@"; do
      IFS=: read -r place tris mb <<< "$entry"
      echo "$prefix PERF $place q=2 view=$((tris / 4)) shadow=$((tris - tris / 4)) draws=100 vmem=$mb tex=500 fps=0.3 worst_ms=3000"
      echo "$prefix PERF TEST $place: $tris triangles (cap 19000000), $mb MB (cap 2048), fps not judged -> ok"
    done
    echo "$prefix PERF TEST models: 0 placeholders, 0 models that could not be read -> ok"
  } > "$file"
}

# quality_word: today a word is passed to Godot unread, and Godot runs at Low under the gate's line
OUT_Q="$(bash "$RUNNER" High 2>&1)"
CODE=$?
LAST="$(printf '%s\n' "$OUT_Q" | tail -n 1)"
LOGS="$(find "$CI_OUT" -name '*.log' 2>/dev/null | wc -l)"
GOOD=1
[ "$LAST" = "PERF TEST all: quality 'High' is not 0, 1 or 2 -> FAILED" ] && [ "$CODE" = 1 ] && [ "$LOGS" = 0 ] && GOOD=0
case_line quality_word $GOOD "perf_shots.sh High: exit $CODE, $LOGS logs written, last line '$LAST'"

# seed_word: a seed that is a word would reach Godot as a seed nobody asked for, under a log named after the word
OUT_S="$(bash "$RUNNER" 2 6 "" "" twelve 2>&1)"
CODE=$?
LAST="$(printf '%s\n' "$OUT_S" | tail -n 1)"
LOGS="$(find "$CI_OUT" -name '*.log' 2>/dev/null | wc -l)"
GOOD=1
[ "$LAST" = "PERF TEST all: seed 'twelve' is not a whole number -> FAILED" ] && [ "$CODE" = 1 ] && [ "$LOGS" = 0 ] && GOOD=0
case_line seed_word $GOOD "perf_shots.sh 2 6 \"\" \"\" twelve: exit $CODE, $LOGS logs written, last line '$LAST'"

# heaviest_picks: three logs of the town and the mines; the largest town count is in b, the largest town memory in
# c, the largest mines count and memory both in a
mkdir -p "$SCRATCH/logs"
A="$SCRATCH/logs/a.log"
B="$SCRATCH/logs/b.log"
C="$SCRATCH/logs/c.log"
probe_log "$A" "[AT]    7.1" town:17000000:1200 mines:15800000:1300
probe_log "$B" "[AT]    7.2" town:17400000:1250 mines:15000000:1100
probe_log "$C" "[AT]    7.3" town:16000000:1500 mines:12000000:1000
OUT_H="$(bash "$RUNNER" heaviest "$A" "$B" "$C" 2>&1)"
CODE=$?
TOWN="$(printf '%s\n' "$OUT_H" | grep -E '^ +town:')"
MINES="$(printf '%s\n' "$OUT_H" | grep -E '^ +mines:')"
LAST="$(printf '%s\n' "$OUT_H" | tail -n 1)"
GOOD=1
if [[ "$TOWN" == *"17400000 triangles"*"in $B"*"1500 MB"*"in $C"* ]] \
  && [[ "$MINES" == *"15800000 triangles"*"in $A"*"1300 MB"*"in $A"* ]] \
  && [ "$LAST" = "PERF TEST heaviest: 2 places in 3 logs, 0 over budget -> ok" ] && [ "$CODE" = 0 ]; then
  GOOD=0
fi
case_line heaviest_picks $GOOD "exit $CODE; town '${TOWN# }'; mines '${MINES# }'; last line '$LAST'"

# heaviest_over: one place over the triangle cap
D="$SCRATCH/logs/d.log"
probe_log "$D" "[AT]    7.4" town:19000001:1200 mines:15000000:1100
OUT_O="$(bash "$RUNNER" heaviest "$D" 2>&1)"
CODE=$?
LAST="$(printf '%s\n' "$OUT_O" | tail -n 1)"
GOOD=1
[ "$LAST" = "PERF TEST heaviest: 2 places in 1 logs, 1 over budget -> FAILED" ] && [ "$CODE" = 1 ] && GOOD=0
case_line heaviest_over $GOOD "the town at 19000001 triangles: exit $CODE, last line '$LAST'"

# seed_in_name: the runner names the log, and starts nothing
N12="$(bash "$RUNNER" logname 2 "" "" 12 2>&1)"
C12=$?
N11="$(bash "$RUNNER" logname 2 "" "" 11 2>&1)"
C11=$?
LOGS="$(find "$CI_OUT" -name '*.log' 2>/dev/null | wc -l)"
GOOD=1
if [ "$C12" = 0 ] && [ "$C11" = 0 ] && [ "$LOGS" = 0 ] && [[ "$N12" == */perf_q2_seed12.log ]] \
  && [[ "$N11" == */perf_q2.log ]]; then
  GOOD=0
fi
case_line seed_in_name $GOOD "seed 12: '$N12'; seed 11: '$N11'; $LOGS logs written"

# compare_equal and compare_differs: they pin what the mode does today
E1="$SCRATCH/logs/e1.log"
E2="$SCRATCH/logs/e2.log"
E3="$SCRATCH/logs/e3.log"
probe_log "$E1" "[AT]    7.1" town:17000000:1200 mines:15800000:1300
probe_log "$E2" "[AT]    9.9" town:17000000:1200 mines:15800000:1300
sed 's/\(PERF mines q=2 .*\)draws=100/\1draws=101/' "$E2" > "$E3"
OUT_E="$(bash "$RUNNER" compare "$E1" "$E2" view shadow draws vmem tex 2>&1)"
CODE=$?
LAST="$(printf '%s\n' "$OUT_E" | tail -n 1)"
GOOD=1
[[ "$LAST" == "PERF TEST compare: "*"places in both: town, mines; differences: 0 -> ok" ]] && [ "$CODE" = 0 ] && GOOD=0
case_line compare_equal $GOOD "two logs with the same fields: exit $CODE, last line '$LAST'"

OUT_D="$(bash "$RUNNER" compare "$E1" "$E3" view shadow draws vmem tex 2>&1)"
CODE=$?
LAST="$(printf '%s\n' "$OUT_D" | tail -n 1)"
NAMED="$(printf '%s\n' "$OUT_D" | grep -c -E '^  mines draws: 100 in .*, 101 in ')"
GOOD=1
[[ "$LAST" == "PERF TEST compare: "*"differences: 1 -> FAILED" ]] && [ "$CODE" = 1 ] && [ "$NAMED" = 1 ] && GOOD=0
case_line compare_differs $GOOD "the mines' draws 100 against 101: exit $CODE, lines naming it $NAMED, last line '$LAST'"

VERDICT=ok
[ "$FAILED" = 0 ] || VERDICT=FAILED
echo "PERFSHOTS TEST all: $RUN run, $FAILED failed -> $VERDICT"
[ "$VERDICT" = ok ]
