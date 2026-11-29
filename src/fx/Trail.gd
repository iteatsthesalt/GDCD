class_name Trail
extends MeshInstance3D
## Bone-driven ribbon trail (weapon swings, dashes). Feed it a callable that returns the
## world-space [base, tip] of the blade each frame.

var lifetime := 0.2
var color := Color(1.0, 0.6, 0.2)
var emitting := false
var source: Callable
var _pts: Array = []
var _im := ImmediateMesh.new()


func _ready() -> void:
	mesh = _im
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = Fx.glow_mat(Color(1, 1, 1, 1), 1.2)
	extra_cull_margin = 1000.0


func _process(delta: float) -> void:
	for p in _pts:
		p[2] += delta
	while _pts.size() > 0 and _pts[0][2] > lifetime:
		_pts.pop_front()
	if emitting and source.is_valid():
		var pr: Array = source.call()
		if pr.size() == 2:
			_pts.append([pr[0], pr[1], 0.0])
	_im.clear_surfaces()
	if _pts.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _pts:
		var a: float = clamp(1.0 - p[2] / lifetime, 0.0, 1.0)
		a *= a                       # the tail thins out quickly: a streak behind the edge, not a sheet
		_im.surface_set_color(Color(color.r, color.g, color.b, 0.0))
		_im.surface_add_vertex(p[0])
		_im.surface_set_color(Color(color.r, color.g, color.b, a * 0.6))
		_im.surface_add_vertex(p[1])
	_im.surface_end()
