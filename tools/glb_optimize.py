#!/usr/bin/env python3
"""Recompress the textures embedded in a GLB (PNG -> JPEG, optional max size) without touching geometry.

Usage: glb_optimize.py <in.glb> <out.glb> [--max 2048] [--q 90] [--drop-anim NAME_SUBSTR]
Geometry, skins and animations are copied byte-for-byte; only image bufferViews are replaced.
"""
import io
import json
import struct
import sys

from PIL import Image

Image.MAX_IMAGE_PIXELS = None
from PIL import ImageFile  # noqa: E402

ImageFile.MAXBLOCK = 4096 * 4096 * 4   # large JPEGs with optimize=True need a big encoder buffer


def read_glb(path):
    with open(path, "rb") as fh:
        data = fh.read()
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    assert magic == b"glTF"
    off = 12
    doc = None
    binchunk = b""
    while off < length:
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            doc = json.loads(chunk)
        elif ctype == 0x004E4942:
            binchunk = chunk
        off += 8 + clen
    return doc, binchunk


def write_glb(path, doc, binchunk):
    js = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    js += b" " * ((4 - len(js) % 4) % 4)
    binchunk += b"\x00" * ((4 - len(binchunk) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binchunk)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<4sII", b"glTF", 2, total))
        fh.write(struct.pack("<II", len(js), 0x4E4F534A))
        fh.write(js)
        fh.write(struct.pack("<II", len(binchunk), 0x004E4942))
        fh.write(binchunk)
    return total


def main():
    src, dst = sys.argv[1], sys.argv[2]
    max_size = 4096
    quality = 90
    drop_anim = None
    args = sys.argv[3:]
    for i, a in enumerate(args):
        if a == "--max":
            max_size = int(args[i + 1])
        elif a == "--q":
            quality = int(args[i + 1])
        elif a == "--drop-anim":
            drop_anim = args[i + 1]
    doc, binchunk = read_glb(src)
    views = doc.get("bufferViews", [])
    # which role does each image play?
    role = {}
    textures = doc.get("textures", [])
    for m in doc.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        for key, r in (("baseColorTexture", "base"), ("metallicRoughnessTexture", "orm")):
            if key in pbr:
                role[textures[pbr[key]["index"]].get("source")] = r
        for key, r in (("normalTexture", "normal"), ("occlusionTexture", "orm"), ("emissiveTexture", "emissive")):
            if key in m:
                role.setdefault(textures[m[key]["index"]].get("source"), r)
    replaced = {}
    notes = []
    for idx, im in enumerate(doc.get("images", [])):
        if "bufferView" not in im:
            continue
        v = views[im["bufferView"]]
        raw = binchunk[v.get("byteOffset", 0): v.get("byteOffset", 0) + v["byteLength"]]
        try:
            pil = Image.open(io.BytesIO(raw))
            pil.load()
        except Exception as exc:  # noqa: BLE001
            notes.append(f"img{idx}: unreadable {exc}")
            continue
        has_alpha = False
        if pil.mode in ("RGBA", "LA", "PA") or (pil.mode == "P" and "transparency" in pil.info):
            alpha = pil.convert("RGBA").getchannel("A")
            lo, _hi = alpha.getextrema()
            has_alpha = lo < 250
        w, h = pil.size
        scale = min(1.0, max_size / max(w, h))
        if scale < 1.0:
            pil = pil.resize((max(1, int(w * scale)), max(1, int(h * scale))), Image.LANCZOS)
        r = role.get(idx, "base")
        out = io.BytesIO()
        if has_alpha:
            pil.convert("RGBA").save(out, format="PNG", optimize=True)
            mime = "image/png"
        else:
            q = quality + 3 if r == "normal" else (quality - 4 if r == "orm" else quality)
            pil.convert("RGB").save(out, format="JPEG", quality=min(q, 95), subsampling=0 if r == "normal" else 1, optimize=True)
            mime = "image/jpeg"
        new = out.getvalue()
        if len(new) < len(raw) or scale < 1.0:
            replaced[im["bufferView"]] = new
            im["mimeType"] = mime
            notes.append(f"img{idx}({r}) {w}x{h}->{pil.size[0]}x{pil.size[1]} {len(raw) // 1024}KB->{len(new) // 1024}KB")
        else:
            notes.append(f"img{idx}({r}) kept {len(raw) // 1024}KB")
    if drop_anim is not None and doc.get("animations"):
        before = len(doc["animations"])
        doc["animations"] = [a for a in doc["animations"] if drop_anim not in (a.get("name") or "")]
        if not doc["animations"]:
            del doc["animations"]
        notes.append(f"anims {before}->{len(doc.get('animations', []))}")
    # rebuild the binary chunk view by view
    out = bytearray()
    order = sorted(range(len(views)), key=lambda i: views[i].get("byteOffset", 0))
    for i in order:
        v = views[i]
        data = replaced.get(i)
        if data is None:
            data = binchunk[v.get("byteOffset", 0): v.get("byteOffset", 0) + v["byteLength"]]
        while len(out) % 4:
            out.append(0)
        v["byteOffset"] = len(out)
        v["byteLength"] = len(data)
        out.extend(data)
    doc["buffers"][0]["byteLength"] = len(out)
    total = write_glb(dst, doc, bytes(out))
    print(f"{dst.split('/')[-1]}: {total / 1e6:.1f}MB | " + "; ".join(notes))


if __name__ == "__main__":
    main()
