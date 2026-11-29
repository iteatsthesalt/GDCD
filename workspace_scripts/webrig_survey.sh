#!/bin/sh
# One line about each rigged character fetched from the website's rig tasks: bones, vertices, size, name.
cd /tmp || exit 1
for D in /home/claude/dl/webrig/*/; do
    ID=$(basename "$D")
    [ -f "$D/rigged.glb" ] || continue
    NAME=$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['result']['task'].get('name') or '')" "$D/task.json" 2>/dev/null)
    LINE=$(python3 -I /home/claude/scripts/rig_bones.py "$D/rigged.glb" 2>&1 | head -n 1 | cut -d: -f2-)
    HUMAN=$(python3 -I /home/claude/scripts/rig_bones.py "$D/rigged.glb" 2>&1 | grep -c "mixamorig:")
    echo "$ID  '$NAME'  mixamo bones $HUMAN $LINE"
done
