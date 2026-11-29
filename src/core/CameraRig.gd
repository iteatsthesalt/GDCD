class_name CameraRig
extends Node3D
## Close third-person camera. It sits behind the hero and a little over the right shoulder,
## turns with the mouse, the right stick or a finger, pulls in rather than pass through a wall,
## and can lock onto a foe. ("fixed" mode is a plain stage shot, used by the Rig Lab.)

const DIST := 4.0                # metres behind the hero
const HEIGHT := 1.5              # the point it turns about, above the hero's feet
const SHOULDER := 0.42           # metres to the right of that point
const PITCH_MIN := -0.62         # looking up (radians)
const PITCH_MAX := 1.05          # looking down
const PITCH_REST := 0.21
const LOCK_RANGE := 22.0
const MOUSE_RAD := 0.0026        # radians per pixel of mouse travel at look speed 1
const STICK_YAW := 3.0           # radians per second at full stick
const STICK_PITCH := 1.9
const BALL := 0.22               # the camera's own size when it tests for walls
const GROUND := 0.3              # it never goes lower than this above the floor
const THIN := 1.25               # metres: anything slighter than this between camera and hero is ignored
const GAP := 0.04                # metres it keeps back from whatever stopped it

var cam: Camera3D
var target: Node3D
var mode := "follow"
var offset := Vector3(0.0, 0.55, 5.4)    # fixed mode: where the camera stands, from the target
var yaw := 0.0                   # the way the camera looks, around the vertical: 0 = towards +z
var pitch := PITCH_REST          # positive looks down
var zoom := 1.0
var zoom_target := 1.0
var lock: Node3D                 # the foe the camera is locked to, if any
var look_idle := 99.0            # seconds since the player last turned the camera
var arm := 1.0                   # share of the distance behind that is clear of walls, 0..1
var side := 1.0                  # the same for the step out over the shoulder
var crowd := 0.0                 # 0..1: how much of a fight is going on around the hero
var _shake := 0.0
var _focus := Vector3.ZERO
var _focus_override := false
var _override_pos := Vector3.ZERO
var _query: PhysicsShapeQueryParameters3D
var _recenter := 0.0
var _recenter_yaw := 0.0
var _flick := 0.0
var _switch_cd := 0.0
var _lock_blind := 0.0
var _hidden: Node3D              # a model put out of sight because the camera is on top of it


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 56.0
	cam.near = 0.12
	cam.far = 260.0
	add_child(cam)
	cam.current = true
	process_priority = 100           # after everything that moves this frame
	var ball := SphereShape3D.new()
	ball.radius = BALL
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = ball
	_query.collision_mask = 1        # the world: walls and anything that blocks feet
	_query.margin = 0.02


# --- directions the rest of the game steers by ---------------------------------------------------
func forward_flat() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func right_flat() -> Vector3:
	return Vector3(-cos(yaw), 0.0, sin(yaw))


func look_dir() -> Vector3:
	return Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))


## Point the camera along a flat world direction (the Rig Lab and the self-test use this).
func face_along(dir: Vector3, down: float = PITCH_REST) -> void:
	if Vector2(dir.x, dir.z).length() > 0.001:
		yaw = atan2(dir.x, dir.z)
	pitch = clampf(down, PITCH_MIN, PITCH_MAX)
	_recenter = 0.0


# --- what moves it -------------------------------------------------------------------------------
## Turn the view. `dx` to the right and `dy` downward, in radians.
func look(dx: float, dy: float) -> void:
	look_idle = 0.0
	_recenter = 0.0
	if mode != "follow":
		yaw -= dx
		return
	if locked():
		# locked on: a firm flick left or right moves to the next foe that way
		_flick += dx
		return
	yaw = wrapf(yaw - dx, -PI, PI)
	pitch = clampf(pitch + dy, PITCH_MIN, PITCH_MAX)


func _target_pos() -> Vector3:
	if target.has_method("visual_position"):
		return target.visual_position()
	return target.global_position


func snap() -> void:
	if target and is_instance_valid(target):
		_focus = target.global_position
		if mode == "follow" and "facing" in target:
			var f: Vector3 = target.facing
			yaw = atan2(f.x, f.z)
			pitch = PITCH_REST
	arm = 1.0
	side = 1.0
	zoom = zoom_target
	lock = null
	_recenter = 0.0
	_place(0.0)


## Settle at once where the present view puts it (no easing in from where it was).
func snap_keep_view() -> void:
	if target and is_instance_valid(target):
		_focus = target.global_position
	arm = 1.0
	side = 1.0
	_place(0.0)


## Swing round to sit behind the hero.
func recenter() -> void:
	if target and is_instance_valid(target) and "facing" in target:
		var f: Vector3 = target.facing
		_recenter_yaw = atan2(f.x, f.z)
		_recenter = 0.35


func shake(amount: float) -> void:
	if Save.settings.get("shake", true):
		_shake = max(_shake, amount)


func focus_on(pos: Vector3) -> void:
	_focus_override = true
	_override_pos = pos
	lock = null


func release_focus() -> void:
	_focus_override = false


# --- lock-on -------------------------------------------------------------------------------------
func locked() -> bool:
	return lock != null and is_instance_valid(lock)


## Lock onto the best foe in view, or let go of the one held. With nothing to lock, the camera
## swings round behind the hero instead. Returns whether a foe is now locked.
func toggle_lock(level: Level) -> bool:
	if locked():
		lock = null
		return false
	lock = find_lock(level, null, 0.0)
	if lock == null:
		recenter()
		return false
	_lock_blind = 0.0
	_flick = 0.0
	return true


## Whether nothing solid stands between the camera's pivot and a point.
func sees(point: Vector3) -> bool:
	var w := get_world_3d()
	if w == null or w.direct_space_state == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(_focus + Vector3(0.0, HEIGHT, 0.0), point, 1)
	return w.direct_space_state.intersect_ray(q).is_empty()


func _lockable(e) -> bool:
	return is_instance_valid(e) and e.alive and e.get("hostile") != false


## The foe to lock: straight ahead beats near. `to_side` -1 / +1 asks for the next one to the
## left / right of the foe held now.
func find_lock(level: Level, exclude: Node3D, to_side: float) -> Node3D:
	if level == null:
		return null
	var best: Node3D = null
	var best_score := 1e9
	var f := forward_flat()
	var r := right_flat()
	for wide in [false, true]:
		for e in level.enemies:
			if not _lockable(e) or e == exclude:
				continue
			var to: Vector3 = e.global_position - _focus
			to.y = 0.0
			var d := to.length()
			if d > LOCK_RANGE or d < 0.05:
				continue
			var dirn := to / d
			var ang := acos(clampf(f.dot(dirn), -1.0, 1.0))
			if to_side != 0.0:
				if r.dot(dirn) * to_side < 0.04:
					continue
			elif not wide and ang > 1.2:
				continue            # first pass: what is in front
			elif wide and d > 10.0:
				continue            # second pass: anything close, wherever it is
			if not sees(e.center()):
				continue
			var score := ang * 9.0 + d
			if score < best_score:
				best_score = score
				best = e
		if best != null or to_side != 0.0:
			break
	return best


func _track_lock(delta: float, level: Level) -> void:
	_switch_cd = maxf(0.0, _switch_cd - delta)
	var e = lock
	var gone: bool = not _lockable(e)
	if not gone:
		var to: Vector3 = e.global_position - _focus
		to.y = 0.0
		if to.length() > LOCK_RANGE + 3.0:
			gone = true
		elif not sees(e.center()):
			_lock_blind += delta
			gone = _lock_blind > 2.0
		else:
			_lock_blind = 0.0
	if gone:
		# it died or got away: take the next one if there is one close, else let go
		lock = find_lock(level, e if is_instance_valid(e) else null, 0.0)
		_lock_blind = 0.0
		if lock == null:
			return
		e = lock
	if absf(_flick) > 0.09 and _switch_cd <= 0.0:
		var other := find_lock(level, e, signf(_flick))
		if other != null:
			lock = other
			e = other
		_switch_cd = 0.3
		_flick = 0.0
	_flick = move_toward(_flick, 0.0, delta * 0.5)
	var to2: Vector3 = e.global_position - _focus
	to2.y = 0.0
	if to2.length() > 0.4:
		yaw = lerp_angle(yaw, atan2(to2.x, to2.z), 1.0 - exp(-7.0 * delta))
	# look a little more steeply at something close, flatter at something far
	var want_pitch: float = clampf(0.3 - to2.length() * 0.012, 0.1, 0.3)
	pitch = lerpf(pitch, want_pitch, 1.0 - exp(-3.0 * delta))


# --- frame ---------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	var want := _focus
	if _focus_override:
		want = _override_pos
	elif target and is_instance_valid(target):
		want = _target_pos()
	zoom = lerpf(zoom, zoom_target, 1.0 - exp(-3.0 * delta))
	_shake = maxf(0.0, _shake - delta * 2.4)
	if mode != "follow":
		_focus = _focus.lerp(want, 1.0 - exp(-6.5 * delta))
		_place(delta)
		return
	_focus = _focus.lerp(want, 1.0 - exp(-18.0 * delta))
	look_idle += delta
	var level: Level = get_parent() as Level
	var playing: bool = G.main != null and G.main.in_play() and not G.main.ui_blocks_input() and not _focus_override
	if playing:
		_stick_look(delta)
	if _focus_override:
		yaw += delta * 0.12                 # the long look at what is left
		pitch = lerpf(pitch, 0.42, 1.0 - exp(-1.2 * delta))
	elif lock != null:
		_track_lock(delta, level)
	elif _recenter > 0.0:
		_recenter -= delta
		yaw = lerp_angle(yaw, _recenter_yaw, 1.0 - exp(-12.0 * delta))
		pitch = lerpf(pitch, PITCH_REST, 1.0 - exp(-8.0 * delta))
	elif playing and look_idle > 0.9 and bool(Save.settings.get("follow", true)) and target and is_instance_valid(target) and target is CharacterBody3D:
		# nobody is steering the view: drift round to follow where the hero is heading
		var vel: Vector3 = (target as CharacterBody3D).velocity
		vel.y = 0.0
		if vel.length() > 1.2:
			var mv := vel.normalized()
			if forward_flat().dot(mv) > -0.8:      # not when running straight at the camera
				yaw -= right_flat().dot(mv) * 1.5 * delta
			pitch = lerpf(pitch, PITCH_REST, 1.0 - exp(-0.7 * delta))
	# stand a little further back when there is a fight to see
	var fight := 0.0
	if level != null and not _focus_override:
		for e in level.enemies:
			if _lockable(e) and e.get("state") != 0 and G.flat_dist(e.global_position, _focus) < 12.0 + e.radius:
				fight = maxf(fight, 0.5 + (e.body_height - 1.0) * 0.35)       # further for big things
	crowd = lerpf(crowd, clampf(fight, 0.0, 1.6), 1.0 - exp(-1.6 * delta))
	yaw = wrapf(yaw, -PI, PI)
	pitch = clampf(pitch, PITCH_MIN, PITCH_MAX)
	_place(delta)


func _stick_look(delta: float) -> void:
	var pad: int = G.main.pad_id if G.main else 0
	var s := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
	var m := s.length()
	if m < 0.2:
		return
	s = s / m * ((m - 0.2) / 0.8)      # dead zone, then the full range
	var k: float = float(Save.settings.get("look", 1.0))
	var inv: float = -1.0 if bool(Save.settings.get("invert_y", false)) else 1.0
	look(s.x * STICK_YAW * k * delta, s.y * STICK_PITCH * k * inv * delta)


## How much of the way from `from` to `to` the camera can travel before it meets the world.
func _clear_share(from: Vector3, to: Vector3) -> float:
	var w := get_world_3d()
	if w == null:
		return 1.0
	var space := w.direct_space_state
	if space == null:
		return 1.0
	_query.transform = Transform3D(Basis.IDENTITY, from)
	_query.motion = to - from
	var res := space.cast_motion(_query)
	if res.size() < 1:
		return 1.0
	var safe := clampf(res[0], 0.0, 1.0)
	if safe >= 0.999:
		return 1.0
	# Stop a little short of whatever was met. A sweep that starts out touching a wall does not
	# see that wall at all, and the next sweep starts where this one ended: without the gap, a
	# hero with a shoulder to the wall could send the camera straight through it.
	return clampf(safe - GAP / maxf(from.distance_to(to), 0.001), 0.0, 1.0)


## Whether the camera would be touching the world if it stood at this point.
func _blocked_at(p: Vector3) -> bool:
	var w := get_world_3d()
	if w == null or w.direct_space_state == null:
		return false
	_query.transform = Transform3D(Basis.IDENTITY, p)
	_query.motion = Vector3.ZERO
	return not w.direct_space_state.intersect_shape(_query, 1).is_empty()


## How far behind the hero the camera wants to stand right now.
func distance() -> float:
	return DIST * zoom * (1.0 + 0.2 * crowd)


func _place(delta: float) -> void:
	var jitter := Vector3.ZERO
	if _shake > 0.0:
		jitter = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
	if mode != "follow":
		var off := offset.rotated(Vector3.UP, yaw)
		global_position = _focus + off * zoom + jitter * 0.35
		cam.look_at(_focus + Vector3(0, 0.9, 0) + jitter * 0.1, Vector3.UP)
		return
	var dir := look_dir()
	var pivot := _focus + Vector3(0.0, HEIGHT, 0.0)
	if target and is_instance_valid(target) and not _focus_override:
		# the pivot trails the hero a little; it must not cut through a corner on the way
		var head := _target_pos() + Vector3(0.0, HEIGHT, 0.0)
		pivot = head.lerp(pivot, _clear_share(head, pivot))
	# first out over the shoulder, then back: each only as far as the world lets it
	var out := right_flat() * SHOULDER
	var free_side := _clear_share(pivot, pivot + out)
	if free_side < side or delta <= 0.0:
		side = free_side
	else:
		side = lerpf(side, free_side, 1.0 - exp(-5.0 * delta))
	var base := pivot + out * side
	var back := -dir * distance()
	var free_back := _clear_share(base, base + back)
	if free_back < 0.999 and not _blocked_at(base + back):
		# Something slight in the way (a lamp post) while the camera's own place behind it is
		# clear? Let it pass through the view; lurching in and out for every post is worse.
		# (The place has to be tested on its own: a sweep that starts inside a wall does not
		# notice that wall.)
		var behind := _clear_share(base + back, base)
		if (1.0 - behind - free_back) * back.length() < THIN:
			free_back = 1.0
	if back.y < -0.001:
		# looking up swings the camera down: it slides in along the ground, never under it
		free_back = minf(free_back, clampf((base.y - GROUND) / -back.y, 0.0, 1.0))
	if free_back < arm or delta <= 0.0:
		arm = free_back               # never lag behind a wall
	else:
		arm = lerpf(arm, free_back, 1.0 - exp(-4.0 * delta))
	var pos := base + back * arm
	if _blocked_at(pos):
		# Belt and braces: whatever the sweeps concluded, the picture is never drawn from inside
		# something. Step in toward the hero until the spot is clear; the hero's own head always is.
		var k := arm
		for i in 7:
			k *= 0.6
			pos = base + back * k
			if not _blocked_at(pos):
				break
		if _blocked_at(pos):
			k = 0.0
			pos = pivot
			if _blocked_at(pivot) and target and is_instance_valid(target):
				pos = _target_pos() + Vector3(0.0, HEIGHT, 0.0)
		arm = k
	# squeezed in close (a wall at the hero's back): rise a little, to look over the shoulder
	# instead of into it
	pos.y += (1.0 - arm) * (1.0 - arm) * 0.5
	global_position = pos + jitter * 0.12
	cam.look_at(global_position + dir + jitter * 0.03, Vector3.UP)
	# pushed right up against the hero's back: do not fill the screen with it
	var close := Vector2(pos.x - pivot.x, pos.z - pivot.z).length() < 0.95
	if _hidden != null and (not is_instance_valid(_hidden) or _hidden != target or not close):
		if is_instance_valid(_hidden):
			_hidden.model_pivot.visible = true
		_hidden = null
	if close and _hidden == null and not _focus_override and target and is_instance_valid(target) \
			and "model_pivot" in target and target.model_pivot != null and target.get("alive") == true:
		target.model_pivot.visible = false
		_hidden = target


## Where the middle of the screen meets the ground (y = 0).
func aim_ground() -> Vector3:
	var from := cam.global_position
	var dir := look_dir()
	if dir.y > -0.0001:
		return _focus + forward_flat() * 30.0
	return from + dir * (-from.y / dir.y)
