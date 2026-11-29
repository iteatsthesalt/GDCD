#!/usr/bin/env python3
"""Where a body shows through a piece laid over it: a small table, by height and by direction round the body.

Seen from above, the body and the piece are cut into narrow wedges round an upright axis. In each wedge the
piece's outer surface is the farthest the piece reaches from the axis; a body that reaches farther pokes through
there. Each cell is by how many millimetres the body sticks out past the piece (worst wedge of that direction);
'-' means the piece covers the body there, '.' means there is no piece or no body there.

    fit_poke.py <who> <slot> [x half-width of the body part = 0.2] [axis x = 0] [axis z = middle of the piece]

Directions are seen from above: F front, FL front-left (the wearer's left), L, BL, B, BR, R, FR.
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import armour_fit as af  # noqa: E402
import glbmesh  # noqa: E402
import orthoview as ov  # noqa: E402

who, slot = sys.argv[1], sys.argv[2]
half = float(sys.argv[3]) if len(sys.argv) > 3 else 0.2
body = glbmesh.load(af.body_file(who))
bp, _bn = ov.sample(body, 600000)
pts = []
for pl in af.placements(who, body):
    if pl["slot"] != slot or (pl.get("cut", {}).get("keep") == "below" and not pl.get("side")):
        continue
    pp, _pn = ov.sample(glbmesh.load(af.piece_file(pl["asset"])), 400000)
    if pl.get("side"):
        cut = pl["cut"]
        pp = pp[pp[:, cut["axis"]] >= cut["at"]] if cut["keep"] == "above" else pp[pp[:, cut["axis"]] < cut["at"]]
    pts.append(pp @ pl["m"][:3, :3].T + pl["m"][:3, 3])
pp = np.concatenate(pts)
ax = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
core = pp[np.abs(pp[:, 0] - ax) < half]
az = float(sys.argv[5]) if len(sys.argv) > 5 else float((core[:, 2].min() + core[:, 2].max()) / 2)
lo, hi = core.min(axis=0), core.max(axis=0)
print(f"{who} {slot}: piece (within {half} of x {ax:+.2f}) y {lo[1]:+.3f}..{hi[1]:+.3f}  z {lo[2]:+.3f}..{hi[2]:+.3f}; axis x {ax:+.3f} z {az:+.3f}")
b = bp[(np.abs(bp[:, 0] - ax) < half) & (bp[:, 1] > lo[1]) & (bp[:, 1] < hi[1])]


def polar(p):
    r = np.hypot(p[:, 0] - ax, p[:, 2] - az)
    a = np.degrees(np.arctan2(p[:, 0] - ax, p[:, 2] - az)) % 360.0      # 0 = front, 90 = the wearer's left
    return r, a


WEDGE = 9.0
br, ba = polar(b)
pr, pa = polar(core)
names = ["F", "FL", "L", "BL", "B", "BR", "R", "FR"]
print("height        " + "  ".join(f"{n:>4s}" for n in names))
step = 0.03
y = hi[1]
worst_all = 0.0
while y > lo[1] + 1e-6:
    brow = (b[:, 1] <= y) & (b[:, 1] > y - step)
    prow = (core[:, 1] <= y) & (core[:, 1] > y - step)
    cells = []
    for s in range(8):
        worst, seen = None, False
        for w in np.arange(s * 45.0 - 22.5, s * 45.0 + 22.5, WEDGE):
            a0 = w % 360.0
            bsel = brow & (((ba - a0) % 360.0) < WEDGE)
            psel = prow & (((pa - a0) % 360.0) < WEDGE)
            if bsel.sum() < 6 or psel.sum() < 6:
                continue
            seen = True
            out = float(np.percentile(br[bsel], 97) - np.percentile(pr[psel], 97))
            worst = out if worst is None else max(worst, out)
        if not seen:
            cells.append("   .")
        else:
            cells.append(f"{int(round(worst * 1000)):+4d}")       # + sticks out, - covered with that much room
            worst_all = max(worst_all, worst)
    print(f"{y - step:+.2f}..{y:+.2f}  " + "  ".join(cells))
    y -= step
print(f"worst: the body sticks out {worst_all * 1000:.0f} mm past the piece")
