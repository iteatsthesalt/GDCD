#!/usr/bin/env python3
"""Find where the action is inside each Meshy animation clip.

For every clip of every character GLB it runs forward kinematics on the Mixamo skeleton and measures
how fast the hands and feet move (hips travel removed, as the game strips root motion). Output per clip:
  len    clip length in seconds
  a0,a1  the active window (motion above 18% of peak) - lets the game skip slow lead-ins and settles
  peaks  times of the swing peaks (fastest hand), strongest first for single hits, in order for combos
  hand   which hand leads ("R" or "L")

Usage: anim_timing.py <chars_dir> <out.json> [-v]
"""
import json, os, struct, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_optimize import read_glb  # noqa: E402

CT = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FPS = 60.0


def accessor(doc, binchunk, idx):
    acc = doc["accessors"][idx]
    bv = doc["bufferViews"][acc["bufferView"]]
    fmt, size = CT[acc["componentType"]]
    n = NC[acc["type"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    count = acc["count"]
    if stride and stride != size * n:
        out = np.zeros((count, n), dtype=np.float32)
        for i in range(count):
            out[i] = struct.unpack_from("<" + fmt * n, binchunk, off + i * stride)
        return out
    arr = np.frombuffer(binchunk, dtype=np.dtype("<" + fmt), count=count * n, offset=off).astype(np.float32)
    return arr.reshape(count, n)


def quat_to_mat(q):
    x, y, z, w = q[..., 0], q[..., 1], q[..., 2], q[..., 3]
    m = np.zeros(q.shape[:-1] + (3, 3))
    m[..., 0, 0] = 1 - 2 * (y * y + z * z)
    m[..., 0, 1] = 2 * (x * y - z * w)
    m[..., 0, 2] = 2 * (x * z + y * w)
    m[..., 1, 0] = 2 * (x * y + z * w)
    m[..., 1, 1] = 1 - 2 * (x * x + z * z)
    m[..., 1, 2] = 2 * (y * z - x * w)
    m[..., 2, 0] = 2 * (x * z - y * w)
    m[..., 2, 1] = 2 * (y * z + x * w)
    m[..., 2, 2] = 1 - 2 * (x * x + y * y)
    return m


def sample_vec(times, vals, ts):
    return np.stack([np.interp(ts, times, vals[:, k]) for k in range(vals.shape[1])], axis=1)


def sample_quat(times, vals, ts):
    q = vals.copy()
    for i in range(1, len(q)):
        if np.dot(q[i], q[i - 1]) < 0:
            q[i] = -q[i]
    out = sample_vec(times, q, ts)
    out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-12
    return out


def find_node(doc, suffix):
    low = suffix.lower()
    for i, n in enumerate(doc["nodes"]):
        nm = n.get("name", "").lower()
        if nm == low or nm.endswith(":" + low) or nm.endswith("_" + low):
            return i
    return -1


def analyse(path, verbose=False):
    doc, binchunk = read_glb(path)
    nodes = doc["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    joints = {k: find_node(doc, k) for k in ["Hips", "RightHand", "LeftHand", "RightFoot", "LeftFoot", "Head"]}
    if joints["Hips"] < 0 or joints["RightHand"] < 0:
        return {}
    out = {}
    for anim in doc.get("animations", []):
        chans = {}
        tmax = 0.0
        for ch in anim["channels"]:
            s = anim["samplers"][ch["sampler"]]
            t = accessor(doc, binchunk, s["input"])[:, 0]
            v = accessor(doc, binchunk, s["output"])
            if s.get("interpolation") == "CUBICSPLINE":
                v = v.reshape(len(t), 3, -1)[:, 1, :]
            chans.setdefault(ch["target"]["node"], {})[ch["target"]["path"]] = (t, v)
            tmax = max(tmax, float(t[-1]))
        if tmax <= 0.0:
            continue
        ts = np.arange(0.0, tmax + 1e-6, 1.0 / FPS)
        cache = {}

        def glob(i):
            if i in cache:
                return cache[i]
            n = nodes[i]
            c = chans.get(i, {})
            T = sample_vec(*c["translation"], ts) if "translation" in c else np.tile(np.array(n.get("translation", [0, 0, 0]), dtype=float), (len(ts), 1))
            Q = sample_quat(*c["rotation"], ts) if "rotation" in c else np.tile(np.array(n.get("rotation", [0, 0, 0, 1]), dtype=float), (len(ts), 1))
            S = sample_vec(*c["scale"], ts) if "scale" in c else np.tile(np.array(n.get("scale", [1, 1, 1]), dtype=float), (len(ts), 1))
            if i == joints["Hips"]:
                T = T.copy()
                T[:, 0] = T[0, 0]
                T[:, 2] = T[0, 2]
            R = quat_to_mat(Q) * S[:, None, :]
            if "matrix" in n:
                m = np.array(n["matrix"], dtype=float).reshape(4, 4).T
                R = np.tile(m[:3, :3], (len(ts), 1, 1))
                T = np.tile(m[:3, 3], (len(ts), 1))
            if i in parent:
                PR, PT = glob(parent[i])
                GR = PR @ R
                GT = (PR @ T[:, :, None])[:, :, 0] + PT
            else:
                GR, GT = R, T
            cache[i] = (GR, GT)
            return cache[i]

        pos = {k: glob(v)[1] for k, v in joints.items() if v >= 0}
        height = max(float(np.ptp(np.concatenate([p[:, 1] for p in pos.values()]))), 1e-6)

        def speed(k):
            if k not in pos:
                return np.zeros(len(ts))
            v = np.linalg.norm(np.gradient(pos[k], axis=0), axis=1) * FPS / height
            kernel = np.ones(5) / 5.0
            return np.convolve(v, kernel, mode="same")

        sr, sl = speed("RightHand"), speed("LeftHand")
        feet = np.maximum(speed("RightFoot"), speed("LeftFoot"))
        hand_name = "R" if sr.max() >= sl.max() else "L"
        hand = sr if hand_name == "R" else sl
        total = np.maximum(np.maximum(sr, sl), np.maximum(feet, speed("Head")))
        peak = float(total.max()) + 1e-9
        act = np.where(total > 0.18 * peak)[0]
        a0 = float(ts[act[0]]) if len(act) else 0.0
        a1 = float(ts[act[-1]]) if len(act) else tmax
        hp = float(hand.max()) + 1e-9
        peaks = []
        for i in range(1, len(hand) - 1):
            if hand[i] >= hand[i - 1] and hand[i] > hand[i + 1] and hand[i] > 0.5 * hp:
                if peaks and ts[i] - peaks[-1][0] < 0.28:
                    if hand[i] > peaks[-1][1]:
                        peaks[-1] = (float(ts[i]), float(hand[i]))
                else:
                    peaks.append((float(ts[i]), float(hand[i])))
        best = max(peaks, key=lambda p: p[1])[0] if peaks else float(ts[int(np.argmax(hand))])
        out[anim.get("name", "?")] = {"len": round(tmax, 3), "a0": round(a0, 3), "a1": round(a1, 3),
                                      "peaks": [round(p[0], 3) for p in peaks], "best": round(best, 3), "hand": hand_name}
        if verbose:
            print(f"    {anim.get('name', '?'):9s} len={tmax:5.2f} active={a0:5.2f}-{a1:5.2f} hand={hand_name} best={best:5.2f} peaks={[round(p[0], 2) for p in peaks]}")
    return out


def main():
    src, dst = sys.argv[1], sys.argv[2]
    verbose = "-v" in sys.argv
    only = [a for a in sys.argv[3:] if not a.startswith("-")]
    result = {}
    for f in sorted(os.listdir(src)):
        if not f.endswith(".glb"):
            continue
        cid = f[:-4]
        if only and cid not in only:
            continue
        if verbose:
            print(cid)
        result[cid] = analyse(os.path.join(src, f), verbose)
    if not only:
        with open(dst, "w") as fh:
            json.dump(result, fh, indent=1)
        print("wrote", dst, len(result), "characters")


if __name__ == "__main__":
    main()
