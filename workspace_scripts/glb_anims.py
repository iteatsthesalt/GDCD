#!/usr/bin/env python3
"""List the clips in GLB files with their lengths.   glb_anims.py <file.glb> ..."""
import sys

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
from glb_optimize import read_glb  # noqa: E402

for path in sys.argv[1:]:
    doc, binchunk = read_glb(path)
    out = []
    for a in doc.get("animations", []):
        length = max(float(glbmesh.accessor(doc, binchunk, s["input"]).max()) for s in a["samplers"])
        out.append(f"{a.get('name', '?')} {length:.2f}s")
    print(path.split("/")[-1], len(out), "clips:", ", ".join(out))
