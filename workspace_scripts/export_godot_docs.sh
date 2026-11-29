#!/bin/bash
# Lay the class-reference XML of two Godot versions side by side for comparison (read-only use
# of the engine repository: nothing here is built or run).
set -u
R=/home/claude/godotengine/godot
OUT=/home/claude/godotengine/apidocs
for V in 4.4.1-stable 4.7.2-stable; do
  D="$OUT/$V"
  rm -rf "$D"
  mkdir -p "$D"
  git -C "$R" archive "$V" doc/classes modules platform | tar -x -C "$D" --wildcards '*.xml' 2>/dev/null
  echo "$V: $(find "$D" -name '*.xml' -path '*doc*' | wc -l) class files"
done
