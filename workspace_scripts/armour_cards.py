#!/usr/bin/env python3
"""Draw each armour piece alone from the front, the left side and the top, with its size, so that the
fitting tool's rotations can be chosen by looking rather than guessing.

Usage: armour_cards.py <out.jpg> <asset id> [...]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
import orthoview as ov  # noqa: E402

OUT = "/home/claude/pipeline/out"


def card(aid, px=250):
    m = glbmesh.load(f"{OUT}/{aid}/model.glb")
    mn, mx = m["pos"].min(axis=0), m["pos"].max(axis=0)
    pos, nrm = ov.sample(m, 260000)
    c = (mn + mx) / 2
    half = float((mx - mn).max()) * 0.56
    col = np.tile([200.0, 205.0, 215.0], (len(pos), 1))
    rel = pos - c
    views = []
    for which in ("front", "left", "top", "back"):
        img = ov.view(rel, nrm, col, which, (-half, half, -half, half), (px, px))
        views.append(ov.label(img, which))
    strip = ov.row(views)
    size = np.round(mx - mn, 3)
    ov.label(strip, f"{aid}  size x{size[0]} y{size[1]} z{size[2]}  centre {np.round(c, 3)}", (255, 220, 120))
    print(aid, "min", np.round(mn, 3), "max", np.round(mx, 3), "size", size)
    return strip


def main():
    out = sys.argv[1]
    strips = [card(a) for a in sys.argv[2:]]
    ov.stack(strips).save(out, quality=88)
    print("wrote", out)


if __name__ == "__main__":
    main()
