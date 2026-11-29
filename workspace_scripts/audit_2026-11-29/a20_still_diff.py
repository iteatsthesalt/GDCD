#!/usr/bin/env python3
"""Compare the same still taken before and after the texture-format change.
usage: a20_still_diff.py <before.png> <after.png> [more pairs...]
Prints the mean absolute difference (0..255), PSNR in dB, and the share of pixels that differ by more than 8 levels."""
import sys
import numpy as np
from PIL import Image

args = sys.argv[1:]
for i in range(0, len(args) - 1, 2):
    a = np.asarray(Image.open(args[i]).convert("RGB"), dtype=np.float64)
    b = np.asarray(Image.open(args[i + 1]).convert("RGB"), dtype=np.float64)
    if a.shape != b.shape:
        print(args[i].split("/")[-1], "sizes differ", a.shape, b.shape)
        continue
    d = np.abs(a - b)
    mse = float(np.mean((a - b) ** 2))
    psnr = float("inf") if mse == 0 else 10 * np.log10(255.0 ** 2 / mse)
    over8 = float(np.mean(d.max(axis=2) > 8)) * 100
    print("%s: mean abs diff %.3f of 255, PSNR %.1f dB, pixels off by more than 8 levels: %.2f%%, largest diff %d"
          % (args[i].split("/")[-1], float(d.mean()), psnr, over8, int(d.max())))
