class_name BeamSweep
extends Node3D
## Beams of light turning round whoever cast them (the Ascended's last trick). They start thin and
## harmless for a moment so you can see where they are, then burn: step through a gap while they
## are thin, dodge through one, or stay close to the caster where the gaps turn slowly.

const WARM := 0.7                # seconds of warning before the beams hurt
const TICK := 0.45               # a body in a beam is hurt this often

var caster: Actor
var count := 3
var length := 9.0
var time := 4.0
var turn := 0.85                 # radians a second
var damage := 5.0
var color := Color(0.3, 1.0, 0.85)
var angle := 0.0
var _t := 0.0
var _beams: Array = []
var _lights: Array = []
var _next: Dictionary = {}       # body -> when it may be hurt again
static var sweeps := 0           # how many were started, and how often one burned somebody (self-tests)
static var burns := 0


func setup(by: Actor, n: int, reach: float, lasts: float, turn_speed: float, dmg: float, col: Color) -> void:
	caster = by
	count = n
	length = reach
	time = lasts
	turn = turn_speed
	damage = dmg
	color = col
	angle = randf() * TAU
	sweeps += 1
	for i in count:
		var b := FxBeam.new()
		b.color = color
		b.width = 0.12
		b.life = 0.0
		b.energy = 2.2
		add_child(b)
		_beams.append(b)
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = 0.0
		l.omni_range = 5.0
		l.shadow_enabled = false
		add_child(l)
		_lights.append(l)
	Sfx.play_at("cast", by.global_position, -3.0, 0.6)
	_place()


func _dir(i: int) -> Vector3:
	var a := angle + TAU * i / count
	return Vector3(cos(a), 0, sin(a))


## How far a beam gets before a wall stops it.
func _reach(from: Vector3, d: Vector3) -> float:
	var lvl := caster.level
	var s := 1.0
	while s < length:
		if lvl.is_blocked(from + d * s) and not lvl.is_pit(from + d * s):
			return s
		s += 0.75
	return length


func _place() -> void:
	var from := caster.global_position
	var live := _t >= WARM
	for i in count:
		var d := _dir(i)
		var reach := _reach(from, d)
		var b: FxBeam = _beams[i]
		b.a = from + Vector3(0, 1.0, 0) + d * (caster.radius + 0.2)
		b.b = from + Vector3(0, 1.0, 0) + d * reach
		b.width = 0.55 if live else 0.1
		(_lights[i] as OmniLight3D).global_position = from + Vector3(0, 1.0, 0) + d * reach * 0.6
		(_lights[i] as OmniLight3D).light_energy = 2.2 if live else 0.3


func _physics_process(delta: float) -> void:
	if caster == null or not is_instance_valid(caster) or not caster.alive or not is_instance_valid(caster.level):
		_finish()
		return
	_t += delta
	if _t >= time:
		_finish()
		return
	if _t >= WARM:
		angle += turn * delta
	_place()
	if _t < WARM:
		return
	var lvl := caster.level
	var from := caster.global_position
	var now := _t
	for t in lvl.targets_for(caster.team):
		if not is_instance_valid(t) or not t.alive or float(_next.get(t.get_instance_id(), 0.0)) > now:
			continue
		var rel: Vector3 = G.flat(t.global_position - from)
		for i in count:
			var d := _dir(i)
			var along := rel.dot(d)
			if along < caster.radius or along > _reach(from, d) + t.radius:
				continue
			if (rel - d * along).length() > 0.45 + t.radius:
				continue
			_next[t.get_instance_id()] = now + TICK
			if t.take_damage(damage, caster, d, {"kb": 2.5, "ranged": true}) > 0.0:
				burns += 1
				FxLib.play(lvl, "arcane_hit", t.center(), {"color": color, "dir": d, "quiet": true})
			break


func _finish() -> void:
	set_physics_process(false)
	for b in _beams:
		if is_instance_valid(b):
			(b as FxBeam).stop(0.2)
	create_tween().tween_callback(queue_free).set_delay(0.3)
