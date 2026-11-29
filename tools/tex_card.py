#!/usr/bin/env python3
"""A textured look at prepared models: each GLB drawn from the front, one side and the back, with the
colours of its own base-colour texture, so a thinned model's texture layout can be checked by eye.

    tex_card.py <out.jpg> <model.glb> [<model.glb> ...]

Run with python3 -I when a model is a downloaded file.
"""
import io
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
import orthoview as ov  # noqa: E402
from glb_optimize import read_glb  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
POINTS = 900000


def textured_points(path, n):
    doc, binchunk = read_glb(path)
    worlds, _ = glbmesh.world_matrices(doc)
    pos_all, nrm_all, col_all = [], [], []
    tri_total = 0
    for ni, node in enumerate(doc["nodes"]):
        if "mesh" not in node:
            continue
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            at = prim["attributes"]
            p = glbmesh.accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
            m = worlds[ni]
            p = p @ m[:3, :3].T + m[:3, 3]
            uv = glbmesh.accessor(doc, binchunk, at["TEXCOORD_0"]).astype(np.float64) if "TEXCOORD_0" in at else np.zeros((len(p), 2))
            f = glbmesh.accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3)
            tri_total += len(f)
            tex = None
            if prim.get("material") is not None:
                pbr = doc["materials"][prim["material"]].get("pbrMetallicRoughness", {})
                if "baseColorTexture" in pbr:
                    img = doc["images"][doc["textures"][pbr["baseColorTexture"]["index"]]["source"]]
                    view = doc["bufferViews"][img["bufferView"]]
                    start = view.get("byteOffset", 0)
                    pil = Image.open(io.BytesIO(binchunk[start: start + view["byteLength"]])).convert("RGB")
                    if max(pil.size) > 2048:
                        pil = pil.resize((2048, 2048), Image.BILINEAR)
                    tex = np.asarray(pil, dtype=np.float64)
            a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
            cross = np.cross(b - a, c - a)
            area = np.linalg.norm(cross, axis=1) * 0.5
            rng = np.random.default_rng(7)
            pick = rng.choice(len(f), size=n, p=area / area.sum())
            r1 = np.sqrt(rng.random(n))
            r2 = rng.random(n)
            w0, w1, w2 = 1 - r1, r1 * (1 - r2), r1 * r2
            pts = a[pick] * w0[:, None] + b[pick] * w1[:, None] + c[pick] * w2[:, None]
            nrm = cross[pick] / np.maximum(np.linalg.norm(cross[pick], axis=1, keepdims=True), 1e-12)
            st = uv[f[pick, 0]] * w0[:, None] + uv[f[pick, 1]] * w1[:, None] + uv[f[pick, 2]] * w2[:, None]
            if tex is not None:
                h, w = tex.shape[:2]
                x = np.clip((st[:, 0] % 1.0) * w, 0, w - 1).astype(np.int64)
                y = np.clip((st[:, 1] % 1.0) * h, 0, h - 1).astype(np.int64)
                col = tex[y, x]
            else:
                col = np.tile([170.0, 170.0, 176.0], (n, 1))
            pos_all.append(pts)
            nrm_all.append(nrm)
            col_all.append(col)
    return np.concatenate(pos_all), np.concatenate(nrm_all), np.concatenate(col_all), tri_total


def card(path, height=560):
    pos, nrm, col, tris = textured_points(path, POINTS)
    mn, mx = pos.min(axis=0), pos.max(axis=0)
    c = (mn + mx) / 2
    half_y = (mx[1] - mn[1]) / 2 * 1.06
    views = []
    for which, centre, half in (("front", c[0], (mx[0] - mn[0]) / 2), ("left", -c[2], (mx[2] - mn[2]) / 2), ("back", -c[0], (mx[0] - mn[0]) / 2)):
        half_u = max(half * 1.06, half_y * 0.25)
        w = max(120, int(height * half_u / half_y))
        img = ov.view(pos, nrm, col, which, (centre - half_u, centre + half_u, c[1] - half_y, c[1] + half_y), (w, height), splat=2)
        views.append(ov.label(img, which))
    out = ov.row(views)
    name = path.split("/")[-1]
    if name == "model.glb":
        name = path.split("/")[-2][:8]
    return ov.label(out, f"          {name}  {tris} tris", (255, 215, 120))


def main():
    out = sys.argv[1]
    cards = [card(p) for p in sys.argv[2:]]
    # lay the cards out in rows no wider than about 1900 px
    rows, cur, width = [], [], 0
    for c in cards:
        if cur and width + c.width > 1900:
            rows.append(ov.row(cur))
            cur, width = [], 0
        cur.append(c)
        width += c.width
    if cur:
        rows.append(ov.row(cur))
    ov.stack(rows).save(out, quality=90)
    print("wrote", out)


if __name__ == "__main__":
    main()
