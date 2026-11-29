#!/bin/bash
# Show every line that differs between the scripts in an archive and the working project.
# Usage: review_diff.sh <zip> [file-substring]
set -u
Z="$1"
SUB="${2:-}"
T=/home/claude/tmp/review_old
mkdir -p "$T"
find "$T" -mindepth 1 -delete 2>/dev/null
unzip -q -o "$Z" "ASHROOT/src/*" "ASHROOT/README.md" "ASHROOT/project.godot" -d "$T"
cd "$T/ASHROOT" || exit 1
for f in $(find . -type f | sort); do
  case "$f" in *"$SUB"*) ;; *) continue ;; esac
  if ! diff -q "$f" "/home/claude/ashroot/$f" > /dev/null 2>&1; then
    echo "=================== $f"
    diff -U1 "$f" "/home/claude/ashroot/$f" | tail -n +3
  fi
done
