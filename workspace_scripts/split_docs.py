#!/usr/bin/env python3
"""Inspect docs llms.txt / llms-full.txt structure (data only)."""
import re
import sys

idx_path, full_path = sys.argv[1], sys.argv[2]
idx = open(idx_path, encoding="utf-8", errors="replace").read()
full = open(full_path, encoding="utf-8", errors="replace").read()

print("== llms.txt first 40 lines ==")
for line in idx.splitlines()[:40]:
    print(line[:220])

links = re.findall(r"\[([^\]]+)\]\((https?://[^)]+)\)", idx)
print(f"\nindex links: {len(links)}")
seg_counts = {}
for _, url in links:
    m = re.match(r"https?://[^/]+/([^/]+)/?([^/]*)", url)
    key = "/".join([m.group(1), m.group(2)]) if m else url
    seg_counts[key] = seg_counts.get(key, 0) + 1
for k, v in sorted(seg_counts.items(), key=lambda kv: -kv[1]):
    print(f"  {k}: {v}")

print("\n== llms-full.txt structure ==")
print("chars:", len(full))
heads = [m for m in re.finditer(r"^# .*$", full, flags=re.M)]
print("H1 count:", len(heads))
srcs = re.findall(r"^Source: (\S+)$", full, flags=re.M)
print("Source lines:", len(srcs))
for s in srcs[:15]:
    print("  ", s)
print("\n== llms-full.txt first 60 lines ==")
for line in full.splitlines()[:60]:
    print(line[:200])
