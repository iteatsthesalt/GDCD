#!/usr/bin/env python3
"""Materials made for one dying body (dissolve, afterimage) outlive the meshes that show them by a few seconds."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/fx/FxParts.gd": [
        ("static var _marks: Array = []\n",
         "static var _marks: Array = []\n"
         "static var _kept: Array = []      # [resource, wall-clock msec until which it is held]\n"),
        ("# --- shared resources -----------------------------------------------------------------------------\n",
         "## Holds a resource a few seconds longer than the node that shows it. A material made for one\n"
         "## dying body and freed in the same breath as its last mesh leaves the renderer holding a dead\n"
         "## reference for a moment (it complains: \"material is null\"); letting it outlive the mesh avoids that.\n"
         "static func keep(res: Resource, seconds: float) -> void:\n"
         "\tvar now := Time.get_ticks_msec()\n"
         "\t_kept = _kept.filter(func(k): return int(k[1]) > now)\n"
         "\t_kept.append([res, now + int(seconds * 1000.0)])\n"
         "\n\n# --- shared resources -----------------------------------------------------------------------------\n"),
        ("\tvar m := ShaderMaterial.new()\n\tm.shader = shader(\"ghost\", GHOST_SHADER)\n\tm.set_shader_parameter(\"tint\", color)\n",
         "\tvar m := ShaderMaterial.new()\n\tm.shader = shader(\"ghost\", GHOST_SHADER)\n\tm.set_shader_parameter(\"tint\", color)\n\tkeep(m, time + 4.0)\n"),
    ],
    "src/actors/CharModel.gd": [
        ("\t\t\tm.set_surface_override_material(i, sm)\n\t\t\tmats.append(sm)\n",
         "\t\t\tm.set_surface_override_material(i, sm)\n\t\t\tmats.append(sm)\n\t\t\tFxParts.keep(sm, time + 5.0)\n"),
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
