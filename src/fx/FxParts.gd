class_name FxParts
extends RefCounted
## The building blocks every library effect is made of: particles, lights, rings, shockwaves,
## shells, pillars, beams, bolts, ground marks, debris, erupting spikes, sword arcs and
## afterimages. Each one builds what it needs under a parent node and frees it again.
##
## A "spec" is a plain Dictionary, so an effect can be written down as data (see FxLib).

const TEX_DIR := "res://assets/tex/fx/"
const MAX_MARKS := 56            # ground marks alive at once; the oldest goes first
const MAX_PUFFS := 260           # particle emitters alive at once

const DISTORT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.05;
uniform float fade = 1.0;
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(0.3, 0.85, f) * (1.0 - smoothstep(0.88, 1.0, f));
	vec2 n = NORMAL.xy;
	float len = max(length(n), 0.0001);
	vec2 uv = SCREEN_UV - (n / len) * band * strength * fade;
	ALBEDO = texture(screen_tex, uv).rgb;
	ALPHA = clamp(band * fade * 1.5, 0.0, 1.0);
}
"""

const HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float strength = 0.012;
uniform float speed = 0.5;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec2 n = texture(noise_tex, UV * vec2(1.5, 1.0) + vec2(0.0, TIME * speed)).rg - 0.5;
	float mask = smoothstep(0.5, 0.1, abs(UV.x - 0.5)) * smoothstep(1.0, 0.7, UV.y) * smoothstep(0.0, 0.25, UV.y);
	ALBEDO = texture(screen_tex, SCREEN_UV + n * strength * mask).rgb;
	ALPHA = mask;
}
"""

const SHELL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform sampler2D cell_tex : repeat_enable, filter_linear;
uniform float power = 2.5;
uniform float energy = 2.5;
uniform float fade = 1.0;
uniform float cells = 0.0;
uniform float hit = 0.0;
uniform float near0 = 1.3;
uniform float near1 = 3.2;
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), power);
	float pat = 0.0;
	if (cells > 0.0) {
		vec3 c = texture(cell_tex, UV * vec2(6.0, 3.0) + vec2(TIME * 0.03, 0.0)).rgb;
		pat = (1.0 - c.g) * cells;
	}
	// the camera rides close behind the hero: the half of a shell that is nearly on the lens is let go
	float a = clamp(f + pat * (0.25 + f) + hit * 0.6, 0.0, 1.0) * fade * smoothstep(near0, near1, length(VERTEX));
	ALBEDO = tint.rgb * energy * a;
	ALPHA = a;
}
"""

const PILLAR_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float energy = 3.0;
uniform float fade = 1.0;
uniform float speed = 1.6;
void fragment() {
	vec3 n = texture(noise_tex, UV * vec2(2.0, 1.0) - vec2(0.0, TIME * speed)).rgb;
	float body = smoothstep(0.25, 0.75, n.r * 0.6 + n.g * 0.4 + (1.0 - UV.y) * 0.45 - 0.2);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.2);
	float a = clamp(body * (0.55 + rim) * smoothstep(0.0, 0.2, UV.y) * fade, 0.0, 1.0) * smoothstep(1.6, 4.2, length(VERTEX));
	ALBEDO = tint.rgb * energy * a;
	ALPHA = a;
}
"""

const STRIP_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 3.0;
uniform float fade = 1.0;
uniform float scroll = 0.0;
uniform float progress = -1.0;      // 0..1 sweeps a window along U (sword arcs); below 0 shows the whole strip
void fragment() {
	float a = texture(tex, UV + vec2(TIME * scroll, 0.0)).a;
	if (progress >= 0.0) {
		float head = progress * 1.7;
		float k = clamp((UV.x - (head - 0.75)) / 0.75, 0.0, 1.0) * step(UV.x, head);
		a *= k * k;
	}
	a = clamp(a * fade, 0.0, 1.0);
	ALBEDO = tint.rgb * energy * a;
	ALPHA = a;
}
"""

const GHOST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float fade = 1.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float a = clamp((0.12 + f) * fade, 0.0, 1.0);
	ALBEDO = tint.rgb * 2.2 * a;
	ALPHA = a;
}
"""

static var detail := 1.0          # particle-count scale (quality setting)
static var soft_flashes := false  # "reduce flashing": light flashes are dimmer and slower
static var puffs_alive := 0
static var _tex: Dictionary = {}
static var _mats: Dictionary = {}
static var _shaders: Dictionary = {}
static var _meshes: Dictionary = {}
static var _marks: Array = []
static var _kept: Array = []      # [resource, wall-clock msec until which it is held]


# --- small readers for specs ----------------------------------------------------------------------
static func f(s: Dictionary, k: String, d: float) -> float:
	return float(s[k]) if s.has(k) else d


static func rng2(s: Dictionary, k: String, lo: float, hi: float) -> Vector2:
	if not s.has(k):
		return Vector2(lo, hi)
	var v = s[k]
	if v is Array:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2(float(v) * 0.5, float(v))


static func col(s: Dictionary, k: String, d: Color) -> Color:
	if s.has(k) and s[k] is Color:
		return s[k]
	return d


static func vec(s: Dictionary, k: String, d: Vector3) -> Vector3:
	if s.has(k) and s[k] is Vector3:
		return s[k]
	return d


## Holds a resource a few seconds longer than the node that shows it. A material made for one
## dying body and freed in the same breath as its last mesh leaves the renderer holding a dead
## reference for a moment (it complains: "material is null"); letting it outlive the mesh avoids that.
static func keep(res: Resource, seconds: float) -> void:
	var now := Time.get_ticks_msec()
	_kept = _kept.filter(func(k): return int(k[1]) > now)
	_kept.append([res, now + int(seconds * 1000.0)])


# --- shared resources -----------------------------------------------------------------------------
static func tex(tex_name: String) -> Texture2D:
	if _tex.has(tex_name):
		return _tex[tex_name]
	var t: Texture2D = null
	var path := TEX_DIR + tex_name + ".png"
	if ResourceLoader.exists(path):
		t = load(path)
	if t == null:
		t = Fx.soft_dot()
	_tex[tex_name] = t
	return t


static func shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = code
		_shaders[key] = sh
	return _shaders[key]


## Material for particle quads. `mode`: "add" glows, "glow" is dense fire and "fire" a flame standing alone
## (see puff), "mix" is smoke and dust, "lit" takes light (chips, splinters). `stretch` turns billboarding
## off for velocity-aligned streaks.
static func pmat(tex_name: String, mode: String = "add", energy: float = 2.0, stretch: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [tex_name, mode, energy, stretch]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_name)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if mode == "lit":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.roughness = 0.9
		m.albedo_color = Color(1, 1, 1, 1)
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(energy, energy, energy, 1.0)
	if mode == "add" or mode == "glow" or mode == "fire":
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if not stretch:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
	# The camera rides close behind the hero. A soft sprite a step from the lens would fill the
	# view, so every particle thins out inside 2.4 m of the camera and is gone inside 0.8 m.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.8
	m.distance_fade_max_distance = 2.4
	_mats[key] = m
	return m


## Two crossed quads along Y: a streak that shows from every side once it is turned along its velocity.
static func streak_mesh() -> ArrayMesh:
	if _meshes.has("streak"):
		return _meshes["streak"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in [0.0, PI * 0.5]:
		var side := Vector3(cos(turn), 0, sin(turn)) * 0.16
		var a := -side + Vector3(0, -0.5, 0)
		var b := side + Vector3(0, -0.5, 0)
		var c := side + Vector3(0, 0.5, 0)
		var d := -side + Vector3(0, 0.5, 0)
		for item in [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [c, Vector2(1, 0)], [a, Vector2(0, 1)], [c, Vector2(1, 0)], [d, Vector2(0, 0)]]:
			st.set_uv(item[1])
			st.add_vertex(item[0])
	var mesh: ArrayMesh = st.commit()
	_meshes["streak"] = mesh
	return mesh


## A rough rock, a flat shard or a long splinter for debris.
static func chunk_mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var mesh: Mesh
	match kind:
		"splinter":
			var p := PrismMesh.new()
			p.size = Vector3(0.12, 0.7, 0.08)
			mesh = p
		"shard":
			var p2 := PrismMesh.new()
			p2.size = Vector3(0.3, 0.55, 0.06)
			mesh = p2
		"bone":
			var c := CapsuleMesh.new()
			c.radius = 0.06
			c.height = 0.5
			c.radial_segments = 6
			c.rings = 2
			mesh = c
		_:
			# a sphere with few faces, pushed about so no two sides match
			var sph := SphereMesh.new()
			sph.radius = 0.5
			sph.height = 1.0
			sph.radial_segments = 6
			sph.rings = 3
			var arrays := sph.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in verts.size():
				var v := verts[i]
				var k := 0.75 + 0.5 * fposmod(sin(v.x * 12.9898 + v.y * 78.233 + v.z * 37.719) * 43758.5453, 1.0)
				verts[i] = v * k * Vector3(1.0, 0.75, 0.9)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = null
			var st := SurfaceTool.new()
			st.create_from_arrays(arrays)
			st.generate_normals()
			mesh = st.commit()
	_meshes[kind] = mesh
	return mesh


## Part of a flat ring, for sword arcs: u runs along the arc, v from the inside out.
static func arc_mesh(arc_deg: float, inner: float = 0.5, segments: int = 28) -> ArrayMesh:
	var key := "arc_%d_%d" % [int(arc_deg), int(inner * 100.0)]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(arc_deg) * 0.5
	for i in segments:
		var u0 := float(i) / segments
		var u1 := float(i + 1) / segments
		var a0 := lerpf(-half, half, u0)
		var a1 := lerpf(-half, half, u1)
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		for item in [[d0 * inner, Vector2(u0, 1)], [d0, Vector2(u0, 0)], [d1, Vector2(u1, 0)],
				[d0 * inner, Vector2(u0, 1)], [d1, Vector2(u1, 0)], [d1 * inner, Vector2(u1, 1)]]:
			st.set_uv(item[1])
			st.add_vertex(item[0])
	var mesh: ArrayMesh = st.commit()
	_meshes[key] = mesh
	return mesh


## How much larger than its stated size a sprite's quad is drawn (see puff()).
static func sprite_scale(tex_name: String, stretch: bool) -> float:
	if stretch:
		return 1.3
	if tex_name.begins_with("p_smoke") or tex_name == "p_flame" or tex_name == "p_wisp":
		return 1.5
	if tex_name == "p_flare" or tex_name == "p_ring":
		return 1.0
	if tex_name == "p_glow":
		return 1.3
	return 2.0


static func _place(n: Node3D, parent: Node, pos: Vector3) -> void:
	parent.add_child(n)
	if n.is_inside_tree():
		n.global_position = pos
	else:
		n.position = pos


static func _free_later(n: Node, seconds: float) -> void:
	var t := n.create_tween()
	t.tween_interval(maxf(seconds, 0.01))
	t.tween_callback(n.queue_free)


# --- particles ------------------------------------------------------------------------------------
## One emitter. With "dur" it runs that long and then stops; without, it is a single burst.
## Keys: tex n life speed size color color2 grav spread dir shape radius box mode energy dur damp
##       curve spin stretch hue pull swirl local explode
static func puff(parent: Node, pos: Vector3, s: Dictionary) -> CPUParticles3D:
	if puffs_alive >= MAX_PUFFS and not s.get("must", false):
		return null
	var p := CPUParticles3D.new()
	var dur := f(s, "dur", 0.0)
	var life := f(s, "life", 0.5)
	var count := int(maxf(1.0, round(f(s, "n", 12.0) * (detail if not s.get("must", false) else 1.0))))
	p.amount = count
	p.lifetime = life
	p.one_shot = dur <= 0.0
	p.explosiveness = f(s, "explode", 0.95 if dur <= 0.0 else 0.0)
	p.randomness = 0.3 if count > 2 else 0.0      # a lone sprite must not start late
	var stretch: bool = s.get("stretch", false)
	var mode := String(s.get("mode", "add"))
	if stretch:
		p.mesh = streak_mesh()
		p.particle_flag_align_y = true
	else:
		p.mesh = Fx.quad()
	# only things that glow are pushed past white (that is what the bloom picks up); smoke, dust and
	# lit chips keep their own colour
	# "glow" is fire: additive like "add", but written with a low energy and a deep colour, so that where
	# sprites overlap the sum climbs from red through orange to yellow instead of going straight to white.
	# "fire" is a flame that stands alone (a tongue on burning ground, one of a ring). Added to a lit floor a
	# lone orange sprite sums to cream, and laid over the floor without adding it is a dull tan. So it is added
	# like the others but in a deeper, redder colour than it was asked for: the floor supplies the yellow.
	var bright: bool = mode == "add" or mode == "glow" or mode == "fire"
	p.material_override = pmat(String(s.get("tex", "p_dot")), mode, f(s, "energy", 2.0) if bright else 1.0, stretch)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = vec(s, "dir", Vector3.UP)
	p.spread = f(s, "spread", 180.0)
	var sp := rng2(s, "speed", 1.5, 4.0)
	p.initial_velocity_min = sp.x
	p.initial_velocity_max = sp.y
	var g := f(s, "grav", -4.0)
	p.gravity = Vector3(0, g if absf(g) > 0.001 else -0.001, 0)
	# Sizes in the library are the size of the thing you see. A soft sprite only shows its bright
	# middle, so its quad has to be drawn larger than that (how much depends on the sprite).
	var sz := rng2(s, "size", 0.08, 0.16) * sprite_scale(String(s.get("tex", "p_dot")), stretch)
	p.scale_amount_min = sz.x
	p.scale_amount_max = sz.y
	var curve := Curve.new()
	match String(s.get("curve", "shrink")):
		"grow":
			curve.add_point(Vector2(0, 0.35))
			curve.add_point(Vector2(1, 1.0))
		"puff":
			curve.add_point(Vector2(0, 0.2))
			curve.add_point(Vector2(0.25, 1.0))
			curve.add_point(Vector2(1, 0.0))
		"flat":
			curve.add_point(Vector2(0, 1.0))
			curve.add_point(Vector2(1, 1.0))
		_:
			curve.add_point(Vector2(0, 1.0))
			curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var c1 := col(s, "color", Color(1, 1, 1))
	var c2 := col(s, "color2", Color(c1.r, c1.g, c1.b, 0.0))
	if mode == "fire":
		c1 = Color(c1.r, c1.g * 0.6, c1.b * 0.4, c1.a)
		c2 = Color(c2.r, c2.g * 0.6, c2.b * 0.4, c2.a)
	var ramp := Gradient.new()
	ramp.set_color(0, c1)
	ramp.set_color(1, c2)
	if not bright:
		# smoke and dust fade in as well as out
		ramp.add_point(0.0, Color(c1.r, c1.g, c1.b, 0.0))
		ramp.set_offset(1, 0.15)
	p.color_ramp = ramp
	var dm := rng2(s, "damp", 1.0, 3.0)
	p.damping_min = dm.x
	p.damping_max = dm.y
	if s.has("spin"):
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -float(s["spin"])
		p.angular_velocity_max = float(s["spin"])
	elif s.get("turned", false):
		p.angle_min = 0.0
		p.angle_max = 360.0
	if s.has("hue"):
		p.hue_variation_min = -float(s["hue"])
		p.hue_variation_max = float(s["hue"])
	if s.has("pull"):                       # toward (+) or away from (-) where it was born
		p.radial_accel_min = -float(s["pull"])
		p.radial_accel_max = -float(s["pull"]) * 0.6
	if s.has("swirl"):                      # round the upright axis
		p.tangential_accel_min = float(s["swirl"]) * 0.6
		p.tangential_accel_max = float(s["swirl"])
	match String(s.get("shape", "point")):
		"sphere":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = f(s, "radius", 0.5)
		"ring":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = f(s, "radius", 1.0)
			p.emission_ring_inner_radius = f(s, "inner", f(s, "radius", 1.0) * 0.9)
			p.emission_ring_height = f(s, "height", 0.1)
		"box":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = vec(s, "box", Vector3(1, 1, 1))
	p.local_coords = s.get("local", false)
	puffs_alive += 1
	p.tree_exited.connect(func(): FxParts.puffs_alive = maxi(0, FxParts.puffs_alive - 1))
	_place(p, parent, pos + vec(s, "at", Vector3.ZERO))
	p.emitting = true
	if dur > 0.0:
		var t := p.create_tween()
		t.tween_interval(dur)
		t.tween_callback(func(): p.emitting = false)
		t.tween_interval(life + 0.2)
		t.tween_callback(p.queue_free)
	elif not s.get("keep", false):
		_free_later(p, life + 0.3)
	return p


## An emitter that runs until its owner frees it (auras, flames, weather).
static func emitter(s: Dictionary) -> CPUParticles3D:
	var holder := Node3D.new()
	var spec := s.duplicate()
	spec["dur"] = 0.0
	spec["keep"] = true
	spec["must"] = true
	var p := puff(holder, Vector3.ZERO, spec)
	holder.remove_child(p)
	holder.free()
	p.one_shot = false
	p.explosiveness = 0.0            # a steady stream, whatever the one-shot version of the spec does
	p.emitting = true
	return p


# --- light, rings, shockwaves ---------------------------------------------------------------------
static func flash(parent: Node, pos: Vector3, color: Color, energy: float = 4.0, light_range: float = 6.0, time: float = 0.25) -> void:
	if soft_flashes:
		energy *= 0.45
		time = maxf(time, 0.35)
	Fx.light_flash(parent, pos, color, energy, light_range, time)


## A sphere of bent air that grows and fades (blasts, slams, time tricks).
static func shock(parent: Node, pos: Vector3, to_radius: float, time: float = 0.4, strength: float = 0.05) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 32
	sm.rings = 16
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = shader("distort", DISTORT_SHADER)
	m.set_shader_parameter("strength", strength)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place(mi, parent, pos)
	mi.scale = Vector3.ONE * 0.2
	var t := mi.create_tween()
	t.set_parallel(true)
	t.tween_property(mi, "scale", Vector3.ONE * to_radius, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, time)
	t.chain().tween_callback(mi.queue_free)


## A shimmer of hot air standing over something (a quad that always faces the camera).
static func haze(size: Vector2 = Vector2(1.2, 1.8), strength: float = 0.012) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = shader("haze", HAZE_SHADER)
	m.set_shader_parameter("noise_tex", tex("n_cloud"))
	m.set_shader_parameter("strength", strength)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = size.y * 0.5
	return mi


## A glowing sphere seen by its edge: novas (grow and fade) and shields (stay; see Shield in FxLib).
static func shell(parent: Node, pos: Vector3, from_radius: float, to_radius: float, color: Color, time: float = 0.4,
		cells: float = 0.0, energy: float = 2.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 32
	sm.rings = 16
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = shader("shell", SHELL_SHADER)
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("cell_tex", tex("n_cells"))
	m.set_shader_parameter("cells", cells)
	m.set_shader_parameter("energy", energy)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place(mi, parent, pos)
	mi.scale = Vector3.ONE * from_radius
	if time > 0.0:
		var t := mi.create_tween()
		t.set_parallel(true)
		t.tween_property(mi, "scale", Vector3.ONE * to_radius, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, time)
		t.chain().tween_callback(mi.queue_free)
	return mi


## A column of fire or light standing on the ground.
static func pillar(parent: Node, pos: Vector3, radius: float, height: float, color: Color, time: float = 0.8, energy: float = 3.0) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.8
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 20
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	var m := ShaderMaterial.new()
	m.shader = shader("pillar", PILLAR_SHADER)
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("noise_tex", tex("n_cloud"))
	m.set_shader_parameter("energy", energy)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place(mi, parent, pos + Vector3(0, height * 0.5, 0))
	mi.scale = Vector3(0.15, 1.0, 0.15)
	var t := mi.create_tween()
	t.tween_property(mi, "scale", Vector3.ONE, minf(0.12, time * 0.3)).set_ease(Tween.EASE_OUT)
	t.tween_interval(time * 0.4)
	t.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, time * 0.45)
	t.parallel().tween_property(mi, "scale", Vector3(0.6, 1.1, 0.6), time * 0.45)
	t.tween_callback(mi.queue_free)


# --- ground marks ---------------------------------------------------------------------------------
## A mark on the floor: scorch, cracks, blood, frost, a footprint, or a glowing circle ("glow").
## Marks are capped: past MAX_MARKS the oldest is removed.
static func mark(parent: Node, pos: Vector3, tex_name: String, size: float, color: Color = Color(1, 1, 1), life: float = 12.0,
		glow: float = 0.0, turn: float = -1.0, spin: float = 0.0) -> Decal:
	var d := Decal.new()
	d.size = Vector3(size, 0.5, size)
	glow *= 0.55                 # a lit floor adds its own light to a glowing mark
	var t := tex(tex_name)
	if glow > 0.0:
		# a mark that lights up is added by the colour of its texture (black where there is nothing)
		d.texture_emission = t
		d.emission_energy = glow
		d.modulate = color
	else:
		d.texture_albedo = t
		d.modulate = color
	d.normal_fade = 0.6
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	_place(d, parent, Vector3(pos.x, 0.02, pos.z))
	d.rotation.y = turn if turn >= 0.0 else randf() * TAU
	_marks.append(d)
	while _marks.size() > MAX_MARKS:
		var old = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	d.tree_exited.connect(func(): FxParts._marks.erase(d))
	var tw := d.create_tween()
	if glow > 0.0:
		d.emission_energy = 0.0
		tw.tween_property(d, "emission_energy", glow, minf(0.15, life * 0.2))
		if absf(spin) > 0.001:
			tw.parallel().tween_property(d, "rotation:y", d.rotation.y + spin * life, life)
		tw.tween_interval(maxf(life * 0.5, 0.01))
		tw.tween_property(d, "emission_energy", 0.0, life * 0.3)
	else:
		tw.tween_interval(life * 0.7)
		tw.tween_property(d, "albedo_mix", 0.0, life * 0.3)
	tw.tween_callback(d.queue_free)
	return d


# --- things made of meshes ------------------------------------------------------------------------
## A Meshy spike cluster bursting out of the ground, standing a moment, sinking back.
static func spikes(parent: Node, pos: Vector3, prop_id: String, height: float, stay: float = 0.9, turn: float = -1.0) -> Node3D:
	var n := Assets.prop(prop_id, height, "h")
	_place(n, parent, Vector3(pos.x, 0.0, pos.z))
	n.rotation.y = turn if turn >= 0.0 else randf() * TAU
	n.scale = Vector3(0.7, 0.02, 0.7)
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(1.0, 1.12, 1.0), 0.09).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "scale", Vector3.ONE, 0.08)
	t.tween_interval(stay)
	t.tween_property(n, "scale", Vector3(0.9, 0.02, 0.9), 0.3).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
	return n


## The crescent a blade leaves in the air. `basis_xf` puts the arc in the world: its Z is the way the
## swing faces, its XZ plane the plane of the cut.
static func slash(parent: Node, basis_xf: Transform3D, radius: float, arc_deg: float, color: Color, time: float = 0.18,
		reverse: bool = false, energy: float = 3.2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = arc_mesh(arc_deg, 0.45)
	var m := ShaderMaterial.new()
	m.shader = shader("strip", STRIP_SHADER)
	m.set_shader_parameter("tex", tex("p_slash"))
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("progress", 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_transform = basis_xf
	mi.scale = Vector3(-radius if reverse else radius, radius, radius)
	var t := mi.create_tween()
	t.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.0, 1.0, time)
	t.tween_callback(mi.queue_free)


## A see-through copy of a character where it stood (dodges, blinks, time tricks).
static func afterimage(parent: Node, model: CharModel, color: Color, time: float = 0.35) -> void:
	if model == null or model.inst == null or not model.is_inside_tree():
		return
	var copy: Node3D = model.inst.duplicate(0)
	for a in copy.find_children("*", "AnimationPlayer", true, false):
		a.free()
	var m := ShaderMaterial.new()
	m.shader = shader("ghost", GHOST_SHADER)
	m.set_shader_parameter("tint", color)
	keep(m, time + 4.0)
	var src_skels := model.inst.find_children("*", "Skeleton3D", true, false)
	var dst_skels := copy.find_children("*", "Skeleton3D", true, false)
	parent.add_child(copy)
	copy.global_transform = model.inst.global_transform
	for i in mini(src_skels.size(), dst_skels.size()):
		var a: Skeleton3D = src_skels[i]
		var b: Skeleton3D = dst_skels[i]
		for bone in mini(a.get_bone_count(), b.get_bone_count()):
			b.set_bone_pose(bone, a.get_bone_pose(bone))
	for mi in copy.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		g.material_override = m
		g.material_overlay = null
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not g.skeleton.is_empty():
			continue
		if g.skin != null and dst_skels.size() > 0:
			g.skeleton = g.get_path_to(dst_skels[0])
	var t := copy.create_tween()
	t.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, time)
	t.tween_callback(copy.queue_free)


## A flame that burns until its owner goes: tongues, sparks, smoke, a flickering light and
## (on high quality) a shimmer of heat. Used by braziers, lamps and anything set alight.
static func flame(size: float = 0.5, color: Color = Color(1.0, 0.55, 0.15), light: float = 1.6, smoke: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "Flame"
	var tongues := emitter({"tex": "p_flame", "n": 14, "life": 0.55, "speed": [0.8 * size, 2.2 * size], "size": [size * 0.7, size * 1.3],
		"color": Color(color.r, color.g * 0.72, color.b * 0.5), "color2": Color(color.r * 0.8, color.g * 0.25, color.b * 0.2, 0.0), "grav": 2.0,
		"spread": 14.0, "shape": "sphere", "radius": size * 0.25, "mode": "glow", "energy": 0.8, "curve": "puff", "damp": [0.0, 0.5], "local": true})
	root.add_child(tongues)
	var sparks := emitter({"tex": "p_dot", "n": 6, "life": 1.1, "speed": [0.6, 1.8], "size": [0.03, 0.07], "color": Color(1.0, 0.8, 0.4),
		"grav": 1.2, "spread": 30.0, "shape": "sphere", "radius": size * 0.3, "energy": 2.2, "damp": [0.0, 0.4]})
	sparks.position.y = size * 0.4
	root.add_child(sparks)
	if smoke:
		var sm := emitter({"tex": "p_smoke1", "mode": "mix", "n": 5, "life": 2.2, "speed": [0.5, 1.0], "size": [size * 1.2, size * 2.2],
			"color": Color(0.12, 0.11, 0.1, 0.32), "grav": 0.6, "spread": 12.0, "curve": "grow", "spin": 30.0, "damp": [0.0, 0.2]})
		sm.position.y = size * 1.3
		root.add_child(sm)
	if light > 0.0:
		var l := FxFlicker.new()
		l.light_color = color
		l.base = light
		l.omni_range = 5.0 + size * 6.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.position.y = size * 0.6
		root.add_child(l)
	if int(Save.settings.get("quality", 2)) >= 2 and Save.settings.get("post", true):
		root.add_child(haze(Vector2(size * 2.4, size * 4.0)))
	return root
