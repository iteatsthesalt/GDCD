#!/usr/bin/env bash
# Print the key status fields of a Meshy task. Usage: task_peek.sh <resource> <task_id>
set -u
meshy "$1" get "$2" --include-raw --format json 2>/dev/null > /tmp/task_peek.json
grep -E '"status"|"progress"|"started_at"|"created_at"|"finished_at"|"consumed_credits"|"message"|_glb_url' /tmp/task_peek.json | cut -c1-150 | head -14
echo "now_ms=$(($(date +%s) * 1000))"
