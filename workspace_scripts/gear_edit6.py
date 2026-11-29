#!/usr/bin/env python3
"""Two small changes to the game's scripts, applied together (run only while no Godot is running):

1. Fire that stands alone ("fire" particle mode): added to what is behind it like other fire, but in a deeper
   colour, so that over a lit floor it sums to orange instead of cream.
2. Armour meshes made from a piece's mesh (a twin's mirror image, a part of a cut piece) are kept under a name
   that does not change when the models are dropped and loaded again between places, so they are made once.
"""
import sys

ROOT = "/home/claude/ashroot/src/"
done = []


def edit(rel, old, new, count=1):
    path = ROOT + rel
    text = open(path, encoding="utf-8").read()
    if text.count(old) != count:
        sys.exit(f"{rel}: expected {count} of {old[:70]!r}, found {text.count(old)}")
    open(path, "w", encoding="utf-8").write(text.replace(old, new))
    done.append(rel)


# --- 1. fire -------------------------------------------------------------------------------------------------------
edit("fx/FxParts.gd",
     '	if mode == "add" or mode == "glow":\n		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD',
     '	if mode == "add" or mode == "glow" or mode == "fire":\n		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD')
edit("fx/FxParts.gd",
     '	# "fire" is a flame that stands alone (a tongue on burning ground, one of a ring): added to a lit floor a\n'
     '	# lone sprite goes pale, so it is laid over what is behind it instead, in its own colour and barely past white\n'
     '	# (pushed further, the tone mapping and the bloom turn orange to cream).\n',
     '	# "fire" is a flame that stands alone (a tongue on burning ground, one of a ring). Added to a lit floor a\n'
     '	# lone orange sprite sums to cream, and laid over the floor without adding it is a dull tan. So it is added\n'
     '	# like the others but in a deeper, redder colour than it was asked for: the floor supplies the yellow.\n')
edit("fx/FxParts.gd",
     '	var c1 := col(s, "color", Color(1, 1, 1))\n	var c2 := col(s, "color2", Color(c1.r, c1.g, c1.b, 0.0))\n',
     '	var c1 := col(s, "color", Color(1, 1, 1))\n	var c2 := col(s, "color2", Color(c1.r, c1.g, c1.b, 0.0))\n'
     '	if mode == "fire":\n'
     '		c1 = Color(c1.r, c1.g * 0.6, c1.b * 0.4, c1.a)\n'
     '		c2 = Color(c2.r, c2.g * 0.6, c2.b * 0.4, c2.a)\n')
edit("fx/FxParts.gd",
     '## Material for particle quads. `mode`: "add" glows, "glow" is dense fire (see puff), "fire" is a flame\n'
     '## standing alone, "mix" is smoke and dust, "lit" takes light (chips, splinters). `stretch` turns\n'
     '## billboarding off for velocity-aligned streaks.',
     '## Material for particle quads. `mode`: "add" glows, "glow" is dense fire and "fire" a flame standing alone\n'
     '## (see puff), "mix" is smoke and dust, "lit" takes light (chips, splinters). `stretch` turns billboarding\n'
     '## off for velocity-aligned streaks.')
edit("fx/FxK.gd", '"mode": "fire", "energy": 1.05', '"mode": "fire", "energy": 0.95')
edit("fx/defs/FxMagic.gd", '"mode": "fire", "energy": 1.05', '"mode": "fire", "energy": 0.95')

# --- 2. armour meshes made once -----------------------------------------------------------------------------------------
edit("actors/GearRig.gd",
     'static func cut_mesh(src: Mesh, local: Transform3D, cut: Dictionary) -> Mesh:\n'
     '	var axis := clampi(int(cut.get("axis", 1)), 0, 2)\n'
     '	var at := float(cut.get("at", 0.0))\n'
     '	var above := String(cut.get("keep", "above")) == "above"\n'
     '	var key := "cut|%d|%d|%.4f|%s" % [src.get_instance_id(), axis, at, above]\n',
     'static func cut_mesh(src: Mesh, local: Transform3D, cut: Dictionary, tag: String = "") -> Mesh:\n'
     '	var axis := clampi(int(cut.get("axis", 1)), 0, 2)\n'
     '	var at := float(cut.get("at", 0.0))\n'
     '	var above := String(cut.get("keep", "above")) == "above"\n'
     '	var key := "cut|%s|%d|%.4f|%s" % [tag if tag != "" else str(src.get_instance_id()), axis, at, above]\n')
edit("actors/GearRig.gd",
     'static func mirror_mesh(src: Mesh, local: Transform3D) -> Mesh:\n'
     '	var key := "mirror|%d" % src.get_instance_id()\n',
     'static func mirror_mesh(src: Mesh, local: Transform3D, tag: String = "") -> Mesh:\n'
     '	var key := "mirror|%s" % (tag if tag != "" else str(src.get_instance_id()))\n')
edit("actors/GearRig.gd",
     '		var local := _local_of(inst, mi)\n'
     '		if not cut.is_empty():\n'
     '			var part := cut_mesh(mi.mesh, local, cut)\n',
     '		var local := _local_of(inst, mi)\n'
     '		# what is made from this mesh is kept under the piece\'s name, not the mesh\'s own identity: between places\n'
     '		# the models are dropped and loaded again, and a twin or a part must not be made (and kept) once more\n'
     '		var tag := "%s#%d" % [asset, found.size()]\n'
     '		if not cut.is_empty():\n'
     '			tag += "|%d|%.4f|%s" % [int(cut.get("axis", 1)), float(cut.get("at", 0.0)), String(cut.get("keep", "above"))]\n'
     '			var part := cut_mesh(mi.mesh, local, cut, tag)\n')
edit("actors/GearRig.gd",
     '			var image := mirror_mesh(mi.mesh, local)\n',
     '			var image := mirror_mesh(mi.mesh, local, tag)\n')

# --- the test: a twin is made once ---------------------------------------------------------------------------------------
edit("core/GearRules.gd",
     '	twin_ok = twin_ok and twins == 2\n',
     '	twin_ok = twin_ok and twins == 2\n'
     '	# made once: between places the models are dropped and loaded again; the twin worn afterwards is the mesh made before\n'
     '	var twin_before: Mesh = (gr._parts["shoulders"][1]["meshes"][0] as MeshInstance3D).mesh\n'
     '	gr.clear()\n'
     '	await bot._frames(3)\n'
     '	Assets.clear_cache()\n'
     '	gr.refresh()\n'
     '	gr._carry_blade()\n'
     '	await bot._frames(2)\n'
     '	var once_ok: bool = gr.count_drawn() == pieces and (gr._parts["shoulders"][1]["meshes"][0] as MeshInstance3D).mesh == twin_before\n')
edit("core/GearRules.gd",
     '	_ok(bot, "rig", worn_ok and model_ok and twin_ok and cut_ok and follows and forms_ok and hud_ok and icon_ok,\n',
     '	_ok(bot, "rig", worn_ok and model_ok and twin_ok and once_ok and cut_ok and follows and forms_ok and hud_ok and icon_ok,\n')
edit("core/GearRules.gd",
     'the %d twins are mirror-image meshes on right-handed placements (%s), the %d parts',
     'the %d twins are mirror-image meshes on right-handed placements (%s) and are made once (%s), the %d parts')
edit("core/GearRules.gd",
     'models, model_ok, twins, twin_ok, cuts, cut_ok,',
     'models, model_ok, twins, twin_ok, once_ok, cuts, cut_ok,')
print("edited:", ", ".join(sorted(set(done))))
