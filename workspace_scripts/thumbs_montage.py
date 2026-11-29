#!/usr/bin/env python3
"""thumbs_montage.py <out.jpg> <cell> <cols> <asset_id>...  — montage of pipeline thumbnails with labels."""
import sys, os, glob
from PIL import Image, ImageDraw

out, cell, cols = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
ids = sys.argv[4:]
tiles = []
for a in ids:
    cands = sorted(glob.glob(f"/home/claude/pipeline/out/{a}/thumb_*.png")) + sorted(glob.glob(f"/home/claude/pipeline/chars/{a}/thumb*.png"))
    if not cands:
        cands = sorted(glob.glob(f"/home/claude/pipeline/out/{a}/concept.png"))
    im = Image.new("RGB", (cell, cell), (30, 30, 34))
    if cands:
        try:
            src = Image.open(cands[-1]).convert("RGBA")
            bg = Image.new("RGBA", src.size, (40, 40, 46, 255))
            bg.alpha_composite(src)
            src = bg.convert("RGB")
            src.thumbnail((cell, cell))
            im.paste(src, ((cell - src.width) // 2, (cell - src.height) // 2))
        except Exception as e:
            print("ERR", a, e)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, cell, 14], fill=(0, 0, 0))
    d.text((3, 1), a, fill=(255, 220, 120))
    tiles.append(im)
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * cell), (10, 10, 12))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * cell, (i // cols) * cell))
sheet.save(out, quality=85)
print(out, sheet.size)
