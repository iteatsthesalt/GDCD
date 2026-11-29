#!/usr/bin/env python3
"""Make a game-ready model out of a very heavy one.

The models made with the Meshy Agent are 0.2 to 3.5 million triangles with 4K textures: far too heavy to
ship as they are. This thins the mesh by quadric edge collapse that keeps the texture layout (so the
model's own textures still fit), brings the textures down to at most 2048 px, and writes one GLB.

    agent_prep.py <in.glb> <out.glb> <target triangles> [--tex 2048] [--q 90] [--name NAME]

Positions keep the source's own units and origin. Normals are computed afresh. One material is kept
(Meshy models have one). Run it with python3 -I: the input is a downloaded file.
"""
import io
import sys
import time

import numpy as np
from PIL import Image

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
from glb_optimize import read_glb, write_glb  # noqa: E402

Image.MAX_IMAGE_PIXELS = None


def read_source(path):
    """Every triangle of the file in one mesh: positions (world), texture coordinates, faces, material."""
    doc, binchunk = read_glb(path)
    worlds, _parent = glbmesh.world_matrices(doc)
    vs, uvs, fs, mats = [], [], [], []
    base = 0
    for ni, node in enumerate(doc["nodes"]):
        if "mesh" not in node:
            continue
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            if prim.get("mode", 4) != 4:
                continue
            at = prim["attributes"]
            p = glbmesh.accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
            m = worlds[ni]
            p = p @ m[:3, :3].T + m[:3, 3]
            if "TEXCOORD_0" in at:
                uv = glbmesh.accessor(doc, binchunk, at["TEXCOORD_0"]).astype(np.float64)
            else:
                uv = np.zeros((len(p), 2))
            if "indices" in prim:
                f = glbmesh.accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3)
            else:
                f = np.arange(len(p), dtype=np.int64).reshape(-1, 3)
            vs.append(p)
            uvs.append(uv)
            fs.append(f + base)
            mats.append(prim.get("material"))
            base += len(p)
    return doc, binchunk, np.concatenate(vs), np.concatenate(uvs), np.concatenate(fs), mats


def decimate(v, uv, f, target):
    """Quadric edge collapse that respects the texture layout. Returns positions, faces, per-corner UVs."""
    import pymeshlab
    ms = pymeshlab.MeshSet()
    ms.add_mesh(pymeshlab.Mesh(vertex_matrix=v, face_matrix=f.astype(np.int32), v_tex_coords_matrix=uv), "src")
    ms.compute_texcoord_transfer_vertex_to_wedge()        # the layout moves onto the face corners...
    ms.meshing_remove_duplicate_vertices()                # ...so the vertices the source repeats along texture cuts can be one again
    ms.meshing_remove_duplicate_faces()
    before = ms.current_mesh().face_number()
    if before > target:
        ms.meshing_decimation_quadric_edge_collapse_with_texture(
            targetfacenum=int(target), qualitythr=0.3, extratcoordw=1.0, preserveboundary=False,
            optimalplacement=True, preservenormal=True, planarquadric=False)
    ms.meshing_remove_unreferenced_vertices()
    m = ms.current_mesh()
    return m.vertex_matrix(), m.face_matrix().astype(np.int64), m.wedge_tex_coord_matrix(), before


def weld(v, f, wt):
    """One vertex per (position, texture coordinate) pair; smooth normals from the faces."""
    corner_v = f.reshape(-1)
    q = np.round(wt * 65536.0).astype(np.int64)
    key = np.stack([corner_v, q[:, 0], q[:, 1]], axis=1)
    uniq, inv = np.unique(key, axis=0, return_inverse=True)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    vn = np.zeros_like(v)
    for k in range(3):
        np.add.at(vn, f[:, k], fn)
    vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-12)
    pos = v[uniq[:, 0]]
    nrm = vn[uniq[:, 0]]
    tex = uniq[:, 1:3].astype(np.float64) / 65536.0
    tris = inv.reshape(-1, 3)
    good = (tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])
    return pos, nrm, tex, tris[good]


def image_bytes(doc, binchunk, tex_index, role, max_size, quality, keep_alpha):
    img = doc["images"][doc["textures"][tex_index]["source"]]
    view = doc["bufferViews"][img["bufferView"]]
    start = view.get("byteOffset", 0)
    raw = binchunk[start: start + view["byteLength"]]
    pil = Image.open(io.BytesIO(raw))
    pil.load()
    w, h = pil.size
    scale = min(1.0, max_size / max(w, h))
    if scale < 1.0:
        pil = pil.resize((max(1, int(w * scale)), max(1, int(h * scale))), Image.LANCZOS)
    out = io.BytesIO()
    if keep_alpha and pil.mode in ("RGBA", "LA", "PA"):
        pil.convert("RGBA").save(out, format="PNG", optimize=True)
        return out.getvalue(), "image/png", (w, h), pil.size
    q = quality + 3 if role == "normal" else (quality - 4 if role == "orm" else quality)
    pil.convert("RGB").save(out, format="JPEG", quality=min(q, 95), subsampling=0 if role == "normal" else 1, optimize=True)
    return out.getvalue(), "image/jpeg", (w, h), pil.size


def build(out_path, name, pos, nrm, tex, tris, src_doc, src_bin, mat_index, max_size, quality):
    chunks = []
    views = []
    accessors = []
    length = 0

    def add(data, target=None):
        nonlocal length
        pad = (4 - length % 4) % 4
        if pad:
            chunks.append(b"\x00" * pad)
            length += pad
        view = {"buffer": 0, "byteOffset": length, "byteLength": len(data)}
        if target:
            view["target"] = target
        views.append(view)
        chunks.append(data)
        length += len(data)
        return len(views) - 1

    p32 = np.ascontiguousarray(pos, dtype=np.float32)
    n32 = np.ascontiguousarray(nrm, dtype=np.float32)
    t32 = np.ascontiguousarray(tex, dtype=np.float32)
    i32 = np.ascontiguousarray(tris.reshape(-1), dtype=np.uint32)
    accessors.append({"bufferView": add(p32.tobytes(), 34962), "componentType": 5126, "count": len(p32), "type": "VEC3",
                      "min": [float(x) for x in p32.min(axis=0)], "max": [float(x) for x in p32.max(axis=0)]})
    accessors.append({"bufferView": add(n32.tobytes(), 34962), "componentType": 5126, "count": len(n32), "type": "VEC3"})
    accessors.append({"bufferView": add(t32.tobytes(), 34962), "componentType": 5126, "count": len(t32), "type": "VEC2"})
    accessors.append({"bufferView": add(i32.tobytes(), 34963), "componentType": 5125, "count": len(i32), "type": "SCALAR"})

    mat = {"name": name, "pbrMetallicRoughness": {}}
    images, textures = [], []
    notes = []
    if mat_index is not None:
        src = src_doc["materials"][mat_index]
        pbr = src.get("pbrMetallicRoughness", {})
        for k in ("baseColorFactor", "metallicFactor", "roughnessFactor"):
            if k in pbr:
                mat["pbrMetallicRoughness"][k] = pbr[k]
        for k in ("doubleSided", "alphaMode", "alphaCutoff", "emissiveFactor"):
            if k in src:
                mat[k] = src[k]
        keep_alpha = src.get("alphaMode", "OPAQUE") != "OPAQUE"
        made = {}                                             # source image -> new texture index

        def texture(info, role):
            source = src_doc["textures"][info["index"]]["source"]
            if source not in made:
                data, mime, was, now = image_bytes(src_doc, src_bin, info["index"], role, max_size, quality, keep_alpha and role == "base")
                images.append({"bufferView": add(data), "mimeType": mime, "name": f"{name}_{role}"})
                textures.append({"source": len(images) - 1, "sampler": 0})
                made[source] = len(textures) - 1
                notes.append(f"{role} {was[0]}x{was[1]}->{now[0]}x{now[1]} {len(data) // 1024}KB")
            out = {"index": made[source]}
            for k in ("scale", "strength", "texCoord"):
                if k in info:
                    out[k] = info[k]
            return out

        if "baseColorTexture" in pbr:
            mat["pbrMetallicRoughness"]["baseColorTexture"] = texture(pbr["baseColorTexture"], "base")
        if "metallicRoughnessTexture" in pbr:
            mat["pbrMetallicRoughness"]["metallicRoughnessTexture"] = texture(pbr["metallicRoughnessTexture"], "orm")
        if "normalTexture" in src:
            mat["normalTexture"] = texture(src["normalTexture"], "normal")
        if "occlusionTexture" in src:
            mat["occlusionTexture"] = texture(src["occlusionTexture"], "orm")
        if "emissiveTexture" in src:
            mat["emissiveTexture"] = texture(src["emissiveTexture"], "emissive")

    doc = {
        "asset": {"version": "2.0", "generator": "ASHROOT tools/agent_prep.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": name, "mesh": 0}],
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                                   "indices": 3, "material": 0, "mode": 4}]}],
        "materials": [mat],
        "accessors": accessors,
        "bufferViews": views,
        "buffers": [{"byteLength": length}],
    }
    if textures:
        doc["textures"] = textures
        doc["images"] = images
        doc["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    total = write_glb(out_path, doc, b"".join(chunks))
    return total, notes


def main():
    src, dst, target = sys.argv[1], sys.argv[2], int(sys.argv[3])
    max_size, quality, name = 2048, 90, dst.split("/")[-1].rsplit(".", 1)[0]
    args = sys.argv[4:]
    for i, a in enumerate(args):
        if a == "--tex":
            max_size = int(args[i + 1])
        elif a == "--q":
            quality = int(args[i + 1])
        elif a == "--name":
            name = args[i + 1]
    t0 = time.time()
    doc, binchunk, v, uv, f, mats = read_source(src)
    used = [m for m in mats if m is not None]
    if len(set(used)) > 1:
        print("  note: more than one material in the source; the first is kept")
    v2, f2, wt, welded = decimate(v, uv, f, target)
    pos, nrm, tex, tris = weld(v2, f2, wt)
    total, notes = build(dst, name, pos, nrm, tex, tris, doc, binchunk, used[0] if used else None, max_size, quality)
    size = pos.max(axis=0) - pos.min(axis=0)
    print(f"{name}: {len(f)} -> {len(tris)} triangles ({len(v)} -> {len(pos)} vertices; {welded} faces once welded), "
          f"size {np.round(size, 3)}, centre {np.round((pos.max(axis=0) + pos.min(axis=0)) / 2, 3)}, "
          f"{total / 1e6:.1f} MB, {time.time() - t0:.0f} s")
    for n in notes:
        print("  ", n)
    import resource
    print(f"   peak memory {resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024} MB")


if __name__ == "__main__":
    main()
