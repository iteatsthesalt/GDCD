#!/usr/bin/env python3
"""compact_list.py <attachment> : print the master effects list compactly (sections, groups, items on one line each group)."""
import re
import sys

src = open(sys.argv[1], encoding="utf-8").read().split("\n")
section = ""
group = ""
items = []
out = []


def flush():
    global items
    if items:
        out.append("  [%s] %s" % (group, " | ".join(items)))
    items = []


for raw in src:
    line = raw.strip()
    if not line:
        continue
    if line.startswith("###"):
        flush()
        section = re.sub(r"\\", "", line.lstrip("# ").strip())
        group = ""
        out.append("## " + section)
    elif line.startswith("* ") or line.startswith("- "):
        items.append(line[2:].strip())
    elif line.startswith("|"):
        flush()
        out.append("  TABLE " + line)
    else:
        flush()
        group = line
if items:
    flush()
print("\n".join(out))
