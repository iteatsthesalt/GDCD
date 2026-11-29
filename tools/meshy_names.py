#!/usr/bin/env python3
"""Names and dates of account tasks by id, asked one by one through the official CLI (for tasks the website
made, which the CLI's lists do not show). Prints one line per id; no links.

    meshy_names.py <kind = rigging> <id> [<id> ...]      or      meshy_names.py <kind> @file-of-ids
"""
import json
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

kind = sys.argv[1]
ids = sys.argv[2:]
if len(ids) == 1 and ids[0].startswith("@"):
    ids = open(ids[0][1:]).read().split()


def one(tid):
    p = subprocess.run(["meshy", kind, "get", tid, "--include-raw", "--format", "json"], capture_output=True, text=True,
                       timeout=180, cwd="/tmp")
    try:
        task = json.loads(p.stdout)["result"]["task"]
    except Exception:  # noqa: BLE001
        return tid, None
    return tid, task


with ThreadPoolExecutor(6) as pool:
    rows = list(pool.map(one, ids))
for n, (tid, task) in enumerate(rows, 1):
    if task is None:
        print(f"{n:2d} {tid}  no answer")
        continue
    when = time.strftime("%m-%d %H:%M", time.localtime((task.get("created_at") or 0) / 1000))
    res = task.get("result") or {}
    basic = sum(1 for v in (res.get("basic_animations") or {}).values() if v)
    print(f"{n:2d} {tid}  {when}  {task.get('status'):9s} rig={'y' if res.get('rigged_character_glb_url') else 'n'} basic={basic}  {task.get('name')!r}")
