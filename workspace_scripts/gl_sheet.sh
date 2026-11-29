#!/bin/bash
# A sheet of stage stills, each cut to its middle (the stage is in the middle of a 1280x720 frame).
#   gl_sheet.sh <out.jpg> <columns> <cell px> <file> [...]
out="$1"
cols="$2"
cell="$3"
shift 3
tmp=$(mktemp -d)
n=0
for f in "$@"; do
  n=$((n + 1))
  name=$(basename "$f" .png)
  convert "$f" -crop 760x720+260+0 +repage -gravity south -background '#111' -splice 0x26 -fill '#ddd' -pointsize 22 -annotate +0+2 "$name" "$tmp/$(printf '%03d' $n).png"
done
montage "$tmp"/*.png -tile "${cols}x" -geometry "${cell}x${cell}+2+2" -background '#111' "$out"
rm -rf "$tmp"
identify -format "%f %wx%h\n" "$out"
