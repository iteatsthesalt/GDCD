#!/usr/bin/env python3
"""Mean brightness of the tiling textures (to calibrate material tints)."""
import glob, os
import numpy as np
from PIL import Image

for p in sorted(glob.glob("/home/claude/ashroot/assets/tex/*_albedo.jpg")):
    a = np.asarray(Image.open(p).convert("RGB").resize((256, 256))).astype(float) / 255.0
    lin = a ** 2.2
    lum = 0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2]
    print(f"{os.path.basename(p):32s} mean_rgb={a.mean(axis=(0, 1)).round(3)} linear_lum={lum.mean():.4f} p95={np.percentile(lum, 95):.3f}")
