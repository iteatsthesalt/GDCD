#!/usr/bin/env bash
# Render QA screenshots of a GLB with Godot under a virtual display.
# Usage: shot.sh <glb> <out_prefix> [anims] ; env DRIVER=vulkan|opengl3
set -u
GLB="$1"; PREFIX="$2"; MODE="${3:-}"
DRIVER="${DRIVER:-vulkan}"
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
export LIBGL_ALWAYS_SOFTWARE=1
mkdir -p "$(dirname "$PREFIX")"
timeout 600 xvfb-run -a -s "-screen 0 1280x1024x24" /home/claude/tools/godot_bin --path /home/claude/rendertest \
  --rendering-driver "$DRIVER" --audio-driver Dummy -s shot.gd -- "$GLB" "$PREFIX" $MODE 2>&1 \
  | grep -E "SHOT|ANIMS|BONES|AABB|ERROR|error|Vulkan|OpenGL" | cut -c1-900 | head -40
