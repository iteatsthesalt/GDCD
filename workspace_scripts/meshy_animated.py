#!/usr/bin/env python3
"""Every rigged or animated asset on the signed-in Meshy account, and whether the game's pipeline made it.

Lists the account's rigging and animation tasks (all pages), and prints the ones this pipeline did not
make, without keys or signed links. The full answer is saved to /home/claude/logs/meshy_animated.json
(it holds signed links: not for the game folder).

    meshy_animated.py [pages per resource = 40]
"""
import json
import re
import subprocess
import sys
import time

PAGES = int(sys.argv[1]) if len(sys.argv) > 1 else 40
PAGE_SIZE = 50
UUID = r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"


def known_ids():
    ids = set()
    for path in ("/home/claude/pipeline/state.json", "/home/claude/pipeline/char_state.json", "/home/claude/pipeline/manifest.json"):
        try:
            ids.update(re.findall(UUID, open(path).read()))
        except OSError:
            pass
    return ids


def page(res, n):
    p = subprocess.run(["meshy", res, "list", "--page", str(n), "--page-size", str(PAGE_SIZE), "--include-raw", "--format", "json"],
                       capture_output=True, text=True, timeout=180)
    try:
        doc = json.loads(p.stdout)
    except Exception:  # noqa: BLE001
        return None, (p.stderr or p.stdout)[:200]
    r = doc.get("result") or {}
    return r.get("items") or r.get("tasks") or [], None


def when(ms):
    try:
        return time.strftime("%Y-%m-%d %H:%M", time.localtime(int(ms) / 1000))
    except Exception:  # noqa: BLE001
        return "?"


def short(raw):
    """What a task is, without links: the ids it points at and the names of what it made."""
    out = {}
    for k, v in raw.items():
        if k in ("id", "status", "created_at", "name", "type", "progress", "consumed_credits"):
            out[k] = v
        elif isinstance(v, str) and re.fullmatch(UUID, v):
            out[k] = v
        elif isinstance(v, (int, float)) and k not in ("started_at", "finished_at", "expires_at"):
            out[k] = v
        elif isinstance(v, dict):
            out[k] = sorted(v.keys())
        elif isinstance(v, str) and not v.startswith("http") and len(v) < 80:
            out[k] = v
    return out


def main():
    known = known_ids()
    saved = {}
    for res in ("rigging", "animate"):
        rows = []
        for n in range(1, PAGES + 1):
            items, err = page(res, n)
            if items is None:
                print(res, "page", n, "problem:", err)
                break
            if not items:
                break
            rows.extend(items)
            if len(items) < PAGE_SIZE:
                break
        saved[res] = rows
        mine = [r for r in rows if (r.get("id") or (r.get("raw") or {}).get("id")) in known]
        print(f"== {res}: {len(rows)} on the account, {len(mine)} made by the game's pipeline, {len(rows) - len(mine)} not")
        for r in rows:
            raw = r.get("raw") or r
            tid = r.get("id") or raw.get("id")
            if tid in known:
                continue
            s = short(raw)
            s.pop("id", None)
            created = when(s.pop("created_at", 0))
            print(f"   {created}  {tid}  {s.pop('status', '?'):10s} {json.dumps(s, sort_keys=True)[:420]}")
    json.dump(saved, open("/home/claude/logs/meshy_animated.json", "w"))
    print("saved /home/claude/logs/meshy_animated.json")


if __name__ == "__main__":
    main()
