#!/bin/bash
# The load probe under a software renderer, so it needs no graphics card: what each place asks of a card.
#
#   tools/ci/perf_shots.sh [quality 0|1|2] [frames per view] [folder for stills] [places, e.g. town,mines]
#
# Prints the PERF lines of src/core/PerfProbe.gd and exits 0 when every place it visited came up as asked and is
# inside the budget, no model was drawn as a placeholder or could not be read ("PERF TEST models") and the run had
# no script error.
# It measures as the heaviest being (PerfProbe.BEING); the "PERF setup" line names it.
# Without a list of places it visits all seven and ends with "PERF TEST all", the line that counts as the gate.
# All seven take about 25 minutes in software; one place takes about 5. Give "" to skip an argument.
# Triangle counts and video memory are the same as on a real card at the same settings and picture size;
# the frame rate is not (PerfProbe says so and does not judge it here). A place's PERF lines are the same with
# and without stills: each place starts from its own seed, after the place before is freed. A run with stills
# keeps its own log (perf_q<quality>..._shots.log), so the two can be compared.
# Needs xvfb-run and Mesa's software Vulkan driver (lavapipe). GODOT names the Godot 4.7.2 binary (default: godot).
# One Godot at a time: this run needs about 3 GB of memory.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
Q="${1:-2}"
FRAMES="${2:-6}"
SHOTS="${3:-}"
ONLY="${4:-}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
LOG="$OUT/logs/perf_q$Q${ONLY:+_${ONLY//,/_}}${SHOTS:+_shots}.log"
mkdir -p "$OUT/logs"
ICD=/usr/share/vulkan/icd.d/lvp_icd.json
[ -f "$ICD" ] && export VK_ICD_FILENAMES="$ICD"
export LIBGL_ALWAYS_SOFTWARE=1
ARGS=(--autotest --at-scene=perf --at-quality="$Q" --at-perf-frames="$FRAMES" --at-seed=11)
if [ -n "$SHOTS" ]; then
  mkdir -p "$SHOTS"
  ARGS+=(--at-shots="$SHOTS")
fi
[ -n "$ONLY" ] && ARGS+=(--at-only="$ONLY")
xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path "$ASHROOT" --rendering-driver vulkan --audio-driver Dummy \
  --resolution 1280x720 --fixed-fps 12 -- "${ARGS[@]}" > "$LOG" 2>&1
CODE=$?
ERRORS=$(grep -c 'SCRIPT ERROR' "$LOG")
echo "exit=$CODE script_errors=$ERRORS log=$LOG"
grep -o 'PERF .*' "$LOG"
# a script error stops only the function it happened in: the rest may still say ok, the run does not
[ "$ERRORS" = 0 ] || exit 1
grep -q -E 'PERF TEST (all|part): .* -> ok' "$LOG"
