#!/usr/bin/env bash
# Dump the create --help of the Meshy commands the pipeline needs into one file.
set -u
OUT=/home/claude/research_notes/cli_help.txt
: > "$OUT"
for res in "image-to-3d" "text-to-3d" "rigging" "animate" "remesh" "retexture" "text-to-image" "image-to-image" "text-to-motion" "convert"; do
  echo "################ meshy $res create --help" >> "$OUT"
  meshy $res create --help >> "$OUT" 2>&1
done
echo "################ meshy download --help" >> "$OUT"
meshy download --help >> "$OUT" 2>&1
echo "################ meshy animation-catalog list --help" >> "$OUT"
meshy animation-catalog list --help >> "$OUT" 2>&1
wc -c "$OUT"
