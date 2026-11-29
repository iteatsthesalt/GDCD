#!/usr/bin/env python3
"""Set the metallic factor of every material in a GLB (the metallicRoughness texture is kept; glTF multiplies
its metallic channel by this factor). Used where Meshy textured a body that is not metal as polished metal,
which renders it as a dark mirror (the Crimson Slime Behemoth: 90% of its texture metallic).

    glb_set_metal.py <in.glb> <out.glb> <factor>
"""
import json
import struct
import sys

src, dst, factor = sys.argv[1], sys.argv[2], float(sys.argv[3])
data = open(src, "rb").read()
magic, version, _ = struct.unpack("<III", data[:12])
clen, ctype = struct.unpack("<II", data[12:20])
doc = json.loads(data[20:20 + clen])
rest = data[20 + clen:]                                  # the BIN chunk, as it is
for m in doc.get("materials", []):
    m.setdefault("pbrMetallicRoughness", {})["metallicFactor"] = factor
js = json.dumps(doc, separators=(",", ":")).encode()
js += b" " * (-len(js) % 4)
out = struct.pack("<III", magic, version, 12 + 8 + len(js) + len(rest)) + struct.pack("<II", len(js), ctype) + js + rest
open(dst, "wb").write(out)
print(f"{dst}: {len(doc.get('materials', []))} material(s) metallic factor {factor}, {len(out) / 1e6:.1f} MB")
