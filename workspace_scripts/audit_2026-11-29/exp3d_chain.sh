#!/bin/bash
# Experiment 3d on the TEST COPY: on top of the two settings of experiment 3, the sun's shadow reaching 30 m
# instead of 60 m. Runs after experiment 3 has written its last line. Results: /home/claude/audit/probe_exp3d.txt
A=/home/claude/audit
OUT=$A/probe_exp3d.txt
: > "$OUT"
while ! grep -q "chain done" "$A/probe_exp3.txt"; do sleep 5; done
while pgrep -x godot_bin > /dev/null; do sleep 5; done
run() {
  local label=$1 n=$2; shift 2
  echo "### $label $(date +%H:%M:%S)" >> "$OUT"
  bash "$A/probe_n.sh" "$label" "$n" "$@" >> "$OUT" 2>&1
}
ASH_SUN_SPLITS=2 ASH_SUN_DIST=30 ASH_LANTERN=dual Q=2 run exp3d_oss_q2_s2_dual_d30 2 gearplay --at-being=knight
echo "### chain done $(date +%H:%M:%S)" >> "$OUT"
