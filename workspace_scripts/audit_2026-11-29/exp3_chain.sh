#!/bin/bash
# Experiment 3 on the TEST COPY: what do the cheaper shadow settings save? One Godot at a time.
# Results: /home/claude/audit/probe_exp3.txt
A=/home/claude/audit
OUT=$A/probe_exp3.txt
: > "$OUT"
# start only when the "after" chain has written its last line, and no Godot is running
while ! grep -q "chain done" "$A/probe_after.txt"; do sleep 5; done
while pgrep -x godot_bin > /dev/null; do sleep 5; done
python3 "$A/exp3_patch.py" >> "$OUT" 2>&1
run() {
  local label=$1 n=$2; shift 2
  echo "### $label $(date +%H:%M:%S)" >> "$OUT"
  bash "$A/probe_n.sh" "$label" "$n" "$@" >> "$OUT" 2>&1
}
# A: the Ossuary at High with the sun in 2 cascades and the lantern as two half-spheres
ASH_SUN_SPLITS=2 ASH_LANTERN=dual Q=2 run exp3_oss_q2_s2_dual 2 gearplay --at-being=knight
# B: the Ossuary at Medium (no lantern shadow) with the sun in 2 cascades: the sun's share alone
ASH_SUN_SPLITS=2 Q=1 run exp3_oss_q1_s2 2 gearplay --at-being=knight
# C: the town at High with all three
ASH_SUN_SPLITS=2 ASH_LANTERN=dual ASH_LAMPS=dual Q=2 run exp3_hub_q2_all 2 geartown --at-being=knight
echo "### chain done $(date +%H:%M:%S)" >> "$OUT"
