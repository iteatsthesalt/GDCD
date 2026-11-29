#!/bin/sh
# Compare three ways of placing the hips when a clip is carried across, on pairs where Meshy's own answer is known.
C=/home/claude/pipeline/final_chars
R=/home/claude/scripts/retarget.py
cd /tmp || exit 1
for RULE in abs rest start; do
    echo "== hips rule: $RULE"
    for PAIR in "golem_obsidian golem_frost idle walk attack1 death" "golem_obsidian golem_topaz idle slam" "unwritten knight idle run dodge" "unwritten nightfox idle run dodge" "knight unwritten idle heavy" "paladin gloom_champion idle walk attack1"; do
        set -- $PAIR
        A=$1; B=$2; shift 2
        HIPS_RULE=$RULE python3 -I $R check $C/$A.glb $C/$B.glb "$@" 2>&1 | grep "with swing" | sed "s/^/   $A>$B /" | cut -c1-170
    done
done
