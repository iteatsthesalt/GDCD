#!/bin/bash
# Read-only look-ups in the Godot source at two tags (nothing is built or run).
# Usage: godot_src_checks.sh warnings|input|glow|naming|fog
R=/home/claude/godotengine/godot
OLD=4.4.1-stable
NEW=4.7.2-stable
show() { git -C "$R" show "$1:$2" 2>/dev/null; }
case "$1" in
  warnings)
    for V in $OLD $NEW; do
      echo "=== $V: warnings whose default level is ERROR"
      show $V modules/gdscript/gdscript_warning.h | awk '/default_warning_levels\[\]/,/};/' | grep -n "ERROR" | sed 's/^/   /'
      echo "   total warning codes: $(show $V modules/gdscript/gdscript_warning.h | awk '/enum Code/,/WARNING_MAX/' | grep -c ',')"
    done
    echo "=== warning codes added since $OLD"
    diff <(show $OLD modules/gdscript/gdscript_warning.h | awk '/enum Code/,/WARNING_MAX/' | sed 's/,.*//;s/^[ \t]*//' | sort) \
         <(show $NEW modules/gdscript/gdscript_warning.h | awk '/enum Code/,/WARNING_MAX/' | sed 's/,.*//;s/^[ \t]*//' | sort) | grep '^[<>]'
    ;;
  input)
    for V in $OLD $NEW; do
      echo "=== $V"
      show $V core/input/input_event.h | grep -n "DEVICE_ID_" | sed 's/^/   /'
      show $V core/input/input_map.cpp | grep -n "ALL_DEVICES" | head -6 | sed 's/^/   /'
      show $V core/input/input_event.cpp | grep -n -A2 "^InputEvent[A-Za-z]*::InputEvent[A-Za-z]*()" | sed 's/^/   /'
    done
    ;;
  glow)
    for V in $OLD $NEW; do
      echo "=== $V"
      show $V scene/resources/environment.h | grep -n "glow_\|volumetric_fog_density\|volumetric_fog_length" | sed 's/^/   /' | head -30
      show $V scene/resources/environment.cpp | grep -n "glow_levels/" | sed 's/^/   /'
    done
    ;;
  naming)
    for V in $OLD $NEW; do
      echo "=== $V"
      show $V modules/gltf/editor/editor_scene_importer_gltf.cpp | grep -n "naming_version" | sed 's/^/   /'
      show $V modules/gltf/gltf_document.cpp | grep -n "_naming_version" | head -20 | sed 's/^/   /'
    done
    ;;
  fog)
    for V in $OLD $NEW; do
      echo "=== $V"
      show $V servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl | grep -n -B2 -A12 "blend fogs" | sed 's/^/   /'
    done
    ;;
esac
