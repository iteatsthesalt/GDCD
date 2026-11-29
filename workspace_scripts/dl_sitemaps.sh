#!/usr/bin/env bash
# Download every Meshy sub-sitemap into the isolated sitemap folder.
set -u
OUT=/home/claude/dl/meshy_sitemap
for name in blog features 3d-tools static tags videos 3d-glossary animation-library topics templates images; do
  code=$(curl -sS --max-time 120 -o "$OUT/sitemap-$name.xml" -w "%{http_code}" "https://www.meshy.ai/sitemap-$name.xml")
  echo "sitemap-$name.xml -> $code ($(wc -c < "$OUT/sitemap-$name.xml") bytes)"
done
code=$(curl -sS --max-time 120 -o "$OUT/help-sitemap.xml" -w "%{http_code}" "https://help.meshy.ai/sitemap.xml")
echo "help-sitemap.xml -> $code ($(wc -c < "$OUT/help-sitemap.xml") bytes)"
