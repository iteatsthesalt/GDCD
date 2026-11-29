#!/bin/bash
# mksheets.sh <shots dir> <out prefix name> [cols=3] [cell px=640] [per sheet=9]
# Tile the PNGs of a shots folder into contact sheets under /home/claude/logs/<prefix>_N.jpg
cd "$1" || exit 1
python3 /home/claude/scripts/sheets.py "/home/claude/logs/$2" "${3:-3}" "${4:-640}" "${5:-9}"
