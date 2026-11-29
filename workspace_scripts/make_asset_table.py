#!/usr/bin/env python3
"""Write docs/ASSETS.md: every Meshy asset in the game, where it came from and what was done to it."""
import json, os

ROOT = "/home/claude/ashroot"
man = {a["id"]: a for a in json.load(open("/home/claude/pipeline/manifest.json"))["assets"]}
reg = json.load(open(f"{ROOT}/data/assets.json"))
cs = json.load(open("/home/claude/pipeline/char_state.json"))

KIT_NAMES = {"PLAYER": "player", "MOB": "mob", "CASTER": "caster", "GOLEM": "golem", "BOSS": "boss", "NPC": "npc"}


def origin(a):
    s = a["steps"][0]
    if s["op"] == "remesh":
        return "existing 3D model in the account"
    if s["op"] == "i23d" and "from" in s:
        return "existing concept image in the account"
    if s["op"] == "i2i":
        return "existing image, re-posed with image-to-image"
    return "new: text-to-image concept"


def chain(a, aid):
    names = {"t2i": "text-to-image", "i2i": "image-to-image", "i23d": "image-to-3D + PBR texture", "remesh": "remesh",
             "rig": "rig (Mixamo skeleton)", "anim": "animation"}
    out = []
    for s in a["steps"]:
        if s["op"] == "anim":
            n = len(reg["chars"].get(aid, {}).get("anims", {})) or len(s.get("actions", []))
            out.append(f"{n} animation clips")
        else:
            out.append(names.get(s["op"], s["op"]))
    return " → ".join(out)


lines = ["# Asset list", "",
         "Every model, texture, rig and animation clip below was produced with Meshy. `tris` is the triangle count of the file",
         "shipped in `assets/`. Nothing was decimated after Meshy; textures were only re-encoded from PNG to JPEG.", ""]

lines += ["## Characters (rigged on Meshy's Mixamo skeleton, animated from the Meshy animation library)", "",
          "| id | origin | Meshy steps | tris | height | clips |", "|---|---|---|---:|---:|---|"]
for aid, a in man.items():
    if aid in reg["chars"]:
        c = reg["chars"][aid]
        lines.append(f"| `{aid}` | {origin(a)} | {chain(a, aid)} | {c.get('tris', 0):,} | {c.get('height')} m | {', '.join(c.get('anims', {}).keys())} |")

lines += ["", "## Props, kit pieces, creatures and items", "", "| id | origin | Meshy steps | tris |", "|---|---|---|---:|"]
for aid, a in man.items():
    if aid in reg["props"]:
        lines.append(f"| `{aid}` | {origin(a)} | {chain(a, aid)} | {reg['props'][aid].get('tris', 0):,} |")

lines += ["", "## Textures and pictures", "", "| id | origin | use |", "|---|---|---|"]
for aid, a in man.items():
    if aid.startswith("tex_"):
        lines.append(f"| `{aid}` | new: text-to-image | tiling ground / wall texture (made seamless and given a derived normal map by `tools/package_assets.py`) |")
    elif aid == "ui_title":
        lines.append(f"| `{aid}` | new: text-to-image | title screen key art |")
n_v = len([k for k in reg["textures"] if k.startswith("vista_")])
lines.append(f"| `vista_01` … `vista_{n_v:02d}` | existing 16:9 images in the account | the Rise from Ashes cinematic |")
lines.append("")
open(f"{ROOT}/docs/ASSETS.md", "w").write("\n".join(lines))
print("chars", len(reg["chars"]), "props", len(reg["props"]), "-> docs/ASSETS.md")
