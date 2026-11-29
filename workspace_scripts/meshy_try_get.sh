#!/bin/sh
# Ask the official CLI for one task id under several task kinds, and print only the shape of each answer
# (field names and types, never links). Usage: meshy_try_get.sh <task id> [kind ...]
T="$1"
shift
KINDS="${*:-rigging animate image-to-3d remesh retexture text-to-3d}"
mkdir -p /home/claude/tmp/try
cd /tmp || exit 1
for R in $KINDS; do
    meshy "$R" get "$T" --include-raw --format json > "/home/claude/tmp/try/$R.json" 2> "/home/claude/tmp/try/$R.err"
    echo "== $R exit=$?"
    python3 /home/claude/scripts/json_keys.py "/home/claude/tmp/try/$R.json" 4 2>&1 | cut -c1-150 | head -n "${LINES_MAX:-22}"
done
