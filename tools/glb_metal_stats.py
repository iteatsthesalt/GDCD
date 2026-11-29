#!/usr/bin/env python3
"""How metallic and how rough a GLB's surface is, from its metallicRoughness texture (glTF: green = roughness,
blue = metallic), weighted by nothing: the share of the texture that is mostly metal, and the means.

    glb_metal_stats.py <file.glb> [...]
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

for path in sys.argv[1:]:
    data = open(path, "rb").read()
    clen = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + clen])
    bin_start = 20 + clen + 8
    for m in doc.get("materials", []):
        t = m.get("pbrMetallicRoughness", {}).get("metallicRoughnessTexture")
        if t is None:
            print(path.split("/")[-1], "no metallicRoughness texture")
            continue
        img = doc["images"][doc["textures"][t["index"]]["source"]]
        bv = doc["bufferViews"][img["bufferView"]]
        raw = data[bin_start + bv.get("byteOffset", 0): bin_start + bv.get("byteOffset", 0) + bv["byteLength"]]
        px = np.asarray(Image.open(io.BytesIO(raw)).convert("RGB"), dtype=np.float32) / 255.0
        metal, rough = px[..., 2], px[..., 1]
        print(f"{path.split('/')[-1]:26s} metallic mean {metal.mean():.2f} (share over 0.5: {(metal > 0.5).mean():.0%})  "
              f"roughness mean {rough.mean():.2f}")
