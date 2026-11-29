#!/usr/bin/env python3
"""manifest_diff.py : the working asset manifest (pipeline/) against the copy shipped in the project (ashroot/tools/)."""
import json
import os


def ids(path):
    m = json.load(open(path, encoding="utf-8"))
    items = m.get("assets", m) if isinstance(m, dict) else m
    if isinstance(items, dict):
        return set(items.keys()), m
    return {a["id"] if isinstance(a, dict) else a for a in items}, m


A = "/home/claude/pipeline/manifest.json"
B = "/home/claude/ashroot/tools/manifest.json"
a, ma = ids(A)
b, mb = ids(B)
print("pipeline: %d assets (%d bytes)   project copy: %d assets (%d bytes)" % (len(a), os.path.getsize(A), len(b), os.path.getsize(B)))
print("only in pipeline:", sorted(a - b))
print("only in project copy:", sorted(b - a))
for name in ("make_manifest.py",):
    pa = "/home/claude/pipeline/" + name
    pb = "/home/claude/ashroot/tools/" + name
    same = open(pa, encoding="utf-8").read() == open(pb, encoding="utf-8").read()
    print("%s: %s (pipeline %d bytes, project %d bytes)" % (name, "same" if same else "DIFFERENT", os.path.getsize(pa), os.path.getsize(pb)))
print("top-level keys:", list(ma.keys())[:8] if isinstance(ma, dict) else type(ma))
