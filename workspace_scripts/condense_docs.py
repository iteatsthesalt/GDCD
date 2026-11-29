#!/usr/bin/env python3
"""Condense docs pages: drop 'Failure modes' sections and non-JSON code blocks (data only)."""
import os
import re
import sys

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
DROP_SECTIONS = ("failure modes",)
KEEP_LANGS = {"json", "text", ""}


def condense(text: str) -> str:
    lines = text.splitlines()
    res = []
    skip_level = None
    in_code = False
    keep_code = True
    for line in lines:
        if in_code:
            if keep_code:
                res.append(line)
            if line.startswith("```"):
                in_code = False
            continue
        m = re.match(r"^(#{1,6}) (.*)$", line)
        if m:
            level = len(m.group(1))
            title = m.group(2).strip().lower()
            if skip_level is not None and level <= skip_level:
                skip_level = None
            if skip_level is None and any(title.startswith(d) for d in DROP_SECTIONS):
                skip_level = level
                continue
        if skip_level is not None:
            if line.startswith("```"):
                # consume code block inside skipped section
                in_code = True
                keep_code = False
            continue
        if line.startswith("```"):
            lang = line[3:].strip().lower()
            in_code = True
            keep_code = lang in KEEP_LANGS
            if keep_code:
                res.append(line)
            continue
        res.append(line)
    text = "\n".join(res)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text


total_in = total_out = 0
for name in sorted(os.listdir(src)):
    if not name.endswith(".md"):
        continue
    raw = open(os.path.join(src, name), encoding="utf-8").read()
    c = condense(raw)
    open(os.path.join(out, name), "w").write(c)
    total_in += len(raw)
    total_out += len(c)
print(f"condensed {total_in} -> {total_out} chars")
for name in sorted(os.listdir(out)):
    n = len(open(os.path.join(out, name)).read())
    if name.startswith("api__") and not name.startswith("api__creative-lab"):
        print(f"{n:>7} {name}")
