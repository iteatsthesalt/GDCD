#!/usr/bin/env python3
"""Print one result URL from a saved meshy envelope. Usage: json_url.py <json> <key>"""
import json
import sys

doc = json.load(open(sys.argv[1]))
task = doc["result"]["task"]
raw = task.get("raw") or {}
res = raw.get("result") or {}
print(res.get(sys.argv[2], ""))
