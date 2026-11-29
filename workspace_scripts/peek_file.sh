#!/usr/bin/env bash
# Show key status lines of saved meshy JSON envelopes. Usage: peek_file.sh <file>...
for f in "$@"; do
  echo "== $f"
  [ -f "$f.time" ] && cat "$f.time"
  grep -E '"status"|"message"|"code"|_glb_url|"consumed_credits"|"progress"' "$f" | cut -c1-150 | head -8
done
