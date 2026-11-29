#!/usr/bin/env bash
# Fetch a list of public URLs (one per line in $1) into folder $2, politely, recording status codes.
set -u
LIST="$1"
OUT="$2"
mkdir -p "$OUT"
while IFS= read -r url; do
  [ -z "$url" ] && continue
  name=$(echo "$url" | sed -E 's#^https?://##; s#[^A-Za-z0-9._-]+#_#g' | cut -c1-150)
  code=$(curl -sS -L --max-time 60 -o "$OUT/$name.html" -w "%{http_code}" "$url" 2>/dev/null)
  echo "$code $(wc -c < "$OUT/$name.html") $url"
  sleep 1
done < "$LIST"
