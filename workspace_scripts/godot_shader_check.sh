#!/bin/bash
# Do the built-ins and render modes the game's two spatial shaders use still exist in the newer
# Godot shader language? (Read-only look-up in the engine source.)
R=/home/claude/godotengine/godot
V=${1:-4.7.2-stable}
git -C $R show $V:servers/rendering/shader_types.cpp > /tmp/shader_types_$V.cpp
git -C $R show $V:servers/rendering/shader_language.cpp > /tmp/shader_language_$V.cpp
echo "=== $V"
for name in MODELVIEW_MATRIX VIEW_MATRIX INV_VIEW_MATRIX MODEL_MATRIX MODELVIEW_NORMAL_MATRIX UV ALBEDO ALPHA NORMAL VIEW TIME; do
  n=$(grep -c "shader_modes\[RS::SHADER_SPATIAL\].*\"$name\"" /tmp/shader_types_$V.cpp)
  echo "  builtin $name: $n declaration(s) for spatial shaders"
done
for mode in unshaded cull_disabled cull_back depth_test_disabled depth_draw_never shadows_disabled blend_add; do
  base=${mode%_*}
  n=$(grep -c "\"$mode\"" /tmp/shader_types_$V.cpp)
  m=$(grep -c "PNAME(\"$base\")\|\"$base\"" /tmp/shader_types_$V.cpp)
  echo "  render_mode $mode: literal matches $n, base '$base' matches $m"
done
echo "  render mode definitions that mention depth_test / depth_draw / cull / blend / shadows_disabled / unshaded:"
grep -n "depth_test\|depth_draw\|\"cull\"\|\"blend\"\|shadows_disabled\|\"unshaded\"" /tmp/shader_types_$V.cpp | grep -i "spatial\|SHADER_SPATIAL" | cut -c1-200 | sed 's/^/     /'
echo "  are the uniform / local names keywords or builtin functions in $V?"
for id in fill col rim_color rim_power strength flash pulse inside f p; do
  k=$(grep -c "{ TK_[A-Z_0-9]*, \"$id\"" /tmp/shader_language_$V.cpp)
  b=$(grep -c "{ \"$id\", TYPE_" /tmp/shader_language_$V.cpp)
  echo "     $id: keyword=$k builtin_function=$b"
done
