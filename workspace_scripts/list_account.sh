#!/usr/bin/env bash
# List existing tasks in the signed-in Meshy account (stored profile), per resource, into JSON files.
set -u
OUT=/home/claude/research_notes/account
rm -rf "$OUT"
mkdir -p "$OUT"
PAGESIZE="${1:-50}"
for res in text-to-3d image-to-3d multi-image-to-3d remesh retexture rigging animate text-to-image image-to-image text-to-motion; do
  meshy "$res" list --page 1 --page-size "$PAGESIZE" --include-raw --format json > "$OUT/$res.p1.json" 2> "$OUT/$res.err"
  echo "$res exit=$? bytes=$(wc -c < "$OUT/$res.p1.json")"
done
