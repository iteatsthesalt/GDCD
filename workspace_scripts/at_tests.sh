#!/bin/bash
# at_tests.sh <seed> : the test lines, failures and errors from one self-play log
LOG=/home/claude/logs/at_$1.log
echo "script errors: $(grep -c 'SCRIPT ERROR' $LOG)   engine errors: $(grep -c '^ERROR' $LOG)   warnings: $(grep -c '^WARNING' $LOG)   failed: $(grep -c 'FAILED\|button not found' $LOG)"
grep -h " test\|CAMERA CHECK\|FAILED\|sliders moved\|menus ok\|AT. fall:\|done:" $LOG | sed 's/^\[AT\] *//' | cut -c1-330
grep -hE "^(ERROR|WARNING|SCRIPT ERROR)" -A2 $LOG | grep -v "^--$" | sed 's/^ *//' | awk '!seen[$0]++' | cut -c1-240 | head -30
