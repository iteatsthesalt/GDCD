#!/bin/sh
# A contact sheet of stills picked from one folder by name fragments.
#   sheet_of.sh <folder> <out.jpg> <cell px> <columns> <fragment> [<fragment> ...]
DIR=$1
OUT=$2
CELL=$3
COLS=$4
shift 4
LIST=""
for F in "$@"; do
    for P in "$DIR"/*"$F"*; do
        [ -f "$P" ] && LIST="$LIST $P"
    done
done
cd /tmp || exit 1
python3 -I /home/claude/scripts/montage.py "$OUT" "$CELL" "$COLS" $LIST 2>&1 | tail -n 1
