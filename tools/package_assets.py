#!/usr/bin/env python3
"""Move finished Meshy outputs into the Godot project and write res://data/assets.json.

Idempotent: skips files that are already packaged and newer than their source.
"""
import io
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb  # noqa: E402

PIPE = "/home/claude/pipeline"
OUT = os.path.join(PIPE, "out")
FINAL_CHARS = os.path.join(PIPE, "final_chars")
GAME = "/home/claude/ashroot"
HI_RES = {"prop_throne_teal", "prop_throne_crimson", "town_house_a", "town_house_b", "town_lantern_tower",
          "sys_ember_well", "sys_orrery", "sys_cocoon", "root_heart"}
CHAR_IDS = {"knight", "nightfox", "unwritten", "goblin", "skeleton", "gloomtaken", "crimsontaken", "beastfolk",
            "cultist", "priest", "golem_emerald", "golem_amethyst", "golem_sapphire", "golem_obsidian", "golem_topaz",
            "golem_frost", "paladin", "gloom_champion", "crimson_ascendant", "ascended", "warden", "knight_body"}
# The Knight's first body had his plate (and his sword) modelled into it. Then armour became separate and he was
# knight_body (a man in arming clothes) wearing the arm_knight_* pieces. Since 6 December 2026 he is one of the
# owner's own knights, user_claude_hero (tools/build_hero.py), in plate of his own, carrying the owner's sword
# and shield; neither of the two older bodies is shipped, nor the sword made for the second one's hand.
# The arm_knight_* pieces stay: they are his set on the Armourer's stand and in the forge's pictures.
RETIRED_CHARS = {"knight", "knight_body"}
RETIRED_PROPS = {"item_knight_sword"}
# The user's own models, made with the Meshy Agent and thinned by tools/agent_prep.py (pipeline/user_assets).
# Props are shown or worn as they are. The two characters are on the humanoid rigs Meshy's website made for them:
# the rig's skin weights were carried onto the denser model, and the clips onto its skeleton, by tools/retarget.py.
USER = os.path.join(PIPE, "user_assets")
USER_PROPS = ["user_katana", "user_lava_sword", "user_lava_shield", "user_samurai_armour", "user_samurai_boots", "user_knight_sword",
              "user_claude_kit"]
USER_CHARS = {"user_samurai": (1.7, "NPC", "user_samurai_meshy.glb"), "user_demon": (1.7, "ENEMY", "user_demon_meshy.glb"),
              # three more of the user's own characters, on the humanoid rigs the user had made for them on the website
              "user_drixelax": (1.7, "MOB", "user_drixelax.glb"), "user_barkhulk": (1.7, "GOLEM", "user_barkhulk.glb"),
              "user_imp": (1.7, "MOB", "user_imp.glb"),
              # twelve more, each on the humanoid rig made for it on the Meshy website (the kit is the set of
              # clips tools/retarget.py carried onto it)
              "user_mosscap": (1.7, "MOB", "user_mosscap.glb"), "user_mossbound": (1.7, "MOB", "user_mossbound.glb"),
              "user_abbot": (1.7, "CASTER", "user_abbot.glb"), "user_wraith": (1.7, "MOB", "user_wraith.glb"),
              "user_myc_warden": (1.7, "MOB", "user_myc_warden.glb"), "user_flame_warden": (1.7, "CASTER", "user_flame_warden.glb"),
              "user_slime_behemoth": (1.7, "GOLEM", "user_slime_behemoth.glb"), "user_claude_knight": (1.7, "BOSS", "user_claude_knight.glb"),
              "user_gearblade": (1.7, "PLAYER", "user_gearblade.glb"), "user_valkyrie": (1.7, "BOSS", "user_valkyrie.glb"),
              "user_codex": (1.7, "NPC", "user_codex.glb"), "user_sillaex": (1.7, "PLAYER", "user_sillaex.glb"),
              # the Knight's body: the Claude Knight again, as the owner made it (no texture made smaller), with
              # the player's thirteen clips (tools/build_hero.py). 1.7 is the height it was rigged at; the game
              # shows the Knight 1.85 m tall (G.BEINGS).
              "user_claude_hero": (1.7, "PLAYER", "user_claude_hero.glb")}
# What the third form of each being's set looks like on the HUD: its first-form picture in these colours.
THIRD_TINT = {"knight": (1.0, 0.88, 0.55), "fox": (0.62, 0.82, 1.0), "nil": (1.0, 0.8, 0.32)}
VISTAS = ["01a1d6de-490f", "01a1d6de-46cc", "01a1d6de-4418", "01a1d6de-41b7", "01a1d6d9-6704", "01a1d6d9-6451",
          "01a1d6d9-6210", "01a1d6d9-5f7e", "01a1d6d9-5c99", "01a1d6d9-59c7", "01a1d6d9-56f2"]


def newer(src, dst):
    return not os.path.exists(dst) or os.path.getmtime(src) > os.path.getmtime(dst)


def glb_aabb(path):
    doc, _ = read_glb(path)
    acc = doc["accessors"]
    mn, mx = [1e9] * 3, [-1e9] * 3
    tris = 0
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            if "indices" in prim:
                tris += acc[prim["indices"]]["count"] // 3
            pos = prim.get("attributes", {}).get("POSITION")
            if pos is not None and "min" in acc[pos]:
                for i in range(3):
                    mn[i] = min(mn[i], acc[pos]["min"][i])
                    mx[i] = max(mx[i], acc[pos]["max"][i])
    anims = [a.get("name") for a in doc.get("animations", [])]
    return [round(v, 4) for v in mn + mx], tris, anims


def seam_ratio(arr, axis):
    """Edge-to-edge difference relative to ordinary neighbour difference along an axis."""
    a = arr.astype(np.float32)
    if axis == 1:
        edge = np.abs(a[:, 0] - a[:, -1]).mean()
        inner = np.abs(a[:, 1:] - a[:, :-1]).mean()
    else:
        edge = np.abs(a[0] - a[-1]).mean()
        inner = np.abs(a[1:] - a[:-1]).mean()
    return edge / max(inner, 1e-6)


def make_tileable(img):
    arr = np.asarray(img.convert("RGB")).astype(np.float32)
    h, w, _ = arr.shape
    notes = []
    for axis in (1, 0):
        ratio = seam_ratio(arr, axis)
        if ratio < 1.6:
            notes.append(f"axis{axis} ok({ratio:.1f})")
            continue
        n = arr.shape[axis]
        shifted = np.roll(arr, n // 2, axis=axis)
        d = np.minimum(np.arange(n), n - 1 - np.arange(n)) / float(n)
        t = np.clip(d / 0.18, 0.0, 1.0)
        wgt = t * t * (3 - 2 * t)
        wgt = wgt[None, :, None] if axis == 1 else wgt[:, None, None]
        arr = arr * wgt + shifted * (1 - wgt)
        notes.append(f"axis{axis} fixed({ratio:.1f})")
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)), notes


def normal_from_albedo(img, strength=2.2):
    g = np.asarray(img.convert("L").filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255.0
    dx = (np.roll(g, -1, axis=1) - np.roll(g, 1, axis=1)) * strength
    dy = (np.roll(g, -1, axis=0) - np.roll(g, 1, axis=0)) * strength
    nz = np.ones_like(g)
    ln = np.sqrt(dx * dx + dy * dy + nz * nz)
    n = np.stack([(-dx / ln) * 0.5 + 0.5, (dy / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=-1)
    return Image.fromarray((n * 255).astype(np.uint8))


def armour_skin(model, aid):
    """A re-skinned armour piece keeps the mesh and UVs of the piece it was made from (checked by
    glb_same_uv.py), so the game needs only its textures. Writes them as 2k JPEGs; returns role -> res path."""
    doc, binchunk = read_glb(model)
    texs = doc.get("textures", [])
    views = doc.get("bufferViews", [])
    want = {}
    for m in doc.get("materials", []):
        pbr = m.get("pbrMetallicRoughness", {})
        if "baseColorTexture" in pbr:
            want.setdefault("albedo", texs[pbr["baseColorTexture"]["index"]].get("source"))
        if "metallicRoughnessTexture" in pbr:
            want.setdefault("orm", texs[pbr["metallicRoughnessTexture"]["index"]].get("source"))
        if "normalTexture" in m:
            want.setdefault("normal", texs[m["normalTexture"]["index"]].get("source"))
    out = {}
    for role, src in want.items():
        dst = os.path.join(GAME, "assets", "tex", "skin_%s_%s.jpg" % (aid, role))
        if newer(model, dst):
            v = views[doc["images"][src]["bufferView"]]
            raw = binchunk[v.get("byteOffset", 0): v.get("byteOffset", 0) + v["byteLength"]]
            img = Image.open(io.BytesIO(raw)).convert("RGB")
            img.thumbnail((2048, 2048), Image.LANCZOS)
            img.save(dst, quality=93 if role == "normal" else 90, subsampling=0 if role == "normal" else 1)
        out[role] = "res://assets/tex/skin_%s_%s.jpg" % (aid, role)
    return out


def gear_icon(src, dst, tint=None):
    """A piece's Meshy preview render, cut to the piece and made small, for the HUD and the forge screen.
    `tint` repaints it in the colours of a form that has no preview render of its own."""
    if not newer(src, dst) and tint is None:
        return
    im = Image.open(src).convert("RGBA")
    box = im.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()
    if box:
        im = im.crop(box)
    side = max(im.size)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2))
    canvas = canvas.resize((128, 128), Image.LANCZOS)
    if tint is not None:
        arr = np.asarray(canvas).astype(np.float32)
        lum = (arr[..., 0] * 0.299 + arr[..., 1] * 0.587 + arr[..., 2] * 0.114) / 255.0
        lum = np.clip(lum * 1.25 + 0.06, 0.0, 1.0)
        for i in range(3):
            arr[..., i] = np.clip(lum * tint[i] * 255.0, 0, 255)
        canvas = Image.fromarray(arr.astype(np.uint8), "RGBA")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    canvas.save(dst)


def sigil(src, dst):
    """The Armourer's sign came from Meshy as white on black: keep the white and make the black see-through."""
    if not newer(src, dst):
        return
    lum = np.asarray(Image.open(src).convert("L").resize((512, 512), Image.LANCZOS)).astype(np.float32) / 255.0
    alpha = np.clip((lum - 0.12) / 0.6, 0.0, 1.0)
    arr = np.zeros((512, 512, 4), dtype=np.uint8)
    arr[..., :3] = 255
    arr[..., 3] = (alpha * 255).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(dst)


def retire(folder, mid):
    """Take a model that is no longer shipped out of the game: the .glb, its import file, and the textures Godot
    wrote beside it when it imported the model (<id>_<name>.jpg or .png, each with its own import file)."""
    for name in sorted(os.listdir(folder)):
        whole = name in (mid + ".glb", mid + ".glb.import")
        beside = name.startswith(mid + "_") and name.endswith((".jpg", ".png", ".jpg.import", ".png.import"))
        if whole or beside:
            os.remove(os.path.join(folder, name))
            print("retired", os.path.relpath(os.path.join(folder, name), GAME))


def main():
    reg_path = os.path.join(GAME, "data", "assets.json")
    os.makedirs(os.path.dirname(reg_path), exist_ok=True)
    props, chars, textures = {}, {}, {}
    os.makedirs(os.path.join(GAME, "assets", "props"), exist_ok=True)
    os.makedirs(os.path.join(GAME, "assets", "chars"), exist_ok=True)
    os.makedirs(os.path.join(GAME, "assets", "tex"), exist_ok=True)
    os.makedirs(os.path.join(GAME, "assets", "ui", "vistas"), exist_ok=True)
    total = 0
    for aid in sorted(os.listdir(OUT)):
        d = os.path.join(OUT, aid)
        if aid in CHAR_IDS:
            continue
        if aid in RETIRED_PROPS:
            retire(os.path.join(GAME, "assets", "props"), aid)
            continue
        model = os.path.join(d, "model.glb")
        concept = os.path.join(d, "concept.png")
        if aid.startswith("arm_") and aid.endswith("_t2"):
            # the second form of an armour piece: same model, new textures
            if os.path.exists(model):
                for role, res in armour_skin(model, aid).items():
                    textures["skin_%s_%s" % (aid, role)] = res
                thumb = os.path.join(d, "thumb_retex.png")
                if os.path.exists(thumb):
                    gear_icon(thumb, os.path.join(GAME, "assets", "ui", "gear", aid + ".png"))
                    textures["icon_" + aid] = "res://assets/ui/gear/%s.png" % aid
            continue
        if aid.startswith("fxtex_armourer") and os.path.exists(concept):
            sigil(concept, os.path.join(GAME, "assets", "ui", "armourer_sigil.png"))
            textures["armourer_sigil"] = "res://assets/ui/armourer_sigil.png"
            continue
        if aid.startswith("arm_") and os.path.exists(os.path.join(d, "thumb_i23d.png")):
            # pictures of the first form, and of the third (which has no preview render: the first, in its colours)
            thumb = os.path.join(d, "thumb_i23d.png")
            gear_icon(thumb, os.path.join(GAME, "assets", "ui", "gear", aid + "_t1.png"))
            textures["icon_%s_t1" % aid] = "res://assets/ui/gear/%s_t1.png" % aid
            t3 = os.path.join(GAME, "assets", "ui", "gear", aid + "_t3.png")
            if newer(thumb, t3):
                gear_icon(thumb, t3, THIRD_TINT[aid.split("_")[1]])
            textures["icon_%s_t3" % aid] = "res://assets/ui/gear/%s_t3.png" % aid
        if aid.startswith("tex_") and os.path.exists(concept):
            alb = os.path.join(GAME, "assets", "tex", aid + "_albedo.jpg")
            nrm = os.path.join(GAME, "assets", "tex", aid + "_normal.jpg")
            if newer(concept, alb):
                img = Image.open(concept).convert("RGB").resize((2048, 2048), Image.LANCZOS)
                img, notes = make_tileable(img)
                img.save(alb, quality=90)
                normal_from_albedo(img).save(nrm, quality=92)
                print(aid, "texture", notes)
            textures[aid] = "res://assets/tex/%s_albedo.jpg" % aid
            textures[aid + "_n"] = "res://assets/tex/%s_normal.jpg" % aid
        elif aid.startswith("ui_") and os.path.exists(concept):
            dst = os.path.join(GAME, "assets", "ui", aid + ".jpg")
            if newer(concept, dst):
                img = Image.open(concept).convert("RGB")
                img.thumbnail((2560, 1440), Image.LANCZOS)
                img.save(dst, quality=90)
            textures[aid] = "res://assets/ui/%s.jpg" % aid
        elif os.path.exists(model):
            dst = os.path.join(GAME, "assets", "props", aid + ".glb")
            if newer(model, dst):
                mx = "4096" if aid in HI_RES else "2048"
                r = subprocess.run([sys.executable, "/home/claude/scripts/glb_optimize.py", model, dst, "--max", mx],
                                   capture_output=True, text=True)
                print(r.stdout.strip()[:160] or r.stderr[-200:])
            aabb, tris, _ = glb_aabb(dst)
            props[aid] = {"path": "res://assets/props/%s.glb" % aid, "aabb": aabb, "tris": tris}
            total += os.path.getsize(dst)
    for aid in USER_PROPS:
        src = os.path.join(USER, aid + ".glb")
        if not os.path.exists(src):
            continue
        dst = os.path.join(GAME, "assets", "props", aid + ".glb")
        if newer(src, dst):
            subprocess.run(["cp", src, dst])
        aabb, tris, _ = glb_aabb(dst)
        props[aid] = {"path": "res://assets/props/%s.glb" % aid, "aabb": aabb, "tris": tris, "by": "user"}
        total += os.path.getsize(dst)
    for cid, (height, kit, fname) in USER_CHARS.items():
        src = os.path.join(USER, fname)
        if not os.path.exists(src):
            continue
        dst = os.path.join(GAME, "assets", "chars", cid + ".glb")
        if newer(src, dst):
            subprocess.run(["cp", src, dst])
        _, tris, anims = glb_aabb(dst)
        chars[cid] = {"path": "res://assets/chars/%s.glb" % cid, "height": height, "kit": kit, "anims": {a: a for a in anims},
                      "tris": tris, "skeleton": "mixamo", "by": "user"}
        total += os.path.getsize(dst)
    if os.path.isdir(FINAL_CHARS):
        state = json.load(open(os.path.join(PIPE, "char_state.json")))
        sys.path.insert(0, PIPE)
        import char_pipeline as cp
        for f in sorted(os.listdir(FINAL_CHARS)):
            if not f.endswith(".glb"):
                continue
            cid = f[:-4]
            src = os.path.join(FINAL_CHARS, f)
            dst = os.path.join(GAME, "assets", "chars", f)
            if cid in RETIRED_CHARS:
                retire(os.path.join(GAME, "assets", "chars"), cid)
                for old in (os.path.join(GAME, "assets", "ui", "portraits", cid + ".jpg"),
                            os.path.join(GAME, "assets", "ui", "portraits", cid + ".jpg.import")):
                    if os.path.exists(old):
                        os.remove(old)
                        print("retired", os.path.relpath(old, GAME))
                continue
            if newer(src, dst):
                subprocess.run(["cp", src, dst])
            _, tris, anims = glb_aabb(dst)
            chars[cid] = {"path": "res://assets/chars/%s.glb" % cid, "height": cp.CHARS[cid][0], "kit": cp.CHARS[cid][1],
                          "anims": {a: a for a in anims}, "tris": tris,
                          "skeleton": (state.get(cid, {}).get("rig") or {}).get("skeleton", "mixamo")}
            total += os.path.getsize(dst)
    n = 0
    for vid in VISTAS:
        for f in os.listdir("/home/claude/dl/previews"):
            if f.startswith("i_" + vid) and f.endswith(".png"):
                n += 1
                dst = os.path.join(GAME, "assets", "ui", "vistas", "vista_%02d.jpg" % n)
                src = os.path.join("/home/claude/dl/previews", f)
                if newer(src, dst):
                    img = Image.open(src).convert("RGB")
                    img.thumbnail((1920, 1080), Image.LANCZOS)
                    img.save(dst, quality=88)
                textures["vista_%02d" % n] = "res://assets/ui/vistas/vista_%02d.jpg" % n
    json.dump({"props": props, "chars": chars, "textures": textures}, open(reg_path, "w"), indent=1)
    print(f"props={len(props)} chars={len(chars)} textures={len(textures)} glb_total={total / 1e6:.0f}MB")


if __name__ == "__main__":
    main()
