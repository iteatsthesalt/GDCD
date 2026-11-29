#!/usr/bin/env python3
"""Summarize the account task lists saved by list_account.sh (data only)."""
import json
import os
import sys
import time

src = sys.argv[1]
for name in sorted(os.listdir(src)):
    if not name.endswith(".json"):
        continue
    path = os.path.join(src, name)
    try:
        doc = json.load(open(path))
    except Exception as exc:  # noqa: BLE001
        print(f"== {name}: unreadable ({exc})")
        continue
    if not doc.get("ok"):
        err = doc.get("error") or {}
        print(f"== {name}: ERROR {err.get('code')} {str(err.get('message'))[:200]}")
        continue
    result = doc.get("result") or {}
    items = result.get("items") or result.get("tasks") or []
    print(f"== {name}: {len(items)} items; keys={list(result.keys())[:8]}")
    for it in items:
        raw = it.get("raw") or it
        created = raw.get("created_at") or it.get("created_at")
        when = ""
        if isinstance(created, (int, float)):
            when = time.strftime("%Y-%m-%d", time.gmtime(created / 1000))
        prompt = (raw.get("prompt") or raw.get("name") or "")[:70].replace("\n", " ")
        urls = raw.get("model_urls") or {}
        tex = raw.get("texture_urls") or []
        print(
            f"  {raw.get('id') or it.get('task_id')} | {raw.get('status')} | {when} | "
            f"mode={raw.get('mode') or raw.get('type') or ''} | model={raw.get('ai_model') or ''} | "
            f"fmts={','.join(k for k, v in urls.items() if v)} | tex={len(tex)} | {prompt}"
        )
