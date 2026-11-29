#!/usr/bin/env python3
"""One line per Meshy CLI resource: name, kind, verbs, summary."""
import json
import subprocess

p = subprocess.run(["meshy", "resources"], capture_output=True, text=True, timeout=60)
doc = json.loads(p.stdout)
for it in doc["result"]["items"]:
    print(f"{it['name']:26s} {it.get('kind', ''):8s} {','.join(it.get('verbs', [])):40s} {it.get('summary', '')[:90]}")
