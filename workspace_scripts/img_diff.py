#!/usr/bin/env python3
"""Mean absolute difference between two renders, overall and on a coarse grid (0-255 scale).
Usage: img_diff.py a.png b.png"""
import sys
from PIL import Image, ImageChops, ImageStat

a = Image.open(sys.argv[1]).convert("RGB")
b = Image.open(sys.argv[2]).convert("RGB")
d = ImageChops.difference(a, b)
st = ImageStat.Stat(d)
print("size %s  mean abs diff per channel: %s  max: %s" % (a.size, [round(m, 2) for m in st.mean], [e[1] for e in d.getextrema()]))
print("mean brightness a=%.2f b=%.2f" % (sum(ImageStat.Stat(a).mean) / 3, sum(ImageStat.Stat(b).mean) / 3))
W, H = a.size
cols, rows = 8, 4
for r in range(rows):
    row = []
    for c in range(cols):
        box = (c * W // cols, r * H // rows, (c + 1) * W // cols, (r + 1) * H // rows)
        row.append("%5.1f" % (sum(ImageStat.Stat(d.crop(box)).mean) / 3))
    print("   " + " ".join(row))
