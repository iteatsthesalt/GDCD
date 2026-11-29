#!/bin/bash
# Parse-check every GDScript in the project. Usage: check.sh [file substring]
# (--check-only does not register autoloads, so "Identifier not found: <Autoload>" is filtered out.)
cd /home/claude/ashroot || exit 1
G=/home/claude/tools/godot_bin
fail=0
for f in $(find src -name "*.gd" | sort); do
  if [ -n "$1" ] && [[ "$f" != *"$1"* ]]; then continue; fi
  out=$(timeout 120 $G --headless --path . --check-only --script "res://$f" 2>&1 | grep -E -A1 "SCRIPT ERROR|Parse Error" | grep -v "^--$")
  out=$(echo "$out" | grep -E -B0 -A1 "Parse Error" | grep -v "^--$" | head -16)
  if [ -n "$out" ]; then
    echo "== $f"
    echo "$out"
    fail=1
  fi
done
[ $fail -eq 0 ] && echo "ALL SCRIPTS PARSE"
