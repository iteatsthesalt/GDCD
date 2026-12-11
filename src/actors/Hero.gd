class_name Hero
extends Actor
## A playable being. Driven by the player, or by a simple brain when it is the Chaos-mode
## companion. One life, one character: when it dies its record closes for good.

enum St { IDLE, ATTACK, HEAVY, DODGE, HURT, DRINK, DEAD, CINEMATIC, FALLING, ART }

const LANTERN := 2.3             # the light every hero carries

# "from" / "hits" are seconds inside the Meshy clip (measured with tools/anim_timing.py: the
# moments the weapon hand moves fastest). "dur" is how long the move lasts in play.
const ATTACKS := {
	"knight": {
		"chain": [
			{"anim": "attack1", "from": 0.52, "hits": [0.80], "speed": 1.3, "dur": 0.5, "mult": 1.0, "reach": 2.7, "arc": 120.0, "lunge": 2.2, "stam": 11.0},
			{"anim": "attack2", "from": 0.36, "hits": [0.63, 1.18], "speed": 1.45, "dur": 0.78, "mult": 0.7, "reach": 2.7, "arc": 130.0, "lunge": 2.6, "stam": 13.0},
			{"anim": "attack3", "from": 0.4, "hits": [0.72], "speed": 1.3, "dur": 0.62, "mult": 1.55, "reach": 3.1, "arc": 90.0, "lunge": 3.4, "stam": 14.0},
		],
		"heavy": {"anim": "heavy", "from": 0.55, "hits": [1.15], "speed": 1.3, "dur": 0.85, "mult": 2.5, "reach": 3.4, "arc": 180.0, "lunge": 2.0, "stam": 28.0, "stagger": 0.7},
	},
	"nightfox": {
		"chain": [
			{"anim": "attack1", "from": 0.56, "hits": [0.80], "speed": 1.7, "dur": 0.36, "mult": 0.85, "reach": 2.2, "arc": 110.0, "lunge": 2.6, "stam": 8.0},
			{"anim": "attack2", "from": 0.4, "hits": [0.63, 1.18], "speed": 1.9, "dur": 0.56, "mult": 0.55, "reach": 2.2, "arc": 120.0, "lunge": 2.8, "stam": 9.0},
			{"anim": "attack3", "from": 0.45, "hits": [0.72], "speed": 1.7, "dur": 0.44, "mult": 1.3, "reach": 2.6, "arc": 80.0, "lunge": 4.0, "stam": 10.0},
		],
		"heavy": {"anim": "heavy", "from": 0.75, "hits": [1.15], "speed": 1.6, "dur": 0.6, "mult": 1.9, "reach": 2.0, "arc": 360.0, "lunge": 0.0, "stam": 26.0, "pounce": 7.0},
	},
	"unwritten": {
		"chain": [
			{"anim": "attack1", "from": 0.54, "hits": [0.80], "speed": 1.5, "dur": 0.42, "mult": 0.95, "reach": 2.4, "arc": 115.0, "lunge": 2.3, "stam": 10.0},
			{"anim": "attack2", "from": 0.38, "hits": [0.63, 1.18], "speed": 1.6, "dur": 0.68, "mult": 0.62, "reach": 2.4, "arc": 125.0, "lunge": 2.6, "stam": 11.0},
			{"anim": "attack3", "from": 0.42, "hits": [0.72], "speed": 1.5, "dur": 0.52, "mult": 1.45, "reach": 2.8, "arc": 85.0, "lunge": 3.4, "stam": 12.0},
		],
		"heavy": {"anim": "cast", "from": 0.12, "hits": [0.6], "speed": 1.25, "dur": 0.8, "mult": 1.7, "reach": 4.4, "arc": 360.0, "lunge": 0.0, "stam": 30.0, "burst": true},
	},
}

## The Ember Art: each being's great working. It fills as you land blows and dodge well, and is
## spent all at once (R, or the right trigger).
const ARTS := {
	"knight": {"name": "Cinderstorm", "says": "A whirl of fire turns round you for a few seconds and burns what it touches.", "time": 4.5, "color": Color(1.0, 0.5, 0.12)},
	"nightfox": {"name": "Gloamstep", "says": "Unseen, quick and furious for a while. The first blow from hiding always crits.", "time": 6.0, "color": Color(0.55, 0.6, 1.0)},
	"unwritten": {"name": "Unmaking", "says": "Time stops for everything near you. When it starts again, they pay for it.", "time": 3.2, "color": Color(0.5, 0.95, 0.9)},
}
const ART_REACH := 13.0

var being := "knight"
var life: Dictionary = {}
var info: Dictionary = {}
var bonus: Dictionary = {"flags": {}}
var human := true
var state: int = St.IDLE
var state_t := 0.0
var stamina := 100.0
var max_stamina := 100.0
var stam_delay := 0.0
var flasks := 3
var max_flasks := 3
var base_dmg := 14.0
var crit := 0.05
var crit_mult := 1.75
var resist := 0.0
var ember_mult := 1.0
var luck := 0.0
var pickup_radius := 3.6
var has_weapon := false
var tempo := 0
var kindled_used := false
var combat_t := 99.0
var move_input := Vector3.ZERO
var aim_dir := Vector3(0, 0, 1)
var leader: Hero
var trail: Trail
var weapon_aura: BoneAura
var fx: RigFx
var lantern: OmniLight3D
var interact_target
var interact_hold := 0.0
var dive := false
var _combo := 0
var _combo_t := 0.0
var _queued := ""
var _queue_t := 0.0
var _since_dodge := 99.0         # seconds since the last dodge ended
var _atk: Dictionary = {}
var _atk_len := 0.0
var _hit_times: Array = []
var _hit_i := 0
var _dodge_dir := Vector3.ZERO
var _pounce_hit: Array = []
var _step_t := 0.0
var _save_t := 0.0
var _ai_cd := 0.0
var aim_assist := true           # a swing turns toward a foe that is close to where it was aimed
var _fall_v := 0.0
var hits_run := 0                # blows landed in a row without being hit (the HUD's combo count)
var hits_t := 0.0                # seconds left before the run lapses
var perfect_dodges := 0
var delirium := 0.0              # spore-sickness: builds in spore clouds, makes the air swim
var _perfect_cd := 0.0
var _after_next := 0.0
var _afters := 0
var _print_side := 1.0
var _breath_t := 2.0
var _swing_n := 0
var _from_hiding := false        # this swing began unseen: it crits
var art := 0.0                   # the Ember Art: 0..100, spent all at once
var art_t := 0.0                 # seconds left of the art that is burning now
var arts_used := 0
var _art_tick := 0.0
var _art_n := 0
var _art_held: Array = []
var _delirious := false
var _phantom_t := 0.0
var gear: Dictionary = {}        # this being's armour (see Gear): it belongs to the being, not to this life
var gear_rig: GearRig            # the pieces as they are seen on the body
var gear_aim := ""               # self-test: the place every blow lands ("" = by chance, as in play)
var gear_events: Array = []      # what the armour has done: [what, slot] with what = broke | low | ready (self-test)
var _gear_struck := ""           # the piece that took the blow being dealt right now
var dot_hit := false             # the damage being dealt right now is over time: the play log's hit_taken says so


func setup(being_id: String, life_record: Dictionary, lvl: Level) -> void:
	team = "hero"
	being = being_id
	life = life_record
	kindled_used = bool(life.get("kindled", false))      # the Kindled Heart is once per life: a new place does not light it again
	level = lvl
	info = G.BEINGS[being]
	display_name = String(life.get("name", info["name"]))
	collision_layer = 2
	build_body(0.42, 1.7)
	# a being may name the height it is shown at; without one the model keeps the height it was rigged at
	set_model(Assets.character(info["model"], float(info.get("height", -1.0))))
	wear_gear(false)
	recompute()
	hp = max_hp if float(life.get("hp", -1.0)) <= 0.0 else min(float(life["hp"]), max_hp)
	flasks = max_flasks if int(life.get("flasks", -1)) < 0 else min(int(life["flasks"]), max_flasks)
	stamina = max_stamina
	art = clampf(float(life.get("art", 0.0)), 0.0, 100.0)
	lantern = OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.78, 0.5)
	lantern.light_energy = LANTERN
	lantern.omni_range = 17.0        # it has to reach the walls of the room you are standing in
	lantern.omni_attenuation = 1.0
	lantern.position = Vector3(0, 2.4, 0.4)
	Level.apply_omni_shadow(lantern, String(Level.shadow_plan(int(Save.settings.get("quality", 2)))["lantern"]))
	smooth.add_child(lantern)
	trail = Trail.new()
	trail.color = info["color"]
	trail.source = _blade_points
	add_child(trail)
	fx = RigFx.new()
	fx.setup(model, info["color"], "hands")
	fx.base_aura = 0.12
	add_child(fx)
	model.play("idle")
	_apply_weapon_look()


## Put on this being's armour. `borrowed` (the Dive) wears a copy: nothing that happens to it is kept.
func wear_gear(borrowed: bool) -> void:
	if not Gear.has_set(being):
		return
	gear = Gear.state(being).duplicate(true) if borrowed else Gear.state(being)
	if gear_rig == null:
		gear_rig = GearRig.new()
		add_child(gear_rig)
		gear_rig.setup(model, being, gear)
	else:
		gear_rig.st = gear
		gear_rig.refresh()
	recompute()


## Self-test: take every piece off. Done on a copy, so the being's own gear is not touched. The older rule
## tests were written for a bare body and run this way; armour has its own tests (GearRules).
func bare() -> void:
	if gear.is_empty():
		return
	gear = gear.duplicate(true)
	for slot in Gear.SLOTS:
		Gear.change(gear, slot, 0)
	if gear_rig:
		gear_rig.st = gear
		gear_rig.refresh()
	recompute()
	stamina = minf(stamina, max_stamina)


## The armour has changed (mended, changed, reforged, patched, broken): show it and count what it gives again.
func gear_changed() -> void:
	if gear_rig:
		gear_rig.refresh()
	recompute()
	stamina = minf(stamina, max_stamina)
	if not dive:
		Save.mark()


func recompute() -> void:
	bonus = Stars.bonuses(being)
	if not gear.is_empty():
		Gear.add_gifts(bonus, being, gear)      # what the worn, unbroken pieces give
	var lvl: int = int(life.get("level", 1))
	has_weapon = bool(life.get("weapon", false))
	max_hp = (float(info["hp"]) + (lvl - 1) * 9.0 + float(bonus.get("hp", 0.0))) * (1.0 + float(bonus.get("hp_pct", 0.0)))
	base_dmg = float(info["dmg"]) * (1.0 + 0.07 * (lvl - 1)) * (1.0 + float(bonus.get("dmg_pct", 0.0)))
	if has_weapon:
		base_dmg *= float(Tune.SWORD["mult"])
	max_stamina = float(info["stamina"]) + float(bonus.get("stamina", 0.0))
	move_speed = float(info["speed"]) * (1.0 + float(bonus.get("speed_pct", 0.0)))
	luck = float(life.get("luck", 0.0)) + float(bonus.get("luck", 0.0))
	var chaos := float(life.get("chaos", 0.0))
	if bonus["flags"].has("chaos_bloom"):
		luck += 0.5
		chaos += 0.5
	crit = float(info["crit"]) + float(bonus.get("crit", 0.0)) + luck * 0.02
	crit_mult = 1.75 + float(bonus.get("crit_dmg", 0.0))
	# the hidden gift of every past death rides along here, unseen; and Ashen Mercy, shown on the rise screen: a row of
	# deaths on one floor gives every life after it more resist and flasks until a deeper floor (not in the Dive)
	var mercy: int = 0 if dive else Save.mercy_steps()
	resist = clampf(float(bonus.get("resist", 0.0)) + float(Save.meta.get("hidden_resist", 0.0))
		+ float(Tune.MERCY["resist"]) * mercy, 0.0, 0.8)
	max_flasks = 3 + int(bonus.get("flask", 0)) + int(Tune.MERCY["flasks"]) * mercy
	ember_mult = 1.0 + float(bonus.get("ember_pct", 0.0)) + chaos * 0.12 + 0.1 * Save.heat()
	if Save.mode() == G.Mode.CHAOS:
		ember_mult += 0.25
	pickup_radius = 3.6 + float(bonus.get("magnet", 0.0))
	# boons bought for this life only (Apothecary, lantern tower)
	var boons: Dictionary = life.get("boons", {})
	max_flasks += int(boons.get("flask", 0))
	base_dmg *= 1.0 + 0.08 * int(boons.get("dmg", 0))
	max_hp += 20.0 * int(boons.get("hp", 0))
	luck += 0.25 * int(boons.get("luck", 0))
	hp = min(hp, max_hp)


func _apply_weapon_look() -> void:
	if weapon_aura:
		weapon_aura.queue_free()
		weapon_aura = null
	if has_weapon:
		weapon_aura = BoneAura.new()
		add_child(weapon_aura)
		weapon_aura.setup(model, G.C_EMBER, 10, 0.2, 0.7, ["RightHand", "RightForeArm"])
		trail.color = G.C_EMBER_HOT
		trail.lifetime = 0.3
		fx.color = G.C_EMBER
		fx.focus = "hands"
		fx.base_aura = 0.5
		fx.set_effects(["flame"])
		model.set_aura(G.C_EMBER, 0.5, 0.25)
	else:
		trail.color = info["color"]
		trail.lifetime = 0.2
		fx.color = info["color"]
		fx.base_aura = 0.12
		fx.set_effects([])
		model.set_aura(info["color"], 0.12)


func _blade_points() -> Array:
	if gear_rig != null and gear_rig.has_blade():
		return gear_rig.blade_points()       # the Knight's sword is a model of its own: the ribbon follows the real blade
	var hand := model.bone_pos("RightHand", 0.55)
	var elbow := model.bone_pos("RightForeArm", 0.6)
	var d := hand - elbow
	if d.length() < 0.01:
		d = facing
	var blade := 1.25 if has_weapon else 0.85
	# the ribbon is drawn along the outer half of the blade only: from close behind the hero a
	# full-width fan would fill the screen with white
	var reach: Vector3 = d.normalized() * blade * model.height / 1.8
	return [hand + reach * 0.5 + Vector3(0, 0.05, 0), hand + reach + Vector3(0, 0.05, 0)]


func set_state(s: int) -> void:
	state = s
	state_t = 0.0


func busy() -> bool:
	return state == St.DEAD or state == St.CINEMATIC or state == St.FALLING


## Arrive from above (the sinkhole, a Rootway): fall, land hard, stand.
func drop_in(height: float = 16.0) -> void:
	set_state(St.CINEMATIC)
	invulnerable = 2.5
	model_pivot.position.y = height
	model.play_from("death", 0.4, 0.6, 0.0)
	var t := create_tween()
	t.tween_property(model_pivot, "position:y", 0.0, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func():
		FxLib.play(level, "land_heavy", global_position)
		FxLib.play(level, "dust_fall", global_position + Vector3(1.5, 0, -1.0), {"quiet": true})
		_squash(0.3, 0.35)
		model.play_from("rise", 4.4, 1.5, 0.1))
	t.tween_interval(1.05)
	t.tween_callback(func():
		if state == St.CINEMATIC:
			set_state(St.IDLE))


# --- input ---------------------------------------------------------------------------------------
func _blank_intent() -> Dictionary:
	return {"move": Vector3.ZERO, "attack": false, "heavy": false, "dodge": false, "flask": false, "interact": false, "interact_held": false, "art": false}


func _read_human() -> Dictionary:
	var out := _blank_intent()
	if G.main and G.main.ui_blocks_input():
		return out
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var touch = G.main.touch if G.main else null
	if touch and touch.active and touch.move.length() > 0.05:
		v = touch.move
	# the stick steers by the camera: pushing up runs away from it
	var cam: CameraRig = level.cam if level != null else null
	if cam != null:
		out["move"] = cam.right_flat() * v.x - cam.forward_flat() * v.y
	else:
		out["move"] = Vector3(v.x, 0, v.y)
	out["attack"] = Input.is_action_just_pressed("attack")
	out["heavy"] = Input.is_action_just_pressed("heavy")
	out["dodge"] = Input.is_action_just_pressed("dodge")
	out["flask"] = Input.is_action_just_pressed("flask")
	out["art"] = Input.is_action_just_pressed("art")
	out["interact"] = Input.is_action_just_pressed("interact")
	out["interact_held"] = Input.is_action_pressed("interact")
	if touch and touch.active:
		var tb: Dictionary = touch.take()
		for k in tb:
			if tb[k]:
				out[k] = true
		if touch.interact_held:
			out["interact_held"] = true
	if G.autotest and G.main and G.main.bot:
		G.main.bot.drive(self, out)          # the self-play bot steers in world directions
	# Where a swing goes: at the locked foe; else the way you are moving; else, standing still,
	# where you are looking (mouse and keys) or the way the hero already faces (controller, touch).
	var mv: Vector3 = out["move"]
	var foe = cam.lock if cam != null and cam.locked() else null
	if out.has("aim"):
		aim_dir = out["aim"]
	elif foe != null and G.flat_dist(foe.global_position, global_position) > 0.05:
		aim_dir = G.flat(foe.global_position - global_position).normalized()
	elif mv.length() > 0.1:
		aim_dir = mv.normalized()
	elif cam != null and not (G.main and G.main.pad_active) and not (touch and touch.active) and not G.autotest:
		aim_dir = cam.forward_flat()
	else:
		aim_dir = facing
	return out


func _read_ai(delta: float) -> Dictionary:
	var out := _blank_intent()
	_ai_cd = max(0.0, _ai_cd - delta)
	var foe = level.nearest(level.enemies, global_position, 11.0)
	if foe and foe.get("hostile") == false:
		foe = null
	if hp < max_hp * 0.35 and flasks > 0 and (foe == null or G.flat_dist(foe.global_position, global_position) > 4.0):
		out["flask"] = true
	if foe and (leader == null or not is_instance_valid(leader) or G.flat_dist(leader.global_position, global_position) < 16.0):
		var to: Vector3 = G.flat(foe.global_position - global_position)
		aim_dir = to.normalized()
		if art >= 100.0 and to.length() < 6.0:
			out["art"] = true
		if to.length() > 2.0 + foe.radius:
			out["move"] = _steer(foe.global_position)
		elif _ai_cd <= 0.0:
			if stamina > 45.0 and G.chance(0.22):
				out["heavy"] = true
			else:
				out["attack"] = true
			_ai_cd = G.rng.randf_range(0.35, 0.7)
		if foe.get("winding") == true and to.length() < 3.5 and stamina > 30.0 and G.chance(delta * 2.2):
			out["dodge"] = true
			out["move"] = -to.normalized().rotated(Vector3.UP, G.rng.randf_range(-1.0, 1.0))
	elif leader and is_instance_valid(leader):
		var d := G.flat_dist(leader.global_position, global_position)
		if d > 22.0:
			global_position = level.random_open_near(leader.global_position, 2.5)
		elif d > 3.2:
			out["move"] = _steer(leader.global_position)
			var mv: Vector3 = out["move"]
			if mv.length() > 0.1:
				aim_dir = mv
	return out


func _steer(goal: Vector3) -> Vector3:
	var path := level.find_path(global_position, goal)
	var next: Vector3 = path[0] if path.size() > 0 else goal
	if path.size() > 1 and G.flat_dist(next, global_position) < 0.6:
		next = path[1]
	var to_next := G.flat(next - global_position)
	if path.size() <= 1 and to_next.length() < 0.2:
		return Vector3.ZERO          # arrived (or holding at a pit's edge): do not shuffle on the spot
	return to_next.normalized()


# --- frame ---------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if not is_instance_valid(level):
		return
	tick_status(delta)
	state_t += delta
	combat_t += delta
	_combo_t = max(0.0, _combo_t - delta)
	_queue_t = max(0.0, _queue_t - delta)
	_since_dodge = 0.0 if state == St.DODGE else _since_dodge + delta
	if _queue_t <= 0.0:
		_queued = ""
	if _combo_t <= 0.0 and state == St.IDLE:
		_combo = 0
	if state == St.DEAD:
		move_body(Vector3.ZERO, delta)
		return
	if state == St.FALLING:
		_fall_v += 26.0 * delta
		global_position.y -= _fall_v * delta
		model_pivot.rotation.x += delta * 4.0
		if state_t > 1.5:
			# out of sight by now: it stops where it is (in Chaos the partner fights on and nothing frees this one,
			# which would otherwise fall for the rest of the visit)
			set_physics_process(false)
			visible = false
		return
	if state == St.CINEMATIC:
		return
	# playtime is one of the constellation's gates
	if human and not dive:
		life["playtime"] = float(life.get("playtime", 0.0)) + delta
		Save.meta["playtime"][being] = float(Save.meta["playtime"].get(being, 0.0)) + delta
		_save_t += delta
		if _save_t > 6.0:
			_save_t = 0.0
			life["hp"] = hp
			life["flasks"] = flasks
			life["art"] = art
			Save.mark()
	# stamina
	stam_delay = max(0.0, stam_delay - delta)
	if stam_delay <= 0.0 and state != St.ATTACK and state != St.HEAVY and state != St.DODGE:
		stamina = min(max_stamina, stamina + 30.0 * (1.0 + float(bonus.get("stam_regen_pct", 0.0))) * delta)
	_feel(delta)
	_art_run(delta)
	if is_held():
		# stunned, frozen or stopped in time: nothing you press does anything until it passes
		if state == St.ATTACK or state == St.HEAVY or state == St.DODGE or state == St.DRINK:
			trail.emitting = false
			set_state(St.IDLE)
		_queued = ""
		move_body(Vector3.ZERO, delta)
		_pit_check()          # held does not hold you up: knocked onto a pit, you fall now, not when it wears off
		return
	if statuses.has("fear"):
		_run_scared(delta)
		_pit_check()
		return
	var intent := _read_human() if human else _read_ai(delta)
	move_input = intent["move"]
	if move_input.length() > 1.0:
		move_input = move_input.normalized()
	# buffer the next action so play feels responsive
	for key in ["attack", "heavy", "dodge", "art"]:
		if intent[key]:
			_queued = key
			_queue_t = 0.35
	var vel := Vector3.ZERO
	match state:
		St.IDLE:
			vel = _state_idle(intent, delta)
		St.ATTACK, St.HEAVY:
			vel = _state_attack(delta)
		St.DODGE:
			vel = _state_dodge(delta)
		St.HURT:
			if state_t > 0.26:
				set_state(St.IDLE)
		St.DRINK:
			vel = move_input * move_speed * 0.35
			if state_t > 0.75:
				set_state(St.IDLE)
		St.ART:
			if state_t > 0.55:
				set_state(St.IDLE)
	if stagger > 0.0 and state != St.DODGE:
		vel = Vector3.ZERO
	if is_rooted():
		vel = Vector3.ZERO
	move_body(vel * speed_mult(), delta)
	unstick_check(vel.length() > 1.0, delta)
	if human:
		_update_interact(intent, delta)
	_pit_check()
	lantern.light_energy = LANTERN + sin(Time.get_ticks_msec() * 0.006) * 0.12


## Over a pit and not rolling across it: the human falls. Asked every frame the hero acts, the frames it is held
## (frozen, stunned, stopped in time) or frightened included.
func _pit_check() -> void:
	if not level.is_pit(global_position) or state == St.DODGE:
		return
	if human:
		fall_into(global_position)
	else:
		# The companion never falls. If a dodge or a blow leaves it over a pit it steps back
		# onto solid ground, so swapping to it can never drop you.
		global_position = level.random_open_near(global_position, 4.5)


func _state_idle(intent: Dictionary, delta: float) -> Vector3:
	if intent["flask"] and flasks > 0 and hp < max_hp:
		_drink()
		return Vector3.ZERO
	if _queued == "art":
		if _try_art():
			return Vector3.ZERO
		_queued = ""
	if _queued == "dodge" and _try_dodge():
		return Vector3.ZERO
	if _queued == "attack" and _try_attack(false):
		return Vector3.ZERO
	if _queued == "heavy" and _try_attack(true):
		return Vector3.ZERO
	var moving := move_input.length() > 0.12
	if moving:
		face(move_input, false, delta)
		var fast := move_input.length() > 0.6
		model.play("run" if fast else "walk", clampf(move_speed / 5.6, 0.85, 1.35) if fast else 1.5)
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.3 if fast else 0.42
			_footfall(fast)
		return move_input * move_speed
	if human and level.cam.locked():
		face(aim_dir, false, delta, 9.0)     # standing still and locked on: square up to it
	model.play("idle")
	return Vector3.ZERO


## Feet on the ground: the sound and dust of what is underfoot, and prints where the ground takes them.
func _footfall(fast: bool) -> void:
	var ground: Dictionary = level.ground_at(global_position)
	Sfx.step(global_position, String(ground.get("sound", "stone")), -15.0 if fast else -19.0)
	if fast and ground.get("snow", false):
		FxLib.play(level, "snow_puff", global_position - facing * 0.2, {"quiet": true, "scale": 0.7})
	elif fast:
		FxLib.play(level, "sprint_dust" if statuses.has("haste") else "step_dust", global_position - facing * 0.2, {"color": ground.get("dust", FxK.DUST), "quiet": true})
	if ground.get("prints", false):
		_print_side = -_print_side
		var side := Vector3.UP.cross(facing).normalized() * 0.14 * _print_side
		FxLib.play(level, "footprint", global_position + side, {"dir": facing, "color": ground.get("print_color", Color(0.02, 0.02, 0.025, 0.7)), "quiet": true})
	if ground.get("splash", false):
		FxLib.play(level, "rain_splash" if fast else "ripple", global_position, {"quiet": true})


## What the player's own body tells the screen and the speakers, every tick.
func _feel(delta: float) -> void:
	_perfect_cd = max(0.0, _perfect_cd - delta)
	hits_t = max(0.0, hits_t - delta)
	if hits_t <= 0.0:
		hits_run = 0
	delirium = max(0.0, delirium - delta * 0.12)
	# spore-sickness: past a point the air swims and things appear that are not there
	if delirium >= 0.55 and not _delirious and alive:
		_delirious = true
		_phantom_t = 0.6
		FxLib.play(level, "delirium", center(), {"quiet": not human})
	elif delirium < 0.3:
		_delirious = false
	if _delirious and human:
		_phantom_t -= delta
		if _phantom_t <= 0.0:
			_phantom_t = G.rng.randf_range(1.6, 3.2)
			var pa := G.rng.randf() * TAU
			FxLib.play(level, "apparition", level.random_open_near(global_position + Vector3(cos(pa), 0, sin(pa)) * 5.0, 2.0), {"quiet": true})
	if level.cold and alive:
		_breath_t -= delta
		if _breath_t <= 0.0:
			_breath_t = G.rng.randf_range(2.2, 3.4)
			FxLib.play(level, "breath", model.bone_pos("Head", 0.92) + facing * 0.15, {"dir": (facing + Vector3(0, 0.25, 0)).normalized(), "quiet": true})
	if not human or G.main == null or G.main.post == null:
		return
	var post: PostFx = G.main.post
	# the rim of the screen takes the colour of the worst thing on you
	var rim := Color(0, 0, 0, 0)
	for id in ["freeze", "burn", "poison", "curse", "chill", "shock"]:
		if statuses.has(id):
			var sc: Color = Status.DEFS[id]["color"]
			rim = Color(sc.r, sc.g, sc.b, 0.55 if id == "freeze" else 0.36)
			break
	post.status_color = rim
	post.hold("lines", 0.45 if statuses.has("haste") and velocity.length() > 2.0 else 0.0)
	post.hold("warp", clampf(delirium, 0.0, 1.0) * 0.8)
	post.hold("desat", 0.7 if statuses.has("timestop") or (being == "unwritten" and art_t > 0.0) else 0.0)
	var low := clampf((0.3 - hp / maxf(max_hp, 1.0)) / 0.3, 0.0, 1.0) if alive else 0.0
	post.low_health = low


## How much faster than usual this hero swings right now.
func atk_speed() -> float:
	var k := 1.0
	if statuses.has("haste"):
		k += 0.12
	if statuses.has("fury"):
		k += maxf(status_power("fury"), 0.25)
	if statuses.has("chill"):
		k -= 0.06 * status_stacks("chill")
	return k


func _try_attack(heavy: bool) -> bool:
	var kit: Dictionary = ATTACKS[being]
	var a: Dictionary = kit["heavy"] if heavy else kit["chain"][_combo % kit["chain"].size()]
	if stamina < float(a["stam"]) * 0.5:
		Sfx.play("deny", -14.0)
		_queued = ""
		return false
	_queued = ""
	stamina = max(0.0, stamina - float(a["stam"]))
	stam_delay = 0.55
	var quick := atk_speed()
	if quick != 1.0:
		a = a.duplicate()
		a["speed"] = float(a["speed"]) * quick
		a["dur"] = float(a["dur"]) / quick
	_atk = a
	_hit_i = 0
	_swing_n += 1
	_hit_times.clear()
	for h in a["hits"]:
		_hit_times.append((float(h) - float(a["from"])) / float(a["speed"]))
	_atk_len = float(a["dur"])
	if statuses.has("stealth"):
		clear_status("stealth")          # striking gives you away (the blow itself hits harder: see _strike)
		_from_hiding = true
	_pounce_hit.clear()
	# soft aim assist: lean the swing toward a foe that is near where it was aimed
	# (not when locked on: then it already goes at the locked foe)
	if aim_assist and not (human and level.cam.locked()):
		var foe = level.nearest(level.enemies, global_position + aim_dir * 1.5, 4.2)
		if foe and foe.get("hostile") != false:
			aim_dir = G.flat(foe.global_position - global_position).normalized()
	face(aim_dir, true)
	model.play_from(a["anim"], float(a["from"]), float(a["speed"]), 0.05)
	set_state(St.HEAVY if heavy else St.ATTACK)
	trail.emitting = true
	Sfx.play_at("swing_heavy" if heavy else "swing", global_position, -7.0, G.rng.randf_range(0.9, 1.1))
	if not heavy:
		_combo += 1
		_combo_t = _atk_len + 0.5
	else:
		_combo = 0
	return true


func _state_attack(_delta: float) -> Vector3:
	var vel := Vector3.ZERO
	var first: float = float(_hit_times[0])
	var last: float = float(_hit_times[_hit_times.size() - 1])
	if _atk.has("pounce"):
		# Nightfox: lunge through everything in the way
		if state_t < 0.3:
			vel = facing * (float(_atk["pounce"]) / 0.3)
			invulnerable = max(invulnerable, 0.05)
			for e in level.in_radius(level.enemies, global_position, 1.5):
				if not _pounce_hit.has(e):
					_pounce_hit.append(e)
					_strike(e, float(_atk["mult"]), true)
	elif state_t < first:
		vel = facing * float(_atk["lunge"]) * (1.0 - state_t / max(first, 0.01)) * 2.0
	elif state_t < last:
		vel = facing * float(_atk["lunge"]) * 0.5
	while _hit_i < _hit_times.size() and state_t >= float(_hit_times[_hit_i]):
		_hit_i += 1
		_do_hit(float(_atk["mult"]))
	if state_t > last + 0.06:
		trail.emitting = false
		# cancel windows: the next input can cut the recovery short
		if _queued == "dodge" and _try_dodge():
			return Vector3.ZERO
		var early: float = max(last + 0.1, _atk_len - 0.16)
		if state_t > early and _queued == "attack" and _try_attack(false):
			return Vector3.ZERO
		if state_t > early and _queued == "heavy" and _try_attack(true):
			return Vector3.ZERO
	if state_t >= _atk_len:
		trail.emitting = false
		set_state(St.IDLE)
	return _hold_at_edge(vel)


## Your own swing never carries you over an edge: the forward step of an attack (and the
## Nightfox's pounce) stops at a pit. Walking or dodging into one still counts.
func _hold_at_edge(vel: Vector3) -> Vector3:
	var speed := vel.length()
	if speed < 0.01:
		return vel
	var dir := vel / speed
	# far enough ahead to cover the body and a few frames of travel, sampled closely
	var reach: float = radius + maxf(0.45, speed * 0.05)
	for i in range(1, 7):
		if level.is_pit(global_position + dir * (reach * float(i) / 6.0)):
			return Vector3.ZERO
	return vel


func _do_hit(mult: float) -> void:
	if _atk.has("pounce"):
		return
	var heavy: bool = state == St.HEAVY
	var reach := float(_atk["reach"])
	var arc := float(_atk["arc"])
	var targets: Array
	var blade: Color = G.C_EMBER_HOT if has_weapon else (info["color"] as Color).lightened(0.35)
	if _atk.get("burst", false):
		targets = level.in_radius(level.enemies, global_position, reach)
		FxLib.play(level, "mana_burst", global_position, {"color": G.C_TEAL, "scale": reach / 4.4})
	else:
		targets = level.in_arc(level.enemies, global_position, facing, reach, arc)
		# the arc the blade cuts: alternating sides down the chain, tilted like the swing
		var fx_id := "slash_spin" if arc >= 359.0 else ("slash_heavy" if heavy else "slash")
		FxLib.play(level, fx_id, global_position, {"dir": facing, "color": blade, "scale": reach / (3.0 if arc >= 359.0 else (3.2 if heavy else 2.5)),
			"height": 1.15 * model.height / 1.8, "reverse": _swing_n % 2 == 0, "tilt": [0.28, -0.32, 0.12][_swing_n % 3] if not heavy else 0.0})
	var any := false
	for e in targets:
		_strike(e, mult, heavy)
		any = true
	# crates, urns and kegs in the way of the swing take it too
	if level.hit_breakables(global_position, reach, base_dmg * mult, self, facing, arc) > 0:
		any = true
	if any:
		level.cam.shake(0.35 if heavy else 0.16)
		G.hitstop(0.07 if heavy else 0.035)
	elif heavy:
		level.cam.shake(0.12)
	_from_hiding = false


func _strike(e, mult: float, heavy: bool) -> void:
	var dmg := base_dmg * mult
	if bonus["flags"].has("tempo"):
		dmg *= 1.0 + min(tempo, 10) * 0.04
	dmg *= dmg_out_mult()
	var is_crit: bool = G.chance(crit) or _from_hiding
	if is_crit:
		dmg *= crit_mult
	var was_winding: bool = e.get("winding") == true
	var opts := {"kb": 7.5 if heavy else 4.0, "crit": is_crit, "stagger": 0.0, "heavy": heavy}
	if heavy and (float(_atk.get("stagger", 0.0)) > 0.0 or bonus["flags"].has("giants_arm")):
		opts["stagger"] = max(float(_atk.get("stagger", 0.0)), 0.6) * (1.0 + float(bonus.get("stagger_pct", 0.0)))
	elif not heavy:
		opts["stagger"] = 0.2 * (1.0 + float(bonus.get("stagger_pct", 0.0)))
	var dealt: float = e.take_damage(dmg, self, e.global_position - global_position, opts)
	if dealt <= 0.0:
		return
	tempo += 1
	combat_t = 0.0
	hits_run += 1
	hits_t = 3.0
	charge_art((7.0 if heavy else 3.5) + (4.0 if is_crit else 0.0))
	var dot_mult := 1.0 + float(bonus.get("dot_pct", 0.0))
	if has_weapon:
		e.apply_burn(base_dmg * 0.22 * dot_mult, 3.0, self)
		# the Emberbrand lights any spore cloud or keg it cuts through, by itself: that spares him (Tune.SELF_HARM)
		level.ignite(e.global_position, 0.9, self, true)
	if _atk.get("burst", false):
		e.add_status("silence", 4.0, 0.0, self)      # the Unwritten's burst takes their words
		e.weak_timer = 5.0
		# what cannot be poisoned withers instead (Tune.MARKS); a ghost shrugs that off too
		if e.has_method("status_immune") and e.status_immune("poison"):
			e.add_status("wither", float(Tune.MARKS["wither_s"]), 0.0, self)
		else:
			e.apply_poison(base_dmg * 0.18 * dot_mult, 4.0, self)
	if is_crit and bonus["flags"].has("spore_fang"):
		e.apply_poison(base_dmg * 0.25 * dot_mult, 4.0, self)
	# each being leaves its own mark: the Knight's heavy blows sunder armour, his crits open wounds;
	# the Nightfox's claws bleed; the Unwritten's crits curse
	match being:
		"knight":
			if heavy:
				e.add_status("weak", 4.0, 0.0, self)
			if is_crit:
				_wound(e, base_dmg * 0.09 * dot_mult)
		"nightfox":
			if heavy or is_crit or G.chance(0.35):
				_wound(e, base_dmg * 0.08 * dot_mult)
		"unwritten":
			if is_crit:
				e.add_status("curse", 5.0, 0.0, self)
	# what the blow looks and sounds like depends on what it landed on
	var away: Vector3 = G.flat(e.global_position - global_position).normalized()
	var mat: String = e.material() if e.has_method("material") else "flesh"
	var c: Color = G.C_EMBER_HOT if has_weapon else Color(1, 0.95, 0.8)
	var foe_col: Color = e.get("aura_color") if e.get("aura_color") is Color else c
	FxLib.play(level, "hit_" + mat, e.center(), {"dir": (away + Vector3(0, 0.35, 0)).normalized(), "color": foe_col})
	if has_weapon:
		FxLib.play(level, "ember_burst", e.center(), {"dir": away, "quiet": true})
	if is_crit:
		FxLib.play(level, "hit_crit", e.center(), {"dir": away})
	if heavy:
		FxLib.play(level, "hit_heavy", e.global_position, {"color": c})
		Sfx.play_at("hit_heavy", e.global_position, -8.0, G.rng.randf_range(0.9, 1.1))
	if was_winding and e.alive:
		# steel meets the blow that was coming
		FxLib.play(level, "parry", (center() + e.center()) * 0.5, {"dir": -away})
	if not e.alive and (heavy or is_crit):
		FxLib.play(level, "finisher", e.center(), {"color": c})
	if hits_run % 10 == 0:
		FxLib.play(level, "combo_burst", global_position, {"color": c})
	if Save.settings.get("numbers", true):
		Fx.text(level.fx, e.center() + Vector3(0, 0.9, 0), str(int(round(dealt))) + ("!" if is_crit else ""),
			Color(1.0, 0.82, 0.3) if is_crit else Color(1, 1, 1), 56 if is_crit else 40)


## A blow that opens a wound: a foe that can bleed bleeds (p a second); one that cannot bleed (bone, stone, metal, chitin,
## goo) is Fractured instead (Tune.MARKS), unless it shrugs that off too, as a ghost does.
func _wound(e, p: float) -> void:
	if e.has_method("status_immune") and e.status_immune("bleed"):
		e.add_status("fracture", float(Tune.MARKS["fracture_s"]), 0.0, self)
		return
	e.add_status("bleed", 4.0, p, self)


## A lungful of spores (called by spore clouds while you stand in them).
func breathe_spores(n: float) -> void:
	delirium = minf(1.0, delirium + n)


## Adds to the Ember Art (nothing while one is already burning).
func charge_art(n: float) -> void:
	if art_t > 0.0 or art >= 100.0 or not alive:
		return
	art = minf(100.0, art + n * (1.0 + float(bonus.get("art_pct", 0.0))))
	if art >= 100.0:
		var a: Dictionary = ARTS[being]
		Sfx.play_at("ember", global_position, -6.0, 1.5)
		FxLib.play(level, "charge_up", center(), {"color": a["color"], "quiet": true})
		if human and G.main and G.main.hud:
			G.main.hud.art_ready()


## Spend the Ember Art. Returns false if it is not full, already burning, or you are silenced.
func _try_art() -> bool:
	_queued = ""
	if art < 100.0 or art_t > 0.0:
		return false
	if statuses.has("silence"):
		Sfx.play("deny", -12.0)
		Fx.text(level.fx, center() + Vector3(0, 1.1, 0), "silenced", Status.DEFS["silence"]["color"], 34)
		return false
	var a: Dictionary = ARTS[being]
	var col: Color = a["color"]
	art = 0.0
	art_t = float(a["time"])
	_art_tick = 0.0
	arts_used += 1
	invulnerable = maxf(invulnerable, 0.7)
	trail.emitting = false
	model.play_from("cast", 0.1, 1.5, 0.05)
	set_state(St.ART)
	Fx.text(level.fx, center() + Vector3(0, 1.4, 0), String(a["name"]).to_upper(), col.lightened(0.3), 56, 1.6, 1.6)
	match being:
		"knight":
			FxLib.play(level, "cinderstorm", global_position)
		"nightfox":
			FxLib.play(level, "blink_out", global_position, {"color": col})
			add_status("stealth", art_t, 0.0, self)
			add_status("haste", art_t, 0.0, self)
			add_status("fury", art_t, 0.35, self)
		_:
			FxLib.play(level, "time_stop", global_position, {"color": col})
			_art_held.clear()
			for e in level.in_radius(level.enemies, global_position, ART_REACH):
				if e.add_status("timestop", art_t, 0.0, self):
					_art_held.append(e)
			# what was already in the air is unwritten with the moment
			for n in level.get_children():
				if n is Projectile and (n as Projectile).team != "hero" and G.flat_dist((n as Projectile).global_position, global_position) < ART_REACH:
					(n as Projectile).pop()
	return true


func _art_run(delta: float) -> void:
	if art_t <= 0.0:
		return
	art_t -= delta
	match being:
		"knight":
			# the whirl turns round you: it burns what it touches, lights what will burn, and follows
			_art_tick -= delta
			if _art_tick <= 0.0:
				_art_tick = 0.5
				_art_n += 1
				for e in level.in_radius(level.enemies, global_position, 3.6):
					if e.take_damage(base_dmg * 0.55 * dmg_out_mult(), self, e.global_position - global_position, {"kb": 2.0}) > 0.0:
						e.add_status("burn", 3.0, base_dmg * 0.22, self)
				level.ignite(global_position, 3.6, self, true)
				level.hit_breakables(global_position, 3.6, base_dmg * 0.5, self)
				if art_t > 0.3:
					FxLib.play(level, "cinderstorm", global_position, {"quiet": _art_n % 3 != 0})
		"nightfox":
			_art_tick -= delta
			if _art_tick <= 0.0 and velocity.length() > 2.0:
				_art_tick = 0.1
				FxParts.afterimage(level.fx, model, ARTS[being]["color"], 0.3)
	if art_t <= 0.0:
		art_t = 0.0
		match being:
			"knight":
				# it goes out in one last ring
				FxLib.play(level, "fire_nova", global_position, {"scale": 1.25})
				for e in level.in_radius(level.enemies, global_position, 4.2):
					e.take_damage(base_dmg * 1.5 * dmg_out_mult(), self, e.global_position - global_position, {"kb": 8.0, "stagger": 0.5})
				level.ignite(global_position, 4.2, self, true)
			"unwritten":
				# the moment lets go, and everything it held takes the blow it was owed
				FxLib.play(level, "time_resume", global_position)
				FxLib.play(level, "radiant_burst", global_position + Vector3(0, 0.2, 0), {"scale": 0.8, "quiet": true})
				for e in _art_held:
					if is_instance_valid(e) and e.alive:
						e.clear_status("timestop")
						if e.take_damage(base_dmg * 1.2 * dmg_out_mult(), self, e.global_position - global_position, {"kb": 5.0}) > 0.0:
							e.add_status("weak", 4.0, 0.0, self)
							FxLib.play(level, "arcane_hit", e.center(), {"quiet": true})
				_art_held.clear()


## Terrified: your legs take you away from it and your hands do nothing.
func _run_scared(delta: float) -> void:
	if state == St.ATTACK or state == St.HEAVY or state == St.DRINK or state == St.ART:
		trail.emitting = false
		set_state(St.IDLE)
	_queued = ""
	var src = statuses["fear"]["src"]
	var away := -facing
	if src != null and is_instance_valid(src) and src is Node3D:
		var off: Vector3 = G.flat(global_position - (src as Node3D).global_position)
		if off.length() > 0.05:
			away = off.normalized()
	if level.is_blocked(global_position + away * 1.2):
		away = away.rotated(Vector3.UP, PI * 0.5)
	var vel := _hold_at_edge(away * move_speed * 1.1)
	if vel.length() > 0.1:
		face(away, false, delta)
		model.play("run", 1.25)
	else:
		model.play("idle")
	move_body(vel * speed_mult(), delta)


func _try_dodge() -> bool:
	var cost := 22.0 * (1.0 + float(bonus.get("dodge_cost_pct", 0.0)))
	if stamina < cost * 0.6 or is_rooted():
		_queued = ""
		return false
	_queued = ""
	stamina = max(0.0, stamina - cost)
	stam_delay = 0.5
	_dodge_dir = move_input.normalized() if move_input.length() > 0.2 else facing
	face(_dodge_dir, true)
	model.play_from("dodge", 0.4, 2.3, 0.05)
	# the Nightfox's roll is untouchable a little longer (Tune.MARKS): her perfect dodge is her guard
	invulnerable = float(Tune.MARKS["nightfox_roll_s"]) if being == "nightfox" else 0.42
	set_state(St.DODGE)
	trail.emitting = false
	_pounce_hit.clear()
	Sfx.play_at("dodge", global_position, -8.0)
	FxLib.play(level, "dodge", global_position, {"dir": -_dodge_dir, "quiet": not human})
	_after_next = 0.04
	_afters = 0
	return true


## A blow went through you while you could not be hurt. Mid-roll, that is a perfect dodge:
## the world slows for a breath, some stamina comes back and your next blows hit harder.
func on_evade(source, _opts: Dictionary) -> void:
	if state != St.DODGE:
		super.on_evade(source, _opts)
		return
	if _perfect_cd > 0.0 or not (source is Actor):
		return
	_perfect_cd = 1.2
	perfect_dodges += 1
	stamina = min(max_stamina, stamina + 15.0)
	add_status("might", 2.5, 0.3, self)
	charge_art(14.0)
	FxLib.play(level, "dodge_perfect", global_position, {"quiet": not human})
	FxParts.afterimage(level.fx, model, Color(0.7, 0.9, 1.0), 0.5)


func _state_dodge(_delta: float) -> Vector3:
	var dur := 0.5
	var dist := 6.8 if being == "nightfox" else 5.4
	# the roll leaves a few fading copies of you behind it
	if state_t >= _after_next and _afters < 3 and int(Save.settings.get("quality", 2)) >= 1:
		_after_next = state_t + 0.1
		_afters += 1
		FxParts.afterimage(level.fx, model, (info["color"] as Color).lightened(0.2), 0.28)
	if bonus["flags"].has("afterimage"):
		for e in level.in_radius(level.enemies, global_position, 1.3):
			if not _pounce_hit.has(e):
				_pounce_hit.append(e)
				_atk = {"mult": 0.8}
				_strike(e, 0.8, false)
	if state_t >= dur:
		# feet planting as the roll ends (a splash instead if the ground is wet)
		var under: Dictionary = level.ground_at(global_position)
		if under.get("splash", false):
			FxLib.play(level, "splash", global_position, {"scale": 0.6, "quiet": not human})
		else:
			FxLib.play(level, "land", global_position, {"quiet": true})
		set_state(St.IDLE)
		return Vector3.ZERO
	var k := 1.0 - (state_t / dur) * 0.6
	return _dodge_dir * (dist / dur) * k


func _drink() -> void:
	flasks -= 1
	life["flasks"] = flasks
	add_to_tally("flasks", 1)
	var amount := max_hp * 0.45 * (1.0 + float(bonus.get("flask_heal_pct", 0.0)))
	cleanse()                      # a flask also washes off whatever ails you
	heal(amount)
	add_status("regen", 5.0, max_hp * 0.012, self)      # and goes on mending for a few seconds
	model.play_from("drink", 3.3, 2.2, 0.1)
	set_state(St.DRINK)
	FxLib.play(level, "heal_water", global_position + Vector3(0, 0.3, 0))
	Fx.text(level.fx, center() + Vector3(0, 1.0, 0), "+%d" % int(amount), Color(0.6, 1.0, 0.6), 44)
	Sfx.play_at("flask", global_position, -4.0)


# --- damage --------------------------------------------------------------------------------------
func modify_incoming(amount: float, _source, opts: Dictionary) -> float:
	dot_hit = bool(opts.get("dot", false))          # asked first of every damage taken, before the hit_taken line
	var dmg := amount * (1.0 - resist)
	if (state == St.ATTACK or state == St.HEAVY) and bonus["flags"].has("bulwark"):
		dmg *= 0.8
	if state == St.CINEMATIC:
		return 0.0
	if not opts.get("dot", false) and bonus["flags"].has("nine_lives") and G.chance(0.12):
		Fx.text(level.fx, center() + Vector3(0, 1, 0), "shrugged off", Color(0.8, 0.7, 1.0), 34)
		return 0.0
	return dmg


## The armour takes its share of what got past the ward (see _gear_soak).
func soak_after_ward(dmg: float, source, opts: Dictionary) -> float:
	return _gear_soak(dmg, source, opts)


## The safety nets, asked once the blow has been dealt in full (Sundered, Enraged, the shatter of ice, the ward
## and the armour all counted): a blow that "never kills you" leaves you where you stood, at most 1 health; then
## the Kindled Heart, once per life, leaves you at 1.
func cheat_death(_source, opts: Dictionary, dealt: float) -> bool:
	if opts.get("nonlethal", false):
		hp = minf(hp + dealt, 1.0)
		return true
	if bonus["flags"].has("kindled_heart") and not kindled_used and not dive:
		kindled_used = true
		life["kindled"] = true          # spent for the whole life, not only this place
		hp = 1.0
		invulnerable = 2.5
		add_status("invuln", 2.5)
		FxLib.play(level, "revive", global_position, {"color": G.C_EMBER})
		Fx.text(level.fx, center() + Vector3(0, 1.2, 0), "KINDLED HEART", G.C_EMBER_HOT, 50)
		return true
	return false


# --- armour ----------------------------------------------------------------------------------------
## A blow lands on one of four places. If a whole piece is worn there it takes its share on itself
## and wears; at nothing it breaks apart and comes off. Poison, fire and falls go straight past it.
func _gear_soak(dmg: float, source, opts: Dictionary) -> float:
	_gear_struck = ""
	if gear.is_empty() or dmg <= 0.0 or opts.get("dot", false) or opts.get("fell", false):
		return dmg
	var heavy: bool = bool(opts.get("heavy", false)) or dmg >= max_hp * 0.2
	# foes hit harder by their floor's level: each blow wears the piece the less (Tune.UPKEEP), so it lasts about as
	# many blows on every floor (1 in the town, of level 1)
	var depth: int = level.level_scale if is_instance_valid(level) else 1
	var depth_k: float = 1.0 / (1.0 + float(Tune.UPKEEP["wear_depth"]) * float(depth - 1))
	var hit := Gear.take_blow(being, gear, dmg, heavy, G.rng.randf(), gear_aim, depth_k)
	var soaked: float = hit["soaked"]
	if soaked <= 0.0:
		return dmg
	var slot: String = hit["slot"]
	_gear_struck = slot
	if not dive:
		Save.mark()
	if hit["broke"]:
		_gear_break(slot, source)
	elif hit["went_low"]:
		_gear_warn(slot)
	return dmg - soaked


## A piece has nothing left: it comes off the body and flies, and what it gave is gone until it is mended.
func _gear_break(slot: String, source) -> void:
	var away := -facing
	if source is Node3D and is_instance_valid(source):
		var to: Vector3 = G.flat(global_position - (source as Node3D).global_position)
		if to.length() > 0.2:
			away = to.normalized()
	var f := Gear.form(gear, slot)
	var at := gear_rig.where(slot) if gear_rig else center()
	if gear_rig:
		gear_rig.break_off(slot, away, level.fx, global_position.y)
	gear_events.append(["broke", slot])
	PlayLog.event("gear_break", {"slot": slot, "form": f, "floor": PlayLog.current_floor()})
	if is_instance_valid(level) and level is Dungeon:
		((level as Dungeon).tally.get("gear_broke", []) as Array).append(slot)
	FxLib.play(level, "gear_break", at, {"color": Gear.form_color(being, f), "dir": away, "quiet": not human})
	Fx.text(level.fx, at + Vector3(0, 0.45, 0), "%s BROKEN" % String(Gear.SETS[being]["pieces"][slot]["noun"]).to_upper(),
		Color(1.0, 0.75, 0.5), 40, 1.3, 1.4)
	if human and G.main and G.main.hud:
		G.main.hud.toast(Gear.broke_text(being, slot, f), Color(1.0, 0.6, 0.4))
	recompute()
	stamina = minf(stamina, max_stamina)


## A piece is nearly spent: it hangs loose, and you are told.
func _gear_warn(slot: String) -> void:
	gear_events.append(["low", slot])
	if gear_rig:
		gear_rig.refresh()
		FxLib.play(level, "gear_crack", gear_rig.where(slot), {"color": Gear.form_color(being, Gear.form(gear, slot)), "quiet": not human})
	if human and G.main and G.main.hud:
		G.main.hud.toast(Gear.failing_text(being, gear, slot), Color(1.0, 0.8, 0.5), 2.5)


## An Ember Well's patch: the worn piece in the worst state gets half its durability back.
## Returns the place it was done ("" if everything was whole).
func patch_gear() -> String:
	if gear.is_empty():
		return ""
	var slot := Gear.patch(gear)
	if slot == "":
		return ""
	gear_changed()
	if is_instance_valid(level):
		FxLib.play(level, "gear_mend", gear_rig.where(slot) if gear_rig else center(), {"color": Gear.form_color(being, Gear.form(gear, slot))})
	return slot


func on_damaged(amount: float, source, opts: Dictionary) -> void:
	if amount <= 0.0:
		return
	add_to_tally("taken", amount + minf(hp, 0.0))          # health lost: a killing blow counts for what was left
	tempo = 0
	combat_t = 0.0
	if opts.get("dot", false):
		return
	hits_run = 0
	# where the blow came from, as the screen sees it (right / up), for the red rim and the HUD arc
	var from := Vector2.ZERO
	var away := -facing
	if source is Node3D and is_instance_valid(source):
		var to: Vector3 = G.flat((source as Node3D).global_position - global_position)
		if to.length() > 0.3:
			away = -to.normalized()
			from = Vector2(to.dot(level.cam.right_flat()), -to.dot(level.cam.forward_flat())).normalized()
	if human:
		var k := clampf(amount / max_hp, 0.0, 1.0)
		level.cam.shake(clampf(k * 2.5, 0.15, 0.7))
		if G.main:
			G.main.hud.hurt_flash()
			G.main.hud.hurt_from(from)
			if G.main.post:
				G.main.post.hurt(clampf(0.4 + k * 2.2, 0.4, 1.0), from)
				if k > 0.18:
					G.main.post.pulse("chroma", 0.7, 0.3)
			if G.main.pad_active and Save.settings.get("rumble", true):
				Input.start_joy_vibration(G.main.pad_id, clampf(0.2 + k, 0.2, 0.8), clampf(0.3 + k * 2.0, 0.3, 1.0), 0.18)
	Sfx.play_at("hurt", global_position, -3.0, G.rng.randf_range(0.9, 1.05))
	FxLib.play(level, "hit_" + material(), center(), {"dir": (away + Vector3(0, 0.3, 0)).normalized(), "color": info["color"]})
	if state == St.IDLE or state == St.DRINK:
		model.play_from("hit", 0.3, 1.8, 0.05)
		set_state(St.HURT)
	invulnerable = max(invulnerable, 0.3)


## Every heal on a hero (a flask, its mending after, a mending zone, lifesteal, Rootbound) counts in the visit's
## tally for what it put back; so do a level gained (gain_xp) and a rest at a well (refill), which set health.
func heal(amount: float) -> void:
	var before := hp
	super.heal(amount)
	add_to_tally("healed", hp - before)


## The visit's tally (Dungeon.tally, the play log's floor_exit line) gains n under key; the town has none.
func add_to_tally(key: String, n: float) -> void:
	if n == 0.0 or not is_instance_valid(level) or not (level is Dungeon):
		return
	var t: Dictionary = (level as Dungeon).tally
	if not t.has(key):
		return
	if t[key] is int:
		t[key] = int(t[key]) + int(n)          # a count (flasks, embers)
	else:
		t[key] = float(t[key]) + n             # an amount of health, rounded when the line is written


func on_death(killer, opts: Dictionary) -> void:
	set_state(St.DEAD)
	trail.emitting = false
	collision_layer = 0
	if fx:
		fx.clear()
	if weapon_aura:
		weapon_aura.set_emitting(false)
	# the screen effects only the living human hero's _feel keeps up: nobody takes them over, so they let go now
	if human and level.living_heroes().is_empty() and G.main and G.main.post:
		G.main.post.calm()
	if opts.get("fell", false):
		return
	model.play_from("death", 0.0, 1.0, 0.08)
	Sfx.play("death", 0.0)
	if human:
		FxLib.play(level, "cam_death", global_position)
	level.on_hero_death(self, killer, opts)


## What a blow on this hero looks like. If an armour piece took it: steel rings (the Knight's plate, the
## Nightfox's moonsteel) or bone cracks (the Unwritten's graftshell). On the body itself: flesh, or for
## the Unwritten something not quite there.
func material() -> String:
	if _gear_struck != "":
		return "bone" if being == "unwritten" else "metal"
	if being == "unwritten":
		return "ghost"
	return "flesh"


func cc_scale() -> float:
	return 0.6                   # being held is no fun: control effects last a little over half as long on you


func cc_rest() -> float:
	return 6.0


func fall_into(pit_pos: Vector3) -> void:
	## Fall deaths open a glowing pit that keeps the body.
	if state == St.FALLING or not alive or state == St.CINEMATIC:
		return
	if G.autotest:
		print("[AT] fall: state=%d for %.2fs, last dodge %.2fs ago, walking=%s, knock=%.1f" % [state, state_t, _since_dodge,
			str(move_input.length() > 0.1), knock.length()])
	set_state(St.FALLING)
	_fall_v = 0.0
	alive = false
	hp = 0.0
	collision_layer = 0
	trail.emitting = false
	if fx:
		fx.clear()
	Sfx.play("fall", 0.0)
	level.hero_fell(self, pit_pos)


# --- economy -------------------------------------------------------------------------------------
func collect(p: Pickup) -> void:
	match p.kind:
		"ember":
			var n := int(round(p.amount * ember_mult))
			add_to_tally("embers_gained", n)
			if dive:
				G.main.dive_embers += n
			else:
				life["embers"] = int(life.get("embers", 0)) + n
			Sfx.play("ember", -9.0, G.rng.randf_range(0.95, 1.25))
			FxLib.play(level, "pickup_ember", center(), {"quiet": true})
			if G.main and human:
				G.main.hud.gained(n)
		"flask":
			flasks = min(max_flasks, flasks + 1)
			life["flasks"] = flasks
			Sfx.play("flask", -6.0)
			FxLib.play(level, "pickup_item", center(), {"color": Color(1.0, 0.85, 0.4), "quiet": true})
			Fx.text(level.fx, center() + Vector3(0, 1, 0), "+1 flask", Color(1.0, 0.85, 0.4), 36)


func gain_xp(amount: float) -> void:
	var gain := amount * (1.0 + float(bonus.get("xp_pct", 0.0)))
	if dive:
		G.main.dive_xp += gain
		return
	life["xp"] = float(life.get("xp", 0.0)) + gain
	while float(life["xp"]) >= xp_needed():
		life["xp"] = float(life["xp"]) - xp_needed()
		life["level"] = int(life["level"]) + 1
		var before := max_hp
		var hp_was := hp
		recompute()
		hp = min(max_hp, hp + (max_hp - before) + max_hp * 0.3)
		add_to_tally("healed", maxf(hp - hp_was - (max_hp - before), 0.0))          # beyond the maximum's growth
		if is_instance_valid(level) and alive:
			FxLib.play(level, "level_up", global_position, {"quiet": not human})
			Fx.text(level.fx, center() + Vector3(0, 1.4, 0), "LEVEL %d" % int(life["level"]), G.C_EMBER_HOT, 60)
			Sfx.play("levelup", -2.0)
			if G.main and human:
				G.main.hud.leveled(int(life["level"]))


func xp_needed() -> float:
	return 55.0 * pow(float(life.get("level", 1)), 1.45)


func on_kill(enemy) -> void:
	if is_instance_valid(enemy):
		FxLib.play(level, "xp_motes", enemy.center(), {"quiet": true})
	if not dive:
		life["kills"] = int(life.get("kills", 0)) + 1
	_temper_gear(enemy)
	if bonus["flags"].has("second_wind"):
		stamina = min(max_stamina, stamina + 14.0)
	var ls := float(bonus.get("lifesteal", 0.0))
	if ls > 0.0:
		heal(ls)
	if bonus["flags"].has("rootbound"):
		heal(max_hp * 0.03)
	if bonus["flags"].has("spore_bloom"):
		Fx.ring(level.fx, enemy.global_position, 3.0, G.C_TEAL, 0.35)
		for e in level.in_radius(level.enemies, enemy.global_position, 3.0):
			if e != enemy:
				e.apply_poison(base_dmg * 0.3, 4.0, self)


## A kill tempers every piece that is worn and whole: an elite or a champion counts for more, a boss or
## a lord for much more. A tempered piece can be reforged into its next form at the Armourer's.
func _temper_gear(enemy) -> void:
	if gear.is_empty():
		return
	var worth := Gear.TEMPER_KILL
	if is_instance_valid(enemy) and enemy is Enemy:
		if enemy.is_boss or enemy.is_lord:
			worth = Gear.TEMPER_BOSS
		elif enemy.affix != "" or enemy.is_champion:
			worth = Gear.TEMPER_ELITE
	for slot in Gear.add_temper(gear, worth):
		gear_events.append(["ready", slot])
		if human and G.main and G.main.hud:
			G.main.hud.toast("%s is tempered. The Armourer in Lastlight can reforge it." % Gear.worn_name(being, gear, slot), G.C_EMBER_HOT, 4.5)
	if not dive:
		Save.mark()


func pick_up_weapon() -> void:
	life["weapon"] = true
	Save.world["weapon"] = {"state": "held", "floor": int(life.get("floor", 0)), "by": String(life.get("id", ""))}
	Save.mark()
	recompute()
	_apply_weapon_look()
	FxLib.play(level, "weapon_awaken", global_position)
	Sfx.play("weapon", 0.0)


## Resting at an Ember Well: refilled, and the worst worn piece patched as the well's Patch button does (that button
## stays, for a second piece). Not in the Dive: the armour there is a copy, and nothing done to it is kept. Returns
## the place patched ("" for none), for the well to name it.
func rest() -> String:
	refill()
	if not dive:          # the Dive's armour is a copy: a rest there patches nothing
		return patch_gear()
	return ""


func refill() -> void:
	add_to_tally("healed", max_hp - hp)
	hp = max_hp
	flasks = max_flasks
	stamina = max_stamina
	life["hp"] = hp
	life["flasks"] = flasks
	# rested at an Ember Well: you leave it Blessed and Warded for a while
	if alive and is_instance_valid(level):
		cleanse()
		add_status("bless", 45.0, 0.0, self)
		add_status("shield", 45.0, max_hp * 0.25, self)
		FxLib.play(level, "heal_light", global_position)


# --- interaction ---------------------------------------------------------------------------------
func _update_interact(intent: Dictionary, delta: float) -> void:
	var it = level.nearest_interactable(global_position)
	if it != interact_target:
		interact_target = it
		interact_hold = 0.0
	if it == null or state == St.ATTACK or state == St.HEAVY or state == St.DODGE:
		interact_hold = 0.0
		return
	var reason: String = it.blocked_reason(self)
	if reason != "":
		interact_hold = 0.0
		return
	if it.hold <= 0.0:
		if intent["interact"]:
			it.use(self)
	else:
		if intent["interact_held"]:
			interact_hold += delta
			if interact_hold >= it.hold:
				interact_hold = 0.0
				it.use(self)
		else:
			interact_hold = 0.0
