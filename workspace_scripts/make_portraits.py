#!/usr/bin/env python3
"""UI portraits for every character, cut from the Meshy preview renders (upper body, dark backdrop)."""
import glob, os, sys
from PIL import Image

OUT = "/home/claude/ashroot/assets/ui/portraits"
os.makedirs(OUT, exist_ok=True)
ids = [os.path.basename(p)[:-4] for p in sorted(glob.glob("/home/claude/ashroot/assets/chars/*.glb"))]
n = 0
for cid in ids:
    cands = sorted(glob.glob(f"/home/claude/pipeline/out/{cid}/thumb_*.png")) + sorted(glob.glob(f"/home/claude/pipeline/chars/{cid}/thumb*.png"))
    if not cands:
        print("no thumb", cid)
        continue
    src = Image.open(cands[-1]).convert("RGBA")
    bg = Image.new("RGBA", src.size, (14, 14, 20, 255))
    bg.alpha_composite(src)
    im = bg.convert("RGB")
    w, h = im.size
    # bounding box of anything that is not backdrop, then a square crop of the upper two thirds
    px = im.load()
    xs, ys = [], []
    for y in range(0, h, 4):
        for x in range(0, w, 4):
            r, g, b = px[x, y]
            if abs(r - 14) + abs(g - 14) + abs(b - 20) > 40:
                xs.append(x)
                ys.append(y)
    if xs:
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        bh = y1 - y0
        side = int(max(min(bh * 0.72, h), 64))
        cx = (x0 + x1) // 2
        top = max(0, y0 - int(bh * 0.04))
        left = max(0, min(w - side, cx - side // 2))
        im = im.crop((left, top, left + side, min(h, top + side)))
    im = im.resize((512, 512), Image.LANCZOS)
    im.save(os.path.join(OUT, cid + ".jpg"), quality=88)
    n += 1
print("portraits", n, "->", OUT)
