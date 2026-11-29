#!/usr/bin/env python3
"""Makes every effect texture for ASHROOT: particle sprites, ground marks, shader noise and the
status-icon sheet.

Two kinds of source:
  * drawn here from nothing (numpy + Pillow): dots, sparks, smoke, flames, shards, runes, ripples ...
  * eight flat marks painted by Meshy text-to-image (magic circles, frost, roots, scorch, cracks,
    blood). Meshy paints them white-on-black or black-on-white; here they are turned into masks.
    Their source images are not shipped; without them the drawn stand-ins are written instead.

Usage: make_fx_textures.py [out_dir] [meshy_marks_dir]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(GAME, "assets", "tex", "fx")
MARKS = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/pipeline/out"
UI = os.path.join(GAME, "assets", "ui")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)
made = []


# ------------------------------------------------------------------------------------------ helpers
def grid(w, h=None):
    """x, y in -1..1 across the image, plus radius and angle"""
    h = h or w
    y, x = np.mgrid[0:h, 0:w].astype(np.float64)
    x = (x + 0.5) / w * 2.0 - 1.0
    y = (y + 0.5) / h * 2.0 - 1.0
    return x, y, np.hypot(x, y), np.arctan2(y, x)


def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0 + 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tile_noise(n, power=1.8, seed=0):
    """periodic fractal noise in 0..1 (random spectrum with a 1/f fall-off, so it tiles exactly)"""
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(n)
    fx, fy = np.meshgrid(f, f)
    k = np.hypot(fx, fy)
    k[0, 0] = 1.0
    spec = (r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) / k ** power
    spec[0, 0] = 0.0
    img = np.real(np.fft.ifft2(spec))
    img -= img.min()
    return img / (img.max() + 1e-9)


def cells(n, count=28, seed=0):
    """tiling cellular noise: distance to the nearest point, and the gap to the second nearest"""
    r = np.random.default_rng(seed)
    pts = r.uniform(0, 1, (count, 2))
    y, x = np.mgrid[0:n, 0:n].astype(np.float64) / n
    d1 = np.full((n, n), 9.0)
    d2 = np.full((n, n), 9.0)
    for px, py in pts:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        dx = np.minimum(dx, 1.0 - dx)
        dy = np.minimum(dy, 1.0 - dy)
        d = np.hypot(dx, dy)
        d2 = np.where(d < d1, d1, np.minimum(d2, d))
        d1 = np.minimum(d1, d)
    return d1 / d1.max(), np.clip((d2 - d1) / (d2 - d1).max(), 0, 1)


def save(name, alpha, rgb=(1.0, 1.0, 1.0), folder=None, glow=False):
    """glow=True also writes the shape into the colour channels (black outside it): a mark that
    lights up is added to the floor by its colour, not by its alpha"""
    a = np.clip(alpha, 0.0, 1.0)
    h, w = a.shape
    img = np.zeros((h, w, 4), dtype=np.uint8)
    if isinstance(rgb, np.ndarray):
        img[..., :3] = np.clip(rgb, 0, 1) * 255
    else:
        img[..., 0] = int(rgb[0] * 255)
        img[..., 1] = int(rgb[1] * 255)
        img[..., 2] = int(rgb[2] * 255)
    if glow:
        img[..., :3] = (img[..., :3].astype(np.float64) * a[..., None]).astype(np.uint8)
    img[..., 3] = a * 255
    path = os.path.join(folder or OUT, name + ".png")
    Image.fromarray(img, "RGBA").save(path, optimize=True)
    made.append(name)
    return path


def drawn(size, fn, ss=4, blur=0.0):
    """draw with Pillow at ss times the size, shrink, return alpha 0..1"""
    w, h = (size, size) if isinstance(size, int) else size
    im = Image.new("L", (w * ss, h * ss), 0)
    fn(ImageDraw.Draw(im), w * ss, h * ss)
    if blur > 0:
        im = im.filter(ImageFilter.GaussianBlur(blur * ss))
    im = im.resize((w, h), Image.LANCZOS)
    return np.asarray(im, dtype=np.float64) / 255.0


def poly_star(cx, cy, r_out, r_in, points, rot=-math.pi / 2):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + math.pi * i / points
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts


# ---------------------------------------------------------------------------------- particle sprites
def particles():
    x, y, r, th = grid(64)
    # full, soft sprites: the bright part covers a good half of the quad (a peaked one reads as a pinprick)
    save("p_dot", np.exp(-(r * 1.55) ** 2) * smooth(1.0, 0.82, r))
    save("p_glow", (0.6 * np.exp(-(r * 2.4) ** 2) + 0.4 * np.clip(1 - r, 0, 1) ** 1.6) * smooth(1.0, 0.9, r))
    save("p_ring", np.exp(-((r - 0.78) / 0.07) ** 2))
    save("p_bubble", np.clip(np.exp(-((r - 0.8) / 0.05) ** 2) * 0.8 + np.exp(-(((x + 0.3) / 0.16) ** 2 + ((y + 0.35) / 0.1) ** 2)) * 0.9
                             + np.clip(1 - r / 0.8, 0, 1) * 0.08, 0, 1))
    # streak for sparks, rain and speed lines (long axis = image height)
    x, y, r, th = grid(32, 128)
    save("p_spark", np.exp(-(x * 3.2) ** 2) * np.clip(np.sin(np.pi * (y * 0.5 + 0.5)), 0, 1) ** 0.7)
    save("p_drop", np.exp(-(x * 4.0) ** 2) * smooth(-1.0, 0.6, y) * smooth(1.0, 0.75, y))
    # smoke puffs
    for i in range(2):
        x, y, r, th = grid(128)
        n = tile_noise(128, 1.6, seed=20 + i)
        n2 = tile_noise(128, 2.4, seed=30 + i)
        edge = 0.62 + 0.3 * (n2 - 0.5)
        a = smooth(edge + 0.3, edge - 0.25, r) * (0.45 + 0.55 * n)
        save("p_smoke%d" % (i + 1), a ** 1.2)
    # flame tongue (base at the bottom)
    x, y, r, th = grid(64, 96)
    v = 0.5 - y * 0.5                      # 0 at the bottom, 1 at the tip
    width = 0.85 * np.sin(np.pi * np.clip(v, 0, 1) ** 0.55) ** 1.3 + 1e-4
    wob = (tile_noise(96, 1.5, seed=5)[:, :64] - 0.5) * 0.5 * v
    a = np.clip(1.0 - np.abs(x + wob) / width, 0, 1) ** 0.8 * smooth(0.0, 0.08, v)
    save("p_flame", a)
    # four-point flare
    x, y, r, th = grid(128)
    flare = (np.exp(-(r * 5.0) ** 2) + 0.8 * np.exp(-(np.abs(y) * 26) ** 2) * np.clip(1 - np.abs(x), 0, 1) ** 2.5
             + 0.8 * np.exp(-(np.abs(x) * 26) ** 2) * np.clip(1 - np.abs(y), 0, 1) ** 2.5 + 0.2 * np.clip(1 - r, 0, 1) ** 4)
    save("p_flare", flare)
    # shard, chip, ash: small hard-edged pieces with a lit side
    def piece(name, pts, size=64, shade=0.45):
        a = drawn(size, lambda d, w, h: d.polygon([(px * w, py * h) for px, py in pts], fill=255), blur=0.3)
        x, y, r, th = grid(size)
        lit = np.clip(0.75 - (x * 0.6 + y * 0.8) * shade, 0.25, 1.0)
        rgb = np.dstack([lit, lit, lit])
        save(name, a, rgb)
    piece("p_shard", [(0.5, 0.04), (0.78, 0.7), (0.52, 0.96), (0.3, 0.62)])
    piece("p_chip", [(0.2, 0.3), (0.55, 0.12), (0.86, 0.38), (0.78, 0.8), (0.4, 0.9), (0.14, 0.62)])
    piece("p_ash", [(0.3, 0.2), (0.7, 0.28), (0.8, 0.62), (0.52, 0.82), (0.22, 0.6)], 32, 0.2)
    piece("p_splinter", [(0.44, 0.02), (0.6, 0.3), (0.56, 0.98), (0.42, 0.7)])
    # snowflake
    def flake(d, w, h):
        c = w / 2
        for i in range(6):
            a = math.pi * i / 3
            ex, ey = c + math.cos(a) * w * 0.44, c + math.sin(a) * w * 0.44
            d.line([(c, c), (ex, ey)], fill=255, width=int(w * 0.05))
            for k in (0.45, 0.7):
                bx, by = c + math.cos(a) * w * 0.44 * k, c + math.sin(a) * w * 0.44 * k
                for s in (-1, 1):
                    a2 = a + s * math.pi / 3.2
                    d.line([(bx, by), (bx + math.cos(a2) * w * 0.12, by + math.sin(a2) * w * 0.12)], fill=255, width=int(w * 0.04))
    save("p_flake", drawn(64, flake, blur=0.4))
    # leaf
    def leaf(d, w, h):
        pts = []
        for i in range(21):
            t = i / 20
            pts.append((w * (0.5 + 0.26 * math.sin(math.pi * t)), h * (0.06 + 0.88 * t)))
        for i in range(21):
            t = 1 - i / 20
            pts.append((w * (0.5 - 0.26 * math.sin(math.pi * t)), h * (0.06 + 0.88 * t)))
        d.polygon(pts, fill=235)
        d.line([(w * 0.5, h * 0.08), (w * 0.5, h * 0.92)], fill=140, width=int(w * 0.03))
    save("p_leaf", drawn(64, leaf, blur=0.3))
    # star (stun) and sparkle (blessing)
    save("p_star", drawn(64, lambda d, w, h: d.polygon(poly_star(w / 2, h / 2, w * 0.46, w * 0.2, 5), fill=255), blur=0.4))
    save("p_sparkle", drawn(64, lambda d, w, h: d.polygon(poly_star(w / 2, h / 2, w * 0.48, w * 0.09, 4), fill=255), blur=0.5))
    # spore: a fuzzy dot with satellites
    x, y, r, th = grid(64)
    a = np.exp(-(r * 3.4) ** 2)
    for i in range(7):
        ang = rng.uniform(0, 2 * np.pi)
        rad = rng.uniform(0.45, 0.8)
        a += 0.7 * np.exp(-(((x - np.cos(ang) * rad) / 0.07) ** 2 + ((y - np.sin(ang) * rad) / 0.07) ** 2))
    save("p_spore", a)
    # ghost wisp: a curved tapering stroke
    def wisp(d, w, h):
        pts = [(w * (0.5 + 0.22 * math.sin(t * 5.0) * t), h * (0.95 - 0.9 * t)) for t in [i / 40 for i in range(41)]]
        for i in range(len(pts) - 1):
            t = i / 40
            d.line([pts[i], pts[i + 1]], fill=int(255 * (1 - t) ** 0.6), width=max(1, int(w * 0.22 * (1 - t) ** 1.2)))
    save("p_wisp", drawn((64, 128), wisp, blur=2.2))
    # rune glyphs: a few strokes between the nodes of a small lattice
    for g in range(8):
        r2 = np.random.default_rng(100 + g)
        nodes = [(0.24 + 0.26 * i, 0.14 + 0.24 * j) for i in range(3) for j in range(4)]
        strokes = []
        cur = r2.integers(0, len(nodes))
        for s in range(int(r2.integers(4, 7))):
            nxt = int(r2.integers(0, len(nodes)))
            if nxt != cur:
                strokes.append((nodes[cur], nodes[nxt]))
            cur = nxt if r2.random() < 0.75 else int(r2.integers(0, len(nodes)))
        def glyph(d, w, h, strokes=strokes):
            for a, b in strokes:
                d.line([(a[0] * w, a[1] * h), (b[0] * w, b[1] * h)], fill=255, width=int(w * 0.075))
        core = drawn(64, glyph, blur=0.3)
        halo = drawn(64, glyph, blur=3.0)
        save("p_rune%d" % g, np.clip(core + halo * 0.6, 0, 1))
    # sword-slash strip: u along the swing (image width), v from the inside of the arc to its edge
    x, y, r, th = grid(256, 64)
    u = x * 0.5 + 0.5
    v = 0.5 - y * 0.5
    edge = np.exp(-((v - 0.86) / 0.07) ** 2) + 0.55 * smooth(0.1, 0.86, v) ** 2.2 * (v < 0.9)
    streak = 0.75 + 0.25 * np.sin(u * 60.0 + tile_noise(256, 1.2, seed=3)[:64, :] * 12.0)
    save("p_slash", edge * streak * np.sin(np.pi * u) ** 0.5)
    # plain soft beam strip (u along the beam): bright core, soft sides, moving knots
    x, y, r, th = grid(256, 64)
    knots = 0.7 + 0.3 * tile_noise(256, 1.4, seed=8)[:64, :]
    save("p_beam", (np.exp(-(y * 4.5) ** 2) + 0.35 * np.exp(-(y * 1.6) ** 2)) * knots)


# -------------------------------------------------------------------------------------- ground marks
def marks_drawn():
    """stand-ins and the simple marks that never came from Meshy"""
    x, y, r, th = grid(128)
    save("d_ripple", np.exp(-((r - 0.82) / 0.05) ** 2) + 0.5 * np.exp(-((r - 0.5) / 0.05) ** 2), glow=True)
    # footprint (toe up)
    def foot(d, w, h):
        d.ellipse([w * 0.26, h * 0.06, w * 0.74, h * 0.6], fill=255)
        d.ellipse([w * 0.32, h * 0.62, w * 0.68, h * 0.95], fill=255)
    save("d_print", drawn((64, 128), foot, blur=1.6) * 0.8, (0.03, 0.03, 0.035))
    # puddle: a blob with a soft rim
    x, y, r, th = grid(256)
    n = tile_noise(256, 2.6, seed=44)
    a = smooth(0.0, 0.14, (0.72 + (n - 0.5) * 0.9) - r)
    save("d_puddle", a)
    # soft round shadow / burn / glow disc
    save("d_disc", np.clip(1 - r, 0, 1) ** 1.5, glow=True)
    save("d_shadow", np.clip(1 - r, 0, 1) ** 1.2 * 0.85, (0.0, 0.0, 0.0))


def mark_from_meshy(name, src_id, mode):
    """mode: 'white' = bright lines on black, 'black' = dark on white, 'blood' = keeps its red"""
    path = os.path.join(MARKS, src_id, "concept.png")
    if not os.path.exists(path):
        return False
    im = Image.open(path).convert("RGB").resize((512, 512), Image.LANCZOS)
    px = np.asarray(im, dtype=np.float64) / 255.0
    lum = px[..., 0] * 0.3 + px[..., 1] * 0.59 + px[..., 2] * 0.11
    x, y, r, th = grid(512)
    rim = smooth(1.0, 0.9, r)            # nothing may touch the border: a decal edge would show
    if mode == "white":
        a = smooth(0.06, 0.75, lum) * rim
        save(name, a, glow=True)
    elif mode == "black":
        a = smooth(0.94, 0.25, lum) * rim
        save(name, a, (0.02, 0.018, 0.016))
    else:
        white = np.min(px, axis=2)
        a = smooth(0.92, 0.45, white) * rim
        rgb = np.dstack([np.clip(px[..., 0] * 0.75, 0, 1), px[..., 1] * 0.25, px[..., 2] * 0.25])
        save(name, a, rgb)
    return True


def marks():
    marks_drawn()
    got = 0
    for name, src, mode in [("d_circle_arcane", "fxtex_circle_arcane", "white"), ("d_circle_summon", "fxtex_circle_summon", "white"),
                            ("d_circle_holy", "fxtex_circle_holy", "white"), ("d_frost", "fxtex_frost", "white"),
                            ("d_roots", "fxtex_roots", "white"), ("d_scorch", "fxtex_scorch", "black"),
                            ("d_cracks", "fxtex_cracks", "black"), ("d_blood", "fxtex_blood", "blood")]:
        if mark_from_meshy(name, src, mode):
            got += 1
            continue
        # drawn stand-in: rings and spokes, good enough to read as a mark
        x, y, r, th = grid(512)
        a = np.exp(-((r - 0.8) / 0.02) ** 2) + np.exp(-((r - 0.55) / 0.015) ** 2) + 0.6 * (np.abs(np.sin(th * 6)) < 0.03) * (r < 0.8)
        dark = mode != "white"
        save(name, np.clip(a, 0, 1) * (0.8 if dark else 1.0), (0.03, 0.03, 0.03) if dark else (1.0, 1.0, 1.0), glow=not dark)
    return got


# ---------------------------------------------------------------------------------------- shader noise
def noises():
    n = 256
    a = tile_noise(n, 1.9, seed=1)
    b = tile_noise(n, 1.4, seed=2)
    c = tile_noise(n, 1.0, seed=3)
    img = (np.dstack([a, b, c]) * 255).astype(np.uint8)
    Image.fromarray(img, "RGB").save(os.path.join(OUT, "n_cloud.png"), optimize=True)
    made.append("n_cloud")
    d1, gap = cells(n, 30, seed=4)
    img = (np.dstack([d1, smooth(0.0, 0.12, gap), tile_noise(n, 2.2, seed=5)]) * 255).astype(np.uint8)
    Image.fromarray(img, "RGB").save(os.path.join(OUT, "n_cells.png"), optimize=True)
    made.append("n_cells")


# ----------------------------------------------------------------------------------------- status icons
ICONS = ["burn", "poison", "bleed", "chill", "freeze", "shock", "wet", "stun",
         "root", "slow", "haste", "weak", "curse", "fear", "silence", "shield",
         "might", "fury", "regen", "enrage", "invuln", "timestop", "stealth", "bless"]


def icon(d, name, s):
    """white pictogram in an s x s cell"""
    W = 255
    c = s / 2

    def P(pts):
        d.polygon([(px * s, py * s) for px, py in pts], fill=W)

    def L(pts, w=0.09):
        d.line([(px * s, py * s) for px, py in pts], fill=W, width=int(s * w), joint="curve")

    def drop(cx, cy, k):
        P([(cx, cy - 0.3 * k), (cx + 0.17 * k, cy + 0.05 * k), (cx + 0.12 * k, cy + 0.2 * k), (cx, cy + 0.26 * k),
           (cx - 0.12 * k, cy + 0.2 * k), (cx - 0.17 * k, cy + 0.05 * k)])

    def shield():
        P([(0.5, 0.12), (0.82, 0.22), (0.8, 0.55), (0.5, 0.9), (0.2, 0.55), (0.18, 0.22)])

    if name == "burn":
        P([(0.5, 0.08), (0.66, 0.36), (0.78, 0.3), (0.8, 0.62), (0.64, 0.9), (0.36, 0.9), (0.2, 0.64), (0.3, 0.42), (0.4, 0.5)])
    elif name == "poison":
        drop(0.5, 0.48, 1.5)
        d.ellipse([s * 0.14, s * 0.12, s * 0.3, s * 0.28], fill=W)
        d.ellipse([s * 0.72, s * 0.2, s * 0.84, s * 0.32], fill=W)
    elif name == "bleed":
        drop(0.3, 0.4, 0.9)
        drop(0.68, 0.36, 0.9)
        drop(0.5, 0.72, 0.9)
    elif name == "chill":
        for i in range(3):
            a = math.pi * i / 3
            L([(0.5 - math.cos(a) * 0.38, 0.5 - math.sin(a) * 0.38), (0.5 + math.cos(a) * 0.38, 0.5 + math.sin(a) * 0.38)], 0.08)
    elif name == "freeze":
        P([(0.5, 0.06), (0.8, 0.34), (0.68, 0.9), (0.32, 0.9), (0.2, 0.34)])
    elif name == "shock":
        P([(0.58, 0.06), (0.26, 0.54), (0.46, 0.54), (0.38, 0.94), (0.76, 0.42), (0.54, 0.42)])
    elif name == "wet":
        drop(0.5, 0.36, 1.1)
        L([(0.14, 0.8), (0.3, 0.72), (0.5, 0.8), (0.7, 0.72), (0.86, 0.8)], 0.08)
    elif name == "stun":
        for cx, cy, r in [(0.28, 0.6, 0.2), (0.72, 0.6, 0.2), (0.5, 0.28, 0.24)]:
            d.polygon(poly_star(cx * s, cy * s, r * s, r * s * 0.42, 5), fill=W)
    elif name == "root":
        L([(0.5, 0.92), (0.46, 0.6), (0.56, 0.36), (0.48, 0.1)], 0.1)
        L([(0.46, 0.62), (0.26, 0.46), (0.22, 0.24)], 0.08)
        L([(0.54, 0.5), (0.76, 0.4), (0.8, 0.2)], 0.08)
    elif name == "slow":
        L([(0.2, 0.2), (0.5, 0.46), (0.8, 0.2)], 0.12)
        L([(0.2, 0.52), (0.5, 0.78), (0.8, 0.52)], 0.12)
    elif name == "haste":
        L([(0.16, 0.2), (0.44, 0.5), (0.16, 0.8)], 0.12)
        L([(0.5, 0.2), (0.78, 0.5), (0.5, 0.8)], 0.12)
    elif name == "weak":
        P([(0.46, 0.12), (0.18, 0.22), (0.2, 0.55), (0.42, 0.84), (0.36, 0.56), (0.46, 0.4)])
        P([(0.58, 0.14), (0.82, 0.22), (0.8, 0.55), (0.56, 0.88), (0.5, 0.6), (0.6, 0.44)])
    elif name == "curse":
        P([(0.08, 0.5), (0.3, 0.26), (0.5, 0.2), (0.7, 0.26), (0.92, 0.5), (0.7, 0.74), (0.5, 0.8), (0.3, 0.74)])
        d.ellipse([s * 0.42, s * 0.3, s * 0.58, s * 0.7], fill=0)
    elif name == "fear":
        P([(0.5, 0.06), (0.92, 0.88), (0.08, 0.88)])
        d.rectangle([s * 0.46, s * 0.34, s * 0.54, s * 0.62], fill=0)
        d.ellipse([s * 0.45, s * 0.68, s * 0.55, s * 0.78], fill=0)
    elif name == "silence":
        d.ellipse([s * 0.12, s * 0.12, s * 0.88, s * 0.88], outline=W, width=int(s * 0.1))
        L([(0.24, 0.24), (0.76, 0.76)], 0.1)
    elif name == "shield":
        shield()
    elif name == "might":
        P([(0.5, 0.06), (0.86, 0.46), (0.62, 0.46), (0.62, 0.92), (0.38, 0.92), (0.38, 0.46), (0.14, 0.46)])
    elif name == "fury":
        for off in (0.0, 0.24, 0.48):
            L([(0.56 + off * 0.5 - 0.12, 0.1), (0.16 + off, 0.9)], 0.1)
    elif name == "regen":
        d.rectangle([s * 0.4, s * 0.12, s * 0.6, s * 0.88], fill=W)
        d.rectangle([s * 0.12, s * 0.4, s * 0.88, s * 0.6], fill=W)
    elif name == "enrage":
        d.polygon(poly_star(c, c, s * 0.46, s * 0.24, 8), fill=W)
    elif name == "invuln":
        shield()
        d.polygon(poly_star(c, s * 0.46, s * 0.2, s * 0.08, 5), fill=0)
    elif name == "timestop":
        P([(0.2, 0.08), (0.8, 0.08), (0.54, 0.5), (0.8, 0.92), (0.2, 0.92), (0.46, 0.5)])
    elif name == "stealth":
        d.ellipse([s * 0.1, s * 0.1, s * 0.9, s * 0.9], fill=W)
        d.ellipse([s * 0.3, s * 0.02, s * 1.06, s * 0.78], fill=0)
    elif name == "bless":
        d.polygon(poly_star(c, c, s * 0.46, s * 0.12, 4), fill=W)
        d.ellipse([s * 0.3, s * 0.3, s * 0.7, s * 0.7], outline=W, width=int(s * 0.05))


def icons():
    cell, ss, cols = 48, 4, 8
    rows = (len(ICONS) + cols - 1) // cols
    sheet = Image.new("L", (cols * cell * ss, rows * cell * ss), 0)
    for i, name in enumerate(ICONS):
        tile = Image.new("L", (cell * ss, cell * ss), 0)
        icon(ImageDraw.Draw(tile), name, cell * ss)
        sheet.paste(tile, ((i % cols) * cell * ss, (i // cols) * cell * ss))
    sheet = sheet.resize((cols * cell, rows * cell), Image.LANCZOS)
    a = np.asarray(sheet, dtype=np.float64) / 255.0
    save("status_icons", a, folder=UI)


if __name__ == "__main__":
    particles()
    got = marks()
    noises()
    icons()
    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".png"))
    print("textures:", len(made), "| marks from Meshy:", got, "of 8 | %.1f MB in %s" % (total / 1e6, OUT))
    print(" ".join(made))
