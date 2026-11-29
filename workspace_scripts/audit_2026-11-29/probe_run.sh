#!/usr/bin/env bash
# probe_run.sh <label> <scene> [extra user args...]
# Runs one photo scene of the TEST COPY of the game under software Vulkan and prints its PERF lines
# (what the renderer was asked to draw at each still) and the process's peak memory.
# env: RES=1280x720 Q=2 (the game's default quality) TMO=1500 COPY=/home/claude/accept/ASHROOT
set -u
LABEL="$1"; SCENE="$2"; shift 2
RES="${RES:-1280x720}"; Q="${Q:-2}"
COPY="${COPY:-/home/claude/accept/ASHROOT}"
OUT=/home/claude/audit/probe/$LABEL
mkdir -p /home/claude/audit/probe
rm -rf "$OUT"; mkdir -p "$OUT"
LOG=/home/claude/audit/probe/$LABEL.log
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
export LIBGL_ALWAYS_SOFTWARE=1
cd "$COPY" || exit 1
START=$(date +%s)
timeout ${TMO:-1500} xvfb-run -a -s "-screen 0 ${RES}x24" \
  /home/claude/tools/godot_bin --path . --rendering-driver vulkan --audio-driver Dummy --resolution "$RES" --fixed-fps 12 \
  -- --autotest --at-scene="$SCENE" --at-shots="$OUT" --at-quality="$Q" --at-seed=11 "$@" > "$LOG" 2>&1 &
RUN=$!
PEAK=0
while kill -0 $RUN 2>/dev/null; do
  for pid in $(pgrep -x godot_bin); do
    h=$(awk '/VmHWM/ {print int($2/1024)}' /proc/$pid/status 2>/dev/null)
    [ -n "$h" ] && [ "$h" -gt "$PEAK" ] && PEAK=$h
  done
  sleep 3
done
wait $RUN
echo "exit=$? secs=$(( $(date +%s) - START )) stills=$(ls "$OUT" | wc -l) script_errors=$(grep -c 'SCRIPT ERROR' "$LOG") peak_resident_mb=$PEAK"
grep -o 'PERF .*' "$LOG" | cut -c1-200
