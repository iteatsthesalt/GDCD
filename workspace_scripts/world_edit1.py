#!/usr/bin/env python3
"""World hooks for the effects pass: ambience, breakables in the decor, real flames, pit updrafts,
town fixtures and ground, and the mix (muffle / tension / menu blur). Each replacement must match once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/world/Level.gd": [
        ("## What is underfoot at a place:",
         "## What hangs in the air here (and the room's sound). Call once the place is built.\n"
         "func start_ambience() -> void:\n"
         "\tif ambience != null:\n"
         "\t\treturn\n"
         "\tambience = Ambience.new()\n"
         "\tadd_child(ambience)\n"
         "\tambience.setup(self)\n"
         "\n\n## What is underfoot at a place:"),
        ("\t\t\"root\":\n\t\t\treturn {\"sound\": \"soft\", \"dust\": Color(0.45, 0.4, 0.52, 0.34)}\n",
         "\t\t\"root\":\n\t\t\treturn {\"sound\": \"soft\", \"dust\": Color(0.45, 0.4, 0.52, 0.34), \"prints\": true, \"print_color\": Color(0.03, 0.02, 0.05, 0.6)}\n"),
    ],
    "src/world/Dungeon.gd": [
        ("\t_build_pits()\n\t_decorate()\n\t_fixtures()\n",
         "\t_build_pits()\n\t_decorate()\n\tstart_ambience()\n\t_fixtures()\n"),
        ("\t\t\tvar mist := Fx.emitter(glow_col, 10, 3.0, 0.35, 1.6, 1.4, 0.8)\n\t\t\tmist.position = Vector3(x0 + 2, -4.0, z0 + 2)\n\t\t\tadd_child(mist)\n",
         "\t\t\t# the breath of the pit: sparks lifting out of the dark\n"
         "\t\t\tvar mist := FxLib.emitter(\"amb_updraft\", {\"color\": glow_col})\n"
         "\t\t\tif mist != null:\n"
         "\t\t\t\tmist.position = Vector3(x0 + 2, -1.2, z0 + 2)\n"
         "\t\t\t\tadd_child(mist)\n"),
        ("func _block(pos: Vector3, r: float) -> void:",
         "## Something that can be smashed (see Breakable): a crate, a keg, an urn, glowing fungus, a bone pile.\n"
         "func breakable(kind: String, pos: Vector3, turn: float = 0.0) -> Breakable:\n"
         "\tvar b := Breakable.new().setup(self, kind, pos, turn)\n"
         "\tprops_root.add_child(b)\n"
         "\treturn b\n"
         "\n\n## A few of them together against a wall: a stack of crates with a keg among them, a row of urns.\n"
         "func _stack(rid: int, kinds: Array, r: float) -> void:\n"
         "\tvar p = _wall_spot(rid, r)\n"
         "\tif p == null:\n"
         "\t\treturn\n"
         "\tbreakable(String(kinds[0]), p, rng.randf() * TAU)\n"
         "\t_take(p, r + 0.5)\n"
         "\tfor i in range(1, kinds.size()):\n"
         "\t\tvar a := rng.randf() * TAU\n"
         "\t\tvar q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.0, 1.5)\n"
         "\t\tif _free(q, 0.55) and not is_pit(q):\n"
         "\t\t\tbreakable(String(kinds[i]), q, rng.randf() * TAU)\n"
         "\t\t\t_take(q, 0.9)\n"
         "\n\nfunc _block(pos: Vector3, r: float) -> void:"),
        # mines: glowcaps can be broken, kegs stand in the open, crates and kegs replace the static barrels
        ("\t\t\tvar n := place(\"cave_mushrooms_teal\", p, rng.randf_range(1.2, 2.1), \"h\", rng.randf() * TAU, 0.6)\n"
         "\t\t\t_lit(n, Color(0.2, 0.95, 0.85), 1.6, 6.0, 1.2)\n\t\t\t_take(p, 1.1)\n",
         "\t\t\tif rng.randf() < 0.5:\n"
         "\t\t\t\tbreakable(\"shroom_teal\", p, rng.randf() * TAU)\n"
         "\t\t\telse:\n"
         "\t\t\t\tvar n := place(\"cave_mushrooms_teal\", p, rng.randf_range(1.2, 2.1), \"h\", rng.randf() * TAU, 0.6)\n"
         "\t\t\t\t_lit(n, Color(0.2, 0.95, 0.85), 1.6, 6.0, 1.2)\n"
         "\t\t\t_take(p, 1.1)\n"),
        ("\t\tvar p = _room_spot(rid, 2.0, 1.2)\n\t\tif p != null:\n\t\t\tplace(\"cave_rubble\", p, rng.randf_range(1.6, 2.6), \"w\", rng.randf() * TAU)\n\t\t\t_take(p, 1.0)\n"
         "\telif roll < 0.9:\n\t\tvar p = _wall_spot(rid, 1.1)\n",
         "\t\tvar p = _room_spot(rid, 2.0, 1.2)\n\t\tif p != null:\n"
         "\t\t\tif rng.randf() < 0.3:\n"
         "\t\t\t\tbreakable(\"keg\", p, rng.randf() * TAU)     # a keg out in the open: lure something next to it\n"
         "\t\t\telse:\n"
         "\t\t\t\tplace(\"cave_rubble\", p, rng.randf_range(1.6, 2.6), \"w\", rng.randf() * TAU)\n"
         "\t\t\t_take(p, 1.0)\n"
         "\telif roll < 0.87:\n\t\tvar p = _wall_spot(rid, 1.1)\n"),
        ("\telse:\n\t\tvar p = _wall_spot(rid, 0.9)\n\t\tif p != null:\n\t\t\tplace(\"town_barrels\", p, 1.7, \"h\", rng.randf() * TAU, 0.9)\n\t\t\t_take(p, 1.4)\n",
         "\telse:\n\t\t_stack(rid, [[\"crate\", \"crate\", \"keg\"], [\"crate\", \"keg\"], [\"crate\", \"crate\"], [\"keg\", \"keg\"]][rng.randi_range(0, 3)], 0.7)\n"),
        # catacombs: a real flame on every brazier, bone piles that may stand up, urns, bloodcaps
        ("\t\t\tvar flame := Fx.emitter(Color(1.0, 0.6, 0.2), 16, 0.6, 0.3, 0.2, 1.4, 2.6)\n\t\t\tflame.position.y = 2.1\n\t\t\tn.add_child(flame)\n",
         "\t\t\tvar flame := FxParts.flame(0.55, Color(1.0, 0.6, 0.2), false, true)\n"
         "\t\t\tflame.position.y = 2.05\n"
         "\t\t\tn.add_child(flame)\n"
         "\t\t\tn.add_child(Sfx.loop_at(\"amb_fire\", -15.0, 9.0))\n"),
        ("\t\tvar p = _room_spot(rid, 1.6, 1.2)\n\t\tif p != null:\n\t\t\tplace(\"cata_bones\", p, rng.randf_range(1.3, 2.3), \"w\", rng.randf() * TAU)\n\t\t\t_take(p, 1.0)\n",
         "\t\tvar p = _room_spot(rid, 1.6, 1.2)\n\t\tif p != null:\n"
         "\t\t\tif rng.randf() < 0.55:\n"
         "\t\t\t\tbreakable(\"bones\", p, rng.randf() * TAU)\n"
         "\t\t\telse:\n"
         "\t\t\t\tplace(\"cata_bones\", p, rng.randf_range(1.3, 2.3), \"w\", rng.randf() * TAU)\n"
         "\t\t\t_take(p, 1.0)\n"),
        ("\t\t\tvar n := place(\"cave_mushrooms_crimson\", p, rng.randf_range(1.2, 2.0), \"h\", rng.randf() * TAU, 0.6)\n"
         "\t\t\t_lit(n, Color(1.0, 0.25, 0.25), 1.4, 5.5, 1.2)\n\t\t\t_take(p, 1.1)\n",
         "\t\t\tbreakable(\"shroom_crimson\", p, rng.randf() * TAU)\n\t\t\t_take(p, 1.1)\n"),
        ("\telse:\n\t\tvar p = _wall_spot(rid, 0.8)\n\t\tif p != null:\n\t\t\tplace(\"cave_stalagmites\", p, rng.randf_range(1.8, 2.6), \"h\", rng.randf() * TAU, 0.8)\n\t\t\t_take(p, 1.2)\n\n\nfunc _decor_root",
         "\telse:\n\t\t_stack(rid, [[\"urn\", \"urn\", \"urn\"], [\"urn\", \"urn\"], [\"urn\", \"crate\"]][rng.randi_range(0, 2)], 0.5)\n\n\nfunc _decor_root"),
        # the Root: its fungus bursts
        ("\t\t\tvar id: String = [\"cave_mushrooms_teal\", \"cave_mushrooms_crimson\"][rng.randi_range(0, 1)]\n"
         "\t\t\tvar n := place(id, p, rng.randf_range(1.3, 2.3), \"h\", rng.randf() * TAU, 0.6)\n"
         "\t\t\t_lit(n, Color(0.2, 0.95, 0.85) if id.ends_with(\"teal\") else Color(1.0, 0.3, 0.4), 1.5, 6.0, 1.3)\n\t\t\t_take(p, 1.1)\n",
         "\t\t\tbreakable([\"shroom_teal\", \"shroom_crimson\"][rng.randi_range(0, 1)], p, rng.randf() * TAU)\n\t\t\t_take(p, 1.1)\n"),
    ],
    "src/world/Hub.gd": [
        ("\tsetup_environment(\"town\")\n\t_night_sky()\n",
         "\tsetup_environment(\"town\")\n\t_night_sky()\n\tstart_ambience()\n"),
        ("\tvar ha := put(\"town_house_a\", Vector3(-12, 0, -19.5), 10.5, \"h\", 0.0)\n",
         "\tvar ha := put(\"town_house_a\", Vector3(-12, 0, -19.5), 10.5, \"h\", 0.0)\n"
         "\tambience.attach(ha, \"amb_chimney\", Vector3(1.2, 9.6, 0))\n"),
        ("\tvar hb := put(\"town_house_b\", Vector3(10.5, 0, -19.2), 13.0, \"x\", 0.0)\n",
         "\tvar hb := put(\"town_house_b\", Vector3(10.5, 0, -19.2), 13.0, \"x\", 0.0)\n"
         "\tambience.attach(hb, \"amb_chimney\", Vector3(-2.5, 7.4, 0))\n"),
        ("\t\t_lamp(tree, warm, 1.3 + tier * 0.3, 7.0, 3.2)\n",
         "\t\t_lamp(tree, warm, 1.3 + tier * 0.3, 7.0, 3.2)\n"
         "\t\tambience.attach(tree, \"amb_leaves\", Vector3(0, float(t[1]) * 0.6, 0))\n"),
        ("\t\t\tvar glow := Fx.emitter(G.C_EMBER_HOT, 5, 1.4, 0.12, 0.15, 0.3, 2.4)\n\t\t\tglow.position = Vector3(0, 3.5, 0)\n\t\t\tlamp.add_child(glow)\n",
         "\t\t\tvar glow := FxParts.flame(0.2, warm, false, false)\n"
         "\t\t\tglow.position = Vector3(0, 3.45, 0)\n"
         "\t\t\tlamp.add_child(glow)\n"
         "\t\t\tambience.attach(lamp, \"amb_moths\", Vector3(0, 3.5, 0))\n"),
        ("\tvar mist := Fx.emitter(Color(0.3, 0.9, 1.0), 40, 3.0, 0.4, 4.0, 2.2, 1.2)\n\tmist.position = HOLE + Vector3(0, -1.0, 0)\n\tadd_child(mist)\n",
         "\tvar mist := Fx.emitter(Color(0.3, 0.9, 1.0), 40, 3.0, 0.4, 4.0, 2.2, 1.2)\n\tmist.position = HOLE + Vector3(0, -1.0, 0)\n\tadd_child(mist)\n"
         "\tambience.attach(self, \"amb_updraft\", HOLE + Vector3(0, -0.5, 0), {\"color\": Color(0.3, 0.9, 1.0), \"n\": 30.0, \"box\": Vector3(4.0, 0.2, 4.0)})\n"),
        ("# --- ground and limits ---------------------------------------------------------------------------\n",
         "# --- ground and limits ---------------------------------------------------------------------------\n"
         "## Earth in the town takes footprints; rain turns it to splashing mud and snow lies on it.\n"
         "func ground_at(_pos: Vector3) -> Dictionary:\n"
         "\tif ambience != null and ambience.wet > 0.35:\n"
         "\t\treturn {\"sound\": \"wet\", \"dust\": Color(0.55, 0.62, 0.7, 0.2), \"splash\": true, \"prints\": true, \"print_color\": Color(0.02, 0.03, 0.05, 0.55)}\n"
         "\tif cold:\n"
         "\t\treturn {\"sound\": \"soft\", \"dust\": Color(0.9, 0.93, 1.0, 0.4), \"prints\": true, \"print_color\": Color(0.5, 0.56, 0.68, 0.5)}\n"
         "\treturn {\"sound\": \"dirt\", \"dust\": Color(0.5, 0.45, 0.4, 0.36), \"prints\": true}\n"
         "\n\n"),
    ],
    "src/world/RigLab.gd": [
        ("\tbiome = \"mine\"\n\tdanger = false\n", "\tbiome = \"lab\"\n\tdanger = false\n"),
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
