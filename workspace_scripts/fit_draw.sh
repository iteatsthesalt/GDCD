#!/bin/bash
# Draw one being wearing its set: the whole body, then close-ups of whichever bands are asked for.
#   fit_draw.sh <being> [band ...]     band = name:y0,y1[,x centre]
cd /home/claude/pipeline || exit 1
being="$1"
shift
python3 /home/claude/scripts/armour_fit.py draw "$being" "/home/claude/logs/fit_${being}.jpg" 2>&1 | tail -1
for band in "$@"; do
  name="${band%%:*}"
  zone="${band#*:}"
  python3 /home/claude/scripts/armour_fit.py draw "$being" "/home/claude/logs/fit_${being}_${name}.jpg" all "$zone" 2>&1 | tail -1
done
