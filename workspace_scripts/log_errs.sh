#!/bin/bash
# log_errs.sh <logfile> [max]  -- error and warning lines in a Godot log, without the progress noise
LOG="$1"
MAX="${2:-40}"
tr '\r' '\n' < "$LOG" | grep -aE "ERROR|SCRIPT ERROR|Parse Error|WARNING|exit=|Failed|failed|Cannot|at: " | grep -av "reimport" | cut -c1-260 | sort | uniq -c | sort -rn | head -n "$MAX"
echo "--- last lines"
tr '\r' '\n' < "$LOG" | tail -n 4 | cut -c1-200
