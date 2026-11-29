#!/usr/bin/env python3
"""Second hooks batch: the implosion as a gravity well opens. Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/world/Zone.gd": [
        ("func _ready() -> void:\n\tvar look: Dictionary = LOOK.get(effect, {})\n",
         "func _ready() -> void:\n\tvar look: Dictionary = LOOK.get(effect, {})\n"
         "\tif effect == \"pull\" and is_instance_valid(level):\n"
         "\t\t# the air rushes in as the well opens\n"
         "\t\tFxLib.play(level, \"implosion\", global_position + Vector3(0, 0.7, 0), {\"color\": color, \"scale\": clampf(radius / 3.6, 0.8, 1.8)})\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:100]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
