#!/usr/bin/env python3
"""fx_tex_check.py : do the particle sprites and ground marks the effect definitions name exist on disk?"""
import glob
import os
import re

ROOT = "/home/claude/ashroot"
have = {os.path.basename(p)[:-4] for p in glob.glob(ROOT + "/assets/tex/fx/*.png")}
used = set()
for f in glob.glob(ROOT + "/src/fx/defs/*.gd") + [ROOT + "/src/fx/FxK.gd", ROOT + "/src/fx/FxParts.gd", ROOT + "/src/world/Zone.gd"]:
    for m in re.finditer(r'"((?:p|d)_[a-z0-9_]*\??)"', open(f, encoding="utf-8").read()):
        used.add(m.group(1))
missing = []
for u in sorted(used):
    names = [u[:-1] + str(i) for i in range(8)] if u.endswith("?") else [u]
    for n in names:
        if n not in have:
            missing.append(n)
print("%d pictures on disk, %d names used, %d missing: %s" % (len(have), len(used), len(missing), ", ".join(missing)))
print("on disk but never named: %s" % ", ".join(sorted(h for h in have if h not in used and not any(u.endswith("?") and h.startswith(u[:-1]) for u in used))))
