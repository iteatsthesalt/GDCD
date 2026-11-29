class_name RigFx
extends Node3D
## Lumen Rig, in engine. The ten bone-driven effects, five bone chains and five emitter presets
## of the Lumen Rig studio, running in 3D on the real Mixamo-named Meshy skeletons.
## Stack order is the same idea as "Armature first, Geometry Nodes after": every effect reads the
## posed skeleton each frame, never the rest pose.

const EFFECTS := ["aura", "trail", "sparks", "circuit", "frost", "flame", "halo", "dissolve", "wisps", "electric"]
const LABELS := {
	"aura": ["Aura", "Shell around the skinned mesh"],
	"trail": ["Trails", "Age fade from the emitter bones"],
	"sparks": ["Sparks", "Short-lived instances"],
	"circuit": ["Circuit", "Dashed paths along the chains"],
	"frost": ["Frost", "Slow crystals drifting out"],
	"flame": ["Flame", "Tongues rising off the body"],
	"halo": ["Halo", "Ring locked to the head bone"],
	"dissolve": ["Dissolve", "Points lifting off the rig"],
	"wisps": ["Wisps", "Arcs behind the shoulders"],
	"electric": ["Electric", "Jagged arcs between joints"],
}
# mixamorig:* names (Godot imports the colon as an underscore; CharModel resolves either)
const CHAINS := [
	["Hips", "Spine", "Spine2", "Neck", "Head"],
	["Spine2", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"],
	["Spine2", "RightShoulder", "RightArm", "RightForeArm", "RightHand"],
	["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot"],
	["Hips", "RightUpLeg", "RightLeg", "RightFoot"],
]
const FOCUS := {
	"full": ["LeftHand", "RightHand", "LeftFoot", "RightFoot", "Spine2", "Head"],
	"hands": ["LeftHand", "RightHand"],
	"feet": ["LeftFoot", "RightFoot"],
	"head": ["Head"],
	"spine": ["Spine", "Spine2"],
}
const FOCUS_ORDER := ["full", "hands", "feet", "head", "spine"]
# where a joint sits on a body that has no skeleton: [height fraction, sideways fraction]
const FALLBACK := {
	"Hips": [0.5, 0.0], "Spine": [0.58, 0.0], "Spine2": [0.7, 0.0], "Neck": [0.84, 0.0], "Head": [0.9, 0.0],
	"LeftShoulder": [0.78, -0.08], "LeftArm": [0.78, -0.2], "LeftForeArm": [0.62, -0.26], "LeftHand": [0.46, -0.3],
	"RightShoulder": [0.78, 0.08], "RightArm": [0.78, 0.2], "RightForeArm": [0.62, 0.26], "RightHand": [0.46, 0.3],
	"LeftUpLeg": [0.48, -0.1], "LeftLeg": [0.26, -0.11], "LeftFoot": [0.04, -0.12],
	"RightUpLeg": [0.48, 0.1], "RightLeg": [0.26, 0.11], "RightFoot": [0.04, 0.12],
}

var model: CharModel
var color := Color(1.0, 0.55, 0.15)
var color2 := Color(0.82, 0.93, 1.0)      # frost crystals and electric arcs
var focus := "full"
var size := 1.0
var density := 80.0                        # 12..220, as in the studio
var noise_amt := 0.45
var base_aura := 0.0
var active: Dictionary = {}
var _nodes: Dictionary = {}
var _follow: Array = []                    # [node, bone name]
var _im := ImmediateMesh.new()
var _lines: MeshInstance3D
var _t := 0.0
var _dissolve: CPUParticles3D
var _halo: MeshInstance3D
var _glow: MeshInstance3D


func setup(m: CharModel, col: Color, emit_from: String = "full") -> RigFx:
	model = m
	color = col
	focus = emit_from if FOCUS.has(emit_from) else "full"
	return self


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_lines = MeshInstance3D.new()
	_lines.mesh = _im
	_lines.material_override = Fx.glow_mat(Color(1, 1, 1, 1), 1.9)
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.extra_cull_margin = 1000.0
	add_child(_lines)


func h() -> float:
	return model.height if model else 1.8


## World position of a Mixamo joint on the posed skeleton.
func joint(bone: String) -> Vector3:
	if model == null or not is_instance_valid(model):
		return global_position
	if model.bone_index(bone) != -1:
		return model.bone_pos(bone)
	var f: Array = FALLBACK.get(bone, [0.6, 0.0])
	var b := model.global_transform.basis
	return model.global_position + Vector3(0, h() * float(f[0]), 0) + b.x.normalized() * h() * float(f[1])


func has(id: String) -> bool:
	return active.get(id, false)


func set_effect(id: String, on: bool) -> void:
	if not EFFECTS.has(id) or has(id) == on:
		return
	active[id] = on
	if on:
		_build(id)
	else:
		_drop(id)


func set_effects(ids: Array) -> void:
	for id in EFFECTS:
		set_effect(id, ids.has(id))


func toggle(id: String) -> bool:
	set_effect(id, not has(id))
	return has(id)


func clear() -> void:
	set_effects([])


## Rebuild after changing color, focus, size or density.
func refresh() -> void:
	var on: Array = []
	for id in EFFECTS:
		if has(id):
			on.append(id)
			_drop(id)
			active[id] = false
	for id in on:
		set_effect(id, true)


func emit_bones() -> Array:
	return FOCUS.get(focus, FOCUS["full"])


func _count() -> int:
	return int(clamp(round(density / 12.0), 1, 18))


func _track(id: String, n: Node, bone: String = "") -> void:
	add_child(n)
	if not _nodes.has(id):
		_nodes[id] = []
	_nodes[id].append(n)
	if bone != "":
		_follow.append([n, bone])


func _drop(id: String) -> void:
	for n in _nodes.get(id, []):
		_follow = _follow.filter(func(f): return f[0] != n)
		if is_instance_valid(n):
			n.queue_free()
	_nodes.erase(id)
	match id:
		"aura":
			if model and is_instance_valid(model):
				model.set_aura(color, base_aura)
			_glow = null
		"halo":
			_halo = null
		"dissolve":
			_dissolve = null


func _build(id: String) -> void:
	match id:
		"aura":
			if model:
				model.set_aura(color, 0.5 * size, 0.25)
			_glow = MeshInstance3D.new()
			_glow.mesh = Fx.quad()
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.albedo_texture = Fx.soft_dot()
			gm.albedo_color = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 0.14)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			gm.disable_receive_shadows = true
			gm.no_depth_test = false
			_glow.material_override = gm
			_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_glow.scale = Vector3.ONE * h() * 1.3 * size
			_track(id, _glow, "Spine2")
		"trail":
			for b in emit_bones():
				var tr := Trail.new()
				tr.color = color
				tr.lifetime = 0.42
				tr.emitting = true
				tr.source = _trail_points.bind(b)
				_track(id, tr)
		"sparks":
			for b in emit_bones():
				var p := Fx.emitter(color.lightened(0.25), _count(), 0.6, 0.07 * size * h() / 1.8, 0.05, 0.0, 2.0)
				p.direction = Vector3.UP
				p.spread = 120.0
				p.initial_velocity_min = 0.8
				p.initial_velocity_max = 2.6
				p.gravity = Vector3(0, -5.0, 0)
				p.randomness = 1.0
				_track(id, p, b)
		"frost":
			for b in emit_bones():
				var p := Fx.emitter(color2, _count(), 2.2, 0.1 * size * h() / 1.8, (0.1 + noise_amt * 0.25) * h() / 1.8, 0.0, 1.6)
				p.spread = 180.0
				p.initial_velocity_min = 0.08
				p.initial_velocity_max = 0.4
				p.gravity = Vector3(0, -0.12, 0)
				_track(id, p, b)
		"flame":
			for b in emit_bones():
				var p := Fx.emitter(Color(1, 1, 1), _count() * 2, 0.55, 0.2 * size * h() / 1.8, 0.07 * h() / 1.8, 1.6 * size, 1.2)
				p.spread = 14.0
				p.gravity = Vector3(0, 2.2, 0)
				var g := Gradient.new()
				g.set_color(0, Color(1.0, 0.95, 0.7, 0.0))
				g.add_point(0.15, Color(color.lightened(0.45), 0.9))
				g.add_point(0.55, Color(color, 0.7))
				g.set_color(g.get_point_count() - 1, Color(color.darkened(0.6), 0.0))
				p.color_ramp = g
				_track(id, p, b)
		"halo":
			_halo = MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.145
			torus.outer_radius = 0.165
			torus.rings = 48
			torus.ring_segments = 8
			_halo.mesh = torus
			_halo.material_override = Fx.glow_mat(color.lightened(0.2), 2.0)
			_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_track(id, _halo)
		"dissolve":
			_dissolve = Fx.emitter(color, int(clamp(density * 0.6, 8, 140)), 1.4, 0.08 * size * h() / 1.8, 0.02, 0.0, 1.6)
			_dissolve.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
			_dissolve.direction = Vector3.UP
			_dissolve.spread = 25.0
			_dissolve.initial_velocity_min = 0.25
			_dissolve.initial_velocity_max = 0.8
			_dissolve.gravity = Vector3(0, 0.5, 0)
			_track(id, _dissolve)
	# circuit, wisps and electric are drawn into the shared mesh every frame


func _trail_points(bone: String) -> Array:
	var p := joint(bone)
	var out := Vector3.UP
	match bone:
		"LeftHand":
			out = p - joint("LeftForeArm")
		"RightHand":
			out = p - joint("RightForeArm")
		"LeftFoot", "RightFoot":
			out = Vector3.UP
		_:
			out = model.global_transform.basis.x if model else Vector3.RIGHT
	if out.length() < 0.001:
		out = Vector3.UP
	var w := 0.16 * h() / 1.8 * size
	out = out.normalized() * w
	if bone == "Head" or bone.begins_with("Spine"):
		return [p - out, p + out]
	return [p, p + out]


func _process(delta: float) -> void:
	_im.clear_surfaces()
	if model == null or not is_instance_valid(model) or not model.is_inside_tree():
		return
	_t += delta
	for f in _follow:
		if is_instance_valid(f[0]):
			f[0].global_position = joint(f[1])
	if _halo and is_instance_valid(_halo):
		var s := h() * size
		_halo.global_transform = Transform3D(Basis(Vector3(0, 0, 1), -0.15).scaled(Vector3.ONE * s), joint("Head") + Vector3(0, 0.2 * h(), 0))
	if _dissolve and is_instance_valid(_dissolve):
		var pts := PackedVector3Array()
		for i in 24:
			var chain: Array = CHAINS[i % CHAINS.size()]
			var k := randi() % (chain.size() - 1)
			pts.append(joint(chain[k]).lerp(joint(chain[k + 1]), randf()))
		_dissolve.emission_points = pts
	if not (has("circuit") or has("wisps") or has("electric")):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var drew := false
	if has("circuit"):
		drew = _draw_circuit(eye) or drew
	if has("wisps"):
		drew = _draw_wisps(eye) or drew
	if has("electric"):
		drew = _draw_electric(eye) or drew
	if not drew:
		# a surface must not be empty
		for i in 3:
			_im.surface_set_color(Color(0, 0, 0, 0))
			_im.surface_add_vertex(Vector3.ZERO)
	_im.surface_end()


func _seg(a: Vector3, b: Vector3, eye: Vector3, wa: float, wb: float, ca: Color, cb: Color) -> void:
	var dir := b - a
	if dir.length_squared() < 0.000001:
		return
	var side := dir.cross(eye - a).normalized()
	var a0 := a - side * wa
	var a1 := a + side * wa
	var b0 := b - side * wb
	var b1 := b + side * wb
	for v in [[a0, ca], [b0, cb], [a1, ca], [a1, ca], [b0, cb], [b1, cb]]:
		_im.surface_set_color(v[1])
		_im.surface_add_vertex(v[0])


func _draw_circuit(eye: Vector3) -> bool:
	var dash := 0.075 * h()
	var gap := 0.085 * h()
	var period := dash + gap
	var w := 0.016 * h() * size
	var col := Color(color.r, color.g, color.b, 0.9)
	var any := false
	for chain in CHAINS:
		var offset := fposmod(_t * 0.55 * h(), period)
		var carried := -offset
		for i in range(chain.size() - 1):
			var a := joint(chain[i])
			var b := joint(chain[i + 1])
			var length := a.distance_to(b)
			if length < 0.001:
				continue
			var d := (b - a) / length
			var s := carried
			while s < length:
				var s0: float = max(s, 0.0)
				var s1: float = min(s + dash, length)
				if s1 > s0:
					_seg(a + d * s0, a + d * s1, eye, w, w, col, col)
					any = true
				s += period
			carried = s - length
	return any


func _draw_wisps(eye: Vector3) -> bool:
	var c := joint("Spine2")
	var b := model.global_transform.basis.orthonormalized()
	var hh := h()
	for side in [-1.0, 1.0]:
		var p0 := c - b.z * 0.06 * hh
		var p1: Vector3 = c + b.x * side * 0.28 * hh + Vector3(0, 0.07 * hh + sin(_t * 3.0 + side) * 0.05 * hh, 0) - b.z * 0.2 * hh
		var p2: Vector3 = c + b.x * side * 0.46 * hh * size - Vector3(0, 0.16 * hh, 0) - b.z * (0.34 + 0.05 * sin(_t * 2.1 + side * 2.0)) * hh
		var prev := p0
		var n := 14
		for i in range(1, n + 1):
			var t := float(i) / n
			var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
			var k0 := 1.0 - float(i - 1) / n
			var k1 := 1.0 - t
			_seg(prev, p, eye, 0.028 * hh * k0 * size, 0.028 * hh * k1 * size,
				Color(color.r, color.g, color.b, 0.65 * k0), Color(color.r, color.g, color.b, 0.65 * k1))
			prev = p
	return true


func _hash(n: float) -> float:
	var x := sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)


func _draw_electric(eye: Vector3) -> bool:
	var tick := floorf(_t * 18.0)
	var pairs := [["RightHand", "LeftHand"]]
	if focus == "full" or focus == "head":
		pairs.append(["Head", "RightHand" if int(tick / 6.0) % 2 == 0 else "LeftHand"])
	if focus == "full" or focus == "feet":
		if int(tick / 4.0) % 3 == 0:
			pairs.append(["Spine2", "LeftFoot" if int(tick / 9.0) % 2 == 0 else "RightFoot"])
	var col := Color(color2.r, color2.g, color2.b, 0.95)
	var amp := 0.09 * h() * (0.4 + noise_amt)
	var w := 0.017 * h() * size
	var pi_ := 0
	for pr in pairs:
		var a := joint(pr[0])
		var b := joint(pr[1])
		var steps := 7
		var prev := a
		for i in range(1, steps + 1):
			var t := float(i) / steps
			var p := a.lerp(b, t)
			if i < steps:
				p += Vector3(_hash(tick + i + pi_ * 31.0) - 0.5, _hash(tick + i * 3.0 + pi_ * 17.0) - 0.5, _hash(tick + i * 7.0 + pi_ * 5.0) - 0.5) * 2.0 * amp
			_seg(prev, p, eye, w, w, col, col)
			prev = p
		pi_ += 1
	return true


## One-shot: the whole rig lifts off as points (deaths, departures).
func burst_dissolve(parent: Node, count_per_chain: int = 10, col: Color = Color(0, 0, 0, 0)) -> void:
	var c := color if col.a <= 0.0 else col
	for chain in CHAINS:
		for i in range(chain.size() - 1):
			var p := joint(chain[i]).lerp(joint(chain[i + 1]), 0.5)
			Fx.burst(parent, p, c, count_per_chain, 1.6, 1.3, 0.12 * h() / 1.8, 1.4, 60.0)
