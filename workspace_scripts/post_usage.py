#!/usr/bin/env python3
"""post_usage.py : which effects (and which game code) use each screen effect, shake, hit-stop and slow motion."""
import glob
import os
import re

ROOT = "/home/claude/ashroot/src"
alldefs = "".join(open(f, encoding="utf-8").read() for f in sorted(glob.glob(ROOT + "/fx/defs/*.gd")))
blocks = re.findall(r'd\["([a-z0-9_]+)"\] = (.*?)(?=\n\td\[|\n\treturn)', alldefs, re.S)
kinds = ["hurt", "chroma", "radial", "barrel", "warp", "glitch", "desat", "lines", "blur"]
for k in kinds:
    users = [i for i, b in blocks if re.search(r'FxK\.post\("%s"|"what": "%s"' % (k, k), b) and not i.startswith("cam_")]
    code = []
    for f in glob.glob(ROOT + "/**/*.gd", recursive=True):
        if "/fx/defs/" in f or "/core/Fx" in f:
            continue
        n = len(re.findall(r'(?:hold|pulse)\("%s"' % k, open(f, encoding="utf-8").read()))
        if k == "hurt":
            n += len(re.findall(r'post\.hurt\(', open(f, encoding="utf-8").read()))
        if n:
            code.append("%s x%d" % (os.path.basename(f)[:-3], n))
    print("%-7s effects: %s | code: %s" % (k, ", ".join(users) or "-", ", ".join(code) or "-"))
for name, pat in [("flash", r"FxK\.pflash\("), ("shake", r"FxK\.shake\("), ("stop", r"FxK\.stop\("), ("slow", r"FxK\.slow\(")]:
    users = [i for i, b in blocks if re.search(pat, b) and not i.startswith("cam_")]
    print("%-7s %d effects: %s" % (name, len(users), ", ".join(users)))
