#!/usr/bin/env python3
"""Contact sheets of every pipeline output thumbnail / concept. Usage: thumb_sheet.py <out_prefix> [per_sheet]"""
import glob
import os
import sys

from PIL import Image, ImageDraw

OUT = "/home/claude/pipeline/out"
prefix = sys.argv[1]
per = int(sys.argv[2]) if len(sys.argv) > 2 else 48
items = []
for d in sorted(os.listdir(OUT)):
    full = os.path.join(OUT, d)
    thumbs = sorted(glob.glob(os.path.join(full, "thumb_*.png")))
    if thumbs:
        items.append((d, thumbs[-1]))
    elif os.path.exists(os.path.join(full, "concept.png")):
        items.append((d, os.path.join(full, "concept.png")))
cell, cols = 230, 8
for s in range(0, len(items), per):
    chunk = items[s:s + per]
    rows = (len(chunk) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + 16)), (30, 30, 36))
    d = ImageDraw.Draw(sheet)
    for i, (name, path) in enumerate(chunk):
        x, y = (i % cols) * cell, (i // cols) * (cell + 16)
        try:
            im = Image.open(path).convert("RGBA")
            bg = Image.new("RGBA", im.size, (58, 60, 70, 255))
            im = Image.alpha_composite(bg, im).convert("RGB")
            im.thumbnail((cell - 4, cell - 4))
            sheet.paste(im, (x + 2, y + 2))
        except Exception as exc:  # noqa: BLE001
            d.text((x + 4, y + 30), str(exc)[:30], fill=(255, 80, 80))
        d.text((x + 3, y + cell + 1), name[:34], fill=(255, 230, 150))
    path = f"{prefix}_{s // per}.jpg"
    sheet.save(path, quality=86)
    print(path, sheet.size, len(chunk))
