#!/bin/bash
# Photograph library effects on the lab stage (software renderer) and tile the stills into sheets.
# usage: fx_shots.sh <name> <group or a,b,c> [close]
#   close: one effect at a time from play distance, three stills each (one row per effect)
#   otherwise: three effects side by side, two stills per set
NAME="$1"
WHAT="$2"
MODE="${3:-far}"
OUT=/home/claude/shots/fx_$NAME
mkdir -p "$OUT"
find "$OUT" -mindepth 1 -delete
EXTRA=""
if [ "$MODE" = "close" ]; then EXTRA="--at-close"; fi
OUTDIR="$OUT" TMO=1700 Q="${Q:-1}" bash /home/claude/scripts/play_shots.sh fxshow --at-fx="$WHAT" $EXTRA 2>&1 | grep -v "shot /" | grep -v "resources still in use" | grep -v "at: clear" | tail -5
cd "$OUT" || exit 1
COLS=3
if [ "$MODE" != "close" ]; then COLS=2; fi
python3 /home/claude/scripts/sheets.py "/home/claude/logs/fx_${NAME}" "$COLS" 426 24
