#!/usr/bin/env python3
"""Rule tests for the fourth hooks batch: elite shots, steam, triumph, the end of a roll, steps in the weather, gusts."""
import sys

PATH = "/home/claude/ashroot/src/core/FxRules.gd"
EDITS = [
    # --- hooks: a new block before the place block
    ("\t# the place: something unseen shifts a crate but never a keg; braziers flare when the room shakes;\n",
     "\t# an elite's shots show what it carries, unless the shot already has an effect of its own\n"
     "\tvar looks: Array = []\n"
     "\tfor spec in [[\"archer\", \"\", Enemy.A_BOWSHOT], [\"archer\", \"frozen\", Enemy.A_BOWSHOT], [\"slinger\", \"spored\", Enemy.A_SLING],\n"
     "\t\t\t[\"archer\", \"burning\", Enemy.A_BOWSHOT], [\"cultist\", \"frozen\", Enemy.A_HEXBOLT], [\"archer\", \"warded\", Enemy.A_BOWSHOT]]:\n"
     "\t\tvar shooter := _foe(bot, String(spec[0]), Vector3(-6, 0, -4), {\"affix\": String(spec[1])} if String(spec[1]) != \"\" else {})\n"
     "\t\tvar had := lvl.get_child_count()\n"
     "\t\tshooter._shoot(Vector3(1, 0, 0), (spec[2] as Dictionary)[\"proj\"], 1.0)\n"
     "\t\tvar shot: Projectile = lvl.get_child(had) as Projectile\n"
     "\t\tlooks.append(\"%s/%s\" % [shot.look, shot.effect] if shot != null else \"none\")\n"
     "\t\tif shot != null:\n"
     "\t\t\tshot.queue_free()\n"
     "\t\tlvl.enemies.erase(shooter)\n"
     "\t\tshooter.queue_free()\n"
     "\tvar want_looks := [\"arrow/\", \"ice/chill\", \"spore/poison\", \"fire/burn\", \"hex/weak\", \"arrow/\"]\n"
     "\t# water meeting fire is steam; an elite brought down is a triumph, a goblin is not\n"
     "\tvar st0 := int(FxLib.played.get(\"steam\", 0))\n"
     "\tvar wetted := _foe(bot, \"goblin\", Vector3(5, 0, -4))\n"
     "\twetted.max_hp = 100000.0\n"
     "\twetted.hp = 100000.0\n"
     "\twetted.add_status(\"burn\", 5.0, 1.0, hero)\n"
     "\twetted.add_status(\"wet\", 5.0, 0.0, hero)\n"
     "\tvar steamed := int(FxLib.played.get(\"steam\", 0)) - st0\n"
     "\tvar tr0 := int(FxLib.played.get(\"triumph\", 0))\n"
     "\tvar plain := _foe(bot, \"goblin\", Vector3(5, 0, -6))\n"
     "\tplain.take_damage(1e6, hero, Vector3.ZERO, {})\n"
     "\tvar tri_plain := int(FxLib.played.get(\"triumph\", 0)) - tr0\n"
     "\tvar elite := _foe(bot, \"goblin\", Vector3(7, 0, -6), {\"affix\": \"hasted\"})\n"
     "\telite.take_damage(1e6, hero, Vector3.ZERO, {})\n"
     "\tvar tri_elite := int(FxLib.played.get(\"triumph\", 0)) - tr0\n"
     "\t# a roll ends with feet planting; on wet ground with a splash\n"
     "\tawait bot._still(hero)\n"
     "\tvar l0 := int(FxLib.played.get(\"land\", 0))\n"
     "\tvar sp0 := int(FxLib.played.get(\"splash\", 0))\n"
     "\thero.stamina = hero.max_stamina\n"
     "\thero.move_input = Vector3(0, 0, 1)\n"
     "\tvar rolled := hero._try_dodge()\n"
     "\tawait bot._wait(0.8)\n"
     "\tvar dry_land := int(FxLib.played.get(\"land\", 0)) - l0\n"
     "\tvar dry_splash := int(FxLib.played.get(\"splash\", 0)) - sp0\n"
     "\tawait bot._still(hero)\n"
     "\tvar puddle2: Zone = lvl.add_zone(hero.global_position, 9.0, 6.0, 0.0, \"wet\", Color(0.5, 0.7, 1.0), \"enemy\", null)\n"
     "\tawait bot._ticks(2)\n"
     "\thero.stamina = hero.max_stamina\n"
     "\thero.move_input = Vector3(0, 0, -1)\n"
     "\tvar rolled2 := hero._try_dodge()\n"
     "\tawait bot._wait(0.8)\n"
     "\thero.move_input = Vector3.ZERO\n"
     "\tvar wet_land := int(FxLib.played.get(\"land\", 0)) - l0 - dry_land\n"
     "\tvar wet_splash := int(FxLib.played.get(\"splash\", 0)) - sp0 - dry_splash\n"
     "\tif is_instance_valid(puddle2):\n"
     "\t\tpuddle2.queue_free()\n"
     "\tif looks != want_looks or steamed != 1 or wetted.has_status(\"burn\") or tri_plain != 0 or tri_elite != 1 or not rolled or not rolled2 \\\n"
     "\t\t\tor dry_land != 1 or dry_splash != 0 or wet_land != 0 or wet_splash != 1:\n"
     "\t\tbad.append(\"shots %s (want %s); steam %d and the fire out %s; triumph for a goblin %d, for an elite %d; a roll ends with %d landing and %d splash on dry ground, %d and %d on wet\" % [\n"
     "\t\t\tstr(looks), str(want_looks), steamed, str(not wetted.has_status(\"burn\")), tri_plain, tri_elite, dry_land, dry_splash, wet_land, wet_splash])\n"
     "\tawait _clear(bot)\n"
     "\t# the place: something unseen shifts a crate but never a keg; braziers flare when the room shakes;\n"),
    ("a lord's waking frightens; a burst silences; haunting, flaring braziers, puddles, aimed footprints, rubble%s\" % [\n",
     "a lord's waking frightens; a burst silences; elite shots %s; steam, triumph, a roll's landing and its splash; haunting, flaring braziers, puddles, aimed footprints, rubble%s\" % [\n"),
    ("\t\tmended, more, ward, seen, \"\" if bad.is_empty() else \" | \" + \"; \".join(bad)])\n",
     "\t\tmended, more, ward, seen, \" \".join(looks), \"\" if bad.is_empty() else \" | \" + \"; \".join(bad)])\n"),
    # --- weather: what a running step throws up in each weather, and gusts
    ("\t\tvar fog_ok := _near(lvl.env.environment.fog_density, amb._fog_base * float(w[\"fog\"]), 0.0005)\n"
     "\t\tseen.append(\"%s (%s, %s underfoot)\" % [id, \",\".join(on).replace(\"amb_\", \"\"), ground])\n"
     "\t\tif on != want or lvl.cold != bool(w.get(\"cold\", false)) or ground != want_ground or not fog_ok:\n",
     "\t\tvar fog_ok := _near(lvl.env.environment.fog_density, amb._fog_base * float(w[\"fog\"]), 0.0005)\n"
     "\t\t# a running step throws up what lies on the ground: dust, a splash, or snow; and leaves a print\n"
     "\t\tvar step_ids := [\"step_dust\", \"rain_splash\", \"snow_puff\", \"footprint\"]\n"
     "\t\tvar before: Array = step_ids.map(func(s): return int(FxLib.played.get(s, 0)))\n"
     "\t\tbot.main.hero.drop_statuses()\n"
     "\t\tbot.main.hero._footfall(true)\n"
     "\t\tvar stepped: Array = []\n"
     "\t\tfor si in step_ids.size():\n"
     "\t\t\tif int(FxLib.played.get(step_ids[si], 0)) > int(before[si]):\n"
     "\t\t\t\tstepped.append(step_ids[si])\n"
     "\t\tvar want_step: Array = [\"step_dust\", \"rain_splash\", \"footprint\"] if w.get(\"wet\", false) else ([\"snow_puff\", \"footprint\"] if w.get(\"cold\", false) else [\"step_dust\", \"footprint\"])\n"
     "\t\tseen.append(\"%s (%s, %s underfoot)\" % [id, \",\".join(on).replace(\"amb_\", \"\"), ground])\n"
     "\t\tif stepped != want_step:\n"
     "\t\t\tbad.append(\"%s: a running step threw up %s (want %s)\" % [id, str(stepped), str(want_step)])\n"
     "\t\tif on != want or lvl.cold != bool(w.get(\"cold\", false)) or ground != want_ground or not fog_ok:\n"),
    ("\tamb._thunder_t = 1.0\n\tvar t0 := int(amb.counts.get(\"thunder\", 0))\n",
     "\tamb._thunder_t = 1.0\n\tamb._gust_t = 0.6\n\tvar g0 := int(amb.counts.get(\"gusts\", 0))\n\tvar t0 := int(amb.counts.get(\"thunder\", 0))\n"),
    ("\tvar splashes := int(amb.counts.get(\"splashes\", 0)) - s0\n",
     "\tvar splashes := int(amb.counts.get(\"splashes\", 0)) - s0\n\tvar gusts := int(amb.counts.get(\"gusts\", 0)) - g0\n"),
    ("\tif thunder < 1 or splashes < 5 or mid_fog <= 0.75",
     "\tif gusts < 1:\n\t\tbad.append(\"no gust of wind in three seconds of storm\")\n\tif thunder < 1 or splashes < 5 or mid_fog <= 0.75"),
    ("\"%s; storm: %d thunder, %d splashes; %d fixtures (chimney smoke, moths, leaves)%s\" % [\" · \".join(seen), thunder, splashes, fixed,\n",
     "\"%s; a running step throws up dust, rain or snow to match; storm: %d thunder, %d splashes, %d gusts; %d fixtures (chimney smoke, moths, leaves, embers)%s\" % [\" · \".join(seen), thunder, splashes, gusts, fixed,\n"),
]
src = open(PATH, encoding="utf-8").read()
for old, new in EDITS:
    n = src.count(old)
    if n != 1:
        sys.exit("edit matches %d times: %r" % (n, old[:110]))
    src = src.replace(old, new)
open(PATH, "w", encoding="utf-8").write(src)
print("applied %d edits" % len(EDITS))
