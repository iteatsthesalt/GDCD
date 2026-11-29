#!/usr/bin/env python3
"""Read meshes, skins and node transforms out of a GLB with numpy (no Godot, no Blender).

Used by the armour fitting tool: it needs the bodies' vertices grouped by the bone that moves them,
and the pieces' own shapes, to work out where each piece sits.
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb  # noqa: E402

NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
DTYPE = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NORM = {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}


def accessor(doc, binchunk, idx):
    acc = doc["accessors"][idx]
    view = doc["bufferViews"][acc["bufferView"]]
    dt = np.dtype(DTYPE[acc["componentType"]])
    n = NCOMP[acc["type"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    width = dt.itemsize * n
    stride = view.get("byteStride") or width
    count = acc["count"]
    if stride == width:
        arr = np.frombuffer(binchunk, dtype=dt, count=count * n, offset=start).reshape(count, n)
    else:
        raw = np.frombuffer(binchunk, dtype=np.uint8, count=(count - 1) * stride + width, offset=start)
        rows = np.lib.stride_tricks.as_strided(raw, shape=(count, width), strides=(stride, 1))
        arr = np.ascontiguousarray(rows).view(dt).reshape(count, n)
    if acc.get("normalized") and acc["componentType"] in NORM:
        arr = arr.astype(np.float32) / NORM[acc["componentType"]]
    return arr


def quat_matrix(q):
    x, y, z, w = q
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]], dtype=np.float64)


def local_matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], dtype=np.float64).reshape(4, 4).T
    m = np.eye(4)
    r = quat_matrix(node.get("rotation", [0, 0, 0, 1]))
    s = np.array(node.get("scale", [1, 1, 1]), dtype=np.float64)
    m[:3, :3] = r * s[None, :]
    m[:3, 3] = node.get("translation", [0, 0, 0])
    return m


def world_matrices(doc):
    nodes = doc["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    cache = {}

    def world(i):
        if i not in cache:
            m = local_matrix(nodes[i])
            cache[i] = world(parent[i]) @ m if i in parent else m
        return cache[i]

    return [world(i) for i in range(len(nodes))], parent


def load(path):
    """Every primitive of every mesh joined together. Returns a dict with pos, nrm, and for skinned
    files the joints, weights, joint names and the joints' rest (world) matrices."""
    doc, binchunk = read_glb(path)
    worlds, parent = world_matrices(doc)
    pos_all, nrm_all, j_all, w_all, tri_all = [], [], [], [], []
    base = 0
    skin_idx = None
    for ni, node in enumerate(doc["nodes"]):
        if "mesh" not in node:
            continue
        if "skin" in node:
            skin_idx = node["skin"]
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            at = prim["attributes"]
            p = accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
            if "skin" not in node:
                m = worlds[ni]
                p = p @ m[:3, :3].T + m[:3, 3]
            pos_all.append(p)
            if "NORMAL" in at:
                nr = accessor(doc, binchunk, at["NORMAL"]).astype(np.float64)
                if "skin" not in node:
                    nr = nr @ np.linalg.inv(worlds[ni][:3, :3])
                nrm_all.append(nr)
            else:
                nrm_all.append(np.tile([0.0, 0.0, 1.0], (len(p), 1)))
            if "JOINTS_0" in at:
                j_all.append(accessor(doc, binchunk, at["JOINTS_0"]).astype(np.int64))
                w_all.append(accessor(doc, binchunk, at["WEIGHTS_0"]).astype(np.float64))
            if "indices" in prim:
                tri_all.append(accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3) + base)
            base += len(p)
    out = {"path": path, "pos": np.concatenate(pos_all), "nrm": np.concatenate(nrm_all),
           "tris": np.concatenate(tri_all) if tri_all else np.zeros((0, 3), dtype=np.int64)}
    if skin_idx is not None and j_all:
        skin = doc["skins"][skin_idx]
        joints = skin["joints"]
        ibm = accessor(doc, binchunk, skin["inverseBindMatrices"]).astype(np.float64).reshape(-1, 4, 4).transpose(0, 2, 1)
        jw = np.stack([worlds[j] for j in joints])
        out["joint_names"] = [doc["nodes"][j].get("name", str(j)) for j in joints]
        out["joint_world"] = jw
        out["joint_parent"] = [joints.index(parent[j]) if parent.get(j) in joints else -1 for j in joints]
        jj = np.concatenate(j_all)
        ww = np.concatenate(w_all)
        ww = ww / np.maximum(ww.sum(axis=1, keepdims=True), 1e-9)
        skinm = jw @ ibm                                   # joint world x inverse bind
        v = np.concatenate([out["pos"], np.ones((len(out["pos"]), 1))], axis=1)
        rest = np.zeros((len(v), 3))
        nrest = np.zeros((len(v), 3))
        for k in range(4):
            m = skinm[jj[:, k]]                            # N x 4 x 4
            rest += ww[:, k:k + 1] * np.einsum("nij,nj->ni", m, v)[:, :3]
            nrest += ww[:, k:k + 1] * np.einsum("nij,nj->ni", m[:, :3, :3], out["nrm"])
        out["pos"] = rest
        out["nrm"] = nrest / np.maximum(np.linalg.norm(nrest, axis=1, keepdims=True), 1e-9)
        out["joints"] = jj
        out["weights"] = ww
        out["dominant"] = jj[np.arange(len(jj)), ww.argmax(axis=1)]
    return out


def joint(mesh, name):
    """Index of the joint whose name ends with `name` (rigs spell it mixamorig:Head)."""
    low = name.lower()
    for i, n in enumerate(mesh["joint_names"]):
        nl = n.lower()
        if nl == low or nl.endswith(":" + low) or nl.endswith("_" + low):
            return i
    raise KeyError(name)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        m = load(p)
        print(p.split("/")[-1], "verts", len(m["pos"]), "tris", len(m["tris"]),
              "min", np.round(m["pos"].min(axis=0), 3), "max", np.round(m["pos"].max(axis=0), 3))
        if "joint_names" in m:
            for i, n in enumerate(m["joint_names"]):
                sel = m["dominant"] == i
                o = m["joint_world"][i][:3, 3]
                box = (np.round(m["pos"][sel].min(axis=0), 2), np.round(m["pos"][sel].max(axis=0), 2)) if sel.any() else None
                print(f"   {i:2d} {n:<28} at {np.round(o, 3)} verts {int(sel.sum()):6d} box {box}")
