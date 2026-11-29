#!/usr/bin/env python3
"""Compare node layouts and animation channel targets of GLBs. Usage: glb_nodes.py <a.glb> [b.glb ...]"""
import sys

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb  # noqa: E402


def r3(v):
    return [round(x, 3) for x in v] if v else None


for path in sys.argv[1:]:
    doc, _ = read_glb(path)
    nodes = doc["nodes"]
    print(f"== {path.split('/')[-1]} nodes={len(nodes)} scene_roots={doc['scenes'][0]['nodes']}")
    for i, n in enumerate(nodes[:8]):
        print(f"  [{i}] {n.get('name')} T={r3(n.get('translation'))} R={r3(n.get('rotation'))} S={r3(n.get('scale'))} "
              f"mesh={n.get('mesh')} skin={n.get('skin')} kids={len(n.get('children', []))}")
    for n in nodes:
        if "mesh" in n:
            print(f"  mesh node '{n.get('name')}' T={r3(n.get('translation'))} R={r3(n.get('rotation'))} S={r3(n.get('scale'))}")
    for an in doc.get("animations", []):
        paths = {}
        targets = []
        for c in an["channels"]:
            p = c["target"]["path"]
            paths[p] = paths.get(p, 0) + 1
            nm = nodes[c["target"]["node"]].get("name")
            if nm not in targets:
                targets.append(nm)
        print(f"  anim '{an.get('name')}': {paths} targets={len(targets)} first={targets[:5]} last={targets[-3:]}")
