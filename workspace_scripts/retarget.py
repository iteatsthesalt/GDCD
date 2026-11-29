#!/usr/bin/env python3
"""Put one Meshy-rigged character's clips onto another Meshy humanoid rig.

Meshy's website rigs a humanoid (a mixamorig skeleton, with its own skin weights, fingers, and sometimes extra
chains for hair and cloth) but hands back only a walk and a run. The game's clips were made by Meshy for other
characters on the same family of skeleton, so they can be carried across bone by bone:

    turn of a bone now  =  (how far the donor's bone has turned from its rest, in the world)
                           x (a swing that lays this rig's resting bone along the donor's resting bone)
                           x (this rig's own rest turn)

so at every moment each limb of this rig points where the donor's limb points, whatever pose either was rigged
in. Feet and toes take no swing: flat stays flat. The hips travel in proportion to hip height.

    retarget.py check <donor.glb> <truth.glb> <clip> [<clip> ...]
        carry the donor's clip onto truth's skeleton and compare with the clip Meshy itself made for truth
    retarget.py build <spec.json> <out.glb>
        spec: {"name", "rig": rigged.glb from the website, "source": donor.glb, "clips": [..] | "all",
               "mesh": optional high-poly model of the same character (the rig's weights are carried onto it),
               "rename": {donor clip: new name}, "fps": 30}
"""
import json
import sys
import time

import numpy as np
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
from glb_optimize import read_glb, write_glb  # noqa: E402

AIM = {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head", "Head": "HeadTop_End"}
for _side in ("Left", "Right"):
    AIM.update({f"{_side}Shoulder": f"{_side}Arm", f"{_side}Arm": f"{_side}ForeArm", f"{_side}ForeArm": f"{_side}Hand",
                f"{_side}Hand": f"{_side}HandMiddle4", f"{_side}UpLeg": f"{_side}Leg", f"{_side}Leg": f"{_side}Foot",
                f"{_side}Foot": f"{_side}ToeBase", f"{_side}ToeBase": f"{_side}Toe_End"})
NO_SWING = ("Foot", "ToeBase", "Toe_End", "HeadTop_End", "headfront")
HIPS_RULE = __import__("os").environ.get("HIPS_RULE", "rest")       # "rest" is nearest to Meshy's own clips (retarget_rules.sh)


def short(name):
    return name.split(":")[-1]


class Rig:
    """The nodes of a GLB: who is whose parent, where each rests, which are the skin's joints."""

    def __init__(self, path):
        self.path = path
        self.doc, self.bin = read_glb(path)
        nodes = self.doc["nodes"]
        self.parent = {}
        for i, n in enumerate(nodes):
            for c in n.get("children", []):
                self.parent[c] = i
        self.t = np.array([n.get("translation", [0, 0, 0]) for n in nodes], dtype=np.float64)
        self.r = np.array([n.get("rotation", [0, 0, 0, 1]) for n in nodes], dtype=np.float64)
        self.s = np.array([n.get("scale", [1, 1, 1]) for n in nodes], dtype=np.float64)
        self.order = []                                        # parents before children
        seen = set()

        def visit(i):
            if i in seen:
                return
            if i in self.parent:
                visit(self.parent[i])
            seen.add(i)
            self.order.append(i)

        for i in range(len(nodes)):
            visit(i)
        self.joints = self.doc["skins"][0]["joints"]
        self.by_name = {}
        for j in self.joints:
            self.by_name.setdefault(short(nodes[j].get("name", str(j))), j)
        self.rest = self.world(self.r[None], self.t[None])[0]  # N x 4 x 4

    def world(self, rot, tra):
        """World matrices for F poses: rot F x N x 4 (or 1 x N x 4), tra likewise. Returns F x N x 4 x 4."""
        f = max(len(rot), len(tra))
        n = len(self.doc["nodes"])
        local = np.zeros((f, n, 4, 4))
        r = np.broadcast_to(rot, (f, n, 4))
        local[:, :, :3, :3] = Rotation.from_quat(r.reshape(-1, 4)).as_matrix().reshape(f, n, 3, 3) * self.s[None, :, None, :]
        local[:, :, :3, 3] = np.broadcast_to(tra, (f, n, 3))
        local[:, :, 3, 3] = 1.0
        out = np.zeros_like(local)
        for i in self.order:
            out[:, i] = out[:, self.parent[i]] @ local[:, i] if i in self.parent else local[:, i]
        return out

    def clip(self, name, fps):
        """Sample one clip: (times, rot F x N x 4, tra F x N x 3) for every node."""
        anim = [a for a in self.doc.get("animations", []) if a.get("name") == name]
        if not anim:
            raise SystemExit(f"{self.path}: no clip named {name!r}; it has {[a.get('name') for a in self.doc.get('animations', [])]}")
        anim = anim[0]
        length = max(float(glbmesh.accessor(self.doc, self.bin, s["input"]).max()) for s in anim["samplers"])
        frames = max(int(round(length * fps)), 1)
        times = np.arange(frames + 1) / fps
        times[-1] = length
        n = len(self.doc["nodes"])
        rot = np.broadcast_to(self.r, (len(times), n, 4)).copy()
        tra = np.broadcast_to(self.t, (len(times), n, 3)).copy()
        for ch in anim["channels"]:
            s = anim["samplers"][ch["sampler"]]
            if s.get("interpolation", "LINEAR") == "CUBICSPLINE":
                raise SystemExit("a clip uses cubic keys; expected linear")
            node, path = ch["target"]["node"], ch["target"]["path"]
            if path not in ("rotation", "translation"):
                continue
            kt = glbmesh.accessor(self.doc, self.bin, s["input"]).reshape(-1).astype(np.float64)
            kv = glbmesh.accessor(self.doc, self.bin, s["output"]).astype(np.float64)
            i = np.clip(np.searchsorted(kt, times, side="right") - 1, 0, max(len(kt) - 2, 0))
            if len(kt) == 1:
                v = np.broadcast_to(kv[0], (len(times), kv.shape[1])).copy()
            else:
                f = np.clip((times - kt[i]) / np.maximum(kt[i + 1] - kt[i], 1e-9), 0.0, 1.0)[:, None]
                a, b = kv[i], kv[i + 1]
                if path == "rotation":
                    b = np.where((np.einsum("ij,ij->i", a, b) < 0)[:, None], -b, b)
                v = a * (1 - f) + b * f
            if path == "rotation":
                rot[:, node] = v / np.linalg.norm(v, axis=1, keepdims=True)
            else:
                tra[:, node] = v
        return times, rot, tra

    def clips(self):
        return [a.get("name") for a in self.doc.get("animations", [])]


def unit_rot(m):
    """The turn part of 3 x 3 blocks, with any scale taken out."""
    return m / np.linalg.norm(m, axis=-2, keepdims=True)


def swing(a, b):
    """The smallest turn taking direction a to direction b (3 x 3)."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    s, c = np.linalg.norm(axis), float(a @ b)
    if s < 1e-9:
        return np.eye(3)
    return Rotation.from_rotvec(axis / s * np.arctan2(s, c)).as_matrix()


def plan(src, dst, swing_on=True):
    """Which bones are carried, and each one's swing."""
    out = {}
    for name, dj in dst.by_name.items():
        sj = src.by_name.get(name)
        if sj is None or name.startswith("Bone_"):
            continue
        sw = np.eye(3)
        aim = AIM.get(name)
        if swing_on and aim and not name.endswith(NO_SWING) and aim in src.by_name and aim in dst.by_name:
            ds = src.rest[src.by_name[aim], :3, 3] - src.rest[sj, :3, 3]
            dt = dst.rest[dst.by_name[aim], :3, 3] - dst.rest[dj, :3, 3]
            if np.linalg.norm(ds) > 1e-5 and np.linalg.norm(dt) > 1e-5:
                sw = swing(dt, ds)
        out[name] = (sj, dj, sw)
    return out


def carry(src, dst, clip, fps=30, swing_on=True):
    """One clip of src on dst's skeleton: times, {dst node: F x 4 local turns}, (hips node, F x 3 local places)."""
    times, rot, tra = src.clip(clip, fps)
    sw_all = plan(src, dst, swing_on)
    world_s = src.world(rot, tra)
    rs = unit_rot(world_s[:, :, :3, :3])
    rs0 = unit_rot(src.rest[:, :3, :3])
    rt0 = unit_rot(dst.rest[:, :3, :3])
    f = len(times)
    n = len(dst.doc["nodes"])
    rw = np.broadcast_to(rt0, (f, n, 3, 3)).copy()             # world turns of dst; unmapped nodes follow below
    mapped = {dj: (sj, sw) for sj, dj, sw in sw_all.values()}
    local = {}
    for i in dst.order:
        p = dst.parent.get(i)
        if i in mapped:
            sj, sw = mapped[i]
            delta = rs[:, sj] @ rs0[sj].T
            rw[:, i] = delta @ sw @ rt0[i]
            pw = rw[:, p] if p is not None else np.broadcast_to(np.eye(3), (f, 3, 3))
            q = Rotation.from_matrix(np.swapaxes(pw, 1, 2) @ rw[:, i]).as_quat()
            for k in range(1, f):                               # keep neighbours on the same side of the sphere
                if q[k] @ q[k - 1] < 0:
                    q[k] = -q[k]
            local[i] = q
        elif p is not None:                                     # rides its parent, at rest relative to it
            rw[:, i] = rw[:, p] @ (rt0[p].T @ rt0[i])
    hips = None
    if "Hips" in sw_all:
        sj, dj, _ = sw_all["Hips"]
        ps, ps0, pt0 = world_s[:, sj, :3, 3], src.rest[sj, :3, 3], dst.rest[dj, :3, 3]
        k = pt0[1] / max(ps0[1], 1e-6)
        if HIPS_RULE == "abs":
            pw = ps * k                                         # Meshy places the hips in the world, not from the rest pose
        elif HIPS_RULE == "rest":
            pw = pt0 + (ps - ps0) * k
        else:                                                   # sideways and forward from where the clip starts, over this rig's own rest
            pw = ps * k
            pw[:, 0] = pt0[0] + (ps[:, 0] - ps[0, 0]) * k
            pw[:, 2] = pt0[2] + (ps[:, 2] - ps[0, 2]) * k
        p = dst.parent.get(dj)
        inv = np.linalg.inv(dst.rest[p]) if p is not None else np.eye(4)
        hips = (dj, pw @ inv[:3, :3].T + inv[:3, 3], k)
        # keep the feet as far off the ground as the donor's are: one lift for the whole clip
        feet = [n for n in ("LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase") if n in src.by_name and n in dst.by_name]
        if feet:
            pt, _ = fk_points(dst, times, local, hips)
            low_s = np.min([world_s[:, src.by_name[n], 1, 3] - src.rest[src.by_name[n], 1, 3] for n in feet], axis=0)
            low_t = np.min([pt[:, dst.by_name[n], 1] - dst.rest[dst.by_name[n], 1, 3] for n in feet], axis=0)
            lift = float(np.median(low_s * k - low_t))
            pw = pw + np.array([0.0, lift, 0.0])
            hips = (dj, pw @ inv[:3, :3].T + inv[:3, 3], k)
    return times, local, hips


def fk_points(rig, times, local, hips):
    """Where every node of rig is, for a carried clip (F x N x 3), and its world turns (F x N x 3 x 3)."""
    f, n = len(times), len(rig.doc["nodes"])
    rot = np.broadcast_to(rig.r, (f, n, 4)).copy()
    tra = np.broadcast_to(rig.t, (f, n, 3)).copy()
    for node, q in local.items():
        rot[:, node] = q
    if hips:
        tra[:, hips[0]] = hips[1]
    w = rig.world(rot, tra)
    return w[:, :, :3, 3], unit_rot(w[:, :, :3, :3])


def check(src_path, truth_path, clips):
    src, dst = Rig(src_path), Rig(truth_path)
    names = [n for n in AIM if n in dst.by_name and n in src.by_name]
    for clip in clips:
        times, rot, tra = dst.clip(clip, 30)
        wt = dst.world(rot, tra)
        pt, rt = wt[:, :, :3, 3], unit_rot(wt[:, :, :3, :3])
        height = dst.rest[dst.by_name["Head"], 1, 3]
        for label, on in (("with swing", True), ("no swing", False)):
            t2, local, hips = carry(src, dst, clip, 30, on)
            pc, rc = fk_points(dst, t2, local, hips)
            f = min(len(times), len(t2))
            worst, rows = 0.0, []
            for nme in names:
                j = dst.by_name[nme]
                tr = np.einsum("fij,fkj->fik", rc[:f, j], rt[:f, j])           # carried x truth^-1
                ang = np.degrees(np.arccos(np.clip((np.trace(tr, axis1=1, axis2=2) - 1) / 2, -1, 1)))
                d = np.linalg.norm(pc[:f, j] - pt[:f, j], axis=1) / height * 100
                rows.append((nme, ang.mean(), ang.max(), d.mean(), d.max()))
                worst = max(worst, ang.max())
            mean_ang = np.mean([r[1] for r in rows])
            mean_d = np.mean([r[3] for r in rows])
            print(f"{clip:8s} {label:10s} frames {f:3d}  turn off by {mean_ang:5.1f} deg on average (worst {worst:5.1f}),"
                  f" joints off by {mean_d:4.1f}% of height on average")
            if "-v" in sys.argv:
                hj = dst.by_name["Hips"]
                off = (pc[:f, hj] - pt[:f, hj]).mean(axis=0)
                leg = {}
                for tag, rig in (("donor", src), ("truth", dst)):
                    a, b, c = (rig.rest[rig.by_name[n], :3, 3] for n in ("LeftUpLeg", "LeftLeg", "LeftFoot"))
                    leg[tag] = (np.linalg.norm(b - a) + np.linalg.norm(c - b), rig.rest[rig.by_name["Hips"], 1, 3], c[1])
                print(f"      hips off by {off.round(3)} m on average; truth hips at rest {dst.rest[hj, :3, 3].round(3)}, in the clip {pt[:f, hj].mean(axis=0).round(3)};"
                      f" donor leg {leg['donor'][0]:.3f} hips {leg['donor'][1]:.3f} ankle {leg['donor'][2]:.3f}; truth leg {leg['truth'][0]:.3f} hips {leg['truth'][1]:.3f} ankle {leg['truth'][2]:.3f}")
                for r in rows:
                    print(f"      {r[0]:14s} turn {r[1]:5.1f} / {r[2]:5.1f} deg   place {r[3]:4.1f} / {r[4]:4.1f} %")


class Buffer:
    def __init__(self):
        self.chunks, self.views, self.accessors, self.length = [], [], [], 0

    def view(self, data, target=None):
        pad = (4 - self.length % 4) % 4
        if pad:
            self.chunks.append(b"\x00" * pad)
            self.length += pad
        v = {"buffer": 0, "byteOffset": self.length, "byteLength": len(data)}
        if target:
            v["target"] = target
        self.views.append(v)
        self.chunks.append(data)
        self.length += len(data)
        return len(self.views) - 1

    def accessor(self, arr, kind, comp, target=None, minmax=False):
        a = {"bufferView": self.view(np.ascontiguousarray(arr).tobytes(), target), "componentType": comp, "count": len(arr), "type": kind}
        if minmax:
            flat = np.asarray(arr).reshape(len(arr), -1)
            a["min"] = [float(x) for x in flat.min(axis=0)]
            a["max"] = [float(x) for x in flat.max(axis=0)]
        self.accessors.append(a)
        return len(self.accessors) - 1


def prim_arrays(doc, binchunk):
    """The one skinned (or plain) mesh of a GLB as arrays; several primitives are joined."""
    pos, nrm, uv, jj, ww, tris, base = [], [], [], [], [], [], 0
    mat = None
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            at = prim["attributes"]
            p = glbmesh.accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
            pos.append(p)
            nrm.append(glbmesh.accessor(doc, binchunk, at["NORMAL"]).astype(np.float64) if "NORMAL" in at else np.tile([0, 1.0, 0], (len(p), 1)))
            uv.append(glbmesh.accessor(doc, binchunk, at["TEXCOORD_0"]).astype(np.float64) if "TEXCOORD_0" in at else np.zeros((len(p), 2)))
            if "JOINTS_0" in at:
                jj.append(glbmesh.accessor(doc, binchunk, at["JOINTS_0"]).astype(np.int64))
                ww.append(glbmesh.accessor(doc, binchunk, at["WEIGHTS_0"]).astype(np.float64))
            tris.append(glbmesh.accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3) + base)
            base += len(p)
            mat = prim.get("material", 0) if mat is None else mat
    out = {"pos": np.concatenate(pos), "nrm": np.concatenate(nrm), "uv": np.concatenate(uv), "tris": np.concatenate(tris), "material": mat or 0}
    if jj:
        w = np.concatenate(ww)
        out["joints"], out["weights"] = np.concatenate(jj), w / np.maximum(w.sum(axis=1, keepdims=True), 1e-9)
    return out


def carry_weights(rig_mesh, hi_pos, hi_nrm, n_joints, samples=900000, k=6):
    """Skin weights for the vertices of a denser model of the same body: from the rigged mesh's nearby surface."""
    tris, pos = rig_mesh["tris"], rig_mesh["pos"]
    a, b, c = pos[tris[:, 0]], pos[tris[:, 1]], pos[tris[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    rng = np.random.default_rng(7)
    pick = rng.choice(len(tris), size=samples, p=area / area.sum())
    u, v = rng.random(samples), rng.random(samples)
    flip = u + v > 1
    u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
    bary = np.stack([1 - u - v, u, v], axis=1)
    pts = a[pick] * bary[:, :1] + b[pick] * bary[:, 1:2] + c[pick] * bary[:, 2:]
    fn = np.cross(b - a, c - a)[pick]
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12)
    dense = np.zeros((len(pos), n_joints), dtype=np.float32)
    for col in range(4):
        np.add.at(dense, (np.arange(len(pos)), rig_mesh["joints"][:, col]), rig_mesh["weights"][:, col])
    wpts = (dense[tris[pick, 0]] * bary[:, :1] + dense[tris[pick, 1]] * bary[:, 1:2] + dense[tris[pick, 2]] * bary[:, 2:]).astype(np.float32)
    dist, idx = cKDTree(pts).query(hi_pos, k=k)
    agree = np.clip(np.einsum("nkj,nj->nk", fn[idx], hi_nrm), 0.05, 1.0)       # a sleeve does not take the hip's weights
    wgt = agree / np.maximum(dist, 1e-4) ** 2
    wgt /= wgt.sum(axis=1, keepdims=True)
    out = np.einsum("nk,nkj->nj", wgt, wpts[idx])
    order = np.argsort(-out, axis=1)[:, :4]
    top = np.take_along_axis(out, order, axis=1)
    top /= np.maximum(top.sum(axis=1, keepdims=True), 1e-9)
    return order.astype(np.uint8 if n_joints < 256 else np.uint16), top.astype(np.float32), float(np.median(dist[:, 0])), float(np.percentile(dist[:, 0], 99))


def build(spec_path, out_path):
    t0 = time.time()
    spec = json.load(open(spec_path))
    dst, src = Rig(spec["rig"]), Rig(spec["source"])
    name = spec.get("name", "character")
    fps = int(spec.get("fps", 30))
    wanted = src.clips() if spec.get("clips", "all") == "all" else spec["clips"]
    rename = spec.get("rename", {})
    rdoc, rbin = dst.doc, dst.bin
    rig_mesh = prim_arrays(rdoc, rbin)
    buf = Buffer()
    n_joints = len(dst.joints)
    note = "its own mesh"
    if spec.get("mesh"):
        hdoc, hbin = read_glb(spec["mesh"])
        hi = prim_arrays(hdoc, hbin)
        lo_r, hi_r = rig_mesh["pos"].min(axis=0), rig_mesh["pos"].max(axis=0)
        lo_h, hi_h = hi["pos"].min(axis=0), hi["pos"].max(axis=0)
        scale = float((hi_r[1] - lo_r[1]) / (hi_h[1] - lo_h[1]))
        centre_r, centre_h = (lo_r + hi_r) / 2, (lo_h + hi_h) / 2
        pos = (hi["pos"] - centre_h) * scale + centre_r
        pos[:, 1] += lo_r[1] - pos[:, 1].min()
        ji, jw, med, p99 = carry_weights(rig_mesh, pos, hi["nrm"], n_joints)
        mesh, mdoc, mbin = {"pos": pos, "nrm": hi["nrm"], "uv": hi["uv"], "tris": hi["tris"], "material": hi["material"]}, hdoc, hbin
        note = f"the denser model ({len(hi['tris'])} triangles); it lies {med * 1000:.1f} mm from the rigged mesh at the median, {p99 * 1000:.0f} mm at the 99th percentile"
    else:
        order = np.argsort(-rig_mesh["weights"], axis=1)[:, :4]
        ji = np.take_along_axis(rig_mesh["joints"], order, axis=1).astype(np.uint8 if n_joints < 256 else np.uint16)
        jw = np.take_along_axis(rig_mesh["weights"], order, axis=1).astype(np.float32)
        mesh, mdoc, mbin = rig_mesh, rdoc, rbin
    a_pos = buf.accessor(mesh["pos"].astype(np.float32), "VEC3", 5126, 34962, minmax=True)
    a_nrm = buf.accessor(mesh["nrm"].astype(np.float32), "VEC3", 5126, 34962)
    a_uv = buf.accessor(mesh["uv"].astype(np.float32), "VEC2", 5126, 34962)
    a_j = buf.accessor(ji, "VEC4", 5121 if ji.dtype == np.uint8 else 5123, 34962)
    a_w = buf.accessor(jw, "VEC4", 5126, 34962)
    a_idx = buf.accessor(mesh["tris"].reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963)
    ibm = glbmesh.accessor(rdoc, rbin, rdoc["skins"][0]["inverseBindMatrices"]).astype(np.float32).reshape(-1, 16)
    a_ibm = buf.accessor(ibm, "MAT4", 5126)
    images = []
    for im in mdoc.get("images", []):
        v = mdoc["bufferViews"][im["bufferView"]]
        start = v.get("byteOffset", 0)
        images.append({"bufferView": buf.view(mbin[start: start + v["byteLength"]]), "mimeType": im["mimeType"], "name": im.get("name", name)})
    animations, said = [], []
    for clip in wanted:
        times, local, hips = carry(src, dst, clip, fps)
        a_t = buf.accessor(times.astype(np.float32), "SCALAR", 5126, minmax=True)
        samplers, channels = [], []
        for node, q in local.items():
            samplers.append({"input": a_t, "output": buf.accessor(q.astype(np.float32), "VEC4", 5126), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": "rotation"}})
        if hips:
            samplers.append({"input": a_t, "output": buf.accessor(hips[1].astype(np.float32), "VEC3", 5126), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": hips[0], "path": "translation"}})
        animations.append({"name": rename.get(clip, clip), "samplers": samplers, "channels": channels})
        said.append(f"{rename.get(clip, clip)} {times[-1]:.2f}s")
    nodes = []
    mesh_node = None
    for i, n in enumerate(rdoc["nodes"]):
        node = {k: v for k, v in n.items() if k not in ("mesh", "skin")}
        if "mesh" in n:
            node.update({"mesh": 0, "skin": 0, "name": name})
            mesh_node = i
        nodes.append(node)
    doc = {
        "asset": {"version": "2.0", "generator": "ASHROOT tools/retarget.py"},
        "scene": 0,
        "scenes": rdoc["scenes"],
        "nodes": nodes,
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": a_pos, "NORMAL": a_nrm, "TEXCOORD_0": a_uv, "JOINTS_0": a_j, "WEIGHTS_0": a_w},
                                                   "indices": a_idx, "material": 0, "mode": 4}]}],
        "skins": [{k: v for k, v in rdoc["skins"][0].items() if k != "inverseBindMatrices"} | {"inverseBindMatrices": a_ibm}],
        "materials": [mdoc["materials"][mesh["material"]]] if mdoc.get("materials") else [{}],
        "animations": animations,
        "accessors": buf.accessors,
        "bufferViews": buf.views,
        "buffers": [{"byteLength": buf.length}],
    }
    if images:
        doc["images"] = images
        doc["textures"] = mdoc["textures"]
        doc["samplers"] = mdoc.get("samplers", [{}])
    total = write_glb(out_path, doc, b"".join(buf.chunks))
    carried = len(plan(src, dst))
    print(f"{name}: {len(mesh['pos'])} vertices, {len(mesh['tris'])} triangles on Meshy's {n_joints} joints ({carried} carried from the donor), "
          f"{len(animations)} clips, {total / 1e6:.1f} MB, {time.time() - t0:.0f} s; mesh node {mesh_node}")
    print("   skin:", note)
    print("   clips:", ", ".join(said))


if __name__ == "__main__":
    if sys.argv[1] == "check":
        check(sys.argv[2], sys.argv[3], [a for a in sys.argv[4:] if a != "-v"])
    else:
        build(sys.argv[2], sys.argv[3])
