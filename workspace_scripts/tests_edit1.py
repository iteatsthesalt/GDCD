#!/usr/bin/env python3
"""Small corrections to the new rule tests and the Effects Lab panel, and the bot scenes that run them."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/ui/FxLabPanel.gd": [
        ("\t_count.text = \"%d of %d effects\" % [shown.size(), defs.size()]\n",
         "\t_count.text = \"%d of %d effects\" % [shown.size(), defs.size()]\n\tif shown.is_empty():\n\t\tpicked = \"\"\n"),
    ],
    "src/core/FxRules.gd": [
        ("\tvar dummy := _foe(bot, \"golem_emerald\", Vector3(0, 0, 2.2))\n",
         "\tvar dummy := _foe(bot, \"golem_emerald\", Vector3(0, 0, 1.0))\n"),
        ("\thero.global_position = _at(bot, Vector3(0, 0, 5))\n\t# which way is the nearest wall?\n",
         "\thero.global_position = _at(bot, Vector3(0, 0, 5))\n"
         "\t# nothing breakable may stand between the middle of the room and its walls for this\n"
         "\tfor old in lvl.breakables.duplicate():\n"
         "\t\tif is_instance_valid(old) and G.flat_dist(old.global_position, mid) < 18.0:\n"
         "\t\t\told.queue_free()\n"
         "\tawait bot._ticks(2)\n"
         "\t# which way is the nearest wall?\n"),
        ("{\"comes_back\": true, \"pierce\": true, \"life\": 1.2, \"speed\": 10.0})",
         "{\"comes_back\": true, \"pierce\": true, \"life\": 1.0, \"speed\": 10.0})"),
        ("\tvar drops := FxFall.dropped\n", "\tvar drops := FxFall.dropped\n\thero.invulnerable = 6.0             # what comes down here is not the point of the test\n"),
        ("\tbot.say(\"   boss: body gone\")\n", "\tbot.say(\"   boss: body gone\")\n\tbot.main.hud.boss_ref = null\n"),
    ],
    "src/core/AutoBot.gd": [
        ("\t\t\"fxshow\":\n",
         "\t\t\"fxrules\":\n"
         "\t\t\t# the rules behind the effects: statuses, kegs, shots, deaths, elites, the Ember Art, the switches\n"
         "\t\t\tmain.close_all()\n"
         "\t\t\tmain.life = Save.begin_life(being)\n"
         "\t\t\tmain.life[\"level\"] = 3\n"
         "\t\t\tmain.life[\"weapon\"] = false\n"
         "\t\t\tawait main.enter_floor(maxi(scene_floor, 1))\n"
         "\t\t\tawait _frames(30)\n"
         "\t\t\tawait FxRules.all(self)\n"
         "\t\t\"fxweather\":\n"
         "\t\t\tmain.close_all()\n"
         "\t\t\tmain.life = Save.begin_life(being)\n"
         "\t\t\tawait main.enter_hub(false)\n"
         "\t\t\tawait _frames(20)\n"
         "\t\t\tawait FxRules.weather(self)\n"
         "\t\t\"fxlab\":\n"
         "\t\t\tawait main.open_rig_lab(true)\n"
         "\t\t\tawait _frames(10)\n"
         "\t\t\tawait FxRules.lab(self)\n"
         "\t\t\"fxshow\":\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:80]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
