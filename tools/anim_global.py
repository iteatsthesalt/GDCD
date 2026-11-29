#!/usr/bin/env python3
"""Are the bones of two Meshy rigs turned the same way in the world when they play the clip of the same name?

Local keys differ from rig to rig (each rig rests in its own pose). If the world orientations agree, a clip
can be moved from one rig to another by copying world orientations.

    anim_global.py <a.glb> <b.glb> <clip> [fraction of the clip = 0.5]
"""
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
from glb_optimize import read_glb  # noqa: E402


def quat_rot(q):
    return glbmesh.quat_matrix(q / np.linalg.norm(q))


def sample(times, values, t):
    if t <= times[0]:
        return values[0]
    if t >= times[-1]:
        return values[-1]
    i = int(np.searchsorted(times, t)) - 1
    f = (t - times[i]) / max(times[i + 1] - times[i], 1e-9)
    a, b = values[i], values[i + 1]
    if len(a) == 4:
        if a @ b < 0:
            b = -b
        q = a * (1 - f) + b * f
        return q / np.linalg.norm(q)
    return a * (1 - f) + b * f


def pose(path, clip, frac):
    """World rotation (3x3) and position of every named node at a fraction of a clip (rest pose if clip is '')."""
    doc, binchunk = read_glb(path)
    nodes = doc["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    rot = {i: np.array(n.get("rotation", [0, 0, 0, 1]), dtype=np.float64) for i, n in enumerate(nodes)}
    tra = {i: np.array(n.get("translation", [0, 0, 0]), dtype=np.float64) for i, n in enumerate(nodes)}
    length = 0.0
    if clip:
        anim = [a for a in doc["animations"] if a.get("name") == clip][0]
        length = max(float(glbmesh.accessor(doc, binchunk, s["input"]).max()) for s in anim["samplers"])
        t = length * frac
        for ch in anim["channels"]:
            s = anim["samplers"][ch["sampler"]]
            times = glbmesh.accessor(doc, binchunk, s["input"]).reshape(-1).astype(np.float64)
            vals = glbmesh.accessor(doc, binchunk, s["output"]).astype(np.float64)
            node = ch["target"]["node"]
            if ch["target"]["path"] == "rotation":
                rot[node] = sample(times, vals, t)
            elif ch["target"]["path"] == "translation":
                tra[node] = sample(times, vals, t)
    cache = {}

    def world(i):
        if i not in cache:
            r = quat_rot(rot[i])
            if "matrix" in nodes[i]:
                m = np.array(nodes[i]["matrix"], dtype=np.float64).reshape(4, 4).T
                r, p = m[:3, :3], m[:3, 3]
            else:
                p = tra[i]
            if i in parent:
                pr, pp = world(parent[i])
                cache[i] = (pr @ r, pr @ p + pp)
            else:
                cache[i] = (r, p)
        return cache[i]

    out = {}
    for i, n in enumerate(nodes):
        name = n.get("name", "").split(":")[-1]
        if name:
            out[name] = world(i)
    return out, length


def angle(ra, rb):
    c = (np.trace(ra.T @ rb) - 1.0) / 2.0
    return float(np.degrees(np.arccos(np.clip(c, -1.0, 1.0))))


def main():
    a, b, clip = sys.argv[1], sys.argv[2], sys.argv[3]
    frac = float(sys.argv[4]) if len(sys.argv) > 4 else 0.5
    pa, la = pose(a, clip, frac)
    pb, lb = pose(b, clip, frac)
    ra, _ = pose(a, "", 0)
    rb, _ = pose(b, "", 0)
    print(f"clip {clip!r} at {frac:.2f}: length a {la:.2f} s, b {lb:.2f} s")
    print(f"{'joint':18s} {'world turn a vs b':>18s} {'rest a vs b':>12s} {'a: anim vs rest':>16s}")
    order = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
             "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase",
             "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
    worst = 0.0
    for j in order:
        if j not in pa or j not in pb:
            continue
        d = angle(pa[j][0], pb[j][0])
        worst = max(worst, d)
        print(f"{j:18s} {d:18.1f} {angle(ra[j][0], rb[j][0]):12.1f} {angle(pa[j][0], ra[j][0]):16.1f}")
    print(f"largest difference in world orientation: {worst:.1f} degrees")


if __name__ == "__main__":
    main()
