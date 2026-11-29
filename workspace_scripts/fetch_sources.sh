#!/bin/sh
# Fetch the high-detail model each website rig was made from, by task id, trying the kinds a website model can be.
#   fetch_sources.sh <file with lines "task-id name">
cd /tmp || exit 1
while read -r ID NAME; do
    [ -z "$ID" ] && continue
    for KIND in image-to-3d text-to-3d multi-image-to-3d; do
        OUT=$(python3 /home/claude/scripts/meshy_peek.py --glb "$KIND" "$ID" 2>&1 | tail -n 1)
        case "$OUT" in
            *"glb "*) echo "$NAME $KIND $(echo "$OUT" | cut -c1-170)"; break ;;
        esac
        echo "$NAME $KIND no file: $(echo "$OUT" | cut -c1-120)"
    done
done < "$1"
echo "fetch done $(date +%H:%M:%S)"
