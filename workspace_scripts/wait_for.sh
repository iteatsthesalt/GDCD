#!/bin/bash
# Wait until a pattern shows up in a file, or give up after a number of seconds.
# usage: wait_for.sh <file> <pattern> <max seconds>
F="$1"
P="$2"
MAX="${3:-300}"
T=0
while [ "$T" -lt "$MAX" ]; do
	if grep -q "$P" "$F" 2>/dev/null; then
		echo "found after ${T}s"
		exit 0
	fi
	sleep 10
	T=$((T + 10))
done
echo "not found after ${MAX}s"
exit 1
