#!/usr/bin/env python3
"""sfx_usage.py : which sounds in Sfx.SOUNDS / LOOPS / TRACKS does the game play, and which are never asked for?
Also: does every sound a library effect names exist?"""
import glob
import json
import os
import re

ROOT = "/home/claude/ashroot"
sfx = open(ROOT + "/src/autoload/Sfx.gd", encoding="utf-8").read()


def const_list(name):
    m = re.search(r"const %s := \[(.*?)\]" % name, sfx, re.S)
    return re.findall(r'"([a-z0-9_]+)"', re.sub(r"#[^\n]*", "", m.group(1)))


sounds = const_list("SOUNDS")
loops = const_list("LOOPS")
tracks = const_list("TRACKS")
code = ""
for f in glob.glob(ROOT + "/src/**/*.gd", recursive=True):
    if f.endswith("Sfx.gd") or "/core/Fx" in f:
        continue
    code += open(f, encoding="utf-8").read()
# Sfx.gd itself plays a few by name (steps, heartbeat ...)
own = re.sub(r"const (SOUNDS|LOOPS|TRACKS) := \[.*?\]", "", sfx, flags=re.S)
unused = []
for s in sounds + loops + tracks:
    q = '"%s"' % s
    built = (s.startswith("step_") and '"step_"' in own) or (s.startswith("hit_") and ('"hit_" +' in code or '"hit_%s"' in code)) or (s.startswith("mus_") and '"mus_' in code)
    if q not in code and q not in own and not built:
        unused.append(s)
print("%d sounds, %d loops, %d tracks; never asked for: %s" % (len(sounds), len(loops), len(tracks), ", ".join(unused) or "none"))
lib = json.load(open(ROOT + "/tools/effects_library.json", encoding="utf-8"))
named = sorted({s for e in lib["effects"] for s in e["dependencies"]["sounds"]})
missing = [s for s in named if s not in sounds]
print("the library names %d different sounds; not in Sfx.SOUNDS: %s" % (len(named), ", ".join(missing) or "none"))
have = {os.path.basename(p).rsplit(".", 1)[0] for p in glob.glob(ROOT + "/assets/audio/*") if not p.endswith(".import")}
nofile = [s for s in sounds + loops + tracks if s not in have]
print("no file in assets/audio for: %s" % (", ".join(nofile) or "none"))
