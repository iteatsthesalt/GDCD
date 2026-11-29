#!/bin/bash
# Show the notable events from a self-play log. Usage: at_events.sh <seed> [max lines]
grep -h "tame test\|fall test\|button not found\|confirm callback\|menus ok\|banner:\|toast:\|death screen\|starting a dive" /home/claude/logs/at_$1.log | head -${2:-40}
