#!/bin/bash
# In which Godot version did a few behaviours change? Greps the same source lines at four tags.
R=/home/claude/godotengine/godot
T=servers/rendering/renderer_rd/shaders/effects/tonemap.glsl
F=servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl
for V in 4.4.1-stable 4.5-stable 4.6-stable 4.7.2-stable; do
  echo "=== $V"
  echo "  glow added before tone mapping (non-softlight): $(git -C $R show $V:$T | grep -c 'glow_mode != GLOW_MODE_SOFTLIGHT')"
  echo "  glow added after tone mapping (non-mix):        $(git -C $R show $V:$T | grep -c 'glow_mode != GLOW_MODE_MIX')"
  echo "  old fog blend ('must use the full blending equation'): $(git -C $R show $V:$F | grep -c 'must use the full blending equation')"
  echo "  default glow blend: $(git -C $R show $V:scene/resources/environment.h | grep 'GlowBlendMode glow_blend_mode' | sed 's/.*= //')"
  echo "  key event default device: $(git -C $R show $V:core/input/input_event.cpp | grep -c 'set_device(DEVICE_ID_KEYBOARD)')"
  echo "  untyped override inherits return type: $(git -C $R show $V:modules/gdscript/gdscript_analyzer.cpp | grep -c 'p_function->set_datatype(parent_return_type)')"
  echo "  MeshInstance3D skeleton default: $(git -C $R show $V:doc/classes/MeshInstance3D.xml | grep 'member name=\"skeleton\"' | sed 's/.*default=\"\([^\"]*\)\".*/\1/')"
  echo "  gltf naming versions: $(git -C $R show $V:modules/gltf/editor/editor_scene_importer_gltf.cpp | grep 'gltf/naming_version\", PROPERTY_HINT_ENUM' | sed 's/.*PROPERTY_HINT_ENUM, \"\([^\"]*\)\".*/\1/')"
done
