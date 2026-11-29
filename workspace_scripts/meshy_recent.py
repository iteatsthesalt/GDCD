#!/usr/bin/env python3
"""What has been made on the signed-in Meshy account lately, in every kind of task the CLI can list.

Prints, newest first, every task created in the last N hours (default 6), with its kind, time, status and name.
No keys or links are printed.

    meshy_recent.py [hours = 6]
"""
import json
import subprocess
import sys
import time

HOURS = float(sys.argv[1]) if len(sys.argv) > 1 else 6.0
KINDS = ["text-to-3d", "image-to-3d", "multi-image-to-3d", "remesh", "convert", "resize", "rigging", "animate", "retexture",
         "text-to-image", "text-to-motion", "image-to-image", "auto-split", "uv-unwrap", "repair-printability",
         "analyze-printability", "multi-color-print"]


def page(kind):
    p = subprocess.run(["meshy", kind, "list", "--page", "1", "--page-size", "50", "--include-raw", "--format", "json"],
                       capture_output=True, text=True, timeout=180)
    try:
        doc = json.loads(p.stdout)
    except Exception:  # noqa: BLE001
        return None, (p.stderr or p.stdout).strip().split("\n")[-1][:160]
    r = doc.get("result") or {}
    return r.get("items") or r.get("tasks") or [], None


def main():
    since = (time.time() - HOURS * 3600) * 1000
    rows = []
    for kind in KINDS:
        items, err = page(kind)
        if items is None:
            print(f"{kind:22s} could not be listed: {err}")
            continue
        newest = 0
        fresh = 0
        for it in items:
            raw = it.get("raw") or it
            created = int(raw.get("created_at") or 0)
            newest = max(newest, created)
            if created >= since:
                fresh += 1
                rows.append((created, kind, it.get("id") or raw.get("id"), raw.get("status") or it.get("status"),
                             (raw.get("name") or raw.get("prompt") or "")[:70], raw.get("consumed_credits")))
        when = time.strftime("%m-%d %H:%M", time.localtime(newest / 1000)) if newest else "never"
        print(f"{kind:22s} {len(items):3d} listed, newest {when}, {fresh} in the last {HOURS:g} h")
    print()
    for created, kind, tid, status, name, credits in sorted(rows, reverse=True):
        print(f"{time.strftime('%H:%M:%S', time.localtime(created / 1000))}  {kind:14s} {status:11s} credits={credits}  {tid}  {name!r}")
    print("now", time.strftime("%H:%M:%S"))


if __name__ == "__main__":
    main()
