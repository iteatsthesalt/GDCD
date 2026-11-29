#!/usr/bin/env python3
"""Tile every PNG in the current folder into numbered sheets (so each sheet stays small enough to look at).
usage: sheets.py <out prefix> <cols> <cell width px> <images per sheet>
"""
import glob
import os
import sys

from PIL import Image, ImageDraw

prefix, cols, cell, per = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
files = sorted(glob.glob("*.png"))
n = 0
for start in range(0, len(files), per):
    part = files[start:start + per]
    first = Image.open(part[0])
    ch = int(cell * first.height / first.width)
    rows = (len(part) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (ch + 14)), (20, 20, 24))
    d = ImageDraw.Draw(sheet)
    for i, f in enumerate(part):
        im = Image.open(f).convert("RGB").resize((cell, ch), Image.LANCZOS)
        x, y = (i % cols) * cell, (i // cols) * (ch + 14)
        sheet.paste(im, (x, y))
        d.text((x + 3, y + ch + 1), f[:-4], fill=(255, 230, 150))
    n += 1
    out = "%s_%d.jpg" % (prefix, n)
    sheet.save(out, quality=86)
    print(out, sheet.size, len(part))
