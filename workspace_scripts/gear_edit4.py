#!/usr/bin/env python3
"""GearShots.gd: frame the stage stills with the lens (the stage camera stands well back), and light the
stage evenly so that steel has something to reflect."""
PATH = "/home/claude/ashroot/src/core/GearShots.gd"
src = open(PATH).read()

old = '''## The whole body in view.
static func _frame_body(stage: RigLab) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * 0.5 - 0.9, 0)
	stage.cam.zoom_target = clampf(h / 1.8, 0.75, 1.7) * 0.92
	stage.cam.snap()


## Close on a height band of the body (0 = feet, 1 = top of the head).
static func _frame_close(stage: RigLab, at: float, zoom: float) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * at - 0.9, 0)
	stage.cam.zoom_target = zoom
	stage.cam.snap()
'''
new = '''## The stage camera stands about nine metres back, so stills are framed with the lens.
## The whole body in view:
static func _frame_body(stage: RigLab) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * 0.5 - 0.9, 0)
	stage.cam.zoom_target = 1.0
	stage.cam.cam.fov = 15.0 * h / 1.8
	stage.cam.snap()


## Close on a height of the body (0 = feet, 1 = top of the head); `lens` is the field of view in degrees.
static func _frame_close(stage: RigLab, at: float, lens: float) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * at - 0.9, 0)
	stage.cam.zoom_target = 1.0
	stage.cam.cam.fov = lens
	stage.cam.snap()


## Even studio light: a grey room for the steel to reflect, and enough fill to read the dark sides.
static func _studio(stage: RigLab) -> void:
	var e: Environment = stage.env.environment
	e.background_color = Color(0.3, 0.31, 0.34)
	e.ambient_light_color = Color(0.8, 0.82, 0.88)
	e.ambient_light_energy = 1.5
	e.fog_density = 0.0
	stage.sun.light_energy = 1.5
	var ring := stage.get_node_or_null("Ring") as MeshInstance3D
	if ring:
		ring.visible = false
'''
assert src.count(old) == 1
src = src.replace(old, new)

old = '''	stage.spin = false
	stage.effects_on = []
	for b in G.BEING_ORDER:'''
new = '''	stage.spin = false
	stage.effects_on = []
	_studio(stage)
	for b in G.BEING_ORDER:'''
assert src.count(old) == 1
src = src.replace(old, new)

for a, b in (("_frame_close(stage, 0.84, 0.36)", "_frame_close(stage, 0.86, 6.6)"),
             ("_frame_close(stage, 0.3, 0.42)", "_frame_close(stage, 0.24, 6.4)"),
             ("_frame_close(stage, 0.62, 0.4)", "_frame_close(stage, 0.64, 7.5)")):
    assert src.count(a) == 1, a
    src = src.replace(a, b)
open(PATH, "w").write(src)
print("ok")
