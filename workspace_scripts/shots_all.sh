#!/bin/bash
# Photograph a set of scenes one after another (software rendering is slow; run in the background).
S=/home/claude/scripts/play_shots.sh
for job in "$@"; do
  case "$job" in
    f*) n=${job#f}; bash $S floor --at-floor=$n --at-quick 2>&1 | tail -3 ;;
    F*) n=${job#F}; bash $S floor --at-floor=$n 2>&1 | tail -6 ;;
    *) bash $S "$job" 2>&1 | tail -4 ;;
  esac
  echo "--- $job done"
done
