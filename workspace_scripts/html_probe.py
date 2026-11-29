#!/usr/bin/env python3
"""Probe saved HTML for API endpoints, model links and asset URL patterns (data only)."""
import os
import re
import sys
from collections import Counter

folder = sys.argv[1]
pats = {
    "api": re.compile(r"https://api\.meshy\.ai[A-Za-z0-9/_\-.?=&%]*"),
    "assets": re.compile(r"https://assets\.meshy\.ai[A-Za-z0-9/_\-.?=&%]*"),
    "cdn": re.compile(r"https://cdn\.meshy\.ai[A-Za-z0-9/_\-.?=&%]*"),
    "model_pages": re.compile(r"/(?:en/)?3d-models/[A-Za-z0-9\-_%]+"),
    "paths": re.compile(r"href=\"(/[A-Za-z0-9/_\-]*)\""),
}
for name in sorted(os.listdir(folder)):
    if not name.endswith(".html"):
        continue
    text = open(os.path.join(folder, name), encoding="utf-8", errors="replace").read()
    title = re.search(r"<title[^>]*>(.*?)</title>", text, re.S)
    print(f"\n=== {name} ({len(text)} chars) title={title.group(1)[:100] if title else None}")
    for key, pat in pats.items():
        found = Counter(pat.findall(text))
        if key in ("assets", "cdn"):
            exts = Counter(re.sub(r"\?.*$", "", u).rsplit(".", 1)[-1][:6] for u in found)
            print(f"  {key}: {len(found)} unique; ext counts: {dict(exts.most_common(8))}")
            for u in list(found)[:3]:
                print("     ", u[:160])
        elif key == "paths":
            tops = Counter("/" + p.strip("/").split("/")[0] for p in found)
            print(f"  hrefs: {len(found)} unique; top-level: {dict(tops.most_common(40))}")
        else:
            print(f"  {key}: {len(found)} unique")
            for u in list(found)[:12]:
                print("     ", u[:160])
