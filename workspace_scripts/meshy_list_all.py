#!/usr/bin/env python3
"""Everything on the signed-in Meshy account that makes a model or a picture, newest first, and whether
the game's pipeline already knows it (made it, or used it as a source).

Writes /home/claude/logs/meshy_account_tasks.json and prints a summary. No keys or signed links are printed.
Usage: meshy_list_all.py [pages per resource = 12]
"""
import json
import subprocess
import sys
import time

RESOURCES = ["text-to-3d", "image-to-3d", "multi-image-to-3d", "text-to-image", "image-to-image", "retexture", "remesh", "rigging"]
PAGES = int(sys.argv[1]) if len(sys.argv) > 1 else 12
PAGE_SIZE = 50


def known_ids():
    ids = set()
    for path in ("/home/claude/pipeline/state.json", "/home/claude/pipeline/char_state.json", "/home/claude/pipeline/manifest.json"):
        try:
            text = open(path).read()
        except OSError:
            continue
        import re
        ids.update(re.findall(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", text))
    return ids


def page(res, n):
    p = subprocess.run(["meshy", res, "list", "--page", str(n), "--page-size", str(PAGE_SIZE), "--include-raw", "--format", "json"],
                       capture_output=True, text=True, timeout=120)
    try:
        doc = json.loads(p.stdout)
    except Exception:
        return None, (p.stderr or p.stdout)[:200]
    r = doc.get("result") or {}
    return r.get("items") or r.get("tasks") or [], None


def main():
    known = known_ids()
    out = {}
    for res in RESOURCES:
        rows = []
        for n in range(1, PAGES + 1):
            items, err = page(res, n)
            if items is None:
                print(res, "page", n, "problem:", err)
                break
            for it in items:
                raw = it.get("raw") or it
                rows.append({
                    "id": it.get("id") or raw.get("id"),
                    "status": it.get("status") or raw.get("status"),
                    "created": raw.get("created_at"),
                    "prompt": (raw.get("prompt") or raw.get("texture_prompt") or raw.get("name") or "")[:160],
                    "mode": raw.get("mode") or raw.get("type") or "",
                    "art_style": raw.get("art_style") or "",
                    "has_model": bool((raw.get("model_urls") or {}).get("glb")),
                    "has_image": bool(raw.get("image_urls") or raw.get("image_url")),
                    "thumb": bool(raw.get("thumbnail_url")),
                    "keys": sorted(k for k in raw.keys() if "url" not in k.lower())[:40],
                })
            if len(items) < PAGE_SIZE:
                break
        out[res] = rows
        new = [r for r in rows if r["id"] not in known]
        ok = [r for r in rows if r["status"] == "SUCCEEDED"]
        print(f"{res:<18} listed {len(rows):4d}  succeeded {len(ok):4d}  not known to the game's pipeline {len(new):4d}")
    json.dump({"at": time.strftime("%Y-%m-%d %H:%M"), "known": len(known), "tasks": out}, open("/home/claude/logs/meshy_account_tasks.json", "w"), indent=1)
    print("saved /home/claude/logs/meshy_account_tasks.json")


if __name__ == "__main__":
    main()
