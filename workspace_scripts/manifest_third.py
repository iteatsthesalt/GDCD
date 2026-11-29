#!/usr/bin/env python3
"""Rewrite the tail of make_manifest.py: third forms are Meshy-made materials worn over the piece's own
sculpted detail (twelve more re-skins did not fit in the credits that were left), and the Knight gets a sword."""
import re

PATH = "/home/claude/pipeline/make_manifest.py"
src = open(PATH).read()
start = src.index("SKIN3 = {")
end = src.index("json.dump({\"exit_when_idle\"")
new_tail = '''ARMOUR_SLOTS = {"knight": ["head", "shoulder", "chest", "legs"], "fox": ["head", "shoulder", "chest", "arms"],
                "nil": ["head", "shoulder", "chest", "legs"]}
for being, slots in ARMOUR_SLOTS.items():
    for slot in slots:
        reskin(f"arm_{being}_{slot}_t2", f"arm_{being}_{slot}", SKIN2[being])

# third forms: one Meshy-made material for each being, worn over the piece's own sculpted detail by the game
# (twelve more re-skins did not fit in the credits that were left)
texture("tex_arm_knight_t3", "polished white-gold armour plate: smooth ivory enamel panels framed by engraved golden "
        "filigree scrollwork with small sunburst motifs and tiny golden rivets")
texture("tex_arm_fox_t3", "mirror-polished silver steel inlaid with deep blue night-sky enamel full of tiny bright white "
        "stars, thin silver constellation lines and a few small pale cyan crescent moons")
texture("tex_arm_nil_t3", "polished obsidian-black bone engraved with dense rows of tiny golden script and runes, "
        "hairline cracks filled with gold leaf")

# the Knight's own sword, now that his hands are empty
add("item_knight_sword", [
    {"op": "t2i", "aspect": "1:1", "prompt": "Concept art of a plain knight's longsword of clean weathered grey steel standing "
     "perfectly upright with the point up: a long straight double-edged blade with a shallow fuller, a simple straight steel "
     "crossguard, a grip wrapped in dark brown leather and a round steel wheel pommel. Single object, centred, seen straight "
     "from the front, the entire sword visible with an empty margin all around. No hand, no person, no stand, no other objects. "
     "Plain light grey studio background, even soft lighting, no cast shadow, no text. Detailed painterly realistic 3D game "
     "asset render, dark fantasy."},
    {"op": "i23d", "polycount": 60000, "tex": "2k"},
])

'''
src = src[:start] + new_tail + src[end:]
src = src.replace("import json\nimport os\n", "import json\n")
open(PATH, "w").write(src)
print("rewritten; reskin loops:", len(re.findall(r"reskin\(f", src)))
