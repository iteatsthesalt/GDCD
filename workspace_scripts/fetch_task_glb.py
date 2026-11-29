#!/usr/bin/env python3
"""Download animation_glb_url from a saved meshy JSON envelope. Usage: fetch_task_glb.py <json> <out.glb>"""
import json
import subprocess
import sys

doc = json.load(open(sys.argv[1]))
task = doc["result"]["task"]
raw = task.get("raw") or {}
url = (raw.get("result") or {}).get("animation_glb_url")
if not url:
    print("no animation_glb_url")
    sys.exit(1)
r = subprocess.run(["curl", "-s", "-L", "--max-time", "600", "-o", sys.argv[2], url])
print("curl exit", r.returncode)
