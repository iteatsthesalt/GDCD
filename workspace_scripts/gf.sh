#!/bin/bash
# gf.sh <pattern-file> [exclude-substring] [max-lines] [dir]
# grep the game's scripts for any of the patterns listed (one per line) in a file.
PAT="$1"
EXC="${2:-@@no-such-text@@}"
MAX="${3:-80}"
DIR="${4:-/home/claude/ashroot/src}"
grep -rnE -f "$PAT" "$DIR" --include=*.gd | grep -v -- "$EXC" | cut -c1-230 | head -n "$MAX"
