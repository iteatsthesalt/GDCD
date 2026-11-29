#!/usr/bin/env python3
"""A tiny orthographic point renderer (numpy only): enough to see where things sit without the game.

view(points, normals, colours, which) draws one view; `which` is front (seen from +Z, the being's face),
back, left (seen from +X, the being's left side), right or top. Surfaces seen from behind (the inside of a
shell) are drawn darker and bluer, so a hollow reads as a hollow.
"""
import numpy as np
from PIL import Image, ImageDraw

AXES = {
    # image right, image up, towards the viewer
    "front": (np.array([1.0, 0, 0]), np.array([0, 1.0, 0]), np.array([0, 0, 1.0])),
    "back": (np.array([-1.0, 0, 0]), np.array([0, 1.0, 0]), np.array([0, 0, -1.0])),
    "left": (np.array([0, 0, -1.0]), np.array([0, 1.0, 0]), np.array([1.0, 0, 0])),
    "right": (np.array([0, 0, 1.0]), np.array([0, 1.0, 0]), np.array([-1.0, 0, 0])),
    "top": (np.array([1.0, 0, 0]), np.array([0, 0, -1.0]), np.array([0, 1.0, 0])),
}
LIGHT = np.array([0.35, 0.55, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
RNG = np.random.default_rng(7)


def sample(mesh, n):
    """n points spread evenly over the surface (by triangle area), with normals."""
    tris = mesh["tris"]
    pos, nrm = mesh["pos"], mesh["nrm"]
    if len(tris) == 0:
        return pos, nrm
    a, b, c = pos[tris[:, 0]], pos[tris[:, 1]], pos[tris[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    pick = RNG.choice(len(tris), size=n, p=area / area.sum())
    r1 = np.sqrt(RNG.random(n))[:, None]
    r2 = RNG.random(n)[:, None]
    w0, w1, w2 = 1 - r1, r1 * (1 - r2), r1 * r2
    t = tris[pick]
    p = w0 * pos[t[:, 0]] + w1 * pos[t[:, 1]] + w2 * pos[t[:, 2]]
    nn = w0 * nrm[t[:, 0]] + w1 * nrm[t[:, 1]] + w2 * nrm[t[:, 2]]
    nn = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    return p, nn


def view(pos, nrm, col, which, box, size, splat=2, bg=(34, 36, 42)):
    """box = (umin, umax, vmin, vmax) in metres in the view's own right/up axes; size = (w, h) pixels."""
    right, up, toward = AXES[which]
    u = pos @ right
    v = pos @ up
    d = pos @ toward
    w, h = size
    px = ((u - box[0]) / (box[1] - box[0]) * (w - 1)).round().astype(np.int64)
    py = ((box[3] - v) / (box[3] - box[2]) * (h - 1)).round().astype(np.int64)
    ok = (px >= 0) & (px < w - splat) & (py >= 0) & (py < h - splat)
    lv = LIGHT[0] * right + LIGHT[1] * up + LIGHT[2] * toward
    facing = nrm @ toward
    lam = np.clip(nrm @ lv, 0, 1)
    shade = (0.30 + 0.70 * lam)[:, None]
    rgb = col * shade
    inside = facing < -0.05
    rgb[inside] = col[inside] * np.array([0.22, 0.26, 0.42])       # the inside of a shell
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    order = np.argsort(d[ok])                   # far first, near last (the near ones win)
    px, py, rgb = px[ok][order], py[ok][order], rgb[ok][order]
    img = np.zeros((h, w, 3), dtype=np.uint8)
    img[:, :] = bg
    for dx in range(splat):
        for dy in range(splat):
            img[py + dy, px + dx] = rgb
    return Image.fromarray(img)


def label(img, text, colour=(235, 235, 235)):
    ImageDraw.Draw(img).text((6, 4), text, fill=colour)
    return img


def row(images, pad=4, bg=(20, 20, 24)):
    w = sum(i.width for i in images) + pad * (len(images) + 1)
    h = max(i.height for i in images) + pad * 2
    out = Image.new("RGB", (w, h), bg)
    x = pad
    for i in images:
        out.paste(i, (x, pad))
        x += i.width + pad
    return out


def stack(images, pad=0, bg=(20, 20, 24)):
    w = max(i.width for i in images)
    h = sum(i.height for i in images) + pad * (len(images) + 1)
    out = Image.new("RGB", (w, h), bg)
    y = pad
    for i in images:
        out.paste(i, (0, y))
        y += i.height + pad
    return out
