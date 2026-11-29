#!/bin/bash
# One look at the armour work in Meshy: clock, balance, what each asset is doing, the last few log lines.
date +%H:%M:%S
python3 /home/claude/scripts/meshy_info.py 2>&1 | grep "^balance" | cut -c1-190
grep "arm_\|knight_body" /home/claude/pipeline/status.txt | cut -c28-70 | sed 's/ [0-9]*%//' | sort | uniq -c
grep -c "retex SUCCEEDED" /home/claude/pipeline/logs/pipeline.log
tail -n "${1:-4}" /home/claude/pipeline/logs/pipeline.log | cut -c1-150
tail -n 3 /home/claude/pipeline/logs/chars.log | cut -c1-150
grep "FAIL" /home/claude/pipeline/status.txt | cut -c1-200
