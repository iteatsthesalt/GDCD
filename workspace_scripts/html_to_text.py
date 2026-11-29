#!/usr/bin/env python3
"""Convert saved HTML files to readable text and collect internal links (data only)."""
import os
import re
import sys
from html.parser import HTMLParser

SKIP = {"script", "style", "noscript", "svg", "template", "iframe"}
BLOCK = {"p", "div", "section", "article", "li", "ul", "ol", "br", "tr", "table",
         "h1", "h2", "h3", "h4", "h5", "h6", "header", "footer", "main", "nav", "summary", "details"}


class Extractor(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out = []
        self.skip = 0
        self.links = set()

    def handle_starttag(self, tag, attrs):
        if tag in SKIP:
            self.skip += 1
            return
        a = dict(attrs)
        if tag == "a" and a.get("href"):
            self.links.add(a["href"])
        if tag in ("h1", "h2", "h3", "h4"):
            self.out.append("\n\n" + "#" * int(tag[1]) + " ")
        elif tag == "li":
            self.out.append("\n- ")
        elif tag in BLOCK:
            self.out.append("\n")

    def handle_endtag(self, tag):
        if tag in SKIP:
            self.skip = max(0, self.skip - 1)
        elif tag in BLOCK:
            self.out.append("\n")

    def handle_data(self, data):
        if not self.skip:
            self.out.append(data)


def convert(path):
    raw = open(path, encoding="utf-8", errors="replace").read()
    ex = Extractor()
    try:
        ex.feed(raw)
    except Exception:  # noqa: BLE001
        pass
    text = "".join(ex.out)
    text = re.sub(r"[ \t\r\f\v]+", " ", text)
    text = re.sub(r" ?\n ?", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text).strip()
    return text, ex.links


src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
all_links = set()
for name in sorted(os.listdir(src)):
    if not name.endswith(".html"):
        continue
    text, links = convert(os.path.join(src, name))
    all_links |= links
    open(os.path.join(out, name[:-5] + ".txt"), "w").write(text)
    print(f"{len(text):>7} chars  {name}")
internal = sorted({l.split("#")[0].split("?")[0] for l in all_links if l.startswith("/")})
external = sorted({l for l in all_links if l.startswith("http") and "www.meshy.ai" not in l})
open(os.path.join(out, "_internal_links.txt"), "w").write("\n".join(internal) + "\n")
open(os.path.join(out, "_external_links.txt"), "w").write("\n".join(external) + "\n")
print(f"internal links: {len(internal)}; external links: {len(external)}")
