#!/usr/bin/env python3
"""MESHY_NOTES: the measured closeness of carried clips, as retarget_checks.sh printed it (logs/retarget_checks.txt)."""
PATH = "/home/claude/ashroot/docs/MESHY_NOTES.md"
src = open(PATH).read()
a = src.index("Unwritten to Knight, all thirteen clips:")
b = src.index("No such\nnumber exists for the Samurai and the Demon themselves")
NEW = """Unwritten to Knight, all thirteen clips: bones turned 2.6 to 3.0 degrees off on average (the worst single bone at a
single moment, 14.5), joints 0.3 to 1.2% of body height out of place. Unwritten to Nightfox, four clips: 3.7 to 4.4
degrees, joints 3 to 4%. Obsidian Golem to Frost Golem, eight clips: 2.9 to 4.3 degrees on average (worst 37),
joints 6 to 11% (the two golems rest differently; from the same golem to the Topaz Golem, two clips, 2.2 and 2.3%).
"""
open(PATH, "w").write(src[:a] + NEW + src[b:])
print("numbers updated")
