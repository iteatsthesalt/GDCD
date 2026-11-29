#!/bin/bash
# Samples the running Godot's memory every 15 s while the battery runs (reads /proc only; costs nothing).
# One line a sample: time, resident MB now, peak resident MB of that process, and which test it is.
OUT=/home/claude/audit/mem_samples.txt
: > "$OUT"
while ! grep -q "battery5 done" /home/claude/logs/battery5_progress.txt 2>/dev/null; do
  for pid in $(pgrep -x godot_bin); do
    rss=$(awk '/VmRSS/ {print int($2/1024)}' /proc/$pid/status 2>/dev/null)
    hwm=$(awk '/VmHWM/ {print int($2/1024)}' /proc/$pid/status 2>/dev/null)
    args=$(tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null | grep -o -e '--at-scene=[a-z]*' -e '--at-seed=[0-9]*' -e '--at-floor=[0-9]*' -e '--at-only=[a-z,]*' -e '--import' -e '--at-being=[a-z]*' | paste -sd' ')
    [ -n "$rss" ] && echo "$(date +%H:%M:%S) rss=$rss hwm=$hwm pid=$pid $args" >> "$OUT"
  done
  sleep 15
done
echo "sampler done $(date +%H:%M:%S)" >> "$OUT"
