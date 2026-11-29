#!/usr/bin/env python3
"""Build the owner's own rigged characters for the game: Meshy's humanoid rig from the website, the game's clips
carried onto it (tools/retarget.py), textures brought down to 2K.

    build_cast.py [name ...]        (no names: every one in CAST whose rig has been fetched)

CAST: game id -> (website rig task id, the game character whose clips it takes, a denser model of it or None)
Results go to /home/claude/pipeline/user_assets/<game id>.glb
"""
import json
import os
import subprocess
import sys

UA = "/home/claude/pipeline/user_assets"
WEB = "/home/claude/dl/webrig"
CHARS = "/home/claude/pipeline/final_chars"
CAST = {
    "user_samurai_meshy": ("01a1e66c-fbe7-736a-9a58-e2a60a5adba3", "unwritten", f"{UA}/user_samurai.glb"),
    "user_demon_meshy": ("01a1e674-4314-75f7-9b2d-57f09c6aca9d", "golem_obsidian", f"{UA}/user_demon.glb"),
    "user_drixelax": ("01a1d70e-77b1-7516-ad50-3ff8fa4c1176", "crimsontaken", None),
    "user_barkhulk": ("01a1d7ab-c4cf-77d0-af11-7f6ff213f23f", "golem_obsidian", None),
    "user_imp": ("01a1d7c2-0eab-77aa-bebb-dbdead15a35c", "goblin", None),
}


def main():
    names = sys.argv[1:] or list(CAST)
    os.makedirs("/home/claude/tmp/cast", exist_ok=True)
    for name in names:
        rig_id, donor, dense = CAST[name]
        rig = f"{WEB}/{rig_id}/rigged.glb"
        if not os.path.exists(rig):
            print(f"{name}: its rig has not been fetched ({rig_id})")
            continue
        spec = {"name": name.replace("_meshy", ""), "rig": rig, "source": f"{CHARS}/{donor}.glb", "clips": "all", "fps": 30}
        if dense:
            spec["mesh"] = dense
        spec_path = f"/home/claude/tmp/cast/{name}.json"
        json.dump(spec, open(spec_path, "w"), indent=1)
        raw = f"/home/claude/tmp/cast/{name}_raw.glb"
        out = f"{UA}/{name}.glb"
        r = subprocess.run([sys.executable, "-I", "/home/claude/scripts/retarget.py", "build", spec_path, raw], capture_output=True, text=True, cwd="/tmp")
        print((r.stdout.strip() or r.stderr.strip()[-400:]))
        if r.returncode != 0:
            continue
        if dense:                                            # its textures are 2K already
            os.replace(raw, out)
        else:
            o = subprocess.run([sys.executable, "-I", "/home/claude/scripts/glb_optimize.py", raw, out, "--max", "2048", "--q", "90"],
                               capture_output=True, text=True, cwd="/tmp")
            print("   textures:", (o.stdout.strip() or o.stderr.strip()[-300:])[:300])
            if os.path.exists(raw):
                os.remove(raw)
        print(f"   -> {out}  {os.path.getsize(out) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
