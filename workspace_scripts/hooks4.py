#!/usr/bin/env python3
"""Fourth hooks batch, from the stricter audit: three effects that were named in tables but never played
(land, splash, triumph), snow underfoot, a steam effect of its own, elite shots that show what they carry.
Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/world/Dungeon.gd": [
        ("\tif G.chance(flask_chance):\n\t\tdrop_pickup(\"flask\", enemy.global_position)\n\tif dive or life.is_empty():\n\t\treturn\n",
         "\tif G.chance(flask_chance):\n\t\tdrop_pickup(\"flask\", enemy.global_position)\n"
         "\tif enemy.affix != \"\" or enemy.is_champion or enemy.is_lord:\n"
         "\t\tFxLib.play(self, \"triumph\", enemy.global_position + Vector3(0, 0.3, 0))\n"
         "\tif dive or life.is_empty():\n\t\treturn\n"),
    ],
    "src/actors/Hero.gd": [
        ("\tif state_t >= dur:\n\t\tset_state(St.IDLE)\n\t\treturn Vector3.ZERO\n\tvar k := 1.0 - (state_t / dur) * 0.6\n",
         "\tif state_t >= dur:\n"
         "\t\t# feet planting as the roll ends (a splash instead if the ground is wet)\n"
         "\t\tvar under: Dictionary = level.ground_at(global_position)\n"
         "\t\tif under.get(\"splash\", false):\n"
         "\t\t\tFxLib.play(level, \"splash\", global_position, {\"scale\": 0.6, \"quiet\": not human})\n"
         "\t\telse:\n"
         "\t\t\tFxLib.play(level, \"land\", global_position, {\"quiet\": true})\n"
         "\t\tset_state(St.IDLE)\n\t\treturn Vector3.ZERO\n\tvar k := 1.0 - (state_t / dur) * 0.6\n"),
        ("\tif fast:\n\t\tFxLib.play(level, \"sprint_dust\" if statuses.has(\"haste\") else \"step_dust\", global_position - facing * 0.2, {\"color\": ground.get(\"dust\", FxK.DUST), \"quiet\": true})\n",
         "\tif fast and ground.get(\"snow\", false):\n"
         "\t\tFxLib.play(level, \"snow_puff\", global_position - facing * 0.2, {\"quiet\": true, \"scale\": 0.7})\n"
         "\telif fast:\n\t\tFxLib.play(level, \"sprint_dust\" if statuses.has(\"haste\") else \"step_dust\", global_position - facing * 0.2, {\"color\": ground.get(\"dust\", FxK.DUST), \"quiet\": true})\n"),
    ],
    "src/world/Hub.gd": [
        ("\t\treturn {\"sound\": \"soft\", \"dust\": Color(0.9, 0.93, 1.0, 0.4), \"prints\": true, \"print_color\": Color(0.5, 0.56, 0.68, 0.5)}\n",
         "\t\treturn {\"sound\": \"soft\", \"dust\": Color(0.9, 0.93, 1.0, 0.4), \"prints\": true, \"print_color\": Color(0.5, 0.56, 0.68, 0.5), \"snow\": true}\n"),
    ],
    "src/actors/Enemy.gd": [
        ("\t_apply_effect(t, eff)\n\tif not (t is Hero) and is_instance_valid(t):\n",
         "\t_apply_effect(t, eff)\n"
         "\tif eff == \"wet\" and is_instance_valid(t):\n"
         "\t\tFxLib.play(level, \"splash\", t.global_position, {\"quiet\": true, \"scale\": 0.8})      # whatever drenches you throws water\n"
         "\tif not (t is Hero) and is_instance_valid(t):\n"),
        ("\t\"burning\": {\"label\": \"Burning\", \"fx\": [\"flame\"], \"color\": FIRE, \"on_hit\": \"burn\"},\n"
         "\t\"frozen\": {\"label\": \"Rimebound\", \"fx\": [\"frost\"], \"color\": ICE, \"on_hit\": \"chill\"},\n",
         "\t\"burning\": {\"label\": \"Burning\", \"fx\": [\"flame\"], \"color\": FIRE, \"on_hit\": \"burn\", \"shot\": \"fire\"},\n"
         "\t\"frozen\": {\"label\": \"Rimebound\", \"fx\": [\"frost\"], \"color\": ICE, \"on_hit\": \"chill\", \"shot\": \"ice\"},\n"),
        ("\t\"spored\": {\"label\": \"Spore-ridden\", \"fx\": [\"dissolve\"], \"color\": VENOM, \"on_hit\": \"poison\"},\n",
         "\t\"spored\": {\"label\": \"Spore-ridden\", \"fx\": [\"dissolve\"], \"color\": VENOM, \"on_hit\": \"poison\", \"shot\": \"spore\"},\n"),
        ("\tpr.look = String(p.get(\"look\", \"orb\"))\n\tpr.pierce = bool(p.get(\"pierce\", false))\n",
         "\tpr.look = String(p.get(\"look\", \"orb\"))\n"
         "\t# an elite's shots show what it carries (fire, shards of ice, spores) when that is what they will leave on you\n"
         "\tif affix != \"\" and AFFIXES[affix].has(\"shot\") and not p.has(\"effect\"):\n"
         "\t\tpr.look = String(AFFIXES[affix][\"shot\"])\n"
         "\t\tpr.color = AFFIXES[affix][\"color\"]\n"
         "\tpr.pierce = bool(p.get(\"pierce\", false))\n"),
    ],
    "src/actors/Actor.gd": [
        ("\t\tFxLib.play(level, \"snow_puff\", center(), {\"quiet\": true})\n\t\tSfx.play_at(\"ignite\", global_position, -12.0, 1.6)\n",
         "\t\tFxLib.play(level, \"steam\", center(), {\"quiet\": true})\n\t\tSfx.play_at(\"ignite\", global_position, -12.0, 1.6)\n"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("\td[\"water_burst\"] = FxK.fx(\"water\", \"Geyser\",",
         "\td[\"steam\"] = FxK.fx(\"water\", \"Steam\", \"water meeting fire on a body: a burning thing drenched, or fire put to something drenched\", [\n"
         "\t\tFxK.w(FxK.smoke(Color(0.93, 0.96, 1.0, 0.5), 7, 0.7, 1.0, 1.4, 1.4), {}), FxK.w(FxK.rise(Color(0.9, 0.95, 1.0, 0.8), 6, 0.05, 0.7, 1.6, 0.3), {})])\n"
         "\td[\"water_burst\"] = FxK.fx(\"water\", \"Geyser\","),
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
