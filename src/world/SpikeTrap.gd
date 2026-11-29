class_name SpikeTrap
extends Node3D
## Floor spikes on a timer: down, warning, up. They do not care whose feet they find.

var level: Level
var half := 1.5
var damage := 14.0
var period := 3.6
var offset := 0.0
var _t := 0.0
var _phase := 0            # 0 down, 1 warning, 2 up
var _model: Node3D
var _hit: Array = []
var _tele: Node3D


func setup(lvl: Level, pos: Vector3, size: float, dmg: float, phase_offset: float) -> SpikeTrap:
	level = lvl
	half = size * 0.5
	damage = dmg
	offset = phase_offset
	position = Vector3(pos.x, 0.0, pos.z)
	return self


func _ready() -> void:
	_model = Assets.prop("trap_spikes", half * 2.0, "w")
	add_child(_model)
	_model.position.y = -0.62
	_t = offset
	# a dark plate so the trap can be read before it fires
	var plate := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(half * 2.0, half * 2.0)
	plate.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.04, 0.04)
	m.roughness = 0.6
	m.metallic = 0.5
	plate.material_override = m
	plate.position.y = 0.02
	add_child(plate)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(level):
		return
	_t += delta
	var k := fmod(_t, period)
	var want := 0
	if k > period - 1.9:
		want = 1
	if k > period - 1.1:
		want = 2
	if want != _phase:
		_phase = want
		match _phase:
			0:
				create_tween().tween_property(_model, "position:y", -0.62, 0.35)
			1:
				_hit.clear()
				create_tween().tween_property(_model, "position:y", -0.45, 0.2)
				_tele = Fx.telegraph(level.fx, global_position, "circle", 0.8, Color(1.0, 0.25, 0.2), half * 1.25)
			2:
				create_tween().tween_property(_model, "position:y", 0.0, 0.07)
				Sfx.play_at("spikes", global_position, -5.0)
	if _phase != 2:
		return
	var targets: Array = []
	targets.append_array(level.heroes)
	targets.append_array(level.allies)
	targets.append_array(level.enemies)
	for a in targets:
		if not is_instance_valid(a) or not a.alive or _hit.has(a) or a.get("flying") == true:
			continue
		var d: Vector3 = a.global_position - global_position
		if abs(d.x) < half + a.radius * 0.5 and abs(d.z) < half + a.radius * 0.5:
			_hit.append(a)
			var dmg := damage if a is Hero else damage * 2.5
			a.take_damage(dmg, null, Vector3.ZERO, {"kb": 0.0, "cause": "spikes"})
			a.apply_slow(0.6, 1.0)
			Fx.burst(level.fx, a.global_position + Vector3(0, 0.4, 0), Color(0.9, 0.2, 0.2), 10, 4.0, 0.4, 0.14)
