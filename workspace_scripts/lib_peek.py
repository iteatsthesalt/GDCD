#!/usr/bin/env python3
"""lib_peek.py [effect id ...] : show entries of tools/effects_library.json, and totals over the whole file."""
import json
import sys
from collections import Counter

lib = json.load(open("/home/claude/ashroot/tools/effects_library.json", encoding="utf-8"))
by_id = {e["id"]: e for e in lib["effects"]}
for eid in sys.argv[1:]:
    e = dict(by_id[eid])
    comps = e.pop("components")
    print(json.dumps(e, indent=1, ensure_ascii=False))
    print(" components: %d, first: %s" % (len(comps), json.dumps(comps[0], ensure_ascii=False)[:260]))
params = Counter(k for e in lib["effects"] for k in e["parameters"])
systems = Counter(s for e in lib["effects"] for s in e["dependencies"]["systems"])
print("effects %d, statuses %d, groups %d" % (len(lib["effects"]), len(lib["statuses"]), len(lib["groups"])))
print("parameters:", dict(params))
print("systems:", dict(systems))
print("no parameters at all:", [e["id"] for e in lib["effects"] if not e["parameters"]])
print("no dependencies at all:", [e["id"] for e in lib["effects"] if not any(e["dependencies"].values())])
costs = sorted((e["cost"], e["id"]) for e in lib["effects"])
print("cost: min %s, median %s, max %s" % (costs[0], costs[len(costs) // 2], costs[-1]))
print("unique sprites %d, marks %d, sounds %d, models %d" % tuple(len({v for e in lib["effects"] for v in e["dependencies"][k]}) for k in ("sprites", "marks", "sounds", "models")))
