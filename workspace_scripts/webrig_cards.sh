#!/bin/sh
# Draw the rest pose (front, side, back) of rigged characters fetched from the website's rig tasks.
#   webrig_cards.sh <task id> [<task id> ...]      ->  /home/claude/logs/web_<first 8 of id>.jpg
cd /tmp || exit 1
for ID in "$@"; do
    OUT=/home/claude/logs/web_$(echo "$ID" | cut -c1-8).jpg
    python3 -I /home/claude/scripts/rig_fit.py pose "/home/claude/dl/webrig/$ID/rigged.glb" "$OUT" ${SHOTS:-rest} 2>&1 | tail -n 1
done
