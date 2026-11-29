#!/usr/bin/env python3
"""Use texts made true; the Lab says that the screen entries are shown alone there."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/defs/FxWorld.gd": [
        ('FxK.fx("screen", "Zoom blur", "dodges, big blasts", [', 'FxK.fx("screen", "Zoom blur", "dodges, a boss falling", ['),
        ('FxK.fx("screen", "Lens bulge", "explosions close by", [', 'FxK.fx("screen", "Lens bulge", "explosions close by, a boss enraging, time stopping and starting", ['),
        ('FxK.fx("screen", "Tearing", "death, rifts", [', 'FxK.fx("screen", "Tearing", "your death, rifts, time starting again", ['),
        ('FxK.fx("screen", "Hit-stop", "the instant a blow connects", [', 'FxK.fx("screen", "Hit-stop", "the instant one of your blows connects (longer for a heavy one)", ['),
        ('FxK.fx("screen", "Slow motion", "perfect dodges, killing blows, a boss falling", [',
         'FxK.fx("screen", "Slow motion", "perfect dodges, a heavy blow or a crit that kills, a boss falling, your own death", ['),
    ],
    "src/ui/FxLabPanel.gd": [
        ("\t_parts.text = FxLib.describe(picked)\n",
         "\tif picked.begins_with(\"cam_\") and picked != \"cam_death\":\n"
         "\t\t_use.text += \"  (Shown alone here; in play it rides on other effects.)\"\n"
         "\t_parts.text = FxLib.describe(picked)\n"),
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
