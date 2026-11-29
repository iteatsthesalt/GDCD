#!/usr/bin/env python3
"""meshy_cred_shape.py : the SHAPE of the stored Meshy credential (which fields exist, when it expires).
Never prints a value of any secret field."""
import json
import time

p = "/root/.config/meshy/credentials.v2.json"
d = json.load(open(p))


def shape(x, depth=0):
    if isinstance(x, dict):
        return {k: (shape(v, depth + 1) if isinstance(v, (dict, list)) else ("<%s len %d>" % (type(v).__name__, len(v)) if isinstance(v, str) else v if k in ("expires_at", "obtained_at", "created_at") or isinstance(v, (bool, int, float)) and "expire" in k else "<%s>" % type(v).__name__)) for k, v in x.items()}
    if isinstance(x, list):
        return [shape(v, depth + 1) for v in x[:2]]
    return "<%s>" % type(x).__name__


print(json.dumps(shape(d), indent=1)[:1500])
now = time.time()


def find_exp(x):
    if isinstance(x, dict):
        for k, v in x.items():
            if "expire" in k and isinstance(v, (int, float)):
                secs = v / 1000.0 - now if v > 1e11 else v - now
                print("%s: in %.0f minutes" % (k, secs / 60.0))
            find_exp(v)
    elif isinstance(x, list):
        for v in x:
            find_exp(v)


find_exp(d)
