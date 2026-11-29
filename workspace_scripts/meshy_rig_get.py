#!/usr/bin/env python3
"""Fetch the rigged character of account rig tasks that the website made (they are not in the CLI's lists,
but the CLI can get one by its id).

    meshy_rig_get.py <task id> [<task id> ...]

Saves into /home/claude/dl/webrig/<id>/ : rigged.glb, thumb.png (if there is one) and task.json. task.json holds
signed links: it is not for the game folder. Prints one line per task; no links.
"""
import json
import os
import subprocess
import sys

OUT = "/home/claude/dl/webrig"


def curl(url, path):
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "900", "--retry", "2", "-o", path + ".part", url])
    if r.returncode == 0 and os.path.exists(path + ".part") and os.path.getsize(path + ".part") > 500:
        os.replace(path + ".part", path)
        return True
    return False


def main():
    for tid in sys.argv[1:]:
        d = f"{OUT}/{tid}"
        os.makedirs(d, exist_ok=True)
        if os.path.exists(f"{d}/rigged.glb") and os.path.getsize(f"{d}/rigged.glb") > 10000:
            name = ""
            try:
                name = json.load(open(f"{d}/task.json"))["result"]["task"].get("name") or ""
            except Exception:  # noqa: BLE001
                pass
            print(f"{tid}  have it  name={name!r}  {os.path.getsize(f'{d}/rigged.glb') / 1e6:.1f} MB")
            continue
        p = subprocess.run(["meshy", "rigging", "get", tid, "--include-raw", "--format", "json"],
                           capture_output=True, text=True, timeout=180, cwd="/tmp")
        try:
            doc = json.loads(p.stdout)
        except Exception:  # noqa: BLE001
            print(f"{tid}  no answer: {(p.stderr or p.stdout).strip()[-140:]}")
            continue
        json.dump(doc, open(f"{d}/task.json", "w"))
        task = (doc.get("result") or {}).get("task") or {}
        res = task.get("result") or {}
        got = []
        url = res.get("rigged_character_glb_url") or ""
        if url and curl(url, f"{d}/rigged.glb"):
            got.append(f"glb {os.path.getsize(f'{d}/rigged.glb') / 1e6:.1f} MB")
        basic = res.get("basic_animations") or {}
        clips = [k for k, v in basic.items() if v]
        for clip in ("walking", "running"):                 # the two clips Meshy bundles with a humanoid rig
            url = basic.get(f"{clip}_glb_url") or ""
            if url and curl(url, f"{d}/{clip}.glb"):
                got.append(f"{clip} {os.path.getsize(f'{d}/{clip}.glb') / 1e6:.1f} MB")
        print(f"{tid}  {task.get('status')}  name={task.get('name')!r}  clips with files={clips}  got={got}")


if __name__ == "__main__":
    main()
