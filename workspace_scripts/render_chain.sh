#!/bin/bash
# render_chain.sh <chain name> <job> [<job> ...]
# Software-render several photo scenes one after another (never two at once). A job is
#   scene[:only[:tmo]]   e.g.  fxplay:art,keg:2400   fxtown   fxlabshot::900
# Stills go to /home/claude/shots/<chain>/<scene>_<only>/ ; progress to /home/claude/logs/chain_<chain>.txt
CHAIN="$1"; shift
PROG=/home/claude/logs/chain_$CHAIN.txt
: > "$PROG"
for JOB in "$@"; do
  SCENE="${JOB%%:*}"
  REST="${JOB#*:}"
  [ "$REST" = "$JOB" ] && REST=""
  ONLY="${REST%%:*}"
  TMOJ="${REST#*:}"
  [ "$TMOJ" = "$REST" ] && TMOJ=""
  TAG="${SCENE}_${ONLY//,/+}"
  OUT=/home/claude/shots/$CHAIN/$TAG
  rm -rf "$OUT"
  mkdir -p "$OUT"
  START=$(date +%s)
  echo "START $TAG $(date +%H:%M:%S)" >> "$PROG"
  if [ -n "$ONLY" ]; then
    OUTDIR="$OUT" TMO="${TMOJ:-1800}" bash /home/claude/scripts/play_shots.sh "$SCENE" --at-only="$ONLY" > /home/claude/logs/chain_${CHAIN}_$TAG.out 2>&1
  else
    OUTDIR="$OUT" TMO="${TMOJ:-1800}" bash /home/claude/scripts/play_shots.sh "$SCENE" > /home/claude/logs/chain_${CHAIN}_$TAG.out 2>&1
  fi
  cp /home/claude/logs/shots_$SCENE.log /home/claude/logs/chain_${CHAIN}_$TAG.log 2>/dev/null
  echo "DONE  $TAG secs=$(( $(date +%s) - START )) stills=$(ls "$OUT" | wc -l) $(head -1 /home/claude/logs/chain_${CHAIN}_$TAG.out) errors=$(grep -c 'SCRIPT ERROR' /home/claude/logs/chain_${CHAIN}_$TAG.log)" >> "$PROG"
done
echo "CHAIN DONE $(date +%H:%M:%S)" >> "$PROG"
