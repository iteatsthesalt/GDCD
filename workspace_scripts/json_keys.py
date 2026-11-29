#!/usr/bin/env python3
"""Print the shape of a JSON file: keys and value types, never the values of links or keys.

    json_keys.py <file.json> [depth = 3]
"""
import json
import sys


def show(v, depth, pad=""):
    if isinstance(v, dict):
        for k, x in v.items():
            if isinstance(x, (dict, list)) and depth > 0:
                print(f"{pad}{k}: {type(x).__name__}[{len(x)}]")
                show(x, depth - 1, pad + "   ")
            elif isinstance(x, str):
                safe = x if (len(x) < 60 and not x.startswith("http") and "msy_" not in x) else f"<{len(x)} chars>"
                print(f"{pad}{k}: {safe!r}")
            else:
                print(f"{pad}{k}: {x!r}"[:160])
    elif isinstance(v, list) and v:
        print(f"{pad}[0]:")
        show(v[0], depth - 1, pad + "   ")


doc = json.load(open(sys.argv[1]))
show(doc, int(sys.argv[2]) if len(sys.argv) > 2 else 3)
