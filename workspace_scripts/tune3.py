#!/usr/bin/env python3
"""tune3.py : what the third round of stills asked for. Each replacement must match exactly once.

  * rings, shells and pillars thin out close to the camera (a ring round the hero filled the view)
  * fire is additive again, but dim and deep enough that overlap climbs through orange to yellow
  * effects that play on the hero are gentler; shots glow less; "GUARD BROKEN" sits lower
  * the Lab counts a play before it shows the count; "Needs:" reads properly with only systems
"""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/FxParts.gd": [
        # shell: near-camera fade
        ("uniform float cells = 0.0;\nuniform float hit = 0.0;\nvoid fragment() {\n\tfloat f = pow(1.0 - abs(dot(NORMAL, VIEW)), power);\n",
         "uniform float cells = 0.0;\nuniform float hit = 0.0;\nuniform float near0 = 1.3;\nuniform float near1 = 3.2;\nvoid fragment() {\n\tfloat f = pow(1.0 - abs(dot(NORMAL, VIEW)), power);\n"),
        ("\tfloat a = clamp(f + pat * (0.25 + f) + hit * 0.6, 0.0, 1.0) * fade;\n",
         "\t// the camera rides close behind the hero: the half of a shell that is nearly on the lens is let go\n"
         "\tfloat a = clamp(f + pat * (0.25 + f) + hit * 0.6, 0.0, 1.0) * fade * smoothstep(near0, near1, length(VERTEX));\n"),
        # pillar: near-camera fade
        ("\tfloat a = clamp(body * (0.55 + rim) * smoothstep(0.0, 0.2, UV.y) * fade, 0.0, 1.0);\n",
         "\tfloat a = clamp(body * (0.55 + rim) * smoothstep(0.0, 0.2, UV.y) * fade, 0.0, 1.0) * smoothstep(1.6, 4.2, length(VERTEX));\n"),
        # fire: additive, dim and deep
        ("\tif mode == \"add\":\n\t\tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD\n",
         "\tif mode == \"add\" or mode == \"glow\":\n\t\tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD\n"),
        ("\t# \"glow\" is alpha-blended yet brighter than white: it blooms, but where sprites overlap they do not\n"
         "\t# add up to white (which is what additive fire does under this tone mapper)\n",
         "\t# \"glow\" is fire: additive like \"add\", but written with a low energy and a deep colour, so that where\n"
         "\t# sprites overlap the sum climbs from red through orange to yellow instead of going straight to white\n"),
        ("\t\t\"color\": Color(color.r, color.g * 1.15, color.b + 0.15), \"color2\": Color(color.r, color.g * 0.4, 0.05, 0.0), \"grav\": 2.0,\n"
         "\t\t\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"mode\": \"glow\", \"energy\": 1.8, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})\n",
         "\t\t\"color\": Color(color.r, color.g * 0.72, color.b * 0.5), \"color2\": Color(color.r * 0.8, color.g * 0.25, color.b * 0.2, 0.0), \"grav\": 2.0,\n"
         "\t\t\"spread\": 14.0, \"shape\": \"sphere\", \"radius\": size * 0.25, \"mode\": \"glow\", \"energy\": 0.8, \"curve\": \"puff\", \"damp\": [0.0, 0.5], \"local\": true})\n"),
    ],
    "src/fx/Fx.gd": [
        ("static func particle_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:\n",
         "## The same glow, thinning out close to the camera: a ring on the ground round the player must not fill the view.\n"
         "static func glow_mat_near(color: Color, energy: float = 2.5, from: float = 1.0, to: float = 3.4) -> StandardMaterial3D:\n"
         "\tvar key := \"near_%s_%s_%s_%s\" % [color.to_html(), energy, from, to]\n"
         "\tif _mat_cache.has(key):\n"
         "\t\treturn _mat_cache[key]\n"
         "\tvar m: StandardMaterial3D = glow_mat(color, energy).duplicate()\n"
         "\tm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA\n"
         "\tm.distance_fade_min_distance = from\n"
         "\tm.distance_fade_max_distance = to\n"
         "\t_mat_cache[key] = m\n"
         "\treturn m\n"
         "\n\n"
         "static func particle_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:\n"),
        ("\ttorus.inner_radius = 0.86\n\ttorus.outer_radius = 1.0\n\ttorus.rings = 40\n\ttorus.ring_segments = 6\n\tmi.mesh = torus\n\tmi.material_override = glow_mat(color, 2.5)\n",
         "\ttorus.inner_radius = 0.91\n\ttorus.outer_radius = 1.0\n\ttorus.rings = 40\n\ttorus.ring_segments = 6\n\tmi.mesh = torus\n\tmi.material_override = glow_mat_near(color, 2.0)\n"),
    ],
    "src/fx/FxK.gd": [
        ("const FIRE := Color(1.0, 0.5, 0.12)\n", "const FIRE := Color(1.0, 0.42, 0.08)\n"),
        ("\"shape\": \"sphere\", \"radius\": radius, \"mode\": \"glow\", \"energy\": 1.8, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}\n",
         "\"shape\": \"sphere\", \"radius\": radius, \"mode\": \"glow\", \"energy\": 0.8, \"curve\": \"puff\", \"damp\": [0.0, 0.6], \"explode\": 0.7}\n"),
        ("\t\t\"grav\": 1.0, \"mode\": \"glow\", \"energy\": 2.0, \"curve\": \"grow\", \"spin\": 90.0,",
         "\t\t\"grav\": 1.0, \"mode\": \"glow\", \"energy\": 0.85, \"curve\": \"grow\", \"spin\": 90.0,"),
    ],
    "src/fx/defs/FxMagic.gd": [
        ("{\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"mode\": \"glow\", \"energy\": 1.8}),", "{\"inner\": 2.5, \"pull\": 0.0, \"swirl\": 16.0, \"mode\": \"glow\", \"energy\": 0.8}),"),
        ("\t\tFxK.pillar(Color(0.6, 1.0, 0.7), 0.6, 3.5, 0.7, 1.8), FxK.rise(Color(0.6, 1.0, 0.7), 14, 0.1, 1.0, 2.0, 0.5), FxK.ring(Color(0.6, 1.0, 0.7), 1.8, 0.3),\n",
         "\t\tFxK.pillar(Color(0.6, 1.0, 0.7), 0.4, 3.2, 0.7, 1.1), FxK.rise(Color(0.6, 1.0, 0.7), 14, 0.1, 1.0, 2.0, 0.5), FxK.ring(Color(0.6, 1.0, 0.7), 1.4, 0.3),\n"),
        ("\t\tFxK.pillar(FxK.HOT, 0.8, 8.0, 1.1, 3.2), FxK.ring(FxK.HOT, 4.0, 0.5),", "\t\tFxK.pillar(FxK.HOT, 0.7, 8.0, 1.1, 2.2), FxK.ring(FxK.HOT, 4.0, 0.5),"),
    ],
    "src/fx/defs/FxCombat.gd": [
        ("\t\tFxK.pillar(\"$\", 1.6, 14.0, 1.6, 3.5), FxK.shock(9.0, 0.7, 0.08), FxK.ring(\"$\", 8.0, 0.6), FxK.w(FxK.ring(\"$hot\", 12.0, 0.8), {\"delay\": 0.25}),\n",
         "\t\tFxK.pillar(\"$\", 1.6, 14.0, 1.6, 2.4), FxK.shock(9.0, 0.7, 0.08), FxK.ring(\"$\", 8.0, 0.6), FxK.w(FxK.ring(\"$hot\", 10.0, 0.8), {\"delay\": 0.25}),\n"),
    ],
    "src/fx/defs/FxWorld.gd": [
        ("\t\tFxK.ring(FxK.HOT, 3.4, 0.45), FxK.sparkles(FxK.HOT, 18, 0.22, 0.9, 1.0),", "\t\tFxK.ring(FxK.HOT, 2.6, 0.45), FxK.sparkles(FxK.HOT, 14, 0.18, 0.9, 1.0),"),
    ],
    "src/actors/Projectile.gd": [
        ("\t\t\t_visual.mesh = ball\n\t\t\t_visual.material_override = Fx.glow_mat(color, 3.0, false)\n",
         "\t\t\t_visual.mesh = ball\n\t\t\t_visual.material_override = Fx.glow_mat(color, 2.0, false)\n"),
        ("\t\t\t\"speed\": [0.1, 0.5], \"radius\": hit_radius * 0.3, \"energy\": 2.2, \"grav\": 0.3})\n",
         "\t\t\t\"speed\": [0.1, 0.5], \"radius\": hit_radius * 0.3, \"energy\": 1.5, \"grav\": 0.3})\n"),
        ("\tl.light_color = color\n\tl.light_energy = 1.3\n\tl.omni_range = 3.5\n", "\tl.light_color = color\n\tl.light_energy = 1.0\n\tl.omni_range = 3.5\n"),
    ],
    "src/actors/Enemy.gd": [
        ("\t\t\tFx.text(level.fx, center() + Vector3(0, 1.3, 0), \"GUARD BROKEN\", Color(1.0, 0.9, 0.6), 42, 1.2, 1.4)\n",
         "\t\t\tFx.text(level.fx, center() + Vector3(0, 0.35, 0), \"GUARD BROKEN\", Color(1.0, 0.9, 0.6), 38, 1.2, 1.4)\n"),
    ],
    "src/ui/FxLabPanel.gd": [
        ("\tplays += 1\n\t_loop_t = 0.0\n\treturn lab.play_fx(picked, 0.0, TINTS[tint_i][1])\n",
         "\tplays += 1\n\t_loop_t = 0.0\n\tvar played: bool = lab.play_fx(picked, 0.0, TINTS[tint_i][1])\n\t_sync()                         # the count on the panel includes this one\n\treturn played\n"),
    ],
    "src/fx/FxLib.gd": [
        ("\t\tneeds.append(\"%s %s\" % [k if k != \"systems\" else \"and\", \", \".join(names)])\n",
         "\t\tneeds.append(\"%s %s\" % [k if k != \"systems\" else (\"and\" if not needs.is_empty() else \"only\"), \", \".join(names)])\n"),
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
