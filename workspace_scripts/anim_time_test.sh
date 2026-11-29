#!/usr/bin/env bash
# Time a single-action animation task. Usage: anim_time_test.sh <rig_task_id> <action_id> <out_json>
set -u
start=$(date +%s)
meshy animate create --rig-task-id "$1" --action-id "$2" --timeout 900 --include-raw --format json > "$3" 2>/dev/null
end=$(date +%s)
echo "elapsed=$((end - start))s" >> "$3.time"
grep -E '"status"' "$3" | head -1 >> "$3.time"
