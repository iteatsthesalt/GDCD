#!/usr/bin/env python3
"""Split llms-full.txt into one file per docs page and print a table (data only)."""
import os
import re
import sys

full_path, out_dir = sys.argv[1], sys.argv[2]
os.makedirs(out_dir, exist_ok=True)
full = open(full_path, encoding="utf-8", errors="replace").read()

# Pages are introduced by an H1 followed (within a few lines) by "Source: <url>".
pat = re.compile(r"^# (?P<title>[^\n]+)\n(?:[^\n]*\n){0,4}?Source: (?P<url>\S+)\n", re.M)
marks = list(pat.finditer(full))
print("pages found:", len(marks))
head = full[: marks[0].start()] if marks else full
open(os.path.join(out_dir, "_preamble.md"), "w").write(head)
print(f"preamble chars: {len(head)}")
rows = []
for i, m in enumerate(marks):
    end = marks[i + 1].start() if i + 1 < len(marks) else len(full)
    body = full[m.start():end]
    url = m.group("url")
    slug = re.sub(r"^https?://[^/]+/", "", url).strip("/").replace("/", "__") or "index"
    path = os.path.join(out_dir, slug + ".md")
    open(path, "w").write(body)
    rows.append((slug, len(body), m.group("title").strip()))
for slug, n, title in rows:
    print(f"{n:>7}  {slug}  |  {title[:70]}")
print("total chars in pages:", sum(r[1] for r in rows))
