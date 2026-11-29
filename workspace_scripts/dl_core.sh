#!/usr/bin/env bash
# Download Meshy sitemap, robots and full developer docs into isolated folders.
set -u
mkdir -p /home/claude/dl/meshy_sitemap /home/claude/dl/meshy_docs /home/claude/reports /home/claude/research_notes
cd /home/claude/dl/meshy_sitemap
curl -sS --max-time 60 -o sitemap.xml https://www.meshy.ai/sitemap.xml
curl -sS --max-time 30 -o robots.txt https://www.meshy.ai/robots.txt
cd /home/claude/dl/meshy_docs
curl -sS --max-time 60 -o llms.txt https://docs.meshy.ai/llms.txt
curl -sS --max-time 180 -o llms-full.txt https://docs.meshy.ai/llms-full.txt
wc -c /home/claude/dl/meshy_sitemap/* /home/claude/dl/meshy_docs/*
echo "== relay failures =="
curl -sS --max-time 15 "$HTTPS_PROXY/__agentproxy/status" > /home/claude/dl/proxy_status.json
python3 -I -c "import json; d=json.load(open('/home/claude/dl/proxy_status.json')); print(json.dumps(d.get('recentRelayFailures'), indent=1))"
