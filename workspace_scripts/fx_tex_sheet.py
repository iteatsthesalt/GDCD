#!/usr/bin/env python3
"""Contact sheet of the effect textures over mid-grey, so white and dark marks both show.
usage: fx_tex_sheet.py <out.jpg> [cell=128] [cols=9]
"""
import glob
import os
import sys

from PIL import Image, ImageDraw

out = sys.argv[1]
cell = int(sys.argv[2]) if len(sys.argv) > 2 else 128
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 9
files = sorted(glob.glob("/home/claude/ashroot/assets/tex/fx/*.png")) + ["/home/claude/ashroot/assets/ui/status_icons.png"]
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell, rows * (cell + 14)), (70, 70, 78))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(f).convert("RGBA")
    im.thumbnail((cell - 4, cell - 4), Image.LANCZOS)
    x = (i % cols) * cell + (cell - im.width) // 2
    y = (i // cols) * (cell + 14) + (cell - im.height) // 2
    sheet.paste(im, (x, y), im)
    d.text(((i % cols) * cell + 2, (i // cols) * (cell + 14) + cell), os.path.basename(f)[:-4], fill=(255, 230, 150))
sheet.save(out, quality=88)
print(out, sheet.size, len(files))
