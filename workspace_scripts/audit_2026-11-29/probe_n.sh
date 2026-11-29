#!/usr/bin/env bash
# probe_n.sh <label> <n_stills> <scene> [extra user args...]
# Like probe_run.sh, but stops the run as soon as <n_stills> PERF lines have been printed
# (video memory and the triangle split are known from the first stills; the rest only costs time).
# env: RES=1280x720 Q=2 TMO=900 COPY=/home/claude/accept/ASHROOT
set -u
LABEL="$1"; N="$2"; SCENE="$3"; shift 3
RES="${RES:-1280x720}"; Q="${Q:-2}"
COPY="${COPY:-/home/claude/accept/ASHROOT}"
OUT=/home/claude/audit/probe/$LABEL
LOG=/home/claude/audit/probe/$LABEL.log
mkdir -p "$OUT"
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
export LIBGL_ALWAYS_SOFTWARE=1
cd "$COPY" || exit 1
START=$(date +%s)
timeout ${TMO:-900} xvfb-run -a -s "-screen 0 ${RES}x24" \
  /home/claude/tools/godot_bin --path . --rendering-driver vulkan --audio-driver Dummy --resolution "$RES" --fixed-fps 12 \
  -- --autotest --at-scene="$SCENE" --at-shots="$OUT" --at-quality="$Q" --at-seed=11 "$@" > "$LOG" 2>&1 &
RUN=$!
PEAK=0
STOPPED=no
while kill -0 $RUN 2>/dev/null; do
  for pid in $(pgrep -x godot_bin); do
    h=$(awk '/VmHWM/ {print int($2/1024)}' /proc/$pid/status 2>/dev/null)
    [ -n "$h" ] && [ "$h" -gt "$PEAK" ] && PEAK=$h
  done
  if [ "$(grep -c 'PERF ' "$LOG")" -ge "$N" ]; then
    STOPPED=yes
    pkill -x godot_bin
    sleep 2
  fi
  sleep 3
done
wait $RUN
echo "exit=$? stopped_after_n=$STOPPED secs=$(( $(date +%s) - START )) quality=$Q script_errors=$(grep -c 'SCRIPT ERROR' "$LOG") peak_resident_mb=$PEAK"
grep -o 'PERF .*' "$LOG" | cut -c1-200
