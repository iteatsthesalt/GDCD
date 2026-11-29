#!/usr/bin/env python3
"""Copy a handful of test renders into docs/screenshots as JPEGs (and a contact sheet for quick preview).

usage: make_doc_shots.py            copy the picks
       make_doc_shots.py --list     only say which picks exist
"""
import os
import sys
from PIL import Image

S = "/home/claude/shots"
OUT = "/home/claude/ashroot/docs/screenshots"
os.makedirs(OUT, exist_ok=True)
picks = [
    ("title/01_title.png", "01_title"),
    ("title/02_beings.png", "02_beings"),
    ("hub/01_hub_wake.png", "03_lastlight"),
    ("hub/05_hub_gate.png", "04_the_gate"),
    ("fight30/03_f0_fight3.png", "05_the_fall_locked_on"),
    ("floor/02_f1_room1_well.png", "06_ember_well_champion"),
    ("floor/02_f2_room1_normal.png", "07_crimson_ossuary"),
    ("fight/01_f3_fight1.png", "08_red_nave_nightfox"),
    ("floor/02_f4_room1_normal.png", "09_rootdeep"),
    ("floor/06_f5_boss.png", "10_the_ascended"),
    ("stars/01_stars.png", "11_orrery"),
    ("stars/02_death.png", "12_death"),
    ("lab/02_lab_ascended.png", "13_rig_lab"),
    ("lab/03_lab_nightfox.png", "14_rig_lab_nightfox"),
]
if "--list" in sys.argv:
    for src, name in picks:
        print("%-34s %s" % (src, "ok" if os.path.exists(os.path.join(S, src)) else "MISSING"))
    sys.exit(0)
for f in os.listdir(OUT):
    if f.endswith(".jpg"):
        os.remove(os.path.join(OUT, f))
tiles = []
for src, name in picks:
    p = os.path.join(S, src)
    if not os.path.exists(p):
        print("missing", src)
        continue
    im = Image.open(p).convert("RGB")
    im.save(os.path.join(OUT, name + ".jpg"), quality=88)
    tiles.append(im.resize((640, 360), Image.LANCZOS))
cols = 2
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * 640, rows * 360), (8, 8, 10))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * 640, (i // cols) * 360))
sheet.save("/home/claude/dist/ASHROOT_preview.jpg", quality=86)
print("screenshots", len(tiles), "sheet", sheet.size)
