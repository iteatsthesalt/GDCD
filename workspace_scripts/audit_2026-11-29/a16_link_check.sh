#!/bin/bash
# Audit step 16: can a model rigged on 16 November still be fetched from Meshy today? (prints statuses only, never a link)
cd /home/claude/dl/webrig || exit 1
n=0
for d in $(ls | head -3); do
  id=$d
  out=$(timeout 40 meshy rigging get "$id" 2>/dev/null)
  ok=$(echo "$out" | grep -c '"ok": true')
  status=$(echo "$out" | grep -o '"status": "[A-Z_]*"' | head -1)
  url=$(echo "$out" | grep -o '"rigged_character_glb_url": "[^"]*"' | head -1 | sed 's/.*: "//; s/"$//')
  expires=$(echo "$out" | grep -o '"expires_at": [0-9]*' | head -1)
  if [ -n "$url" ]; then
    code=$(curl -s -o /dev/null -w '%{http_code}' -I --max-time 25 "$url")
  else
    code="no link in the answer"
  fi
  echo "task ${id:0:8}…: api ok=$ok $status $expires | fetching its model: HTTP $code"
  n=$((n+1))
done
