#!/usr/bin/env bash
# Download the English per-section gz sitemaps (content ones + first models image map).
set -u
OUT=/home/claude/dl/meshy_sitemap/en
mkdir -p "$OUT"
names=(
  sitemap-blog-en sitemap-features-en sitemap-3d-tools-en sitemap-static-en
  sitemap-tags-en sitemap-videos-en sitemap-3d-glossary-en sitemap-animation-library-en
  sitemap-topics-en sitemap-templates-en sitemap-category-en sitemap-subcategory-en
  sitemap-images-static-en sitemap-images-models-en
)
for n in "${names[@]}"; do
  code=$(curl -sS --max-time 120 -o "$OUT/$n.xml.gz" -w "%{http_code}" "https://www.meshy.ai/$n.xml.gz")
  if gzip -t "$OUT/$n.xml.gz" 2>/dev/null; then
    gunzip -f "$OUT/$n.xml.gz"
  else
    mv "$OUT/$n.xml.gz" "$OUT/$n.xml"
  fi
  echo "$n -> $code ($(wc -c < "$OUT/$n.xml") bytes, $(grep -o '<loc>' "$OUT/$n.xml" | wc -l) locs)"
done
