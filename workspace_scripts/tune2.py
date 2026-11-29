#!/usr/bin/env python3
"""Second tuning round after the re-rendered stills: fire kept its shape but washed out to cream where sprites
overlapped (additive + ACES), soft sprites close to the camera filled the view, a body frozen the instant it
appeared stood in its bind pose. Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/FxParts.gd": [
        # a third blend: alpha-blended but brighter than white. Overlapping sprites do not add up, so fire stays orange.
        ("\tp.material_override = pmat(String(s.get(\"tex\", \"p_dot\")), mode, f(s, \"energy\", 2.0) if mode == \"add\" else 1.0, stretch)\n",
         "\t# \"glow\" is alpha-blended yet brighter than white: it blooms, but where sprites overlap they do not\n"
         "\t# add up to white (which is what additive fire does under this tone mapper)\n"
         "\tvar bright: bool = mode == \"add\" or mode == \"glow\"\n"
         "\tp.material_override = pmat(String(s.get(\"tex\", \"p_dot\")), mode, f(s, \"energy\", 2.0) if bright else 1.0, stretch)\n"),
        ("\tif mode != \"add\":\n\t\t# smoke and dust fade in as well as out\n",
         "\tif not bright:\n\t\t# smoke and dust fade in as well as out\n"),
        ("\tif not stretch:\n\t\tm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES\n\t\tm.billboard_keep_scale = true\n\t_mats[key] = m\n",
         "\tif not stretch:\n\t\tm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES\n\t\tm.billboard_keep_scale = true\n"
         "\t# The camera rides close behind the hero. A soft sprite a step from the lens would fill the\n"
         "\t# view, so every particle thins out inside 2.4 m of the camera and is gone inside 0.8 m.\n"
         "\tm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA\n"
         "\tm.distance_fade_min_distance = 0.8\n"
         "\tm.distance_fade_max_distance = 2.4\n"
         "\t_mats[key] = m\n"),
        ("\tif tex_name == \"p_flare\" or tex_name == \"p_ring\":\n\t\treturn 1.0\n\treturn 2.0\n",
         "\tif tex_name == \"p_flare\" or tex_name == \"p_ring\":\n\t\treturn 1.0\n\tif tex_name == \"p_glow\":\n\t\treturn 1.3\n\treturn 2.0\n"),
        ("\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"energy\": 1.25, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})",
         "\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"mode\": \"glow\", \"energy\": 1.8, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})"),
    ],
    "src/fx/FxK.gd": [
        ("\"grav\": 2.5, \"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"energy\": 1.15, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}",
         "\"grav\": 2.5, \"spread\": 25.0, \"shape\": \"sphere\", \"radius\": radius, \"mode\": \"glow\", \"energy\": 1.8, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}"),
        ("\"grav\": 1.0, \"energy\": 1.5, \"curve\": \"grow\", \"spin\": 90.0,", "\"grav\": 1.0, \"mode\": \"glow\", \"energy\": 2.0, \"curve\": \"grow\", \"spin\": 90.0,"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("{\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"energy\": 1.1}),", "{\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"mode\": \"glow\", \"energy\": 1.8}),"),
        ("\t\tFxK.ring(FxK.FIRE, 3.4, 0.5), FxK.flash(FxK.FIRE, 1.3, 7.0, 0.6), FxK.sound(\"fire_whoosh\", -9.0, 0.08, 1.1)])\n",
         "\t\tFxK.flash(FxK.FIRE, 1.3, 7.0, 0.6), FxK.sound(\"fire_whoosh\", -9.0, 0.08, 1.1)])\n"),
    ],
    "src/actors/Actor.gd": [
        ("\t\tif on:\n\t\t\tmodel.anim.pause()\n",
         "\t\tif on:\n\t\t\tmodel.anim.advance(0.0)       # held in the pose of its clip, never in the bind pose it was built in\n\t\t\tmodel.anim.pause()\n"),
    ],
    "src/core/FxShots.gd": [
        ("\tfor off in [Vector3(-2, 0, 0.5), Vector3(2, 0, 0.5), Vector3(0, 0, -0.5), Vector3(-1, 0, 5), Vector3(1.5, 0, 5.5)]:\n",
         "\tfor off in [Vector3(-2.2, 0, 0.5), Vector3(2.2, 0, 0.5), Vector3(0, 0, -0.5), Vector3(-1.2, 0, 1.2), Vector3(1.6, 0, 1.0)]:\n"),
        ("Vector3(-5.0 + i * 2.0, 0, -1.5 + (0.6 if i % 2 == 0 else 0.0)))",
         "Vector3(-4.0 + i * 1.6, 0, -1.5 + (0.6 if i % 2 == 0 else 0.0)))"),
        ("Status.DEFS[id][\"color\"], 34, 0.0, 3.0)", "Status.DEFS[id][\"color\"], 34, 0.0, 1.6)"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:90]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
