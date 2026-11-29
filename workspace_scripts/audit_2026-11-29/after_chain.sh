#!/bin/bash
# The "after" measurement on the TEST COPY only (/home/claude/accept/ASHROOT):
#   1. re-import, now that exp2_apply.py has set the 366 model textures to GPU formats
#   2. the load probe again, a few stills per place, never two Godots at once
# Results: /home/claude/audit/probe_after.txt, import log: /home/claude/audit/after_import.log
OUT=/home/claude/audit/probe_after.txt
COPY=/home/claude/accept/ASHROOT
A=/home/claude/audit
: > "$OUT"
# wait for any Godot still running (the "before" chain's last scene)
while pgrep -x godot_bin > /dev/null; do sleep 5; done

echo "### import $(date +%H:%M:%S)" >> "$OUT"
BEFORE_MB=$(du -sm "$COPY/.godot/imported" | cut -f1)
T0=$(date +%s)
timeout 3000 /home/claude/tools/godot_bin --headless --path "$COPY" --import > "$A/after_import.log" 2>&1
RC=$?
AFTER_MB=$(du -sm "$COPY/.godot/imported" | cut -f1)
{
  echo "import exit=$RC secs=$(( $(date +%s) - T0 )) cache_before_mb=$BEFORE_MB cache_after_mb=$AFTER_MB"
  echo "errors=$(grep -c 'ERROR' "$A/after_import.log") warnings=$(grep -c 'WARNING' "$A/after_import.log")"
  echo "ctex_s3tc=$(find "$COPY/.godot/imported" -name '*.s3tc.ctex' | wc -l) ctex_bptc=$(find "$COPY/.godot/imported" -name '*.bptc.ctex' | wc -l) ctex_etc2=$(find "$COPY/.godot/imported" -name '*.etc2.ctex' | wc -l) ctex_all=$(find "$COPY/.godot/imported" -name '*.ctex' | wc -l)"
} >> "$OUT"

run() {
  local label=$1 n=$2; shift 2
  echo "### $label $(date +%H:%M:%S)" >> "$OUT"
  bash "$A/probe_n.sh" "$label" "$n" "$@" >> "$OUT" 2>&1
}
Q=2 run hub_after 2 geartown --at-being=knight
Q=2 run ossuary_after_q2 3 gearplay --at-being=knight
Q=1 run ossuary_after_q1 2 gearplay --at-being=knight
Q=0 run ossuary_after_q0 2 gearplay --at-being=knight
# gearplay never goes above floor index 2, so The Fall (index 0) is photographed with the "floor" scene
Q=2 run fall_after_q2 2 floor --at-being=knight --at-floor=0 --at-quick
echo "### chain done $(date +%H:%M:%S)" >> "$OUT"
