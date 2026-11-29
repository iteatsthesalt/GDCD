class_name FxBeam
extends MeshInstance3D
## A beam of light or a draining tether between two points (or two moving things).

var a := Vector3.ZERO
var b := Vector3.ZERO
var node_a: Node3D
var node_b: Node3D
var lift_a := 1.0
var lift_b := 1.0
var color := Color(1.0, 0.3, 0.3)
var width := 0.35
var life := 0.5                  # <= 0: until stop() is called
var scroll := -1.6
var energy := 3.0
var _t := 0.0
var _mat: ShaderMaterial
var _ending := -1.0
static var _mesh: ArrayMesh


static func beam_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	# two crossed strips running one metre down -Z, so look_at() points the beam at its end
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in [0.0, PI * 0.5]:
		var side := Vector3(cos(turn), sin(turn), 0) * 0.5
		var p0 := -side
		var p1 := side
		var p2 := side + Vector3(0, 0, -1)
		var p3 := -side + Vector3(0, 0, -1)
		for item in [[p0, Vector2(0, 0)], [p1, Vector2(0, 1)], [p2, Vector2(1, 1)], [p0, Vector2(0, 0)], [p2, Vector2(1, 1)], [p3, Vector2(1, 0)]]:
			st.set_uv(item[1])
			st.add_vertex(item[0])
	_mesh = st.commit()
	return _mesh


func _ready() -> void:
	top_level = true
	mesh = beam_mesh()
	_mat = ShaderMaterial.new()
	_mat.shader = FxParts.shader("strip", FxParts.STRIP_SHADER)
	_mat.set_shader_parameter("tex", FxParts.tex("p_beam"))
	_mat.set_shader_parameter("tint", color)
	_mat.set_shader_parameter("energy", energy)
	_mat.set_shader_parameter("scroll", scroll)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim(0.0)


func stop(fade: float = 0.15) -> void:
	if _ending < 0.0:
		_ending = fade
		life = _t + fade


func _aim(k: float) -> void:
	if node_a != null and is_instance_valid(node_a):
		a = node_a.global_position + Vector3(0, lift_a, 0)
	if node_b != null and is_instance_valid(node_b):
		b = node_b.global_position + Vector3(0, lift_b, 0)
	var d := b - a
	var span := d.length()
	if span < 0.05:
		visible = false
		return
	visible = true
	var up := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	global_transform = Transform3D(Basis.looking_at(d.normalized(), up), a)
	var w := width * k
	scale = Vector3(maxf(w, 0.001), maxf(w, 0.001), span)


func _process(delta: float) -> void:
	_t += delta
	if (node_a != null and not is_instance_valid(node_a)) or (node_b != null and not is_instance_valid(node_b)):
		queue_free()
		return
	var k := minf(_t / 0.06, 1.0)
	if life > 0.0:
		if _t >= life:
			queue_free()
			return
		var tail := _ending if _ending > 0.0 else minf(0.18, life * 0.5)
		k *= clampf((life - _t) / maxf(tail, 0.01), 0.0, 1.0)
	_mat.set_shader_parameter("fade", k)
	_aim(0.4 + 0.6 * k)
