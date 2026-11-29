#!/bin/bash
# gear_chain.sh <chain name> <job> [<job> ...]
# Software-render photo scenes one after another (never two at once), each as a chosen being.
# A job is   scene:being[:only[:tmo]]   e.g.  gearplay:nightfox   gearlab:knight:knight   geartown:unwritten
# Stills go to /home/claude/shots/<chain>/<scene>_<being>/ ; progress to /home/claude/logs/chain_<chain>.txt
CHAIN="$1"; shift
PROG=/home/claude/logs/chain_$CHAIN.txt
: > "$PROG"
for JOB in "$@"; do
  IFS=':' read -r SCENE BEING ONLY TMOJ <<< "$JOB"
  TAG="${SCENE}_${BEING}"
  OUT=/home/claude/shots/$CHAIN/$TAG
  rm -rf "$OUT"
  mkdir -p "$OUT"
  START=$(date +%s)
  echo "START $TAG $(date +%H:%M:%S)" >> "$PROG"
  ARGS=(--at-being="$BEING")
  [ -n "$ONLY" ] && ARGS+=(--at-only="$ONLY")
  OUTDIR="$OUT" TMO="${TMOJ:-1800}" bash /home/claude/scripts/play_shots.sh "$SCENE" "${ARGS[@]}" > /home/claude/logs/chain_${CHAIN}_$TAG.out 2>&1
  cp /home/claude/logs/shots_$SCENE.log /home/claude/logs/chain_${CHAIN}_$TAG.log 2>/dev/null
  echo "DONE  $TAG secs=$(( $(date +%s) - START )) stills=$(ls "$OUT" | wc -l) $(head -1 /home/claude/logs/chain_${CHAIN}_$TAG.out) errors=$(grep -c 'SCRIPT ERROR' /home/claude/logs/chain_${CHAIN}_$TAG.log)" >> "$PROG"
done
echo "CHAIN DONE $(date +%H:%M:%S)" >> "$PROG"
