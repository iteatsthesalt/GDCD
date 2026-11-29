#!/usr/bin/env python3
"""Do two Meshy-rigged characters carry the same animation data for the clip of the same name?

Compares, joint by joint, the rotation keys of every clip both files have, and the rest poses of the two
skeletons. If the keys are the same, a clip made for one Meshy rig can be given to another.

    anim_compare.py <a.glb> <b.glb> [clip name substring]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
from glb_optimize import read_glb  # noqa: E402


def clips(path):
    doc, binchunk = read_glb(path)
    names = [n.get("name", str(i)) for i, n in enumerate(doc["nodes"])]
    out = {}
    for a in doc.get("animations", []):
        tracks = {}
        for ch in a["channels"]:
            s = a["samplers"][ch["sampler"]]
            node = names[ch["target"]["node"]].split(":")[-1]
            tracks[(node, ch["target"]["path"])] = (glbmesh.accessor(doc, binchunk, s["input"]).reshape(-1).astype(np.float64),
                                                     glbmesh.accessor(doc, binchunk, s["output"]).astype(np.float64))
        out[a.get("name", "?")] = tracks
    rest = {}
    for n in doc["nodes"]:
        nm = n.get("name", "").split(":")[-1]
        rest[nm] = (np.array(n.get("rotation", [0, 0, 0, 1]), dtype=np.float64), np.array(n.get("translation", [0, 0, 0]), dtype=np.float64),
                    np.array(n.get("scale", [1, 1, 1]), dtype=np.float64))
    return out, rest


def main():
    a, ra = clips(sys.argv[1])
    b, rb = clips(sys.argv[2])
    want = sys.argv[3] if len(sys.argv) > 3 else ""
    print("clips in a:", len(a), sorted(a)[:40])
    print("clips in b:", len(b), sorted(b)[:40])
    # rest poses
    worst = 0.0
    for j in sorted(set(ra) & set(rb)):
        qa, qb = ra[j][0], rb[j][0]
        d = min(np.abs(qa - qb).max(), np.abs(qa + qb).max())
        worst = max(worst, d)
    print(f"rest rotations, {len(set(ra) & set(rb))} joints in both: largest difference {worst:.4f}")
    for j in ("Hips", "Spine", "LeftArm", "LeftForeArm", "LeftUpLeg", "Head"):
        if j in ra and j in rb:
            print(f"   {j:12s} rot a {np.round(ra[j][0], 3)} b {np.round(rb[j][0], 3)}  trans a {np.round(ra[j][1], 3)} b {np.round(rb[j][1], 3)}  scale a {np.round(ra[j][2], 3)}")
    for name in sorted(set(a) & set(b)):
        if want and want not in name:
            continue
        ta, tb = a[name], b[name]
        paths = {}
        for key in ta:
            paths[key[1]] = paths.get(key[1], 0) + 1
        diffs = []
        for key in sorted(set(ta) & set(tb)):
            if key[1] != "rotation":
                continue
            (ia, oa), (ib, ob) = ta[key], tb[key]
            if len(ia) != len(ib):
                diffs.append((key[0], "keys", len(ia), len(ib)))
                continue
            d = np.minimum(np.abs(oa - ob).max(axis=1), np.abs(oa + ob).max(axis=1)).max()
            diffs.append((key[0], round(float(d), 4)))
        big = [d for d in diffs if not isinstance(d[1], float) or d[1] > 0.002]
        print(f"{name:14s} channels {paths}  rotation tracks compared {len(diffs)}  differing {len(big)}  {big[:5]}")


if __name__ == "__main__":
    main()
