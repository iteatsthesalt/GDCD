#!/usr/bin/env bash
# Run the game under a virtual display with software Vulkan and photograph one scene.
# Usage: play_shots.sh <scene> [extra user args...]   (scene: title | hub | floor | lab | stars)
# env: RES=1280x720 FPS=12 Q=1
set -u
SCENE="$1"; shift
RES="${RES:-1280x720}"; FPS="${FPS:-12}"; Q="${Q:-1}"
OUT="${OUTDIR:-/home/claude/shots/$SCENE}"
mkdir -p "$OUT"
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
export LIBGL_ALWAYS_SOFTWARE=1
cd /home/claude/ashroot || exit 1
START=$(date +%s)
timeout ${TMO:-1500} xvfb-run -a -s "-screen 0 ${RES}x24" /home/claude/tools/godot_bin --path . --rendering-driver vulkan \
  --audio-driver Dummy --resolution "$RES" --fixed-fps "$FPS" -- --autotest --at-scene="$SCENE" --at-shots="$OUT" \
  --at-quality="$Q" --at-seed=${SEED:-11} "$@" > /home/claude/logs/shots_$SCENE.log 2>&1
echo "exit=$? secs=$(( $(date +%s) - START ))"
grep -E "SCRIPT ERROR|ERROR" -A2 /home/claude/logs/shots_$SCENE.log | grep -v "^--$" | sed 's/^ *//' | awk '!seen[$0]++' | head -20
grep "\[AT\]" /home/claude/logs/shots_$SCENE.log | tail -12
