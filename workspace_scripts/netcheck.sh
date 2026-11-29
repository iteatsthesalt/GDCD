#!/usr/bin/env bash
# Check which Meshy-related hosts are reachable from this workspace.
echo "== proxy status =="
curl -sS --max-time 15 "$HTTPS_PROXY/__agentproxy/status" 2>&1 | head -40
echo
echo "== README =="
head -80 ~/.ccr/README.md 2>/dev/null
echo
echo "== reachability =="
urls=(
  "https://www.meshy.ai/"
  "https://www.meshy.ai/sitemap.xml"
  "https://www.meshy.ai/robots.txt"
  "https://docs.meshy.ai/"
  "https://docs.meshy.ai/llms.txt"
  "https://docs.meshy.ai/llms-full.txt"
  "https://api.meshy.ai/openapi/v2/text-to-3d"
  "https://github.com/"
  "https://github.com/godotengine/godot/releases"
  "https://downloads.tuxfamily.org/"
  "https://pypi.org/simple/"
  "https://registry.npmjs.org/"
)
for u in "${urls[@]}"; do
  code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 20 "$u")
  echo "$u -> $code"
done
