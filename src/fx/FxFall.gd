class_name FxFall
extends Node3D
## Something on its way through the air to a marked spot: a meteor, an icicle, a drop of the
## Hierophant's rain, a spore pod's glob. Looks only: whoever sent it deals the damage when the
## time is up (the ring on the ground is the warning; this is what the warning is about).

var from := Vector3.ZERO
var to := Vector3.ZERO
var time := 1.0
var arc := 0.0           # extra height in the middle of the flight (a lob); 0 = a straight fall
var spin := Vector3.ZERO
var _t := 0.0
static var dropped: Dictionary = {}       # kind -> how many were sent (self-tests)


## kind: "meteor" | "icicle" | "blood" | "glob" | "rock" | "none". `from_pos` given = thrown from there
## in an arc; left out = it comes down out of the dark above the spot.
static func drop(level: Level, spot: Vector3, time: float, kind: String, color: Color, from_pos = null) -> FxFall:
	if kind == "" or kind == "none" or time < 0.12 or not is_instance_valid(level):
		return null
	dropped[kind] = int(dropped.get(kind, 0)) + 1
	var f := FxFall.new()
	f.time = time
	f.to = Vector3(spot.x, 0.15, spot.z)
	var body: Node3D = null
	match kind:
		"meteor":
			f.from = spot + Vector3(randf_range(-5.0, 5.0), 17.0, randf_range(-5.0, 5.0))
			if Assets.has_prop("fx_meteor"):
				body = Assets.prop("fx_meteor", 1.5, "h")
			f.spin = Vector3(3.0, 2.0, 1.0)
			var trail := FxLib.emitter("meteor_trail", {"color": color})
			if trail:
				f.add_child(trail)
			f._glow(color, 3.2, 9.0)
		"icicle":
			f.from = spot + Vector3(randf_range(-0.6, 0.6), 13.0, randf_range(-0.6, 0.6))
			if Assets.has_prop("fx_ice_spikes"):
				body = Assets.prop("fx_ice_spikes", 1.7, "h")
				body.rotation.x = PI             # point down
			f._glow(color, 1.4, 5.0)
		"blood":
			f.from = spot + Vector3(0.8, 12.0, 0.3)
			body = f._ball(0.16, color, Vector3(1.0, 5.0, 1.0))
			f._glow(color, 1.0, 4.0)
		"rock":
			f.from = spot + Vector3(randf_range(-1.0, 1.0), 12.0, randf_range(-1.0, 1.0))
			var mi := MeshInstance3D.new()
			mi.mesh = FxParts.chunk_mesh("rock")
			mi.scale = Vector3.ONE * 0.9
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.45, 0.43, 0.42)
			sm.roughness = 0.95
			mi.material_override = sm
			body = mi
			f.spin = Vector3(2.0, 1.0, 3.0)
		_:
			body = f._ball(0.26, color, Vector3.ONE)
			f.add_child(FxParts.emitter({"tex": "p_spore", "n": 14, "life": 0.5, "size": [0.12, 0.26], "color": color, "speed": [0.1, 0.6],
				"radius": 0.12, "energy": 2.0}))
			f._glow(color, 1.4, 5.0)
	if from_pos != null:
		f.from = from_pos
		f.arc = clampf(G.flat_dist(from_pos, spot) * 0.35, 1.5, 5.0)
	if body:
		f.add_child(body)
	level.fx.add_child(f)
	f.global_position = f.from
	return f


func _ball(r: float, color: Color, stretch: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.scale = stretch
	mi.material_override = Fx.glow_mat(color, 3.0, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _glow(color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	add_child(l)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / maxf(time, 0.01), 0.0, 1.0)
	# a fall gathers speed; a lob travels evenly and rises in the middle
	var along := k * k if arc <= 0.0 else k
	var p := from.lerp(to, along)
	p.y += sin(k * PI) * arc
	global_position = p
	rotation += spin * delta
	if k >= 1.0:
		set_process(false)
		# leave the trail a moment to thin out, then go
		for c in get_children():
			if c is CPUParticles3D:
				(c as CPUParticles3D).emitting = false
			else:
				c.visible = false
		create_tween().tween_callback(queue_free).set_delay(0.8)
