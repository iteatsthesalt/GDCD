#!/usr/bin/env python3
"""Parse downloaded Meshy sitemaps into URL lists (data only; nothing is executed)."""
import os
import re
import sys
from collections import Counter, defaultdict

SRC = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)

LOCALES = {
    "cs", "de", "en", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "ph", "pl",
    "pt", "pt-BR", "pt-PT", "ru", "sv", "th", "tr", "uk", "vi", "zh", "zh-CN",
    "zh-TW", "zh-Hans", "zh-Hant", "ar", "da", "fi", "nb", "no", "ro", "hu", "el",
    "he", "ms", "bn", "ta", "fil",
}

loc_re = re.compile(r"<loc>\s*([^<\s]+)\s*</loc>")
summary = {}
all_en = set()
for name in sorted(os.listdir(SRC)):
    if not name.endswith(".xml"):
        continue
    with open(os.path.join(SRC, name), encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    locs = loc_re.findall(text)
    en = []
    for u in locs:
        m = re.match(r"https?://[^/]+/([^/?#]+)", u)
        seg = m.group(1) if m else ""
        if seg in LOCALES and seg != "en":
            continue
        en.append(u)
    en = sorted(set(en))
    summary[name] = (len(locs), len(en))
    with open(os.path.join(OUT, name.replace(".xml", ".urls.txt")), "w") as fh:
        fh.write("\n".join(en) + "\n")
    all_en.update(en)

print("file: total locs / english-or-unprefixed")
for k, (a, b) in summary.items():
    print(f"  {k}: {a} / {b}")

groups = defaultdict(list)
for u in sorted(all_en):
    m = re.match(r"https?://([^/]+)/?(?:en/)?([^/?#]*)", u)
    host, seg = (m.group(1), m.group(2)) if m else ("?", "?")
    groups[(host, seg)].append(u)

print("\nEnglish URL groups (host / first segment : count)")
for (host, seg), urls in sorted(groups.items(), key=lambda kv: (-len(kv[1]), kv[0])):
    print(f"  {host} /{seg} : {len(urls)}")
with open(os.path.join(OUT, "ALL_EN.urls.txt"), "w") as fh:
    fh.write("\n".join(sorted(all_en)) + "\n")
print(f"\nTotal unique English URLs: {len(all_en)}")
