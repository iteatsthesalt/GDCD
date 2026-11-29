#!/usr/bin/env python3
"""Hooks: every effect in the library gets a place in the game, and every status a source.
Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    # ------------------------------------------------------------------------------------------ library player
    "src/fx/FxLib.gd": [
        ("\t\t\tFxParts.mark(parent, at, String(part[\"tex\"]), float(part.get(\"size\", 1.0)) * sc, c, float(part.get(\"life\", 12.0)),\n"
         "\t\t\t\tfloat(part.get(\"glow\", 0.0)), -1.0, float(part.get(\"spin\", 0.0)))\n",
         "\t\t\t# a mark that is \"aimed\" lies along the way given (a footprint points where the foot went)\n"
         "\t\t\tvar turn := -1.0\n"
         "\t\t\tif part.get(\"aim\", false) and o.has(\"dir\"):\n"
         "\t\t\t\tturn = atan2((o[\"dir\"] as Vector3).x, (o[\"dir\"] as Vector3).z) + PI\n"
         "\t\t\tvar decal := FxParts.mark(parent, at, String(part[\"tex\"]), float(part.get(\"size\", 1.0)) * sc, c, float(part.get(\"life\", 12.0)),\n"
         "\t\t\t\tfloat(part.get(\"glow\", 0.0)), turn, float(part.get(\"spin\", 0.0)))\n"
         "\t\t\tif decal != null and part.has(\"long\"):\n"
         "\t\t\t\tdecal.size.z *= float(part[\"long\"])\n"),
    ],
    "src/fx/defs/FxCombat.gd": [
        ("\t\t{\"t\": \"mark\", \"tex\": \"d_print\", \"size\": 0.34, \"color\": \"$\", \"life\": 14.0}])\n",
         "\t\t{\"t\": \"mark\", \"tex\": \"d_print\", \"size\": 0.3, \"color\": \"$\", \"life\": 14.0, \"aim\": true, \"long\": 1.25}])\n"),
        ("\"Guard broken\", \"a heavy blow staggers something that does not usually flinch\", [",
         "\"Guard broken\", \"three heavy blows or crits in a few seconds on something that never flinches: it staggers and is Sundered\", ["),
        ("\"Kicked-up dust\", \"hasted or fast-moving things\", [", "\"Kicked-up dust\", \"anything running fast, and your own feet while Quickened\", ["),
        ("\"Lunge\", \"an enemy's dash or a pounce taking off\", [", "\"Lunge\", \"an enemy's dash taking off\", ["),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("\t\tFxK.shock(5.0, 0.35, 0.07), FxK.ring(Color(0.9, 0.95, 1.0), 5.0, 0.3), FxK.dust(14, 0.9, 11.0, 0.5), FxK.shake(0.35), FxK.sound(\"whoosh\", -3.0, 0.08)])\n",
         "\t\tFxK.shock(5.0, 0.35, 0.07), FxK.ring(Color(0.9, 0.95, 1.0), 5.0, 0.3), FxK.dust(14, 0.9, 11.0, 0.5),\n"
         "\t\t# motes driven outward from the middle: the opposite of an implosion\n"
         "\t\tFxK.w(FxK.motes(Color(0.9, 0.95, 1.0), 22, 2.0, 0.09, 0.6, 0.0), {\"shape\": \"ring\", \"radius\": 0.8, \"inner\": 0.3, \"pull\": -26.0, \"spread\": 180.0}),\n"
         "\t\tFxK.shake(0.35), FxK.sound(\"whoosh\", -3.0, 0.08)])\n"),
        ("\"Ring of fire\", \"a Burning elite dying, the Warden's ring of fire bolts, the Cinderstorm going out\", [",
         "\"Ring of fire\", \"a Burning elite dying, the Crimson Ascendant's ring of fire bolts leaving its hands, the Cinderstorm going out\", ["),
        ("\"Healing light\", \"health given back (wells, level-ups, mending)\", [", "\"Healing light\", \"resting at an Ember Well; standing where a boss fell\", ["),
        ("\"Radiant burst\", \"the Unwritten's unmaking, holy power let go at once\", [", "\"Radiant burst\", \"the Unwritten's Unmaking letting go\", ["),
        ("\"Tear in the air\", \"the Dive opening, reality giving way round the Ascended\", [", "\"Tear in the air\", \"the Dive opening under you; the air round the Ascended each time it is unbound\", ["),
        ("\"Way opens\", \"a rootway or the stair down waking as you step in\", [", "\"Way opens\", \"the rootway down waking as you step in\", ["),
        ("\"Implosion\", \"air rushing in: a gravity well opening, a vacuum\", [", "\"Implosion\", \"air rushing in as the Hierophant's well opens\", ["),
        ("\"Ripple\", \"a drip landing, a step through shallow water\", [", "\"Ripple\", \"a slow step on rain-wet ground or in a puddle\", ["),
    ],
    "src/fx/defs/FxWorld.gd": [
        ("\"A star is lit\", \"spending at the Orrery\", [", "\"A star is lit\", \"a star kindled at the Orrery (it rises as you step back from it)\", ["),
        ("\"Something worth having\", \"a pillar of light over a rare drop\", [", "\"Something worth having\", \"a pillar of light over a dropped flask\", ["),
        ("\"Flame flares\", \"a brazier catching a draught as a fight passes it\", [", "\"Flame flares\", \"every brazier near a heavy blow\", ["),
        ("\"Spirit flame\", \"the cold fire over a memorial\", [", "\"Spirit flame\", \"the cold flame over a memorial leaping as you read it\", ["),
        ("\"Something moves it\", \"loose things shifting on their own in the catacombs\", [", "\"Something moves it\", \"in the catacombs, now and then, an urn or a crate you are not looking at shifts\", ["),
        ("\"Spore-sickness\", \"too long in spore clouds: the air swims\", [", "\"Spore-sickness\", \"too long in spore clouds: the air swims, and things appear that are not there\", ["),
        ("\"Air: rising embers\", \"near fire, over the pits, round the Ember Wells\", [", "\"Air: rising embers\", \"over every Ember Well and across the town square\", ["),
        ("\"Stone breaks\", \"rubble and stalagmites broken by a heavy blow\", [", "\"Stone breaks\", \"rubble and stalagmites giving way (they take a few blows, or one explosion)\", ["),
    ],
    # ------------------------------------------------------------------------------------------ world
    "src/world/Breakable.gd": [
        ("\t\"bones\": {\"name\": \"Bone pile\",",
         "\t\"rubble\": {\"name\": \"Rubble\", \"prop\": \"cave_rubble\", \"size\": 2.0, \"axis\": \"w\", \"r\": 0.9, \"hp\": 30.0, \"fx\": \"break_rubble\", \"loot\": 0.25, \"low\": true},\n"
         "\t\"stalagmite\": {\"name\": \"Stalagmites\", \"prop\": \"cave_stalagmites\", \"size\": 2.5, \"axis\": \"h\", \"r\": 0.8, \"hp\": 40.0, \"fx\": \"break_rubble\", \"loot\": 0.2},\n"
         "\t\"bones\": {\"name\": \"Bone pile\","),
        ("func _unblock() -> void:\n",
         "## Something unseen gives it a shove (the catacombs).\n"
         "func rattle() -> void:\n"
         "\tif broken or model == null:\n"
         "\t\treturn\n"
         "\tif _wobble and _wobble.is_valid():\n"
         "\t\t_wobble.kill()\n"
         "\t_wobble = create_tween()\n"
         "\tfor i in 4:\n"
         "\t\t_wobble.tween_property(model, \"rotation:z\", 0.1 if i % 2 == 0 else -0.08, 0.07)\n"
         "\t_wobble.tween_property(model, \"rotation:z\", 0.0, 0.1)\n"
         "\n\nfunc _unblock() -> void:\n"),
    ],
    "src/world/Level.gd": [
        ("var cold := false                # breath shows in the air (the town under snow)\n",
         "var cold := false                # breath shows in the air (the town under snow)\n"
         "var flames: Array = []           # where the braziers burn (they flare when the room shakes)\n"),
        ("func ground_at(_pos: Vector3) -> Dictionary:\n\tmatch biome:\n",
         "func ground_at(pos: Vector3) -> Dictionary:\n"
         "\tfor z in zones:\n"
         "\t\tif is_instance_valid(z) and z.effect == \"wet\" and G.flat_dist(z.global_position, pos) < z.radius:\n"
         "\t\t\treturn {\"sound\": \"wet\", \"dust\": Color(0.55, 0.62, 0.7, 0.2), \"splash\": true}\n"
         "\tmatch biome:\n"),
    ],
    "src/world/Dungeon.gd": [
        ("\t\tSfx.play_at(\"chest\", pos, -2.0)\n\t\tFx.burst(fx, pos + Vector3(0, 1, 0), Color(1.0, 0.85, 0.4), 40, 6.0, 0.9, 0.2, -3.0)\n",
         "\t\tSfx.play_at(\"chest\", pos, -2.0)\n\t\tFxLib.play(self, \"chest_open\", pos + Vector3(0, 0.4, 0), {\"color\": Color(1.0, 0.85, 0.4)})\n"),
        ("\tp.launch(Vector3(G.rng.randf_range(-1.5, 1.5), 0, G.rng.randf_range(-1.5, 1.5)))\n\tpickups.append(p)\n",
         "\tp.launch(Vector3(G.rng.randf_range(-1.5, 1.5), 0, G.rng.randf_range(-1.5, 1.5)))\n\tpickups.append(p)\n"
         "\tif kind != \"ember\" and kind != \"xp\":\n"
         "\t\t# something worth having: a thin pillar of light so it is not lost in the fight\n"
         "\t\tFxLib.play(self, \"loot_beam\", Vector3(pos.x, 0.0, pos.z), {\"color\": Color(1.0, 0.85, 0.4), \"quiet\": true})\n"),
        ("\t\tvar fire := Fx.emitter(G.C_EMBER, 30, 1.6, 0.22, 0.7, 1.6, 2.6)\n\t\tfire.position = wp + Vector3(0, 1.2, 0)\n\t\tadd_child(fire)\n",
         "\t\tvar fire := FxLib.emitter(\"amb_embers\", {\"box\": Vector3(1.4, 0.2, 1.4), \"n\": 30.0})\n"
         "\t\tif fire != null:\n"
         "\t\t\tfire.position = wp + Vector3(0, 1.2, 0)\n"
         "\t\t\tadd_child(fire)\n"),
        ("\tl.omni_range = 5.0\n\tl.position.y = 1.4\n\tit.add_child(l)\n\tit.setup(text, func(h):\n",
         "\tl.omni_range = 5.0\n\tl.position.y = 1.4\n\tit.add_child(l)\n"
         "\t# a cold flame stands on every memorial (warm while it still holds embers)\n"
         "\tvar cold_fire := FxParts.flame(0.24, G.C_EMBER if embers > 0 else Color(0.3, 0.9, 0.85), 0.0, false)\n"
         "\tcold_fire.position.y = 2.2 * wear + 0.05\n"
         "\tit.add_child(cold_fire)\n"
         "\tit.setup(text, func(h):\n"
         "\t\tFxLib.play(self, \"spirit_flame\", pos + Vector3(0, 2.2 * wear, 0))\n"),
        ("\t\t\tn.add_child(Sfx.loop_at(\"amb_fire\", -15.0, 9.0))\n",
         "\t\t\tn.add_child(Sfx.loop_at(\"amb_fire\", -15.0, 9.0))\n\t\t\tflames.append(p + Vector3(0, 2.05, 0))\n"),
        ("\t\tvar p = _wall_spot(rid, 0.8)\n\t\tif p != null:\n\t\t\tplace(\"cave_stalagmites\", p, rng.randf_range(2.0, 3.2), \"h\", rng.randf() * TAU, 0.8)\n\t\t\t_take(p, 1.2)\n",
         "\t\tvar p = _wall_spot(rid, 0.8)\n\t\tif p != null:\n"
         "\t\t\tif rng.randf() < 0.5:\n"
         "\t\t\t\tbreakable(\"stalagmite\", p, rng.randf() * TAU)\n"
         "\t\t\telse:\n"
         "\t\t\t\tplace(\"cave_stalagmites\", p, rng.randf_range(2.0, 3.2), \"h\", rng.randf() * TAU, 0.8)\n"
         "\t\t\t_take(p, 1.2)\n"),
        ("\t\t\telse:\n\t\t\t\tplace(\"cave_rubble\", p, rng.randf_range(1.6, 2.6), \"w\", rng.randf() * TAU)\n\t\t\t_take(p, 1.0)\n\telif roll < 0.87:\n",
         "\t\t\telse:\n\t\t\t\tbreakable(\"rubble\", p, rng.randf() * TAU)\n\t\t\t_take(p, 1.0)\n\telif roll < 0.87:\n"),
    ],
    "src/world/Zone.gd": [
        ("\t\tif effect == \"heal\":\n\t\t\ta.heal(dps * 0.5)\n\t\t\tcontinue\n",
         "\t\tif effect == \"heal\":\n\t\t\ta.heal(dps * 0.5)\n"
         "\t\t\t_heal_n += 1\n"
         "\t\t\tif _heal_n % 3 == 1:\n"
         "\t\t\t\tFxLib.play(level, \"heal_light\", a.global_position, {\"quiet\": _heal_n > 1, \"scale\": 0.8})\n"
         "\t\t\tcontinue\n"),
        ("\t\tif dps > 0.0:\n\t\t\ta.take_damage(dps * 0.5, src, Vector3.ZERO, {\"dot\": true})\n",
         "\t\tif dps > 0.0:\n\t\t\ta.take_damage(dps * 0.5, src, Vector3.ZERO, {\"dot\": true})\n"
         "\t\tif effect == \"poison\" and a is Hero:\n"
         "\t\t\t(a as Hero).breathe_spores(0.16)     # spore-sickness builds while you stand in it\n"),
        ("var _tick := 0.0\n", "var _tick := 0.0\nvar _heal_n := 0\n"),
    ],
    "src/world/Hub.gd": [
        ("var spawn_point := Vector3(0, 0, -9.5)\n", "var spawn_point := Vector3(0, 0, -9.5)\nvar orrery_pos := Vector3(13.5, 0, -7)\nvar _trees: Array = []\nvar _rustle_t := 0.0\n"),
        ("\t\t_lamp(tree, warm, 1.3 + tier * 0.3, 7.0, 3.2)\n",
         "\t\t_lamp(tree, warm, 1.3 + tier * 0.3, 7.0, 3.2)\n\t\t_trees.append([t[0], float(t[1])])\n"),
        ("\t# faint embers always drift over the plaza\n\tvar drift := Fx.emitter(G.C_EMBER, 40, 6.0, 0.12, 20.0, 0.6, 2.0)\n\tdrift.position = Vector3(0, 1.0, 0)\n\tadd_child(drift)\n",
         "\t# faint embers always drift over the plaza\n"
         "\tambience.attach(self, \"amb_embers\", Vector3(0, 0.6, 0), {\"box\": Vector3(20.0, 0.3, 20.0), \"n\": 40.0, \"life\": 6.0})\n"),
        ("\tif npc and is_instance_valid(npc):\n",
         "\t# brush past a tree and it sheds a few leaves\n"
         "\t_rustle_t -= delta\n"
         "\tif _rustle_t <= 0.0 and hero.velocity.length() > 2.0:\n"
         "\t\tfor t in _trees:\n"
         "\t\t\tif G.flat_dist(t[0], hero.global_position) < 2.6:\n"
         "\t\t\t\t_rustle_t = 1.6\n"
         "\t\t\t\tFxLib.play(self, \"leaf_rustle\", (t[0] as Vector3) + Vector3(0, float(t[1]) * 0.55, 0), {\"quiet\": true})\n"
         "\t\t\t\tSfx.play_at(\"step_soft\", t[0], -12.0, 0.7)\n"
         "\t\t\t\tbreak\n"
         "\tif npc and is_instance_valid(npc):\n"),
    ],
    "src/world/Ambience.gd": [
        ("var _roofed := false\n", "var _roofed := false\nvar _haunt_t := 14.0\nvar _gust_t := 6.0\n"),
        ("\t\tFxLib.play(level, \"dust_fall\", p, {\"quiet\": i > 0})\n\tcounts[\"shaken\"] = int(counts.get(\"shaken\", 0)) + 1\n",
         "\t\tFxLib.play(level, \"dust_fall\", p, {\"quiet\": i > 0})\n"
         "\t# and every brazier in reach catches the draught\n"
         "\tfor f in level.flames:\n"
         "\t\tif G.flat_dist(f, pos) < 10.0:\n"
         "\t\t\tFxLib.play(level, \"torch_flare\", f, {\"quiet\": true})\n"
         "\t\t\tcounts[\"flares\"] = int(counts.get(\"flares\", 0)) + 1\n"
         "\tcounts[\"shaken\"] = int(counts.get(\"shaken\", 0)) + 1\n"),
        ("\tif weather == \"\":\n\t\treturn\n\tvar w: Dictionary = WEATHER[weather]\n",
         "\tif level.biome == \"cata\":\n"
         "\t\t_haunt_t -= delta\n"
         "\t\tif _haunt_t <= 0.0:\n"
         "\t\t\t_haunt_t = G.rng.randf_range(18.0, 40.0)\n"
         "\t\t\thaunt(anchor)\n"
         "\tif weather == \"\":\n\t\treturn\n\tvar w: Dictionary = WEATHER[weather]\n"
         "\t# the wind comes in gusts across the square (harder in a storm)\n"
         "\t_gust_t -= delta\n"
         "\tif _gust_t <= 0.0 and weather != \"fog\":\n"
         "\t\t_gust_t = G.rng.randf_range(7.0, 16.0) * (0.45 if weather == \"storm\" else 1.0)\n"
         "\t\tvar ga := G.rng.randf() * TAU\n"
         "\t\tFxLib.play(level, \"gust\", anchor + Vector3(cos(ga), 0, sin(ga)) * G.rng.randf_range(1.0, 5.0) + Vector3(0, 1.2, 0),\n"
         "\t\t\t{\"dir\": Vector3(1, 0, 0.35).normalized(), \"quiet\": weather != \"storm\"})\n"
         "\t\tcounts[\"gusts\"] = int(counts.get(\"gusts\", 0)) + 1\n"),
        ("## Lightning somewhere over the wall: the sky flickers, the thunder follows.\n",
         "## The catacombs: something you are not looking at shifts. Returns what moved (or null).\n"
         "func haunt(near: Vector3):\n"
         "\tvar pick = null\n"
         "\tfor b in level.breakables:\n"
         "\t\tif not is_instance_valid(b) or b.broken or b.volatile:\n"
         "\t\t\tcontinue\n"
         "\t\tvar d := G.flat_dist(b.global_position, near)\n"
         "\t\tif d < 3.0 or d > 18.0:\n"
         "\t\t\tcontinue\n"
         "\t\tvar unseen: bool = level.cam == null or not level.cam.sees(b.global_position + Vector3(0, 0.5, 0))\n"
         "\t\tif pick == null or (unseen and G.chance(0.6)):\n"
         "\t\t\tpick = b\n"
         "\tif pick == null:\n"
         "\t\treturn null\n"
         "\tFxLib.play(level, \"poltergeist\", pick.global_position + Vector3(0, 0.3, 0))\n"
         "\tpick.rattle()\n"
         "\tcounts[\"haunts\"] = int(counts.get(\"haunts\", 0)) + 1\n"
         "\treturn pick\n"
         "\n\n## Lightning somewhere over the wall: the sky flickers, the thunder follows.\n"),
    ],
    # ------------------------------------------------------------------------------------------ actors
    "src/actors/Actor.gd": [
        ("func on_evade(_source, _opts: Dictionary) -> void:\n\tpass\n",
         "func on_evade(_source, _opts: Dictionary) -> void:\n"
         "\t# a blow passing through something that cannot be hurt just now\n"
         "\tif _resist_said <= 0.0 and is_instance_valid(level):\n"
         "\t\t_resist_said = 0.35\n"
         "\t\tFxLib.play(level, \"st_invuln\", center(), {\"quiet\": true})\n"),
    ],
    "src/actors/Hero.gd": [
        ("\tif state != St.DODGE or _perfect_cd > 0.0 or not (source is Actor):\n\t\treturn\n",
         "\tif state != St.DODGE:\n\t\tsuper.on_evade(source, _opts)\n\t\treturn\n\tif _perfect_cd > 0.0 or not (source is Actor):\n\t\treturn\n"),
        ("\tif fast:\n\t\tFxLib.play(level, \"step_dust\", global_position - facing * 0.2, {\"color\": ground.get(\"dust\", FxK.DUST), \"quiet\": true})\n"
         "\tif ground.get(\"prints\", false):\n"
         "\t\t_print_side = -_print_side\n"
         "\t\tvar side := Vector3.UP.cross(facing).normalized() * 0.14 * _print_side\n"
         "\t\tvar d := FxParts.mark(level.fx, global_position + side, \"d_print\", 0.36, ground.get(\"print_color\", Color(0.02, 0.02, 0.025, 0.7)), 14.0, 0.0, atan2(facing.x, facing.z) + PI)\n"
         "\t\td.size.y = 0.3\n"
         "\tif ground.get(\"splash\", false) and fast:\n"
         "\t\tFxLib.play(level, \"rain_splash\", global_position, {\"quiet\": true})\n",
         "\tif fast:\n"
         "\t\tFxLib.play(level, \"sprint_dust\" if statuses.has(\"haste\") else \"step_dust\", global_position - facing * 0.2, {\"color\": ground.get(\"dust\", FxK.DUST), \"quiet\": true})\n"
         "\tif ground.get(\"prints\", false):\n"
         "\t\t_print_side = -_print_side\n"
         "\t\tvar side := Vector3.UP.cross(facing).normalized() * 0.14 * _print_side\n"
         "\t\tFxLib.play(level, \"footprint\", global_position + side, {\"dir\": facing, \"color\": ground.get(\"print_color\", Color(0.02, 0.02, 0.025, 0.7)), \"quiet\": true})\n"
         "\tif ground.get(\"splash\", false):\n"
         "\t\tFxLib.play(level, \"rain_splash\" if fast else \"ripple\", global_position, {\"quiet\": true})\n"),
        ("\tcleanse()                      # a flask also washes off whatever ails you\n\theal(amount)\n",
         "\tcleanse()                      # a flask also washes off whatever ails you\n\theal(amount)\n"
         "\tadd_status(\"regen\", 5.0, max_hp * 0.012, self)      # and goes on mending for a few seconds\n"),
        ("func refill() -> void:\n\thp = max_hp\n\tflasks = max_flasks\n\tstamina = max_stamina\n\tlife[\"hp\"] = hp\n\tlife[\"flasks\"] = flasks\n",
         "func refill() -> void:\n\thp = max_hp\n\tflasks = max_flasks\n\tstamina = max_stamina\n\tlife[\"hp\"] = hp\n\tlife[\"flasks\"] = flasks\n"
         "\t# rested at an Ember Well: you leave it Blessed and Warded for a while\n"
         "\tif alive and is_instance_valid(level):\n"
         "\t\tcleanse()\n"
         "\t\tadd_status(\"bless\", 45.0, 0.0, self)\n"
         "\t\tadd_status(\"shield\", 45.0, max_hp * 0.25, self)\n"
         "\t\tFxLib.play(level, \"heal_light\", global_position)\n"),
        ("func on_kill(enemy) -> void:\n", "func on_kill(enemy) -> void:\n\tif is_instance_valid(enemy):\n\t\tFxLib.play(level, \"xp_motes\", enemy.center(), {\"quiet\": true})\n"),
        ("\tif _atk.get(\"burst\", false):\n\t\te.weak_timer = 5.0\n",
         "\tif _atk.get(\"burst\", false):\n\t\te.add_status(\"silence\", 4.0, 0.0, self)      # the Unwritten's burst takes their words\n\t\te.weak_timer = 5.0\n"),
        ("\t\t\t\tFxLib.play(level, \"time_resume\", global_position)\n",
         "\t\t\t\tFxLib.play(level, \"time_resume\", global_position)\n\t\t\t\tFxLib.play(level, \"radiant_burst\", global_position + Vector3(0, 0.2, 0), {\"scale\": 0.8, \"quiet\": true})\n"),
        ("var _art_held: Array = []\n", "var _art_held: Array = []\nvar _delirious := false\nvar _phantom_t := 0.0\n"),
        ("\tdelirium = max(0.0, delirium - delta * 0.12)\n",
         "\tdelirium = max(0.0, delirium - delta * 0.12)\n"
         "\t# spore-sickness: past a point the air swims and things appear that are not there\n"
         "\tif delirium >= 0.55 and not _delirious and alive:\n"
         "\t\t_delirious = true\n"
         "\t\t_phantom_t = 0.6\n"
         "\t\tFxLib.play(level, \"delirium\", center(), {\"quiet\": not human})\n"
         "\telif delirium < 0.3:\n"
         "\t\t_delirious = false\n"
         "\tif _delirious and human:\n"
         "\t\t_phantom_t -= delta\n"
         "\t\tif _phantom_t <= 0.0:\n"
         "\t\t\t_phantom_t = G.rng.randf_range(1.6, 3.2)\n"
         "\t\t\tvar pa := G.rng.randf() * TAU\n"
         "\t\t\tFxLib.play(level, \"apparition\", level.random_open_near(global_position + Vector3(cos(pa), 0, sin(pa)) * 5.0, 2.0), {\"quiet\": true})\n"),
        ("## Adds to the Ember Art (nothing while one is already burning).\n",
         "## A lungful of spores (called by spore clouds while you stand in them).\n"
         "func breathe_spores(n: float) -> void:\n"
         "\tdelirium = minf(1.0, delirium + n)\n"
         "\n\n## Adds to the Ember Art (nothing while one is already burning).\n"),
    ],
    "src/actors/Enemy.gd": [
        ("var _last_dmg := 0.0             # the last blow taken (a small thing hit far too hard is blown away)\n",
         "var _last_dmg := 0.0             # the last blow taken (a small thing hit far too hard is blown away)\n"
         "var _guard := 0                  # heavy blows and crits taken lately by something that does not flinch\n"
         "var _guard_t := 0.0\n"
         "var _dust_t := 0.0\n"
         "static var guards_broken := 0\n"),
        ("\tif is_boss:\n\t\t_check_phase()\n\tif stagger > 0.0 and poise < 1.0 and state != St.COWED:\n",
         "\tif is_boss:\n\t\t_check_phase()\n"
         "\t# Guard: what never flinches can still be broken. Three heavy blows or crits inside six seconds\n"
         "\t# (five on a boss) stagger it and leave it Sundered.\n"
         "\tif poise >= 1.0 and alive and state != St.COWED and (float(opts.get(\"stagger\", 0.0)) >= 0.5 or opts.get(\"crit\", false)):\n"
         "\t\t_guard += 1\n"
         "\t\t_guard_t = 6.0\n"
         "\t\tif _guard >= (5 if is_boss else 3):\n"
         "\t\t\t_guard = 0\n"
         "\t\t\tguards_broken += 1\n"
         "\t\t\t_break_attack()\n"
         "\t\t\tstagger = 0.7 if is_boss else 1.2\n"
         "\t\t\tif not _static_body:\n"
         "\t\t\t\tmodel.play_from(\"hit\", 0.25, 1.2, 0.05)\n"
         "\t\t\tset_state(St.STAGGER)\n"
         "\t\t\tadd_status(\"weak\", 5.0, 0.0, source)\n"
         "\t\t\tFxLib.play(level, \"poise_break\", center(), {\"color\": aura_color})\n"
         "\t\t\tFx.text(level.fx, center() + Vector3(0, 1.3, 0), \"GUARD BROKEN\", Color(1.0, 0.9, 0.6), 42, 1.2, 1.4)\n"
         "\t\t\treturn\n"
         "\tif stagger > 0.0 and poise < 1.0 and state != St.COWED:\n"),
        ("\ttick_status(delta)\n\t_gcd = max(0.0, _gcd - delta)\n",
         "\ttick_status(delta)\n\t_gcd = max(0.0, _gcd - delta)\n"
         "\tif _guard_t > 0.0:\n\t\t_guard_t -= delta\n\t\tif _guard_t <= 0.0:\n\t\t\t_guard = 0\n"),
        ("\t\t\tSfx.play_at(\"dodge\", global_position, -6.0, 0.8)\n\t\t\tif fx_id != \"\":\n",
         "\t\t\tSfx.play_at(\"dodge\", global_position, -6.0, 0.8)\n"
         "\t\t\tFxLib.play(level, \"dash_burst\", global_position, {\"dir\": -_lock_dir, \"color\": c, \"quiet\": true})\n"
         "\t\t\tif fx_id != \"\":\n"),
        ("\tif speed > 3.9 and model.has_clip(\"run\"):\n",
         "\tif speed > 5.2:\n"
         "\t\t# anything running fast kicks the ground up behind it\n"
         "\t\t_dust_t -= get_physics_process_delta_time()\n"
         "\t\tif _dust_t <= 0.0:\n"
         "\t\t\t_dust_t = 0.3\n"
         "\t\t\tFxLib.play(level, \"sprint_dust\", global_position - facing * 0.3, {\"color\": level.ground_at(global_position).get(\"dust\", FxK.DUST), \"quiet\": true})\n"
         "\tif speed > 3.9 and model.has_clip(\"run\"):\n"),
        ("\t\tFxLib.play(level, \"dread\", center(), {\"color\": aura_color})\n",
         "\t\tFxLib.play(level, \"dread\", center(), {\"color\": aura_color})\n"
         "\t\t# the thing that killed the last of you: for a moment your legs will not hold\n"
         "\t\tfor h in level.in_radius(level.heroes, global_position, 9.0):\n"
         "\t\t\th.add_status(\"fear\", 2.5, 0.0, self)\n"),
        ("\t\tadd_status(\"enrage\", 12.0, 0.0, self)\n",
         "\t\tadd_status(\"enrage\", 12.0, 0.0, self)\n"
         "\t\tif type_id == \"ascended\":\n"
         "\t\t\tFxLib.play(level, \"rift\", center() + Vector3(0, 0.6, 0), {\"quiet\": true})\n"),
        ("\tif is_boss:\n\t\t# what followed it loses heart\n",
         "\tif is_boss:\n"
         "\t\t# where it fell the ground mends whoever stands on it for a few seconds\n"
         "\t\tvar mend: float = 14.0\n"
         "\t\tif G.player != null and is_instance_valid(G.player):\n"
         "\t\t\tmend = maxf(14.0, G.player.max_hp * 0.07)\n"
         "\t\tlevel.add_zone(global_position, 3.2, 8.0, mend, \"heal\", Color(1.0, 0.9, 0.55), \"hero\", null)\n"
         "\t\t# what followed it loses heart\n"),
        ("\tvar drop := String(l.get(\"drop\", \"glob\"))\n",
         "\tvar drop := String(l.get(\"drop\", \"glob\"))\n"
         "\tif drop == \"meteor\":\n"
         "\t\tSfx.play_at(\"fire_whoosh\", spot, -9.0, 0.7)      # the rush of it coming down\n"),
    ],
    # ------------------------------------------------------------------------------------------ main and screens
    "src/core/Main.gd": [
        ("func descend() -> void:\n\tif _busy:\n\t\treturn\n\tSfx.play(\"rootway\", 0.0)\n",
         "func descend() -> void:\n\tif _busy:\n\t\treturn\n\tSfx.play(\"rootway\", 0.0)\n"
         "\tif hero != null and is_instance_valid(hero) and level != null and is_instance_valid(level):\n"
         "\t\tFxLib.play(level, \"portal\", hero.global_position, {\"color\": Color(1.0, 0.8, 0.5), \"quiet\": true})\n"),
        ("func _begin_dive() -> void:\n\tdiving = true\n",
         "func _begin_dive() -> void:\n"
         "\tif hero != null and is_instance_valid(hero) and level != null and is_instance_valid(level):\n"
         "\t\tFxLib.play(level, \"rift\", hero.center())\n"
         "\tdiving = true\n"),
        ("func stars_changed() -> void:\n",
         "func stars_changed() -> void:\n"
         "\tif level is Hub:\n"
         "\t\tFxLib.play(level, \"star_bought\", (level as Hub).orrery_pos + Vector3(0, 2.6, 0), {\"quiet\": true})\n"),
    ],
    "src/ui/Screens.gd": [
        ("\t\t\t\tSfx.play(\"deposit\", -1.0)\n",
         "\t\t\t\tSfx.play(\"deposit\", -1.0)\n\t\t\t\tFxLib.play(dungeon, \"well_pulse\", dungeon.rooms[dungeon.well_room][\"center\"] + Vector3(0, 0.4, 0), {\"quiet\": true})\n"),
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
