#!/bin/bash
# The load probe on the test copy, one scene after another (never two Godots at once).
# probe_chain.sh <suffix>   e.g. "before" or "after"; results in /home/claude/audit/probe_<suffix>.txt
S=${1:-before}
OUT=/home/claude/audit/probe_$S.txt
: > "$OUT"
run() {
  local label=$1; shift
  echo "### $label $(date +%H:%M:%S)" >> "$OUT"
  bash /home/claude/audit/probe_run.sh "${label}_$S" "$@" >> "$OUT" 2>&1
}
run hub geartown --at-being=knight
run ossuary gearplay --at-being=knight
run rootdeep gearplay --at-being=knight --at-floor=4
run throne gearplay --at-being=knight --at-floor=5
echo "### chain done $(date +%H:%M:%S)" >> "$OUT"
