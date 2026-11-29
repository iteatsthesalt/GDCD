#!/usr/bin/env python3
"""Does a re-skinned GLB keep the mesh and UV layout of the model it was made from?

Usage: glb_same_uv.py <base.glb> <reskin.glb> [...more pairs]
Prints one line per pair. Exit code 0 when every pair matches."""
import hashlib
import sys

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb  # noqa: E402

SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
COMP = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}


def accessor_bytes(doc, binchunk, idx):
    acc = doc["accessors"][idx]
    view = doc["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    width = SIZES[acc["type"]] * COMP[acc["componentType"]]
    stride = view.get("byteStride") or width
    if stride == width:
        return acc["count"], binchunk[start:start + acc["count"] * width]
    out = bytearray()
    for i in range(acc["count"]):
        out += binchunk[start + i * stride:start + i * stride + width]
    return acc["count"], bytes(out)


def describe(path):
    doc, binchunk = read_glb(path)
    rows = []
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            attrs = prim.get("attributes", {})
            n_pos, pos = accessor_bytes(doc, binchunk, attrs["POSITION"])
            n_uv, uv = accessor_bytes(doc, binchunk, attrs["TEXCOORD_0"]) if "TEXCOORD_0" in attrs else (0, b"")
            n_idx, idx = accessor_bytes(doc, binchunk, prim["indices"]) if "indices" in prim else (0, b"")
            rows.append({"verts": n_pos, "tris": n_idx // 3, "pos": hashlib.md5(pos).hexdigest()[:8],
                         "uv": hashlib.md5(uv).hexdigest()[:8], "idx": hashlib.md5(idx).hexdigest()[:8]})
    images = len(doc.get("images", []))
    mats = [sorted(k for k in list(m.keys()) + list(m.get("pbrMetallicRoughness", {}).keys()) if "Texture" in k)
            for m in doc.get("materials", [])]
    return rows, images, mats


def main():
    args = sys.argv[1:]
    bad = 0
    for i in range(0, len(args), 2):
        a, ai, am = describe(args[i])
        b, bi, bm = describe(args[i + 1])
        same = len(a) == len(b) and all(x["verts"] == y["verts"] and x["uv"] == y["uv"] and x["idx"] == y["idx"]
                                         for x, y in zip(a, b))
        same_pos = len(a) == len(b) and all(x["pos"] == y["pos"] for x, y in zip(a, b))
        if not same:
            bad += 1
        name = args[i + 1].split("/")[-2]
        print(f"{name}: {'SAME' if same else 'DIFFERENT'} uv+index; positions {'same' if same_pos else 'differ'}; "
              f"base {a} imgs={ai} {am}; skin {b} imgs={bi} {bm}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
