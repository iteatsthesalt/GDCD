#!/bin/bash
# Audit step 11: which of the owner's not-yet-used models already have files in the workspace.
cd /home/claude/dl || exit 1
echo "webrig folders: $(ls webrig | wc -l)   agent folders: $(ls agent | wc -l)   existing: $(ls existing | wc -l)"
echo "--- records naming the five models that are not in the game"
grep -rl -i -E 'voidfang|abyss wyrm|stormblood|beastfolk|dragon crab|crab' --include='*.json' --include='*.txt' webrig agent existing /home/claude/logs 2>/dev/null | head -12
echo "--- name lines"
grep -rh -i -o -E '.{0,60}(voidfang|abyss wyrm|stormblood|poison mycelium beastfolk).{0,80}' /home/claude/logs/*.txt /home/claude/logs/*.json 2>/dev/null | sort -u | head -12 | cut -c1-200
echo "--- files for one webrig folder"
d=$(ls webrig | head -1); ls -la webrig/$d | awk '{print $5, $NF}' | head -8
