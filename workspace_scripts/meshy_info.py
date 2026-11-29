#!/usr/bin/env python3
"""meshy_info.py : the CLI's resources in one line each, the balance, and who is signed in (no key is printed)."""
import json
import subprocess


def run(args):
    p = subprocess.run(["meshy"] + args, capture_output=True, text=True, timeout=60)
    try:
        return json.loads(p.stdout)
    except Exception:
        return {"raw": (p.stdout or p.stderr)[:400]}


res = run(["resources"])
import sys
if "-v" in sys.argv:
    for it in res.get("result", {}).get("items", []):
        print("%-22s %-6s %s  [%s]" % (it.get("name"), it.get("kind"), it.get("summary"), ",".join(it.get("verbs") or [])))
bal = run(["api", "GET", "/balance"])
print("balance:", json.dumps(bal.get("result", bal))[:200])
st = run(["auth", "status"])
r = st.get("result", st)
if isinstance(r, dict):
    safe = {k: v for k, v in r.items() if "key" not in k.lower() and "token" not in k.lower()}
    print("auth:", json.dumps(safe)[:300])
