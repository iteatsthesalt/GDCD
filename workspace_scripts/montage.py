#!/usr/bin/env python3
"""Tile PNGs into one labelled contact sheet. Usage: montage.py <out.jpg> <cell_px> <cols> <img>..."""
import os
import sys

from PIL import Image, ImageDraw

out, cell, cols = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
files = sys.argv[4:]
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * (cell + 18)), (20, 20, 24))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    x, y = (i % cols) * cell, (i // cols) * (cell + 18)
    try:
        im = Image.open(f).convert("RGB")
        im.thumbnail((cell, cell))
        sheet.paste(im, (x, y))
    except Exception as exc:  # noqa: BLE001
        d.text((x + 4, y + 20), str(exc)[:40], fill=(255, 80, 80))
    d.text((x + 4, y + cell + 3), os.path.basename(f)[:int(cell / 6.2)], fill=(255, 230, 150))
sheet.save(out, quality=88)
print(out, sheet.size)
