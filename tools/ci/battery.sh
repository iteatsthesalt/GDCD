#!/bin/bash
# Every test in tools/ci/ in one command.
#
#   tools/ci/battery.sh quick    the checks that need no Godot (selfcheck.sh, docs_check.py, report_test.py,
#                                bat_check.py, tex_modes_test.py, guard_test.sh, perf_shots_test.sh), then the
#                                short suites without a window (knight_test.sh, save_test.sh, load_test.sh quick,
#                                playlog_test.sh, exit_test.sh, shadow_rules.sh, screens_test.sh, perf_rules.sh,
#                                fight_test.sh, balance_test.sh)
#   tools/ci/battery.sh full     quick, then load_test.sh in full, gear_test.sh, fx_test.sh, selfplay_test.sh,
#                                every runner's mode mutants and python3 tools/tex_modes.py check. Before the
#                                mutants it copies src/ aside, after them it compares:
#                                "BATTERY source: identical to the copy taken before the mutants -> ok|FAILED"
#   tools/ci/battery.sh slow     what needs a software renderer (xvfb and Mesa's software Vulkan):
#                                playlog_test.sh picture and perf_shots.sh 2; then the balance gate,
#                                balance_runs.sh (ten self-played runs, about 35 minutes)
#
# Each part prints one line: its name, its exit status, how long it took and its own verdict line, then -> ok or
# -> FAILED. A part is ok when it exits 0 and its verdict line ends "-> ok"; a part that printed no verdict line
# has failed. A part's whole output is in <CI_OUT>/logs/battery_<part>.log. The last line is "BATTERY ok" or
# "BATTERY FAILED: <the parts that failed>", and the exit status says the same (0 or 1).
#
# GODOT names the Godot 4.7.2 binary (default: godot): a path to an executable file, or a name on PATH. When it is
# neither, quick and full still run the checks that need no Godot, then stop before the first part that needs one;
# slow stops before its first part. The last line is then "BATTERY FAILED: Godot not found (<what GODOT was>)"
# and the exit status 1. One Godot at a time: the battery takes no lock itself;
# run it whole under one lock. ASHROOT names the project (default: two folders above this file), CI_OUT where the
# logs go (default: <project>/.ci).
#
# Not part of the battery (tools/ci/selfcheck.sh reads these lines):
#   not run: battery.sh -- this file
#   not run: mutant_guard.sh -- sourced by every runner with a mode mutants, not a test of its own; guard_test.sh tests it
#   not run: tex_quality.gd -- needs an imported project and is started by Godot with -s, not a runner
#   not run: bat_test.bat -- Windows only
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
if [ -n "${GODOT:-}" ]; then GODOT_WAS="GODOT=$GODOT"; else GODOT_WAS="GODOT unset, so godot"; fi
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
export ASHROOT GODOT CI_OUT="$OUT"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

FAILED_PARTS=""
PARTS=0
BEGAN=$(date +%s)

# part "<verdict prefix>" <runner> [arguments]: runs one part, prints its line, notes it when it failed
part() {
  local prefix="$1" runner="$2" name log rc began secs line v=ok
  shift 2
  name="${runner##*/}${*:+ $*}"
  log="$OUT/logs/battery_$(echo "$name" | tr ' ./' '___').log"
  began=$(date +%s)
  case "$runner" in
    *.py) python3 "$runner" "$@" > "$log" 2>&1 ;;
    *) bash "$runner" "$@" > "$log" 2>&1 ;;
  esac
  rc=$?
  secs=$(( $(date +%s) - began ))
  line=$(grep -F "$prefix: " "$log" | tail -1 | sed "s/^.*$prefix: /$prefix: /")
  [ "$rc" = 0 ] || v=FAILED
  case "$line" in *"-> ok") ;; *) v=FAILED ;; esac
  PARTS=$((PARTS + 1))
  if [ -n "$line" ]; then
    echo "BATTERY part $name: exit $rc, $secs s, its line \"$line\" -> $v"
  else
    echo "BATTERY part $name: exit $rc, $secs s, no verdict line -> $v"
  fi
  [ "$v" = ok ] || FAILED_PARTS="$FAILED_PARTS, $name"
}

# need_godot: ends the run when GODOT is neither an executable file nor a name on PATH
need_godot() {
  local why
  type -P -- "$GODOT" > /dev/null && return 0
  case "$GODOT" in
    */*) why="no executable file at that path" ;;
    *) why="not on PATH" ;;
  esac
  echo "BATTERY $MODE: $PARTS parts in $(( $(date +%s) - BEGAN )) s, logs in $OUT/logs; stopped before the parts that need Godot"
  [ -z "$FAILED_PARTS" ] || echo "BATTERY parts that failed before the stop: ${FAILED_PARTS#, }"
  echo "BATTERY FAILED: Godot not found ($GODOT_WAS: $why)"
  exit 1
}

# the checks that need no Godot
plain_parts() {
  part "SELF TEST all" tools/ci/selfcheck.sh
  part "DOCS TEST numbers" tools/ci/docs_check.py
  part "REPORT TEST all" tools/ci/report_test.py
  part "BAT TEST all" tools/ci/bat_check.py
  part "TEX TEST all" tools/ci/tex_modes_test.py
  part "GUARD TEST all" tools/ci/guard_test.sh
  part "PERFSHOTS TEST all" tools/ci/perf_shots_test.sh
}

# the short suites without a window
quick_parts() {
  part "KNIGHT TEST all" tools/ci/knight_test.sh
  part "SAVE TEST everything" tools/ci/save_test.sh
  part "LOAD TEST everything" tools/ci/load_test.sh quick
  part "PLAY TEST all" tools/ci/playlog_test.sh
  part "EXIT TEST all" tools/ci/exit_test.sh
  part "SHADOW TEST all" tools/ci/shadow_rules.sh
  part "SCREEN TEST all" tools/ci/screens_test.sh
  part "PERF TEST everything" tools/ci/perf_rules.sh
  part "FIGHT TEST everything" tools/ci/fight_test.sh
  part "BALANCE TEST everything" tools/ci/balance_test.sh
}

# what full adds to quick; the mutants run between the copy of src/ and the comparison with it, and
# selfcheck.sh checks that no runner's mode mutants is missing here
full_parts() {
  part "LOAD TEST everything" tools/ci/load_test.sh
  part "GEAR TEST everything" tools/ci/gear_test.sh
  part "FX TEST everything" tools/ci/fx_test.sh
  part "SELFPLAY TEST all" tools/ci/selfplay_test.sh
  source_copy
  part "KNIGHT TEST mutants" tools/ci/knight_test.sh mutants
  part "SAVE TEST mutants" tools/ci/save_test.sh mutants
  part "LOAD TEST mutants" tools/ci/load_test.sh mutants
  part "PLAY TEST mutants" tools/ci/playlog_test.sh mutants
  part "EXIT TEST mutants" tools/ci/exit_test.sh mutants
  part "SHADOW TEST mutants" tools/ci/shadow_rules.sh mutants
  part "SCREEN TEST mutants" tools/ci/screens_test.sh mutants
  part "PERF TEST mutants" tools/ci/perf_rules.sh mutants
  part "GEAR TEST mutants" tools/ci/gear_test.sh mutants
  part "FIGHT TEST mutants" tools/ci/fight_test.sh mutants
  part "BALANCE TEST mutants" tools/ci/balance_test.sh mutants
  source_compare
  part "TEX TEST modes" tools/tex_modes.py check
}

slow_parts() {
  part "PLAY TEST all" tools/ci/playlog_test.sh picture
  part "PERF TEST all" tools/ci/perf_shots.sh 2
  part "BALANCE RUN all" tools/ci/balance_runs.sh
}

COPY="$OUT/battery_src_before"
source_copy() {   # src/ as it is before the mutants
  rm -rf "$COPY"
  cp -a src "$COPY"
}

source_compare() {   # src/ after the mutants against the copy; the copy is kept only when they differ
  local diff
  diff=$(diff -rq "$COPY" src 2>&1 | head -5)
  if [ -z "$diff" ]; then
    echo "BATTERY source: identical to the copy taken before the mutants -> ok"
    rm -rf "$COPY"
  else
    echo "BATTERY source: not identical to the copy taken before the mutants (kept in $COPY): $(echo "$diff" | tr '\n' ';') -> FAILED"
    FAILED_PARTS="$FAILED_PARTS, source"
  fi
}

MODE="${1:-}"
case "$MODE" in
  quick) plain_parts; need_godot; quick_parts ;;
  full) plain_parts; need_godot; quick_parts; full_parts ;;
  slow) need_godot; slow_parts ;;
  *)
    echo "BATTERY FAILED: the mode '$MODE' is not quick, full or slow"
    exit 1 ;;
esac

echo "BATTERY $MODE: $PARTS parts in $(( $(date +%s) - BEGAN )) s, logs in $OUT/logs"
if [ -z "$FAILED_PARTS" ]; then
  echo "BATTERY ok"
  exit 0
fi
echo "BATTERY FAILED: ${FAILED_PARTS#, }"
exit 1
