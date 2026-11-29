#!/usr/bin/env python3
"""Download thumbnails / images of existing account tasks and build labelled contact sheets."""
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw

ACC = "/home/claude/research_notes/account"
OUT = "/home/claude/dl/previews"
os.makedirs(OUT, exist_ok=True)


def fetch(url, path):
    if os.path.exists(path) and os.path.getsize(path) > 500:
        return True
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "60", "-o", path, url])
    return r.returncode == 0 and os.path.exists(path) and os.path.getsize(path) > 500


def load(name):
    doc = json.load(open(os.path.join(ACC, name)))
    return [(it.get("raw") or it) for it in (doc.get("result") or {}).get("items", [])]


def sheet(entries, out_path, cell=300, cols=6):
    rows = (len(entries) + cols - 1) // cols
    img = Image.new("RGB", (cols * cell, rows * (cell + 34)), (24, 24, 28))
    d = ImageDraw.Draw(img)
    for i, (label, path) in enumerate(entries):
        x, y = (i % cols) * cell, (i // cols) * (cell + 34)
        try:
            im = Image.open(path).convert("RGB")
            im.thumbnail((cell - 6, cell - 6))
            img.paste(im, (x + 3, y + 3))
        except Exception as exc:  # noqa: BLE001
            d.text((x + 6, y + 40), f"ERR {exc}"[:40], fill=(255, 80, 80))
        d.text((x + 4, y + cell + 2), label[:46], fill=(255, 230, 150))
        d.text((x + 4, y + cell + 16), label[46:92], fill=(200, 200, 200))
    img.save(out_path, quality=88)
    print("sheet", out_path, img.size, len(entries))


which = sys.argv[1]
if which == "models":
    entries = []
    n = 0
    for fname in ("image-to-3d.p1.json", "text-to-3d.p1.json"):
        for raw in load(fname):
            tid = raw.get("id")
            url = raw.get("thumbnail_url")
            name = (raw.get("name") or raw.get("prompt") or "")[:60]
            tex = len(raw.get("texture_urls") or [])
            if not url:
                continue
            p = os.path.join(OUT, f"m_{tid}.png")
            if fetch(url, p):
                n += 1
                entries.append((f"{n}:{tid[:8]} t{tex} {raw.get('mode') or ''} {name}", p))
    sheet(entries, os.path.join(OUT, "sheet_models.jpg"))
    with open(os.path.join(OUT, "models_index.txt"), "w") as fh:
        for label, _ in entries:
            fh.write(label + "\n")
else:
    seen = set()
    entries = []
    n = 0
    for raw in load("text-to-image.p1.json") + load("image-to-image.p1.json"):
        tid = raw.get("id")
        if tid in seen:
            continue
        seen.add(tid)
        urls = raw.get("image_urls") or []
        if not urls:
            continue
        p = os.path.join(OUT, f"i_{tid}.png")
        if fetch(urls[0], p):
            n += 1
            prompt = (raw.get("prompt") or "").replace("\n", " ")
            entries.append((f"{n}:{tid[:8]} {prompt[:80]}", p))
    half = (len(entries) + 1) // 2
    sheet(entries[:half], os.path.join(OUT, "sheet_images_a.jpg"), cell=260, cols=6)
    sheet(entries[half:], os.path.join(OUT, "sheet_images_b.jpg"), cell=260, cols=6)
    with open(os.path.join(OUT, "images_index.txt"), "w") as fh:
        for label, _ in entries:
            fh.write(label + "\n")
