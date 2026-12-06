#!/usr/bin/env python3
"""Build the Ashen Knight's body: the owner's Claude Knight, as the owner made it, moving with the Knight's clips.

The same character stands in the Crimson Ossuary as a foe (`user_claude_knight`, built by build_cast2.py with the
Pit Warden's clips and its textures brought to 2K). The player's knight is the same model on the same website
rig, with:

  - the thirteen clips of the player kit, carried onto that rig from the Knight's first body (tools/retarget.py);
  - the owner's model and textures as they are: 40,318 triangles, base colour 8192 x 8192, metal / roughness and
    normal map 4096 x 4096. Nothing is thinned and no texture is made smaller.

    build_hero.py            writes /home/claude/pipeline/user_assets/user_claude_hero.glb

tools/package_assets.py then copies it into the game and lists it in data/assets.json.
"""
import json
import os
import subprocess
import sys

UA = "/home/claude/pipeline/user_assets"
RIG = "/home/claude/dl/webrig/01a1e6bc-5429-746d-b3fe-37f6704e2149/rigged.glb"     # Meshy's humanoid rig of the Claude Knight
MODEL = "/home/claude/dl/agent/01a1d7a4-2138-73ea-8682-cc8b54b95e3b/model.glb"     # the owner's model, as fetched
DONOR = "/home/claude/pipeline/final_chars/knight_body.glb"                        # the player kit's thirteen clips
NAME = "user_claude_hero"
TMP = "/home/claude/tmp/cast"


def main():
    for path in (RIG, MODEL, DONOR):
        if not os.path.exists(path):
            print("missing:", path)
            return 1
    os.makedirs(TMP, exist_ok=True)
    spec = {"name": NAME, "rig": RIG, "source": DONOR, "clips": "all", "fps": 30, "mesh": MODEL}
    spec_path = f"{TMP}/{NAME}.json"
    json.dump(spec, open(spec_path, "w"), indent=1)
    out = f"{UA}/{NAME}.glb"
    r = subprocess.run([sys.executable, "-I", "/home/claude/scripts/retarget.py", "build", spec_path, out],
                       capture_output=True, text=True, cwd="/tmp")
    print(r.stdout.strip() or r.stderr.strip()[-600:])
    if r.returncode != 0:
        return 1
    name_images(out)
    print(f"   -> {out}  {os.path.getsize(out) / 1e6:.1f} MB")
    return 0


def name_images(path):
    """Name each picture in the model after what the material uses it for (<name>_base, _orm, _normal), as the
    owner's other characters have them. Godot names the texture files it writes at import after these, and
    tools/tex_modes.py knows a normal map by its name. The pictures themselves are not touched."""
    sys.path.insert(0, "/home/claude/scripts")
    from glb_optimize import read_glb, write_glb
    doc, blob = read_glb(path)
    mat = doc["materials"][0]
    pbr = mat.get("pbrMetallicRoughness", {})
    uses = {"base": pbr.get("baseColorTexture"), "orm": pbr.get("metallicRoughnessTexture"), "normal": mat.get("normalTexture")}
    named = []
    for use, tex in uses.items():
        if tex is None:
            continue
        image = doc["images"][doc["textures"][tex["index"]]["source"]]
        image["name"] = f"{NAME}_{use}"
        named.append(image["name"])
    write_glb(path, doc, blob)
    print("   pictures named:", ", ".join(named))


if __name__ == "__main__":
    sys.exit(main())
