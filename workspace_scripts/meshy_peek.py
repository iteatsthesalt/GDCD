#!/usr/bin/env python3
"""Fetch the preview picture (and, with --glb, the model) of account tasks, to look at them.

Usage: meshy_peek.py [--glb] <resource> <task id> [<task id> ...]
Saves into /home/claude/dl/agent/<id>/ : thumb.png, task.json (and model.glb). Prints one line per task; no links.
"""
import json
import os
import subprocess
import sys

OUT = "/home/claude/dl/agent"


def curl(url, path):
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "900", "--retry", "2", "-o", path + ".part", url])
    if r.returncode == 0 and os.path.exists(path + ".part") and os.path.getsize(path + ".part") > 500:
        os.replace(path + ".part", path)
        return True
    return False


def main():
    args = sys.argv[1:]
    glb = "--glb" in args
    args = [a for a in args if a != "--glb"]
    res, ids = args[0], args[1:]
    for tid in ids:
        d = os.path.join(OUT, tid)
        os.makedirs(d, exist_ok=True)
        p = subprocess.run(["meshy", res, "get", tid, "--include-raw", "--format", "json"], capture_output=True, text=True, timeout=120)
        try:
            task = (json.loads(p.stdout).get("result") or {}).get("task") or {}
        except Exception:
            print(tid, "could not be read")
            continue
        raw = task.get("raw") or {}
        json.dump(raw, open(os.path.join(d, "task.json"), "w"), indent=1)
        got = []
        thumb = raw.get("thumbnail_url")
        if thumb and curl(thumb, os.path.join(d, "thumb.png")):
            got.append("thumb")
        urls = raw.get("model_urls") or {}
        if glb and urls.get("glb") and not os.path.exists(os.path.join(d, "model.glb")):
            if curl(urls["glb"], os.path.join(d, "model.glb")):
                got.append("glb %.1f MB" % (os.path.getsize(os.path.join(d, "model.glb")) / 1e6))
        tex = raw.get("texture_urls") or []
        print(f"{tid}  {raw.get('status')}  name={raw.get('name')!r}  formats={sorted(urls.keys())}  textures={len(tex)}  "
              f"credits={raw.get('consumed_credits')}  got={got}")


if __name__ == "__main__":
    main()
