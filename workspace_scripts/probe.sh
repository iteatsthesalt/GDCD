#!/usr/bin/env bash
# Probe a handful of Meshy URLs to see which respond to a plain request.
set -u
cd /home/claude
bash /home/claude/scripts/dl_sitemaps.sh
echo "== robots user-agents =="
grep -i "^user-agent" /home/claude/dl/meshy_sitemap/robots.txt | sort | uniq -c
echo "== probes =="
urls=(
  "https://www.meshy.ai/use-cases/free-game-assets"
  "https://www.meshy.ai/pricing"
  "https://www.meshy.ai/features/text-to-3d"
  "https://www.meshy.ai/discover"
  "https://www.meshy.ai/blog"
  "https://www.meshy.ai/api"
  "https://www.meshy.ai/integrations/godot"
  "https://help.meshy.ai/"
  "https://docs.meshy.ai/en/api/quick-start"
  "https://docs.meshy.ai/en/api/quick-start.md"
)
for u in "${urls[@]}"; do
  code=$(curl -s -o /dev/null -w "%{http_code} %{size_download}" --max-time 25 "$u")
  echo "$u -> $code"
done
