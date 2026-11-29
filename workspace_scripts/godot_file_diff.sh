#!/bin/bash
# Size of the change to given engine source files between the two tags (read-only).
# Usage: godot_file_diff.sh [-p PATTERN] path...   (-p prints changed lines matching PATTERN)
R=/home/claude/godotengine/godot
OLD=4.4.1-stable
NEW=4.7.2-stable
PAT=""
if [ "$1" == "-p" ]; then PAT="$2"; shift 2; fi
for f in "$@"; do
  a=$(git -C "$R" show "$OLD:$f" 2>/dev/null)
  b=$(git -C "$R" show "$NEW:$f" 2>/dev/null)
  if [ -z "$a" ] && [ -z "$b" ]; then echo "== $f: in neither version"; continue; fi
  if [ -z "$a" ]; then echo "== $f: new in $NEW ($(echo "$b" | wc -l) lines)"; continue; fi
  if [ -z "$b" ]; then echo "== $f: removed in $NEW"; continue; fi
  n=$(diff <(echo "$a") <(echo "$b") | grep -c '^[<>]')
  echo "== $f: $n changed lines"
  if [ -n "$PAT" ]; then diff <(echo "$a") <(echo "$b") | grep '^[<>]' | grep -i -E "$PAT" | head -40 | cut -c1-200; fi
done
