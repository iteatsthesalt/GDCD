class_name Fx
extends RefCounted
## Small VFX toolbox: additive particle bursts, floating text, ground telegraphs, light flashes.
## Everything is unshaded + emissive so the scene's bloom makes it glow.

static var _mat_cache: Dictionary = {}
static var _quad: QuadMesh
static var _sphere: SphereMesh


static func glow_mat(color: Color, energy: float = 2.5, additive: bool = true) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), energy, additive]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.disable_receive_shadows = true
	_mat_cache[key] = m
	return m


## The same glow, thinning out close to the camera: a ring on the ground round the player must not fill the view.
static func glow_mat_near(color: Color, energy: float = 2.5, from: float = 1.0, to: float = 3.4) -> StandardMaterial3D:
	var key := "near_%s_%s_%s_%s" % [color.to_html(), energy, from, to]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m: StandardMaterial3D = glow_mat(color, energy).duplicate()
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = from
	m.distance_fade_max_distance = to
	_mat_cache[key] = m
	return m


static func particle_mat(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var key := "p_%s_%s" % [color.to_html(), energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	m.albedo_texture = soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true        # without this every particle is drawn at full mesh size
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	m.no_depth_test = false
	_mat_cache[key] = m
	return m


static var _dot: Texture2D


static func soft_dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_dot = t
	return _dot


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	return _quad


## One-shot burst of glowing motes.
static func burst(parent: Node, pos: Vector3, color: Color, count: int = 16, speed: float = 4.0,
		life: float = 0.5, size: float = 0.16, gravity: float = -6.0, spread: float = 180.0, dir: Vector3 = Vector3.UP) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = max(count, 1)
	p.lifetime = life
	p.mesh = quad()
	p.material_override = particle_mat(color)
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.damping_min = 1.0
	p.damping_max = 3.0
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := p.create_tween()
	t.tween_interval(life + 0.3)
	t.tween_callback(p.queue_free)
	return p


## Continuous emitter (auras, braziers, spores). Caller owns the node.
static func emitter(color: Color, amount: int = 24, life: float = 1.2, size: float = 0.14, radius: float = 0.4,
		rise: float = 1.0, energy: float = 2.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.mesh = quad()
	p.material_override = particle_mat(color, energy)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = rise * 0.3
	p.initial_velocity_max = rise
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = size * 0.4
	p.scale_amount_max = size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(0.25, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.local_coords = false
	return p


static func text(parent: Node, pos: Vector3, msg: String, color: Color = Color.WHITE, size: int = 44, rise: float = 1.4, life: float = 0.9) -> void:
	var l := Label3D.new()
	l.text = msg
	l.font_size = size
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	parent.add_child(l)
	# The camera is close: text right in front of it is drawn smaller, so a number is about the
	# same size on screen whether the blow landed at arm's length or across the room.
	var k := 1.0
	var view: Camera3D = null
	if parent.is_inside_tree():
		view = parent.get_viewport().get_camera_3d()
	if view != null:
		k = clampf(view.global_position.distance_to(pos) / 15.0, 0.2, 1.0)
	l.pixel_size = 0.012 * k
	rise *= sqrt(k)
	l.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0, 0) * k
	var t := l.create_tween()
	t.set_parallel(true)
	t.tween_property(l, "global_position", l.global_position + Vector3(0, rise, 0), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, life * 0.5).set_delay(life * 0.5)
	t.chain().tween_callback(l.queue_free)


static func light_flash(parent: Node, pos: Vector3, color: Color, energy: float = 4.0, light_range: float = 6.0, time: float = 0.25) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false
	parent.add_child(l)
	l.global_position = pos
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, time)
	t.tween_callback(l.queue_free)


## Expanding shockwave ring on the ground.
static func ring(parent: Node, pos: Vector3, to_radius: float, color: Color, time: float = 0.35) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.91
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 6
	mi.mesh = torus
	mi.material_override = glow_mat_near(color, 2.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.08, 0)
	mi.scale = Vector3(0.2, 0.05, 0.2)
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3(to_radius, 0.05, to_radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(mi, "transparency", 1.0, time)
	t.chain().tween_callback(mi.queue_free)


static func sector_mesh(radius: float, angle_deg: float, segments: int = 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(angle_deg) * 0.5
	for i in segments:
		var a0: float = lerp(-half, half, float(i) / segments)
		var a1: float = lerp(-half, half, float(i + 1) / segments)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a1) * radius, 0, cos(a1) * radius))
		st.add_vertex(Vector3(sin(a0) * radius, 0, cos(a0) * radius))
	return st.commit()


## Ground telegraph: shape is "circle", "arc" or "line". Fills over `time`, then frees itself.
## Returns the node so the caller can cancel it early (queue_free).
static func telegraph(parent: Node, pos: Vector3, shape: String, time: float, color: Color, radius: float = 2.0,
		angle: float = 90.0, dir: Vector3 = Vector3(0, 0, 1), width: float = 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(pos.x, 0.06, pos.z)
	root.rotation.y = atan2(dir.x, dir.z)
	var mesh: Mesh
	match shape:
		"arc":
			mesh = sector_mesh(radius, angle)
		"line":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var hw := width * 0.5
			for v in [Vector3(-hw, 0, 0), Vector3(hw, 0, radius), Vector3(hw, 0, 0), Vector3(-hw, 0, 0), Vector3(-hw, 0, radius), Vector3(hw, 0, radius)]:
				st.add_vertex(v)
			mesh = st.commit()
		_:
			mesh = sector_mesh(radius, 360.0, 40)
	var base := MeshInstance3D.new()
	base.mesh = mesh
	base.material_override = glow_mat(Color(color.r, color.g, color.b, 0.14), 1.1, false)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base)
	var fill := MeshInstance3D.new()
	fill.mesh = mesh
	fill.material_override = glow_mat(Color(color.r, color.g, color.b, 0.3), 1.25, false)
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position.y = 0.01
	root.add_child(fill)
	if shape == "line":
		fill.scale = Vector3(1, 1, 0.02)
	else:
		fill.scale = Vector3(0.02, 1, 0.02)
	var t := root.create_tween()
	t.tween_property(fill, "scale", Vector3.ONE, max(time, 0.05))
	t.tween_interval(0.08)
	t.tween_callback(root.queue_free)
	return root
