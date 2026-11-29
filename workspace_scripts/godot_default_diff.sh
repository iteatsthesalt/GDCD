#!/bin/bash
# Default values that differ between two Godot tags, for the resource/node classes the game
# creates in code. Uses the class-reference XML ("default" attributes). Read-only.
# Usage: godot_default_diff.sh Class [Class...]
A=/home/claude/godotengine/apidocs
OLD=4.4.1-stable
NEW=4.7.2-stable
for C in "$@"; do
  fo=$(find "$A/$OLD" -name "$C.xml" | head -1)
  fn=$(find "$A/$NEW" -name "$C.xml" | head -1)
  if [ -z "$fo" ] || [ -z "$fn" ]; then echo "== $C: not found (old='$fo' new='$fn')"; continue; fi
  d=$(diff <(grep -o '<member name="[^"]*"[^>]*default="[^"]*"' "$fo" | sed 's/<member name="\([^"]*\)".*default="\([^"]*\)"/\1 = \2/' | sort) \
           <(grep -o '<member name="[^"]*"[^>]*default="[^"]*"' "$fn" | sed 's/<member name="\([^"]*\)".*default="\([^"]*\)"/\1 = \2/' | sort) | grep '^[<>]')
  if [ -z "$d" ]; then echo "== $C: no default changed"; else echo "== $C:"; echo "$d" | sed 's/^</   4.4.1:/;s/^>/   4.7.2:/'; fi
done
