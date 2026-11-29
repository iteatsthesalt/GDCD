#!/bin/bash
# One picture of the owner's characters as the game shows them, from the latest stills.
G=${G:-/home/claude/shots/n/gearguests_knight}
T=${T:-/home/claude/shots/n/geartown_knight}
W=/home/claude/tmp
OUT=${1:-/home/claude/logs/your_cast_in_ashroot.jpg}
montage "$T/03_town_armourer.png" "$T/05_town_collection_blades.png" "$G/05_user_samurai_close.png" \
  "$G/11_user_demon_idle_front.png" "$G/17_user_demon_attack1.png" "$G"/*_user_drixelax_close.png \
  "$G"/*_user_barkhulk_close.png "$G"/*_user_imp_close.png "$G"/*_user_barkhulk_attack1.png \
  -tile 3x3 -geometry 640x360+4+4 -background "#101014" "$W/your_cast.png"
convert "$W/your_cast.png" -quality 88 "$OUT"
identify "$OUT" | cut -c1-120
