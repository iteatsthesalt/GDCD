#!/usr/bin/env python3
"""px_stats.py <image> [x y w h] : mean colour of an image (or of a box in it), and for RGBA the alpha-weighted mean."""
import sys

import numpy as np
from PIL import Image

im = Image.open(sys.argv[1])
a = np.asarray(im.convert("RGBA")).astype(float)
if len(sys.argv) >= 6:
    x, y, w, h = [int(v) for v in sys.argv[2:6]]
    a = a[y:y + h, x:x + w]
rgb = a[..., :3]
al = a[..., 3:4] / 255.0
print("size", im.size, "mode", im.mode)
print("mean rgb        %s" % np.round(rgb.reshape(-1, 3).mean(0), 1))
if al.sum() > 0:
    print("alpha-weighted  %s  mean alpha %.3f max alpha %.3f" % (np.round((rgb * al).reshape(-1, 3).sum(0) / al.sum(), 1), al.mean(), al.max()))
print("max rgb         %s" % rgb.reshape(-1, 3).max(0))
