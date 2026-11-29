#!/usr/bin/env python3
"""The materials of GLB files: metallic and roughness factors, and which texture maps each has.

    glb_materials.py <file.glb> [...]
"""
import json
import struct
import sys

for path in sys.argv[1:]:
    with open(path, "rb") as f:
        f.read(12)
        clen = struct.unpack("<I", f.read(4))[0]
        f.read(4)
        doc = json.loads(f.read(clen))
    for m in doc.get("materials", []):
        p = m.get("pbrMetallicRoughness", {})
        maps = [k for k in ("baseColorTexture", "metallicRoughnessTexture") if k in p]
        maps += [k for k in ("normalTexture", "emissiveTexture", "occlusionTexture") if k in m]
        print(f"{path.split('/')[-1]:26s} {str(m.get('name')):18s} metallic {p.get('metallicFactor', 1.0)} "
              f"roughness {p.get('roughnessFactor', 1.0)} emissive {m.get('emissiveFactor', '-')}  maps: {', '.join(maps)}")
