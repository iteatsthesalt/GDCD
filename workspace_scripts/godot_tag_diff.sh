#!/bin/bash
# godot_tag_diff.sh <old-tag> <new-tag> <path> [pattern-file] [max]
# Changed lines of one engine source file between two tags, optionally only those matching any
# pattern in a file (one per line).
cd /home/claude/godotengine/godot || exit 1
MAX="${5:-80}"
if [ -n "$4" ]; then
  git diff "$1" "$2" -- "$3" | grep "^[+-]" | grep -i -f "$4" | cut -c1-200 | head -n "$MAX"
else
  git diff "$1" "$2" -- "$3" | grep "^[+-]" | cut -c1-200 | head -n "$MAX"
fi
