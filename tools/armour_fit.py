#!/usr/bin/env python3
"""Work out where every armour piece sits on its being, write it down for the game, and draw it.

Each piece is a separate Meshy model of its own size and facing. A fit says: this bone carries it,
scale it so, turn it so, and put this point of the piece on that point of the body. The numbers are in
the FITS table below; the drawings (front, back, both sides, top) are how they were chosen.

    armour_fit.py draw <being> <out.jpg>     draw one being wearing its whole set (rest pose)
    armour_fit.py write <out.json>           write every fit for the game

A placement is p_body = R * S * (p_piece - pin) + anchor + offset, in metres, in the body's rest pose.

The Knight is the exception (OWN_PLATE below): his body is the owner's Claude Knight, who is in plate already.
His set is not drawn on him. Its rows are written apart, under "stands", for the Armourer's stand, and what
is written for him under "beings" is what he carries: the owner's sword and shield.
"""
import json
import sys

import numpy as np

sys.path.insert(0, "/home/claude/scripts")
import glbmesh  # noqa: E402
import orthoview as ov  # noqa: E402

CHARS = "/home/claude/pipeline/final_chars"
OUT = "/home/claude/pipeline/out"
UA = "/home/claude/pipeline/user_assets"
BODY = {"knight": "knight_body", "nightfox": "nightfox", "unwritten": "unwritten"}
WEARERS = {"user_samurai": "user_samurai_meshy", "user_demon": "user_demon_meshy",
           "user_mossbound": "user_mossbound", "user_claude_knight": "user_claude_knight"}
COLOURS = {"head": (255, 205, 90), "shoulders": (255, 140, 70), "chest": (110, 215, 255), "limbs": (140, 235, 130),
           "weapon": (255, 110, 110), "shield": (200, 160, 255), "feet": (140, 235, 130)}


def body_file(who):
    """The rigged body a set is fitted to: a playable being's, or one of the owner's two characters."""
    if who in WEARERS:
        return f"{UA}/{WEARERS[who]}.glb"
    return f"{CHARS}/{BODY[who]}.glb"


def piece_file(asset):
    return f"{UA}/{asset}.glb" if asset.startswith("user_") else f"{OUT}/{asset}/model.glb"

# anchor name -> joint (or two joints and how far along from the first to the second)
ANCHORS = {
    "head": ("Head",), "neck": ("Neck",), "chest": ("Spine2",), "spine": ("Spine1",), "hips": ("Hips",),
    "shoulder_l": ("LeftArm",), "elbow_l": ("LeftForeArm",), "wrist_l": ("LeftHand",),
    "forearm_l": ("LeftForeArm", "LeftHand", 0.5), "shin_l": ("LeftLeg", "LeftFoot", 0.5),
    "knee_l": ("LeftLeg",), "ankle_l": ("LeftFoot",), "ankle_r": ("RightFoot",),
    "palm_r": ("RightHand", "RightHandMiddle4", 0.42),
}

# slot, piece asset, carrying bone, mirrored twin's bone, scale (one number or x,y,z in the piece's own axes),
# turn (degrees about x, y, z, applied in that order) or "along": (from joint, to joint, which way the piece's
# front looks), pin (piece units), anchor, offset (metres)
FITS = {
    "knight": [
        {"slot": "head", "asset": "arm_knight_head", "bone": "Head", "scale": 0.335, "turn": [0, 0, 0],
         "pin": [0, 0.50, 0.03], "to": "head", "offset": [0, 0.262, 0.07]},
        {"slot": "shoulders", "asset": "arm_knight_shoulder", "bone": "LeftShoulder", "twin": "RightShoulder",
         "scale": 0.215, "turn": [0, -90, 0], "pin": [0, 0.25, -0.10], "to": "shoulder_l", "offset": [0.0, 0.015, 0.0]},
        {"slot": "chest", "asset": "arm_knight_chest", "bone": "Spine2", "scale": [0.60, 0.56, 0.64], "turn": [0, 0, 0],
         "pin": [0, 0.80, 0.0], "to": "chest", "offset": [0, 0.155, 0.055], "skirt": {"bone": "Hips", "below": -0.10}},
        {"slot": "limbs", "asset": "arm_knight_legs", "bone": "LeftLeg", "twin": "RightLeg",
         "scale": [0.44, 0.335, 0.47], "turn": [0, 0, 0], "pin": [0, 0.0, -0.03], "to": "shin_l",
         "offset": [0.0, -0.02, -0.04]},
    ],
    "nightfox": [
        {"slot": "head", "asset": "arm_fox_head", "bone": "Head", "scale": 0.18, "turn": [0, 0, 0],
         "pin": [0, -0.70, 0.62], "to": "head", "offset": [0.0, -0.03, 0.31]},
        {"slot": "shoulders", "asset": "arm_fox_shoulder", "bone": "LeftArm", "twin": "RightArm",
         "scale": 0.10, "along": ["LeftArm", "LeftForeArm", [1, 0, 0]], "lean": [14, 0, 0], "pin": [0, 0.30, 0.10],
         "to": "shoulder_l", "offset": [0.012, 0.0, 0.0]},
        {"slot": "chest", "asset": "arm_fox_chest", "bone": "Spine2", "scale": [0.19, 0.165, 0.25], "turn": [0, 0, 0],
         "pin": [0, 0.95, 0.0], "to": "chest", "offset": [-0.005, 0.055, 0.085]},
        {"slot": "limbs", "asset": "arm_fox_arms", "bone": "LeftForeArm", "twin": "RightForeArm",
         "scale": [0.30, 0.18, 0.30], "along": ["LeftForeArm", "LeftHand", [1, 0, 0]], "pin": [0, 0.35, 0.0],
         "to": "forearm_l", "offset": [0.0, 0.0, 0.0]},
    ],
    "unwritten": [
        {"slot": "head", "asset": "arm_nil_head", "bone": "Head", "scale": 0.27, "turn": [0, 0, 0],
         "pin": [0, 0.42, 0.0], "to": "head", "offset": [0.0, 0.265, 0.034]},
        {"slot": "shoulders", "asset": "arm_nil_shoulder", "bone": "LeftShoulder", "twin": "RightShoulder",
         "scale": 0.20, "turn": [0, 90, 0], "pin": [0, -0.05, -0.10], "to": "shoulder_l", "offset": [0.0, 0.0, 0.0]},
        {"slot": "chest", "asset": "arm_nil_chest", "bone": "Spine2", "scale": [0.31, 0.237, 0.375], "turn": [0, 0, 0],
         "pin": [0, 0.62, 0.0], "to": "chest", "offset": [0.0, 0.045, 0.022]},
        {"slot": "limbs", "asset": "arm_nil_legs", "bone": "LeftLeg", "twin": "RightLeg",
         "scale": [0.42, 0.25, 0.43], "along": ["LeftLeg", "LeftFoot", [0, 0, 1]], "pin": [0, 0.0, 0.0], "to": "shin_l",
         "offset": [0.0, 0.01, -0.02]},
    ],
}


# The owner's own un-rigged pieces on the owner's own two characters. Same kind of fit; a "cut" keeps one side
# of a model that holds a pair (axis 0 = x, "above" = the wearer's left).
WEARS = {
    "user_samurai": [
        {"slot": "chest", "asset": "user_samurai_armour", "bone": "Spine2", "scale": [0.40, 0.306, 0.445], "turn": [0, 0, 0],
         "pin": [0, 0.85, 0.0], "to": "chest", "offset": [0, 0.136, 0.012], "skirt": {"bone": "Hips", "below": -0.10}},
        {"slot": "feet", "asset": "user_samurai_boots", "bone": "LeftFoot", "scale": 0.257, "turn": [0, 0, 0],
         "pin": [0.385, -0.95, -0.22], "to": "ankle_l", "offset": [-0.019, -0.133, 0.068],
         "cut": {"axis": 0, "at": 0.0, "keep": "above"}},
        {"slot": "feet", "asset": "user_samurai_boots", "bone": "RightFoot", "scale": 0.257, "turn": [0, 0, 0],
         "pin": [-0.385, -0.95, -0.22], "to": "ankle_r", "offset": [0.010, -0.120, 0.028],
         "cut": {"axis": 0, "at": 0.0, "keep": "below"}},
        {"slot": "weapon", "asset": "user_katana", "bone": "Hips", "scale": 0.494, "turn": [70, 0, 0], "lean": [0, 90, 0],
         "pin": [0, 0.40, 0.0], "to": "hips", "offset": [0.158, 0.10, -0.005]},
    ],
    "user_demon": [
        {"slot": "weapon", "asset": "user_lava_sword", "bone": "RightHand", "scale": 0.59, "turn": [-90, 0, 0],
         "lean": [0, 90, 0], "pin": [0, 0.66, 0.0], "to": "palm_r", "offset": [0, 0, 0]},
        {"slot": "shield", "asset": "user_lava_shield", "bone": "LeftForeArm", "scale": 0.41, "turn": [0, 90, 0],
         "pin": [0, 0, -0.20], "to": "forearm_l", "offset": [0.045, 0, 0]},
    ],
    # These two stand in a T-pose (arms out level), the demon in an A-pose (forearms 60 degrees below level):
    # the same hold as the demon's, turned 60 degrees about the body's front-back axis with the arm.
    # The Mossbound Knight: the owner's Restored Knight Sword (grip at y +0.55..+0.85 above a wide guard).
    "user_mossbound": [
        {"slot": "weapon", "asset": "user_knight_sword", "bone": "RightHand", "scale": 0.55, "turn": [-90, 0, -60],
         "lean": [0, 90, 0], "pin": [0, 0.70, 0.0], "to": "palm_r", "offset": [0, 0, 0]},
    ],
    # The Claude Knight: the owner's sword and shield, one model; the sword is the part left of x -0.24
    # (grip at y +0.57..+0.76), the shield the part right of it (a plate at the back, its face towards +z).
    # "blade": two points along the sword's edge, in the piece's own units, for the ribbon of light a hero's
    # swing draws. The guard is at y +0.32 and the tip at y -0.94 (measured: 15% and 93% of the way down).
    "user_claude_knight": [
        {"slot": "weapon", "asset": "user_claude_kit", "bone": "RightHand", "scale": 0.55, "turn": [-90, 0, -60],
         "lean": [0, 90, 0], "pin": [-0.526, 0.67, -0.015], "to": "palm_r", "offset": [0, 0, 0],
         "cut": {"axis": 0, "at": -0.24, "keep": "below"},
         "blade": [[-0.53, 0.13, -0.02], [-0.53, -0.85, -0.02]]},
        {"slot": "shield", "asset": "user_claude_kit", "bone": "LeftForeArm", "scale": 0.55, "turn": [0, 90, 60],
         "pin": [0.28, 0.0, -0.095], "to": "forearm_l", "offset": [0.025, 0.045, 0],
         "cut": {"axis": 0, "at": -0.24, "keep": "above"}},
    ],
}


# A playable being whose body is one of the owner's own characters and wears its plate as part of that model.
# "body": the rigged model the game uses for it; "carries": whose rows of WEARS it is seen carrying.
# Its set (FITS) is fitted to the body it was made for (BODY) and goes to the Armourer's stand only.
OWN_PLATE = {"knight": {"body": f"{UA}/user_claude_hero.glb", "carries": "user_claude_knight"}}


def fits_of(who):
    return WEARS[who] if who in WEARS else FITS[who]


def rot_xyz(deg):
    rx, ry, rz = np.radians(deg)
    cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    mx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    my = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    mz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return mz @ my @ mx


def other_side(name):
    """LeftArm <-> RightArm."""
    if "Left" in name:
        return name.replace("Left", "Right")
    return name.replace("Right", "Left")


def anchor(body, name, twin=False):
    spec = ANCHORS[name]
    first = other_side(spec[0]) if twin else spec[0]
    a = body["joint_world"][glbmesh.joint(body, first)][:3, 3]
    if len(spec) == 1:
        return a
    second = other_side(spec[1]) if twin else spec[1]
    b = body["joint_world"][glbmesh.joint(body, second)][:3, 3]
    return a + (b - a) * spec[2]


def along(body, spec):
    """A turn that lays the piece's downward axis along a limb: from one joint to the next."""
    a = body["joint_world"][glbmesh.joint(body, spec[0])][:3, 3]
    b = body["joint_world"][glbmesh.joint(body, spec[1])][:3, 3]
    down = (b - a) / np.linalg.norm(b - a)
    front = np.array(spec[2], dtype=np.float64)
    front = front - down * (front @ down)
    front = front / np.linalg.norm(front)
    y = -down
    x = np.cross(y, front)
    return np.stack([x, y, front], axis=1)               # columns: where the piece's x, y, z end up


FLIP = np.diag([-1.0, 1.0, 1.0])


def matrix(body, fit, twin=False):
    """4 x 4: piece space -> body space (rest pose).

    twin=True gives the placement of the other side's piece: the mirror image of the piece, laid on the
    other side's own joints (a rig is rarely quite symmetric, and the Nightfox's is not even centred).
    The result still takes the piece's own, unmirrored coordinates, so it mirrors: its determinant is negative."""
    s = np.array(fit["scale"], dtype=np.float64) * np.ones(3)
    if "along" in fit:
        spec = fit["along"]
        if twin:
            spec = [other_side(spec[0]), other_side(spec[1]), [-spec[2][0], spec[2][1], spec[2][2]]]
        r = along(body, spec)                             # for a twin this is the mirrored turn already
    else:
        r = rot_xyz(fit["turn"])
        if twin:
            r = FLIP @ r @ FLIP
    if "lean" in fit:                                    # a last turn in the piece's own axes
        lean = rot_xyz(fit["lean"])
        r = r @ (FLIP @ lean @ FLIP if twin else lean)
    lin = r @ np.diag(s)
    offset = np.array(fit["offset"], dtype=np.float64)
    if twin:
        lin = lin @ FLIP
        offset = FLIP @ offset
    t = anchor(body, fit["to"], twin) + offset - lin @ np.array(fit["pin"], dtype=np.float64)
    m = np.eye(4)
    m[:3, :3] = lin
    m[:3, 3] = t
    return m


def placements(being, body):
    """Every model the game draws: one per fit, a mirrored one for a twin, and for a piece with a "skirt"
    two parts of the one model, cut at a height of the piece and carried by two bones."""
    out = []
    for fit in fits_of(being):
        m = matrix(body, fit)
        row = {"slot": fit["slot"], "asset": fit["asset"], "bone": fit["bone"], "m": m, "mirrored": False}
        skirt = fit.get("skirt")
        if skirt:
            row["cut"] = {"axis": 1, "at": skirt["below"], "keep": "above"}
        if "cut" in fit:                                     # one of a pair: this row is only that side of the model
            row["cut"] = dict(fit["cut"])
            row["side"] = True
        if "blade" in fit:
            row["blade"] = fit["blade"]
        out.append(row)
        if skirt:
            out.append({"slot": fit["slot"], "asset": fit["asset"], "bone": skirt["bone"], "m": m, "mirrored": False,
                        "cut": {"axis": 1, "at": skirt["below"], "keep": "below"}})
        if fit.get("twin"):
            out.append({"slot": fit["slot"], "asset": fit["asset"], "bone": fit["twin"], "m": matrix(body, fit, True), "mirrored": True})
    return out


def draw(being, out_path, only=None, band=None, hide_body=False):
    body = glbmesh.load(body_file(being))
    bp, bn = ov.sample(body, 700000)
    pts, nrms, cols = [bp], [bn], [np.tile([150.0, 150.0, 158.0], (len(bp), 1))]
    if hide_body:
        pts, nrms, cols = [bp[:1]], [bn[:1]], [np.tile([150.0, 150.0, 158.0], (1, 1))]
    cache = {}
    for pl in placements(being, body):
        if only and pl["slot"] not in only:
            continue
        if pl.get("cut", {}).get("keep") == "below" and not pl.get("side"):
            continue                                         # the same model in the same place: drawn once
        if pl["asset"] not in cache:
            cache[pl["asset"]] = ov.sample(glbmesh.load(piece_file(pl["asset"])), 220000)
        pp, pn = cache[pl["asset"]]
        if pl.get("side"):                                   # one of a pair: only that side's points
            cut = pl["cut"]
            keep = pp[:, cut["axis"]] >= cut["at"] if cut["keep"] == "above" else pp[:, cut["axis"]] < cut["at"]
            pp, pn = pp[keep], pn[keep]
        lin = pl["m"][:3, :3]
        p = pp @ lin.T + pl["m"][:3, 3]
        n = pn @ np.linalg.inv(lin)
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        if pl["mirrored"]:
            n = n                                           # inverse-transpose already carries the flip
        pts.append(p)
        nrms.append(n)
        cols.append(np.tile(np.array(COLOURS[pl["slot"]], dtype=np.float64), (len(p), 1)))
    pos, nrm, col = np.concatenate(pts), np.concatenate(nrms), np.concatenate(cols)
    mn, mx = body["pos"].min(axis=0), body["pos"].max(axis=0)
    hips = anchor(body, "hips")
    cx, cz = float(hips[0]), float(hips[2])
    views = []
    if band:
        # a close look at one height band (and, for a limb, one side): band = y0, y1[, x centre]
        y0, y1 = band[0], band[1]
        if len(band) > 2:
            cx = band[2]
        hw = (y1 - y0) * 0.6
        h = 560
        keep = (pos[:, 1] > y0 - 0.25) & (pos[:, 1] < y1 + 0.25)
        pos, nrm, col = pos[keep], nrm[keep], col[keep]
        for which, centre in (("front", cx), ("back", -cx), ("left", -cz), ("right", cz)):
            img = ov.view(pos, nrm, col, which, (centre - hw, centre + hw, y0, y1), (int(h * 1.2), h), splat=3)
            views.append(ov.label(img, f"{being} {which} y {y0}..{y1}"))
        slab = (pos[:, 1] > y0) & (pos[:, 1] < y1)
        img = ov.view(pos[slab], nrm[slab], col[slab], "top", (cx - hw, cx + hw, -cz - hw, -cz + hw), (int(h * 1.2), h), splat=3)
        views.append(ov.label(img, f"{being} top"))
        ov.stack([ov.row([views[0], views[1], views[4]]), ov.row([views[2], views[3]])]).save(out_path, quality=90)
        print("wrote", out_path)
        return
    else:
        top = mx[1] + 0.22
        half = max((mx[0] - mn[0]) / 2 + 0.12, 0.5)
        h = 760
        for which, centre, hw in (("front", cx, half), ("back", -cx, half), ("left", -cz, 0.62), ("right", cz, 0.62)):
            w = int(h * (2 * hw) / (top + 0.05))
            img = ov.view(pos, nrm, col, which, (centre - hw, centre + hw, -0.05, top), (w, h))
            views.append(ov.label(img, f"{being} {which}"))
        w = min(int(h * (2 * half) / (2 * 0.62)), 900)
        img = ov.view(pos, nrm, col, "top", (cx - half, cx + half, -cz - 0.62, -cz + 0.62), (w, h))
        views.append(ov.label(img, f"{being} top"))
    ov.row(views).save(out_path, quality=90)
    print("wrote", out_path)


def rows_of(who, body):
    """The rows the game reads for one wearer on one body."""
    rows = []
    for pl in placements(who, body):
        m = pl["m"]
        row = {"slot": pl["slot"], "asset": pl["asset"], "bone": pl["bone"], "mirrored": pl["mirrored"],
               "basis": [round(float(v), 5) for v in m[:3, :3].T.reshape(-1)],     # three columns
               "origin": [round(float(v), 5) for v in m[:3, 3]]}
        if "cut" in pl:
            row["cut"] = pl["cut"]
        if "blade" in pl:
            row["blade"] = pl["blade"]
        rows.append(row)
    return rows


def write(out_path):
    doc = {"note": "Where each armour piece sits on its being, in metres, in the rest pose. Written by tools/armour_fit.py. "
                   "\"stands\": a set that is not drawn on its being (the Knight wears his own plate), as the Armourer's stand shows it.",
           "beings": {}, "stands": {}}
    for being in FITS:
        rows = rows_of(being, glbmesh.load(f"{CHARS}/{BODY[being]}.glb"))
        if being in OWN_PLATE:
            # in plate already: the set goes to the stand, and what is drawn on the being is what it carries
            own = OWN_PLATE[being]
            doc["stands"][being] = rows
            doc["beings"][being] = rows_of(own["carries"], glbmesh.load(own["body"]))
        else:
            doc["beings"][being] = rows
    # the owner's own pieces on the owner's own characters: the same kind of row, kept apart from the
    # playable beings' sets (these do not break, mend or change form)
    doc["wearers"] = {}
    for who in WEARS:
        doc["wearers"][who] = rows_of(who, glbmesh.load(body_file(who)))
    json.dump(doc, open(out_path, "w"), indent=1)
    print("wrote", out_path, {b: len(r) for b, r in doc["beings"].items()}, {b: len(r) for b, r in doc["stands"].items()},
          {b: len(r) for b, r in doc["wearers"].items()})


if __name__ == "__main__":
    if sys.argv[1] == "draw":
        slots = sys.argv[4].split(",") if len(sys.argv) > 4 and sys.argv[4] != "all" else None
        zone = [float(v) for v in sys.argv[5].split(",")] if len(sys.argv) > 5 else None
        draw(sys.argv[2], sys.argv[3], slots, zone)
    else:
        write(sys.argv[2])
