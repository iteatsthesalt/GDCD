#!/usr/bin/env python3
"""Who the Meshy CLI is signed in as and whether the sign-in still works. Prints only fields on a short
allow-list (never a key, a token, a credential or a secret, masked or not)."""
import json
import subprocess
import time

ALLOW = ("profile", "email", "account", "user", "username", "name", "expires_at", "valid", "ok", "works", "status", "kind", "type", "source", "error", "message", "plan", "tier")
DENY = ("key", "token", "secret", "credential", "password")


def run(args):
    p = subprocess.run(["meshy"] + args + ["--format", "json"], capture_output=True, text=True, timeout=60)
    try:
        return p.returncode, json.loads(p.stdout)
    except Exception:
        return p.returncode, {}


def show(d, depth=0):
    if not isinstance(d, dict) or depth > 3:
        return
    for k, v in d.items():
        low = k.lower()
        if any(w in low for w in DENY):
            continue
        if isinstance(v, dict):
            print("  " * depth + k + ":")
            show(v, depth + 1)
        elif any(low == a or low.endswith("_" + a) for a in ALLOW) and not isinstance(v, (list, dict)):
            text = str(v)
            if low == "expires_at" and str(v).isdigit():
                secs = int(v) / 1000.0 - time.time()
                text += "  (%s %d min)" % ("in" if secs > 0 else "expired", abs(secs) / 60)
            print("  " * depth + "%s: %s" % (k, text[:120]))


code, st = run(["auth", "status"])
print("auth status exit code:", code)
show(st.get("result", st))
if st.get("error"):
    show({"error": st["error"]} if isinstance(st["error"], dict) else {"error": {"message": str(st["error"])}})
code, bal = run(["api", "GET", "/balance"])
body = ((bal.get("result") or {}).get("body") or {}) if isinstance(bal, dict) else {}
print("balance call exit code:", code, "http", (bal.get("result") or {}).get("http_status"), "balance", body.get("balance"))
if bal.get("error"):
    err = bal["error"]
    print("balance error:", (err.get("message") if isinstance(err, dict) else str(err))[:200])
