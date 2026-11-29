#!/usr/bin/env python3
"""List GDScript lines where ':=' infers from a Variant-returning builtin (an error in Godot 4.4)."""
import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/ashroot/src"
funcs = ["max", "min", "clamp", "lerp", "abs", "floor", "ceil", "round", "sign", "snapped", "wrap", "posmod"]
pat = re.compile(r":=.*(?<![A-Za-z0-9_.])(" + "|".join(funcs) + r")\(")
n = 0
for dp, _, files in os.walk(root):
    for f in sorted(files):
        if not f.endswith(".gd"):
            continue
        p = os.path.join(dp, f)
        for i, line in enumerate(open(p), 1):
            if pat.search(line):
                print(f"{p.replace(root + '/', '')}:{i}: {line.strip()[:150]}")
                n += 1
print("total", n)
