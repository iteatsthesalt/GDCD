#!/usr/bin/env python3
"""registry_diff.py <old assets.json> <new assets.json> : what changed in the asset registry."""
import json
import sys

old = json.load(open(sys.argv[1]))
new = json.load(open(sys.argv[2]))
for kind in ("props", "chars", "textures"):
    o, n = old.get(kind, {}), new.get(kind, {})
    added = [k for k in n if k not in o]
    removed = [k for k in o if k not in n]
    changed = [k for k in n if k in o and n[k] != o[k]]
    print("%-8s old=%d new=%d added=%s removed=%s changed=%s" % (kind, len(o), len(n), added, removed, changed))
