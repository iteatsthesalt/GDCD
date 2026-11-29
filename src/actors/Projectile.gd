class_name Projectile
extends Node3D
## A shot in flight (sling stones, arrows, fire, hexes, spore bolts). No physics bodies: it checks
## distance to targets and asks the level grid about walls.
##
## What a shot can do besides fly straight, each switched on by one field:
##   homing      turns toward the nearest target          pierce      goes on through bodies
##   bounces     glances off that many walls              split       breaks into that many fragments
##   blast       bursts over that radius when it ends     chain       arcs on to that many more bodies
##   weave       swings side to side (a wave)             orbit       circles its owner, then flies off
##   comes_back  turns round and returns to the thrower

const LOOKS := {
	"orb": {"hit": "proj_hit"},
	"arrow": {"hit": "arrow_hit", "mesh": "arrow"},
	"stone": {"hit": "stone_hit", "mesh": "stone"},
	"fire": {"hit": "fire_hit", "trail": "p_flame"},
	"ice": {"hit": "ice_hit", "mesh": "shard"},
	"hex": {"hit": "shadow_flame", "trail": "p_wisp"},
	"arcane": {"hit": "arcane_hit", "trail": "p_star"},
	"bolt": {"hit": "static_crackle", "trail": "p_spark"},
	"spore": {"hit": "proj_hit", "trail": "p_spore"},
	"shard": {"hit": "crystal_burst", "mesh": "shard"},
	"blade": {"hit": "wind_blade", "mesh": "blade"},
}

var level: Level
var team := "enemy"
var owner_actor
var dir := Vector3(0, 0, 1)
var speed := 12.0
var damage := 8.0
var hit_radius := 0.45
var life := 4.0
var color := Color(1, 0.6, 0.2)
var pierce := false
var homing := 0.0
var on_hit: Callable
var effect := ""          # any effect Status.inflict knows: burn, poison, chill, shock, curse ...
var look := "orb"
var bounces := 0
var split := 0
var blast := 0.0
var chain := 0
var weave := 0.0
var orbit := 0.0
var orbit_time := 0.0
var comes_back := false
var gen := 0              # 0 as thrown, 1 a fragment (fragments do not split again)
var _hit: Array = []
var _visual: MeshInstance3D
var _t := 0.0
var _base := Vector3.ZERO
var _based := false
var _reach := 0.0
var _returning := false
var _angle := 0.0
var _done := false
static var fired: Dictionary = {}     # look -> shots made (self-tests)
static var events: Dictionary = {}    # "bounce", "split", "blast", "chain", "back" -> times it happened


func _ready() -> void:
	fired[look] = int(fired.get(look, 0)) + 1
	var spec: Dictionary = LOOKS.get(look, LOOKS["orb"])
	_visual = MeshInstance3D.new()
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match String(spec.get("mesh", "")):
		"arrow":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.012
			cm.bottom_radius = 0.03
			cm.height = 1.0
			cm.radial_segments = 6
			_visual.mesh = cm
			_visual.rotation.x = -PI * 0.5       # the shaft lies along the way it flies
			_visual.material_override = Fx.glow_mat(color, 1.6, false)
		"stone":
			_visual.mesh = FxParts.chunk_mesh("rock")
			_visual.scale = Vector3.ONE * hit_radius * 0.9
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.5, 0.48, 0.45)
			sm.roughness = 0.9
			sm.emission_enabled = true
			sm.emission = color
			sm.emission_energy_multiplier = 0.35
			_visual.material_override = sm
		"shard", "blade":
			_visual.mesh = FxParts.chunk_mesh("shard")
			_visual.scale = Vector3(1.0, 1.0, 2.6 if spec["mesh"] == "shard" else 1.2) * hit_radius * (1.1 if spec["mesh"] == "shard" else 2.2)
			_visual.material_override = Fx.glow_mat(color, 2.6, false)
		_:
			var ball := SphereMesh.new()
			ball.radius = hit_radius * 0.55
			ball.height = hit_radius * 1.1
			_visual.mesh = ball
			_visual.material_override = Fx.glow_mat(color, 2.0, false)
	add_child(_visual)
	if spec.has("trail"):
		var tr := FxParts.emitter({"tex": spec["trail"], "n": 12, "life": 0.4, "size": [hit_radius * 0.5, hit_radius * 1.0], "color": color,
			"speed": [0.1, 0.5], "radius": hit_radius * 0.3, "energy": 1.5, "grav": 0.3})
		add_child(tr)
	else:
		add_child(Fx.emitter(color, 8, 0.35, hit_radius * 0.5, hit_radius * 0.3, 0.2))
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.0
	l.omni_range = 3.5
	l.shadow_enabled = false
	add_child(l)
	_reach = life * 0.5
	_point()


func _point() -> void:
	if dir.length_squared() > 0.001 and _visual:
		rotation.y = atan2(dir.x, dir.z)


func _note(what: String) -> void:
	events[what] = int(events.get(what, 0)) + 1


func _owner():
	return owner_actor if owner_actor != null and is_instance_valid(owner_actor) else null


func _physics_process(delta: float) -> void:
	if _done:
		return
	if not is_instance_valid(level):
		queue_free()
		return
	if not _based:
		_base = global_position
		_based = true
	_t += delta
	var who = _owner()
	# held in a ring round whoever made it, then let go along the way it was heading
	if orbit > 0.0 and orbit_time > 0.0:
		orbit_time -= delta
		if who == null or not who.alive:
			orbit_time = 0.0
		else:
			if _angle == 0.0:
				_angle = atan2(global_position.z - who.global_position.z, global_position.x - who.global_position.x)
			_angle += delta * 2.6
			var ring := Vector3(cos(_angle), 0, sin(_angle))
			global_position = Vector3(who.global_position.x, global_position.y, who.global_position.z) + ring * orbit
			dir = Vector3(-ring.z, 0, ring.x)
			_base = global_position
			_point()
			_touch()
			if orbit_time <= 0.0:
				dir = ring
				life = maxf(life, 2.2)
		return
	life -= delta
	if life <= 0.0:
		_end(false)
		return
	var targets := level.targets_for(team)
	if comes_back and not _returning and _t >= _reach:
		_returning = true
		_hit.clear()
		_note("back")
	if _returning:
		if who == null:
			_end(false)
			return
		var home: Vector3 = G.flat(who.global_position - global_position)
		if home.length() < 0.9:
			_done = true
			queue_free()
			return
		dir = dir.lerp(home.normalized(), clampf(8.0 * delta, 0.0, 1.0)).normalized()
	elif homing > 0.0:
		var t = level.nearest(targets, global_position, 14.0)
		if t:
			var want: Vector3 = G.flat(t.global_position - global_position).normalized()
			dir = dir.lerp(want, clampf(homing * delta, 0.0, 1.0)).normalized()
	var step := dir * speed * delta
	var next := _base + step
	if level.is_blocked(next):
		if bounces > 0:
			bounces -= 1
			# which way is the wall? try each axis on its own and turn back along the one that is shut
			if level.is_blocked(_base + Vector3(step.x, 0, 0)):
				dir.x = -dir.x
			if level.is_blocked(_base + Vector3(0, 0, step.z)):
				dir.z = -dir.z
			dir = dir.normalized()
			_hit.clear()
			_note("bounce")
			FxLib.play(level, "ricochet", global_position, {"color": color, "quiet": true})
			_point()
			return
		_end(true)
		return
	_base = next
	var off := Vector3.ZERO
	if weave > 0.0:
		off = Vector3(dir.z, 0, -dir.x) * sin(_t * 7.0) * weave
	global_position = _base + off
	_point()
	if level.breakables.size() > 0 and level.hit_breakables(global_position, hit_radius, damage, who, dir) > 0 and not pierce:
		_end(false)
		return
	_touch()


func _touch() -> void:
	for a in level.targets_for(team):
		if _done:
			return
		if not is_instance_valid(a) or not a.alive or _hit.has(a):
			continue
		if G.flat_dist(a.global_position, global_position) <= hit_radius + a.radius:
			_hit.append(a)
			var dealt: float = a.take_damage(damage, _owner(), dir, {"kb": 3.0, "ranged": true})
			if dealt > 0.0:
				Status.inflict(a, effect, damage, _owner(), 1.1)
				if chain > 0:
					_arc_on(a)
			if on_hit.is_valid():
				on_hit.call(a)
			if not pierce and not (orbit > 0.0 and orbit_time > 0.0):
				_end(false)
				return


## Lightning does not stop at the first body: it jumps to the nearest others.
func _arc_on(from_actor) -> void:
	var at = from_actor
	for i in chain:
		var best = null
		var best_d := 5.5
		for o in level.targets_for(team):
			if not is_instance_valid(o) or not o.alive or _hit.has(o):
				continue
			var d := G.flat_dist(o.global_position, at.global_position)
			if d < best_d:
				best_d = d
				best = o
		if best == null:
			return
		_hit.append(best)
		_note("chain")
		FxLib.play(level, "chain_zap", at.center(), {"to": best.center(), "color": color})
		if best.take_damage(damage * 0.6, _owner(), best.global_position - at.global_position, {"kb": 1.5, "ranged": true}) > 0.0:
			Status.inflict(best, effect, damage, _owner(), 0.8)
		at = best


## Ended from outside (the Unwritten's Unmaking takes shots out of the air).
func pop() -> void:
	_end(false)


func _end(wall: bool) -> void:
	if _done:
		return
	_done = true
	var spec: Dictionary = LOOKS.get(look, LOOKS["orb"])
	var back := -dir if wall else dir
	FxLib.play(level, String(spec["hit"]), global_position, {"color": color, "dir": back})
	if blast > 0.0:
		_note("blast")
		FxLib.play(level, "proj_explode", global_position, {"color": color, "scale": clampf(blast / 2.2, 0.6, 1.8)})
		for a in level.in_radius(level.targets_for(team), global_position, blast):
			if _hit.has(a):
				continue
			if a.take_damage(damage * 0.6, _owner(), a.global_position - global_position, {"kb": 5.0, "ranged": true}) > 0.0:
				Status.inflict(a, effect, damage, _owner(), 0.8)
		level.hit_breakables(global_position, blast, damage, _owner())
		if effect == "burn":
			level.ignite(global_position, blast, _owner())
	elif effect == "burn":
		level.ignite(global_position, hit_radius + 0.4, _owner())
	if split > 0 and gen == 0:
		_note("split")
		FxLib.play(level, "proj_split", global_position, {"color": color, "quiet": true})
		for i in split:
			var f := Projectile.new()
			f.level = level
			f.team = team
			f.owner_actor = owner_actor
			var a := deg_to_rad(lerpf(-55.0, 55.0, float(i) / maxf(split - 1, 1.0)))
			f.dir = back.rotated(Vector3.UP, a).normalized()
			f.speed = speed * 0.85
			f.damage = damage * 0.45
			f.hit_radius = hit_radius * 0.7
			f.life = 1.1
			f.color = color
			f.effect = effect
			f.look = look
			f.gen = 1
			f._hit = _hit.duplicate()
			level.add_child(f)
			f.global_position = global_position + f.dir * 0.3
	queue_free()
