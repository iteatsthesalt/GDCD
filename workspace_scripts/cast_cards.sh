#!/bin/sh
# Draw built cast members at moments of their clips, one sheet each, then one picture of all the sheets.
#   cast_cards.sh <out.jpg> <name> [<name> ...]         SHOTS="rest idle:0.5 walk:0.3 attack1:0.5 death:0.9"
OUT=$1
shift
cd /tmp || exit 1
LIST=""
for N in "$@"; do
    python3 -I /home/claude/scripts/rig_fit.py pose "/home/claude/pipeline/user_assets/$N.glb" "/home/claude/logs/cast_$N.jpg" ${SHOTS:-rest idle:0.5 walk:0.3 attack1:0.5 death:0.9} 2>&1 | tail -n 1
    LIST="$LIST /home/claude/logs/cast_$N.jpg"
done
python3 -I /home/claude/scripts/montage.py "$OUT" ${CELL:-640} ${COLS:-3} $LIST
