#!/usr/bin/env python3
"""Build the owner's twelve further characters for the game, the way the Samurai and the Demon were built:

1. the original high-detail model (fetched by id) is thinned to game detail with its texture layout kept
   (tools/agent_prep.py), unless its link had expired, in which case Meshy's rigged mesh is used as it is;
2. the humanoid rig Meshy's website made for it gives the skeleton and skin weights, carried onto that model;
3. the clips of the game character it fights like are carried onto its skeleton (tools/retarget.py).

    build_cast2.py [game id ...]          (no ids: every one in CAST)

CAST: game id -> (website rig task id, source model task id or None, donor of clips, thinned triangles)
Results: /home/claude/pipeline/user_assets/<game id>.glb
"""
import json
import os
import subprocess
import sys

UA = "/home/claude/pipeline/user_assets"
WEB = "/home/claude/dl/webrig"
SRC = "/home/claude/dl/agent"
CHARS = "/home/claude/pipeline/final_chars"
TMP = "/home/claude/tmp/cast"
CAST = {
    "user_mosscap": ("01a1e6b5-84d2-7001-be78-3d42c5e19773", "01a1e63a-52bf-72a2-932b-4cb3f70e3641", "goblin", 120000),
    "user_mossbound": ("01a1e6b6-91c6-738b-bf28-15716cac2960", "01a1e639-e408-764e-bc42-f633c4ce97fa", "skeleton", 150000),
    "user_abbot": ("01a1e6b7-ba6c-7452-b553-e35cf41a1cee", "01a1d7d9-ab4b-77c3-8d14-c48dd4c04e41", "cultist", 150000),
    "user_wraith": ("01a1e6b8-c7f3-7232-b841-3b83b9798f08", "01a1e63a-c90d-73a4-b32b-ae6dc7dc8636", "skeleton", 120000),
    "user_myc_warden": ("01a1e6b9-ac91-73d7-992c-1b32f0ee05cd", "01a1e642-7a0a-7660-a1e4-1721aa676972", "crimsontaken", 150000),
    "user_flame_warden": ("01a1e6ba-7224-71d9-8bbc-f9d7c009415e", "01a1e63a-0765-7208-a264-f22bd9ba74b6", "cultist", 150000),
    "user_slime_behemoth": ("01a1e6bb-7581-7065-8c2a-18291ccc61b3", None, "golem_emerald", 0),
    "user_claude_knight": ("01a1e6bc-5429-746d-b3fe-37f6704e2149", "01a1d7a4-2138-73ea-8682-cc8b54b95e3b", "paladin", 200000),
    "user_gearblade": ("01a1e6bd-b2f3-76d9-95a2-ca9ba52143d2", "01a1e63d-cf4a-7079-bcef-09eda8cafcef", "knight_body", 150000),
    "user_valkyrie": ("01a1e6be-8ebf-7595-8950-bc5974e0737a", "01a1dc44-d40f-72d8-a729-b3c9b7e22d4e", "gloom_champion", 200000),
    "user_codex": ("01a1e6bf-5ca3-773b-b7b3-4d51d4f51609", "01a1e642-0162-70e8-b97a-6824b02e5e83", "warden", 200000),
    "user_sillaex": ("01a1e6c0-5886-720b-90ef-f163cb9579de", None, "unwritten", 0),
}


# Meshy's texture calls 90% of the Slime Behemoth polished metal (tools/glb_metal_stats.py), which draws it as a dark
# mirror; its metallic factor is set to 0 so the crimson shows (tools/glb_set_metal.py).
NOT_METAL = {"user_slime_behemoth"}


def run(args):
    r = subprocess.run(args, capture_output=True, text=True, cwd="/tmp")
    return r.returncode, (r.stdout.strip() + ("\n" + r.stderr.strip()[-400:] if r.returncode else "")).strip()


def tris_of(path):
    code, out = run([sys.executable, "-I", "/home/claude/scripts/glb_info.py", path])
    try:
        return int(out.split("tris=")[1].split()[0])
    except (IndexError, ValueError):
        return -1


def main():
    os.makedirs(TMP, exist_ok=True)
    for gid in sys.argv[1:] or list(CAST):
        rig_id, src_id, donor, target = CAST[gid]
        rig = f"{WEB}/{rig_id}/rigged.glb"
        if not os.path.exists(rig):
            print(f"{gid}: rig not fetched")
            continue
        spec = {"name": gid, "rig": rig, "source": f"{CHARS}/{donor}.glb", "clips": "all", "fps": 30}
        src = f"{SRC}/{src_id}/model.glb" if src_id else ""
        if src and os.path.exists(src):
            dense = f"{UA}/{gid}_dense.glb"
            if not os.path.exists(dense):
                n = tris_of(src)
                code, out = run([sys.executable, "-I", "/home/claude/scripts/agent_prep.py", src, dense, str(min(target, n) if n > 0 else target),
                                 "--tex", "2048", "--q", "90", "--name", gid])
                print(f"{gid}: original {n:,} triangles -> {out.splitlines()[-1][:160] if out else code}")
            spec["mesh"] = dense
        else:
            print(f"{gid}: no original (its link had expired); Meshy's rigged mesh is used as it is")
        spec_path = f"{TMP}/{gid}.json"
        json.dump(spec, open(spec_path, "w"), indent=1)
        raw = f"{TMP}/{gid}_raw.glb"
        out_path = f"{UA}/{gid}.glb"
        code, out = run([sys.executable, "-I", "/home/claude/scripts/retarget.py", "build", spec_path, raw])
        print(out[:700])
        if code != 0:
            continue
        if "mesh" in spec:
            os.replace(raw, out_path)
        else:
            code, out = run([sys.executable, "-I", "/home/claude/scripts/glb_optimize.py", raw, out_path, "--max", "2048", "--q", "90"])
            print("   textures:", out[:200])
            if os.path.exists(raw):
                os.remove(raw)
        if gid in NOT_METAL:                                 # Meshy textured it as polished metal; it is not
            code, out = run([sys.executable, "-I", "/home/claude/scripts/glb_set_metal.py", out_path, out_path, "0"])
            print("  ", out[:200])
        print(f"   -> {out_path}  {os.path.getsize(out_path) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
