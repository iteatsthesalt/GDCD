#!/bin/sh
# Carry clips between pairs of the game's own Meshy-rigged characters and compare each with the clip Meshy itself
# made for the receiving character. Prints one line per clip.
C=/home/claude/pipeline/final_chars
R=/home/claude/scripts/retarget.py
cd /tmp || exit 1
echo "golem_obsidian -> golem_frost"
python3 -I $R check $C/golem_obsidian.glb $C/golem_frost.glb idle walk attack1 slam attack2 roar hit death 2>&1 | grep "with swing" | cut -c1-200
echo "unwritten -> knight"
python3 -I $R check $C/unwritten.glb $C/knight.glb idle walk run attack1 attack2 attack3 heavy dodge hit death rise drink cast 2>&1 | grep "with swing" | cut -c1-200
echo "unwritten -> nightfox"
python3 -I $R check $C/unwritten.glb $C/nightfox.glb idle run heavy dodge 2>&1 | grep "with swing" | cut -c1-200
echo "warden -> unwritten (idle, drink)"
python3 -I $R check $C/warden.glb $C/unwritten.glb idle drink 2>&1 | grep "with swing" | cut -c1-200
