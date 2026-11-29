class_name FxBolt
extends MeshInstance3D
## A jagged bolt between two points, redrawn every few frames so that it writhes: lightning from
## above, arcs between two foes, sparks crawling over a charged body.

var a := Vector3.ZERO
var b := Vector3.ZERO
var node_a: Node3D               # optional: follow these instead of fixed points
var node_b: Node3D
var lift_a := 1.0
var lift_b := 1.0
var color := Color(1.0, 0.92, 0.5)
var width := 0.14
var life := 0.22
var jag := 0.22                  # sideways wander as a share of the length
var forks := 2
var redraw := 0.045
var _t := 0.0
var _next := 0.0
var _im: ImmediateMesh
var _pts: PackedVector3Array = PackedVector3Array()
var _branches: Array = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_im = ImmediateMesh.new()
	mesh = _im
	material_override = Fx.glow_mat(Color(1, 1, 1), 3.5)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape()
	_draw()


func _ends() -> void:
	if node_a != null and is_instance_valid(node_a):
		a = node_a.global_position + Vector3(0, lift_a, 0)
	if node_b != null and is_instance_valid(node_b):
		b = node_b.global_position + Vector3(0, lift_b, 0)


func _wander(from: Vector3, to: Vector3, depth: int, amount: float) -> PackedVector3Array:
	var pts := PackedVector3Array([from, to])
	var amp := from.distance_to(to) * amount
	for it in depth:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			var p := pts[i]
			var q := pts[i + 1]
			var mid := (p + q) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * amp
			next.append(p)
			next.append(mid)
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= 0.5
	return pts


func _shape() -> void:
	_ends()
	_pts = _wander(a, b, 4, jag)
	_branches.clear()
	for i in forks:
		if _pts.size() < 6:
			break
		var from := _pts[randi_range(2, _pts.size() - 3)]
		var along := (b - a) * randf_range(0.12, 0.3)
		var out := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * a.distance_to(b) * 0.18
		_branches.append(_wander(from, from + along + out, 2, jag * 1.2))


func _ribbon(pts: PackedVector3Array, eye: Vector3, w: float, alpha: float) -> void:
	for i in pts.size() - 1:
		var p := pts[i]
		var q := pts[i + 1]
		var side := (q - p).cross(eye - p)
		if side.length_squared() < 0.000001:
			continue
		side = side.normalized() * w * 0.5
		var c := Color(color.r, color.g, color.b, alpha)
		for v in [p - side, p + side, q + side, p - side, q + side, q - side]:
			_im.surface_set_color(c)
			_im.surface_add_vertex(v)


func _draw() -> void:
	_im.clear_surfaces()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := cam.global_position if cam != null else a + Vector3(0, 3, 6)
	var k := clampf(1.0 - _t / maxf(life, 0.01), 0.0, 1.0)
	if _pts.size() < 2 or k <= 0.0:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(_pts, eye, width * (0.5 + 0.5 * k), k)
	_ribbon(_pts, eye, width * 2.6, k * 0.28)            # the soft glow round the core
	for br in _branches:
		_ribbon(br, eye, width * 0.5 * k, k * 0.8)
	_im.surface_end()


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	_next -= delta
	if _next <= 0.0:
		_next = redraw
		_shape()
	_draw()
