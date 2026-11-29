#!/usr/bin/env python3
"""Give a model that has no bones the skeleton, the skin weights and the clips of a rigged character of
similar build and pose.

    rig_fit.py draw  <spec.json> <out.jpg>                  the model with the joints drawn over it (front, side, back)
    rig_fit.py build <spec.json> <out.glb>                  write the rigged, animated character
    rig_fit.py pose  <built.glb> <out.jpg> <clip:frac> ...  the built character posed at points in its clips

How it works. The donor's skeleton is kept exactly as it is (every bone keeps its rest turn, so every clip
of the donor still means the same thing); only the distances between joints change, so that each joint sits
inside the new body. The donor's own mesh is moved the same way, and every vertex of the new body takes the
skin weights of the donor's surface nearest to it; the weights are then smoothed along the new mesh. The
clips are copied; the hips' travel is scaled by leg length.

spec.json
    {"target": "<prepared static glb>", "donor": "<name in pipeline/final_chars>", "height": 1.72,
     "name": "user_samurai",
     "centre": [x, z],                      # optional: the middle of the body in the model's own units
     "joints": {"LeftArm": [x, y, z], ...}  # metres, feet at y = 0; the right side mirrors the left unless given
    }
"""
import io
import json
import sys
import time

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
import orthoview as ov  # noqa: E402
from glb_optimize import read_glb, write_glb  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
CHARS = "/home/claude/pipeline/final_chars"
BONES = [("Hips", "Spine"), ("Spine", "Spine1"), ("Spine1", "Spine2"), ("Spine2", "Neck"), ("Neck", "Head"), ("Head", "HeadTop_End"),
         ("Spine2", "LeftShoulder"), ("LeftShoulder", "LeftArm"), ("LeftArm", "LeftForeArm"), ("LeftForeArm", "LeftHand"),
         ("LeftHand", "LeftHandMiddle4"), ("Hips", "LeftUpLeg"), ("LeftUpLeg", "LeftLeg"), ("LeftLeg", "LeftFoot"),
         ("LeftFoot", "LeftToeBase"), ("LeftToeBase", "LeftToe_End")]
BONES += [(a.replace("Left", "Right"), b.replace("Left", "Right")) for a, b in BONES if "Left" in b]


# --- reading -------------------------------------------------------------------------------------------------
def short(name):
    return name.split(":")[-1]


def read_target(path):
    """The prepared static model: positions, normals, texture coordinates, triangles, and its document."""
    doc, binchunk = read_glb(path)
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos = glbmesh.accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
    nrm = glbmesh.accessor(doc, binchunk, at["NORMAL"]).astype(np.float64)
    uv = glbmesh.accessor(doc, binchunk, at["TEXCOORD_0"]).astype(np.float64)
    tris = glbmesh.accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3)
    return {"doc": doc, "bin": binchunk, "pos": pos, "nrm": nrm, "uv": uv, "tris": tris}


def foot_centre(pos):
    """The middle of the feet in x and z: where the body stands."""
    lo, hi = pos[:, 1].min(), pos[:, 1].max()
    feet = pos[pos[:, 1] < lo + (hi - lo) * 0.08]
    return np.array([(feet[:, 0].min() + feet[:, 0].max()) / 2, (feet[:, 2].min() + feet[:, 2].max()) / 2])


def normalise(target, spec):
    """Metres, feet on the ground, standing on the origin."""
    pos = target["pos"]
    lo, hi = pos[:, 1].min(), pos[:, 1].max()
    scale = float(spec["height"]) / (hi - lo)
    c = np.array(spec["centre"], dtype=np.float64) if "centre" in spec else foot_centre(pos)
    out = (pos - np.array([c[0], lo, c[1]])) * scale
    return out, scale


def read_donor(name):
    path = name if name.endswith(".glb") else f"{CHARS}/{name}.glb"
    doc, binchunk = read_glb(path)
    mesh = glbmesh.load(path)
    worlds, parent = glbmesh.world_matrices(doc)
    skin = doc["skins"][0]
    joints = skin["joints"]
    names = [short(doc["nodes"][j].get("name", str(j))) for j in joints]
    return {"path": path, "doc": doc, "bin": binchunk, "mesh": mesh, "worlds": worlds, "parent": parent, "joints": joints, "names": names}


def fitted_joints(donor, spec):
    """Where every joint of the donor goes in the new body (metres). Returns (scaled donor, fitted)."""
    mesh = donor["mesh"]
    h = mesh["pos"][:, 1].max() - mesh["pos"][:, 1].min()
    k = float(spec["height"]) / h
    c = foot_centre(mesh["pos"])
    base = np.array([c[0], mesh["pos"][:, 1].min(), c[1]])
    rest = np.stack([donor["worlds"][j][:3, 3] for j in donor["joints"]])
    scaled = (rest - base) * k
    fitted = scaled.copy()
    given = spec.get("joints", {})
    for i, n in enumerate(donor["names"]):
        if n in given:
            fitted[i] = given[n]
        elif n.startswith("Right") and ("Left" + n[5:]) in given:
            p = given["Left" + n[5:]]
            fitted[i] = [-p[0], p[1], p[2]]
    return {"k": k, "base": base, "scaled": scaled, "fitted": fitted}


# --- drawing ---------------------------------------------------------------------------------------------------
def texture_of(doc, binchunk):
    mat = doc["materials"][0].get("pbrMetallicRoughness", {})
    if "baseColorTexture" not in mat:
        return None
    img = doc["images"][doc["textures"][mat["baseColorTexture"]["index"]]["source"]]
    view = doc["bufferViews"][img["bufferView"]]
    start = view.get("byteOffset", 0)
    pil = Image.open(io.BytesIO(binchunk[start: start + view["byteLength"]])).convert("RGB")
    if max(pil.size) > 1024:
        pil = pil.resize((1024, 1024), Image.BILINEAR)
    return np.asarray(pil, dtype=np.float64)


def cloud(pos, tris, uv, tex, n=1100000):
    a, b, c = pos[tris[:, 0]], pos[tris[:, 1]], pos[tris[:, 2]]
    cross = np.cross(b - a, c - a)
    area = np.linalg.norm(cross, axis=1) * 0.5
    rng = np.random.default_rng(3)
    pick = rng.choice(len(tris), size=n, p=area / area.sum())
    r1 = np.sqrt(rng.random(n))
    r2 = rng.random(n)
    w0, w1, w2 = 1 - r1, r1 * (1 - r2), r1 * r2
    pts = a[pick] * w0[:, None] + b[pick] * w1[:, None] + c[pick] * w2[:, None]
    nrm = cross[pick] / np.maximum(np.linalg.norm(cross[pick], axis=1, keepdims=True), 1e-12)
    if tex is not None:
        st = uv[tris[pick, 0]] * w0[:, None] + uv[tris[pick, 1]] * w1[:, None] + uv[tris[pick, 2]] * w2[:, None]
        hh, ww = tex.shape[:2]
        x = np.clip((st[:, 0] % 1.0) * ww, 0, ww - 1).astype(np.int64)
        y = np.clip((st[:, 1] % 1.0) * hh, 0, hh - 1).astype(np.int64)
        col = tex[y, x]
    else:
        col = np.tile([170.0, 170.0, 176.0], (n, 1))
    return pts, nrm, col


def panel(pts, nrm, col, which, box, height, joints=None, names=None, ghost=None, grid=0.1):
    w = int(height * (box[1] - box[0]) / (box[3] - box[2]))
    img = ov.view(pts, nrm, col, which, box, (w, height), splat=2)
    d = ImageDraw.Draw(img, "RGBA")
    right, up, _toward = ov.AXES[which]

    def px(p):
        return ((p @ right - box[0]) / (box[1] - box[0]) * (w - 1), (box[3] - p @ up) / (box[3] - box[2]) * (height - 1))

    if grid:
        v = np.ceil(box[2] / grid) * grid
        while v < box[3]:
            y = (box[3] - v) / (box[3] - box[2]) * (height - 1)
            major = abs(v / (grid * 2) - round(v / (grid * 2))) < 1e-6
            d.line([(0, y), (w, y)], fill=(255, 255, 255, 60 if major else 26))
            if major:
                d.text((2, y - 10), f"{v:.1f}", fill=(255, 255, 255, 190))
            v += grid
        u = np.ceil(box[0] / grid) * grid
        while u < box[1]:
            x = (u - box[0]) / (box[1] - box[0]) * (w - 1)
            major = abs(u / (grid * 2) - round(u / (grid * 2))) < 1e-6
            d.line([(x, 0), (x, height)], fill=(255, 255, 255, 60 if major else 26))
            if major:
                d.text((x + 2, height - 12), f"{u:.1f}", fill=(255, 255, 255, 190))
            u += grid
    for pts_j, colour, radius in ((ghost, (120, 190, 255, 150), 2), (joints, (255, 235, 60, 255), 3)):
        if pts_j is None:
            continue
        at = {n: px(pts_j[i]) for i, n in enumerate(names)}
        for a, b in BONES:
            if a in at and b in at:
                d.line([at[a], at[b]], fill=colour, width=2 if radius == 3 else 1)
        for n, (x, y) in at.items():
            d.ellipse([x - radius, y - radius, x + radius, y + radius], fill=(255, 60, 60, 255) if radius == 3 else colour)
    return ov.label(img, which)


def draw(spec, out_path):
    target = read_target(spec["target"])
    donor = read_donor(spec["donor"])
    pos, _scale = normalise(target, spec)
    fit = fitted_joints(donor, spec)
    pts, nrm, col = cloud(pos, target["tris"], target["uv"], texture_of(target["doc"], target["bin"]))
    h = float(spec["height"])
    half = max(abs(pos[:, 0]).max() + 0.05, 0.45)
    depth = max(abs(pos[:, 2]).max() + 0.05, 0.35)
    panels = [
        panel(pts, nrm, col, "front", (-half, half, -0.05, h + 0.08), 1150, fit["fitted"], donor["names"], fit["scaled"]),
        panel(pts, nrm, col, "left", (-depth, depth, -0.05, h + 0.08), 1150, fit["fitted"], donor["names"], fit["scaled"]),
        panel(pts, nrm, col, "back", (-half, half, -0.05, h + 0.08), 1150, fit["fitted"], donor["names"], fit["scaled"]),
    ]
    ov.row(panels).save(out_path, quality=90)
    print("wrote", out_path, "| blue: the donor's joints at this height; yellow/red: the joints as fitted")
    for i, n in enumerate(donor["names"]):
        if not n.startswith("Right"):
            print(f"   {n:18s} donor {np.round(fit['scaled'][i], 3)}  fitted {np.round(fit['fitted'][i], 3)}")


# --- weights ---------------------------------------------------------------------------------------------------
def transfer_weights(pos, nrm, tris, donor, fit, spec):
    from scipy import sparse
    from scipy.spatial import cKDTree
    mesh = donor["mesh"]
    nj = len(donor["names"])
    k = fit["k"]
    delta = fit["fitted"] - fit["scaled"]                       # how far each joint moves from where plain scaling puts it
    dv = (mesh["pos"] - fit["base"]) * k
    jj, ww = mesh["joints"], mesh["weights"]
    dv = dv + (ww[:, :, None] * delta[jj]).sum(axis=1)          # the donor's surface, carried along by its joints
    dn = mesh["nrm"]
    tree = cKDTree(dv)
    near = int(spec.get("near", 8))
    dist, idx = tree.query(pos, k=near, workers=-1)
    out = np.zeros((len(pos), nj), dtype=np.float64)
    rows = np.arange(len(pos))
    for a in range(near):
        agree = np.clip(((nrm * dn[idx[:, a]]).sum(axis=1) + 0.3) / 1.3, 0.03, 1.0)
        wk = agree / (dist[:, a] + 0.004) ** 2
        for b in range(4):
            np.add.at(out, (rows, jj[idx[:, a], b]), wk * ww[idx[:, a], b])
    out /= np.maximum(out.sum(axis=1, keepdims=True), 1e-12)
    # hand-given regions: everything in a box belongs to named joints (hair to the head, a tail to the hips)
    for rule in spec.get("regions", []):
        lo, hi = np.array(rule["min"]), np.array(rule["max"])
        sel = np.all((pos >= lo) & (pos <= hi), axis=1)
        row = np.zeros(nj)
        for name, w in rule["joints"].items():
            row[donor["names"].index(name)] = w
        mix = float(rule.get("mix", 1.0))
        out[sel] = out[sel] * (1 - mix) + row / row.sum() * mix
    # smooth along the surface: weld the vertices the texture cuts repeat, average with the neighbours
    key = np.round(pos * 20000.0).astype(np.int64)
    _u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    n = len(first)
    t = inv[tris]
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    adj = sparse.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)).tocsr()
    adj.data[:] = 1.0
    deg = np.asarray(adj.sum(axis=1)).reshape(-1)
    adj = sparse.diags(1.0 / np.maximum(deg, 1.0)) @ adj
    welded = np.zeros((n, nj))
    np.add.at(welded, inv, out)
    welded /= np.maximum(welded.sum(axis=1, keepdims=True), 1e-12)
    for _ in range(int(spec.get("smooth", 12))):
        welded = 0.5 * welded + 0.5 * (adj @ welded)
    out = welded[inv]
    # four joints a vertex at most
    order = np.argsort(-out, axis=1)[:, :4]
    top = np.take_along_axis(out, order, axis=1)
    top[top < 0.01] = 0.0
    top /= np.maximum(top.sum(axis=1, keepdims=True), 1e-12)
    return order.astype(np.uint8), top.astype(np.float32)


# --- writing ---------------------------------------------------------------------------------------------------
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

    def accessor(self, arr, kind, comp, target=None, minmax=False, normalized=False):
        a = {"bufferView": self.view(np.ascontiguousarray(arr).tobytes(), target), "componentType": comp, "count": len(arr), "type": kind}
        if minmax:
            flat = np.asarray(arr).reshape(len(arr), -1)
            a["min"] = [float(x) for x in flat.min(axis=0)]
            a["max"] = [float(x) for x in flat.max(axis=0)]
        if normalized:
            a["normalized"] = True
        self.accessors.append(a)
        return len(self.accessors) - 1


def build(spec, out_path):
    t0 = time.time()
    target = read_target(spec["target"])
    donor = read_donor(spec["donor"])
    pos, _scale = normalise(target, spec)
    nrm = target["nrm"]
    fit = fitted_joints(donor, spec)
    name = spec.get("name", "character")
    ddoc, dbin = donor["doc"], donor["bin"]
    joints, names, worlds, parent = donor["joints"], donor["names"], donor["worlds"], donor["parent"]
    jset = {j: i for i, j in enumerate(joints)}

    # the fitted skeleton: every joint keeps its turn, and moves to its place in the new body
    fitted_world = {}
    for i, j in enumerate(joints):
        m = worlds[j].copy()
        m[:3, 3] = fit["fitted"][i]
        fitted_world[j] = m
    keep = set()                                               # joints and everything above them
    for j in joints:
        n = j
        while n is not None and n not in keep:
            keep.add(n)
            n = parent.get(n)
    order = sorted(keep)
    renum = {old: new for new, old in enumerate(order)}
    nodes = []
    new_translation = {}
    for old in order:
        src = ddoc["nodes"][old]
        node = {k: v for k, v in src.items() if k not in ("mesh", "skin", "children", "matrix")}
        if "matrix" in src:
            raise SystemExit("a donor node is given as a matrix; expected translation / rotation / scale")
        node["children"] = [renum[c] for c in src.get("children", []) if c in keep]
        if not node["children"]:
            node.pop("children")
        if old in jset:
            p = parent.get(old)
            pw = fitted_world[p] if p in fitted_world else (worlds[p] if p is not None else np.eye(4))
            local = np.linalg.inv(pw) @ fitted_world[old]
            node["translation"] = [float(x) for x in local[:3, 3]]
            new_translation[old] = np.array(node["translation"])
        nodes.append(node)
    roots = [renum[n] for n in order if parent.get(n) not in keep]

    buf = Buffer()
    # the body
    ji, jw = transfer_weights(pos, nrm, target["tris"], donor, fit, spec)
    a_pos = buf.accessor(pos.astype(np.float32), "VEC3", 5126, 34962, minmax=True)
    a_nrm = buf.accessor(nrm.astype(np.float32), "VEC3", 5126, 34962)
    a_uv = buf.accessor(target["uv"].astype(np.float32), "VEC2", 5126, 34962)
    a_j = buf.accessor(ji, "VEC4", 5121, 34962)
    a_w = buf.accessor(jw, "VEC4", 5126, 34962)
    a_idx = buf.accessor(target["tris"].reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963)
    ibm = np.stack([np.linalg.inv(fitted_world[j]).T for j in joints]).astype(np.float32).reshape(-1, 16)
    a_ibm = buf.accessor(ibm, "MAT4", 5126)
    # its skin: the textures of the prepared model, as they are
    tdoc, tbin = target["doc"], target["bin"]
    images = []
    for im in tdoc.get("images", []):
        v = tdoc["bufferViews"][im["bufferView"]]
        start = v.get("byteOffset", 0)
        images.append({"bufferView": buf.view(tbin[start: start + v["byteLength"]]), "mimeType": im["mimeType"], "name": im.get("name", name)})
    # the clips
    rest_t = {j: np.array(ddoc["nodes"][j].get("translation", [0, 0, 0]), dtype=np.float64) for j in joints}
    root_joint = [j for j in joints if parent.get(j) not in jset][0]
    donor_hip = worlds[root_joint][1, 3] - fit["base"][1]
    travel = float(fit["fitted"][jset[root_joint]][1] / max(donor_hip, 1e-6))
    made = {}
    animations = []
    for anim in ddoc.get("animations", []):
        samplers, channels = [], []
        for ch in anim["channels"]:
            node, path = ch["target"]["node"], ch["target"]["path"]
            if node not in keep:
                continue
            s = anim["samplers"][ch["sampler"]]
            if s.get("interpolation", "LINEAR") == "CUBICSPLINE":
                raise SystemExit("a donor clip uses cubic keys; expected linear")
            if s["input"] not in made:
                times = glbmesh.accessor(ddoc, dbin, s["input"]).astype(np.float32).reshape(-1)
                made[s["input"]] = buf.accessor(times, "SCALAR", 5126, minmax=True)
            values = glbmesh.accessor(ddoc, dbin, s["output"]).astype(np.float64)
            if path == "translation" and node in jset:
                if node == root_joint:
                    values = new_translation[node] + (values - rest_t[node]) * travel
                else:
                    values = np.tile(new_translation[node], (len(values), 1))
            kind = "VEC4" if path == "rotation" else "VEC3"
            out_acc = buf.accessor(values.astype(np.float32), kind, 5126)
            samplers.append({"input": made[s["input"]], "output": out_acc, "interpolation": s.get("interpolation", "LINEAR")})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": renum[node], "path": path}})
        animations.append({"name": anim.get("name", "clip"), "samplers": samplers, "channels": channels})

    mesh_node = len(nodes)
    nodes.append({"name": name, "mesh": 0, "skin": 0})
    doc = {
        "asset": {"version": "2.0", "generator": "ASHROOT tools/rig_fit.py"},
        "scene": 0,
        "scenes": [{"nodes": roots + [mesh_node]}],
        "nodes": nodes,
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": a_pos, "NORMAL": a_nrm, "TEXCOORD_0": a_uv, "JOINTS_0": a_j, "WEIGHTS_0": a_w},
                                                   "indices": a_idx, "material": 0, "mode": 4}]}],
        "skins": [{"joints": [renum[j] for j in joints], "inverseBindMatrices": a_ibm, "skeleton": renum[root_joint]}],
        "materials": tdoc["materials"][:1],
        "animations": animations,
        "accessors": buf.accessors,
        "bufferViews": buf.views,
        "buffers": [{"byteLength": buf.length}],
    }
    if images:
        doc["images"] = images
        doc["textures"] = tdoc["textures"]
        doc["samplers"] = tdoc.get("samplers", [{}])
    total = write_glb(out_path, doc, b"".join(buf.chunks))
    used = np.bincount(ji[jw > 0.0].astype(np.int64), minlength=len(names))
    print(f"{name}: {len(pos)} vertices, {len(target['tris'])} triangles on {len(names)} joints from {spec['donor']}, "
          f"{len(animations)} clips, hips' travel x{travel:.2f}, {total / 1e6:.1f} MB, {time.time() - t0:.0f} s")
    print("   vertices led by each joint:", {n: int(c) for n, c in zip(names, np.bincount(ji[:, 0].astype(np.int64), minlength=len(names))) if c})
    print("   joints with no vertex at all:", [n for n, c in zip(names, used) if c == 0])


# --- posing a built character --------------------------------------------------------------------------------------
def quat_rot(q):
    return glbmesh.quat_matrix(q / np.linalg.norm(q))


def sample_key(times, values, t):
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


def posed(doc, binchunk, clip, frac):
    """The skinned positions of a built character at a fraction of a clip ('' = the rest pose)."""
    nodes = doc["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    rot = {i: np.array(n.get("rotation", [0, 0, 0, 1]), dtype=np.float64) for i, n in enumerate(nodes)}
    tra = {i: np.array(n.get("translation", [0, 0, 0]), dtype=np.float64) for i, n in enumerate(nodes)}
    sca = {i: np.array(n.get("scale", [1, 1, 1]), dtype=np.float64) for i, n in enumerate(nodes)}
    if clip:
        anim = [a for a in doc["animations"] if a.get("name") == clip][0]
        length = max(float(glbmesh.accessor(doc, binchunk, s["input"]).max()) for s in anim["samplers"])
        for ch in anim["channels"]:
            s = anim["samplers"][ch["sampler"]]
            times = glbmesh.accessor(doc, binchunk, s["input"]).reshape(-1).astype(np.float64)
            vals = glbmesh.accessor(doc, binchunk, s["output"]).astype(np.float64)
            node, path = ch["target"]["node"], ch["target"]["path"]
            v = sample_key(times, vals, length * frac)
            if path == "rotation":
                rot[node] = v
            elif path == "translation":
                tra[node] = v
            elif path == "scale":
                sca[node] = v
    cache = {}

    def world(i):
        if i not in cache:
            m = np.eye(4)
            m[:3, :3] = quat_rot(rot[i]) * sca[i][None, :]
            m[:3, 3] = tra[i]
            cache[i] = world(parent[i]) @ m if i in parent else m
        return cache[i]

    skin = doc["skins"][0]
    ibm = glbmesh.accessor(doc, binchunk, skin["inverseBindMatrices"]).astype(np.float64).reshape(-1, 4, 4).transpose(0, 2, 1)
    mats = np.stack([world(j) for j in skin["joints"]]) @ ibm
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos = glbmesh.accessor(doc, binchunk, at["POSITION"]).astype(np.float64)
    jj = glbmesh.accessor(doc, binchunk, at["JOINTS_0"]).astype(np.int64)
    ww = glbmesh.accessor(doc, binchunk, at["WEIGHTS_0"]).astype(np.float64)
    v = np.concatenate([pos, np.ones((len(pos), 1))], axis=1)
    out = np.zeros((len(pos), 3))
    for k in range(4):
        out += ww[:, k:k + 1] * np.einsum("nij,nj->ni", mats[jj[:, k]], v)[:, :3]
    return out


def pose_sheet(glb, out_path, shots):
    doc, binchunk = read_glb(glb)
    prim = doc["meshes"][0]["primitives"][0]
    uv = glbmesh.accessor(doc, binchunk, prim["attributes"]["TEXCOORD_0"]).astype(np.float64)
    tris = glbmesh.accessor(doc, binchunk, prim["indices"]).astype(np.int64).reshape(-1, 3)
    tex = texture_of(doc, binchunk)
    rest = glbmesh.accessor(doc, binchunk, prim["attributes"]["POSITION"]).astype(np.float64)
    h = rest[:, 1].max()
    rows = []
    for shot in shots:
        clip, frac = (shot.split(":") + ["0.5"])[:2]
        clip = "" if clip == "rest" else clip
        p = posed(doc, binchunk, clip, float(frac))
        pts, nrm, col = cloud(p, tris, uv, tex, 700000)
        cx, cz = (p[:, 0].min() + p[:, 0].max()) / 2, (p[:, 2].min() + p[:, 2].max()) / 2
        half = max(p[:, 0].max() - p[:, 0].min(), p[:, 2].max() - p[:, 2].min(), h * 0.6) / 2 + 0.08
        top = max(p[:, 1].max(), h) + 0.08
        cells = []
        for which, centre in (("front", cx), ("left", -cz), ("back", -cx)):
            cells.append(panel(pts, nrm, col, which, (centre - half, centre + half, -0.05, top), 620, grid=0))
        rows.append(ov.label(ov.row(cells), f"          {shot}", (255, 215, 120)))
    ov.stack(rows).save(out_path, quality=88)
    print("wrote", out_path)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "draw":
        draw(json.load(open(sys.argv[2])), sys.argv[3])
    elif cmd == "build":
        build(json.load(open(sys.argv[2])), sys.argv[3])
    elif cmd == "pose":
        pose_sheet(sys.argv[2], sys.argv[3], sys.argv[4:])
