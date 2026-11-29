#!/usr/bin/env python3
"""Print a compact summary of GLB files: triangles, images, materials, skins, animations, bounds."""
import json
import struct
import sys


def read_glb(path):
    with open(path, "rb") as fh:
        magic, version, length = struct.unpack("<4sII", fh.read(12))
        assert magic == b"glTF", "not a glb"
        clen, ctype = struct.unpack("<II", fh.read(8))
        doc = json.loads(fh.read(clen))
    return doc, length


def summarize(path, verbose=False):
    doc, length = read_glb(path)
    acc = doc.get("accessors", [])
    tris = 0
    verts = 0
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            if "indices" in prim:
                tris += acc[prim["indices"]]["count"] // 3
            pos = prim.get("attributes", {}).get("POSITION")
            if pos is not None:
                verts += acc[pos]["count"]
    bv = doc.get("bufferViews", [])
    imgs = []
    for im in doc.get("images", []):
        size = bv[im["bufferView"]]["byteLength"] if "bufferView" in im else 0
        imgs.append(f"{im.get('mimeType', '?').split('/')[-1]}:{size // 1024}KB")
    mins, maxs = [1e9] * 3, [-1e9] * 3
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            pos = prim.get("attributes", {}).get("POSITION")
            if pos is not None and "min" in acc[pos]:
                for i in range(3):
                    mins[i] = min(mins[i], acc[pos]["min"][i])
                    maxs[i] = max(maxs[i], acc[pos]["max"][i])
    anims = [(a.get("name"), len(a.get("channels", []))) for a in doc.get("animations", [])]
    skins = doc.get("skins", [])
    print(f"{'/'.join(path.split('/')[-2:])}: {length / 1e6:.1f}MB tris={tris} verts={verts} "
          f"meshes={len(doc.get('meshes', []))} mats={len(doc.get('materials', []))} nodes={len(doc.get('nodes', []))}")
    print(f"   bounds min={[round(v, 3) for v in mins]} max={[round(v, 3) for v in maxs]}")
    print(f"   images: {' '.join(imgs)}")
    if skins:
        print(f"   skins={len(skins)} joints={[len(s.get('joints', [])) for s in skins]}")
    if anims:
        print(f"   animations({len(anims)}): {anims}")
    if verbose:
        for m in doc.get("materials", []):
            keys = list(m.get("pbrMetallicRoughness", {}).keys()) + [k for k in m if k.endswith("Texture")]
            print(f"   material {m.get('name')}: {keys} ext={list((m.get('extensions') or {}).keys())}")
        print("   extensionsUsed:", doc.get("extensionsUsed"))
        roots = doc.get("scenes", [{}])[0].get("nodes", [])
        for r in roots:
            n = doc["nodes"][r]
            print(f"   root node '{n.get('name')}' scale={n.get('scale')} rot={n.get('rotation')} children={len(n.get('children', []))}")
        if skins:
            names = [doc["nodes"][j].get("name") for j in skins[0].get("joints", [])]
            print("   joints:", names)


if __name__ == "__main__":
    verbose = "-v" in sys.argv
    for p in sys.argv[1:]:
        if p != "-v":
            try:
                summarize(p, verbose)
            except Exception as exc:  # noqa: BLE001
                print(p, "ERROR", exc)
