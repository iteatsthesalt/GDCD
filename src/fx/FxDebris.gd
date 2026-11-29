class_name FxDebris
extends MultiMeshInstance3D
## Chunks thrown out of something that broke: they fly, drop, bounce on the floor, come to rest
## and shrink away. Moved by hand (no physics bodies), so a hundred of them cost next to nothing.

const GRAVITY := 19.0

var life := 2.6
var bounce := 0.34
var _n := 0
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _axis: PackedVector3Array = PackedVector3Array()
var _ang: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _t := 0.0


## spec keys: n kind color speed up size spread life glow dir
func setup(origin: Vector3, s: Dictionary) -> FxDebris:
	_n = int(maxf(1.0, round(FxParts.f(s, "n", 8.0) * FxParts.detail)))
	life = FxParts.f(s, "life", 2.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = FxParts.chunk_mesh(String(s.get("kind", "rock")))
	mm.instance_count = _n
	multimesh = mm
	var m := StandardMaterial3D.new()
	var c := FxParts.col(s, "color", Color(0.4, 0.38, 0.36))
	m.albedo_color = c
	m.roughness = 0.85
	var glow := FxParts.f(s, "glow", 0.0)
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := FxParts.rng2(s, "speed", 2.0, 6.0)
	var up := FxParts.rng2(s, "up", 3.0, 7.0)
	var sz := FxParts.rng2(s, "size", 0.12, 0.3)
	var push := FxParts.vec(s, "dir", Vector3.ZERO)
	var spread := FxParts.f(s, "spread", 0.35)
	for i in _n:
		var ang := randf() * TAU
		var out := Vector3(cos(ang), 0, sin(ang))
		_pos.append(origin + out * randf() * spread + Vector3(0, randf_range(0.2, 0.9), 0))
		_vel.append(out * randf_range(sp.x, sp.y) + Vector3(0, randf_range(up.x, up.y), 0) + push * randf_range(0.5, 1.0))
		_axis.append(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized())
		_ang.append(randf() * TAU)
		_spin.append(randf_range(4.0, 14.0))
		_size.append(randf_range(sz.x, sz.y))
	return self


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_write(1.0)


func _write(k: float) -> void:
	for i in _n:
		var b := Basis(_axis[i], _ang[i]).scaled(Vector3.ONE * _size[i] * k)
		multimesh.set_instance_transform(i, Transform3D(b, _pos[i]))


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	for i in _n:
		var p := _pos[i]
		var v := _vel[i]
		var floor_y := _size[i] * 0.3
		if p.y <= floor_y and absf(v.y) < 0.6 and v.length_squared() < 0.3:
			continue                                  # at rest
		v.y -= GRAVITY * delta
		p += v * delta
		if p.y < floor_y:
			p.y = floor_y
			v.y = -v.y * bounce
			v.x *= 0.62
			v.z *= 0.62
			_spin[i] *= 0.5
		_ang[i] += _spin[i] * delta
		_pos[i] = p
		_vel[i] = v
	_write(clampf((life - _t) / 0.5, 0.0, 1.0))
