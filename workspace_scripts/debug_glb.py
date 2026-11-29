#!/usr/bin/env python3
"""Validate index references inside a GLB's JSON. Usage: debug_glb.py <file.glb>"""
import sys
import traceback

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb  # noqa: E402

doc, binchunk = read_glb(sys.argv[1])
print("bin", len(binchunk), "buffers", doc["buffers"])
nb, na, nn = len(doc["bufferViews"]), len(doc["accessors"]), len(doc["nodes"])
print("views", nb, "accessors", na, "nodes", nn, "anims", len(doc.get("animations", [])))
bad = 0
for i, a in enumerate(doc["accessors"]):
    if a.get("bufferView", 0) >= nb:
        bad += 1
        print("accessor", i, "bad view", a.get("bufferView"))
for i, v in enumerate(doc["bufferViews"]):
    if v.get("byteOffset", 0) + v["byteLength"] > len(binchunk):
        bad += 1
        print("view", i, "past end", v)
for ai, an in enumerate(doc.get("animations", [])):
    for s in an["samplers"]:
        if s["input"] >= na or s["output"] >= na:
            bad += 1
            print("anim", ai, "bad sampler", s)
    for c in an["channels"]:
        if c["sampler"] >= len(an["samplers"]) or c["target"]["node"] >= nn:
            bad += 1
            print("anim", ai, "bad channel", c)
print("bad refs:", bad)
try:
    import glb_info
    glb_info.summarize(sys.argv[1], True)
except Exception:  # noqa: BLE001
    traceback.print_exc()
