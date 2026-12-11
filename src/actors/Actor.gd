class_name Actor
extends CharacterBody3D
## Shared body for heroes and enemies: health, damage, knockback, status effects, facing.

signal died(actor, killer)
signal damaged(actor, amount, source)

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

static var smoothing := true    # the self-test turns this off to prove what it is for

var team := "enemy"
var display_name := "Thing"
var max_hp := 50.0
var hp := 50.0
var alive := true
var radius := 0.5
var body_height := 1.8
var move_speed := 4.0
var model: CharModel
var model_pivot: Node3D
var facing := Vector3(0, 0, 1)
var knock := Vector3.ZERO
var invulnerable := 0.0
var stagger := 0.0
var slow_factor := 1.0
var damage_taken_mult := 1.0
## Status effects in force: id -> {"t": seconds left, "p": power, "n": stacks, "src": who did it, "by": its name as a
## sentence says it, kept after it is gone}. What each one does is in Status.gd (the table) and in add_status /
## tick_status below (the rules).
var statuses: Dictionary = {}
var last_hit_opts: Dictionary = {}       # the options of the damage being dealt now, set before "damaged" (see blame)
var shield := 0.0               # what is left of a ward (status "shield")
var shield_max := 0.0
var cc_immune := 0.0            # after being stunned, frozen, rooted or frightened: a breather
var died_with: Array = []       # the statuses on the body at the moment it died ("shatter" if frozen and struck)
var level: Level
var smooth: Node3D              # carries what you see between physics ticks (see _process)
var _st_tick := 0.0
var _st_jolt := 0
var _st_nodes: Dictionary = {}  # id -> things worn while the status lasts
var _st_moved := 0.0
var _st_last := Vector3.ZERO
var _resist_said := 0.0
var _col: CollisionShape3D

# the four statuses the game began with are still read and set by their old names
var slow_timer: float:
	get: return status_time("slow")
var burn_timer: float:
	get: return status_time("burn")
var poison_timer: float:
	get: return status_time("poison")
var weak_timer: float:           # takes +25% damage while sundered
	get: return status_time("weak")
	set(v):
		if v > 0.0:
			add_status("weak", v)
var _tick_from := Vector3.ZERO
var _tick_seen := false


func _init() -> void:
	collision_layer = 0
	collision_mask = 1


func build_body(r: float, h: float) -> void:
	radius = r
	body_height = h
	_col = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = r
	shape.height = max(h, r * 2.0 + 0.05)
	_col.shape = shape
	_col.position.y = shape.height * 0.5
	add_child(_col)
	smooth = Node3D.new()
	smooth.name = "Smooth"
	add_child(smooth)
	model_pivot = Node3D.new()
	model_pivot.name = "Pivot"
	smooth.add_child(model_pivot)
	process_priority = -20           # before trails, auras and the camera read where the model is
	if is_inside_tree():
		_hook_ticks()
	else:
		tree_entered.connect(_hook_ticks, CONNECT_ONE_SHOT)


# Bodies move on the physics clock (60 steps a second) while the picture is drawn as often as
# the screen allows. Seen from a camera this close, a model that only moved on physics steps
# would judder on any other frame rate, so the model is drawn part-way between the last two
# steps instead. Only what you see is carried: the body, its collisions and every rule of play
# stay exactly on the physics steps.
func _hook_ticks() -> void:
	var tree := get_tree()
	if tree and not tree.physics_frame.is_connected(_before_tick):
		tree.physics_frame.connect(_before_tick)


func _before_tick() -> void:
	_tick_from = global_position
	_tick_seen = true


func _process(_delta: float) -> void:
	if smooth == null:
		return
	var back := _tick_from - global_position
	if not smoothing or not _tick_seen or back.length_squared() > 2.25:
		smooth.position = Vector3.ZERO           # nothing to blend yet, or a jump rather than a step
	else:
		smooth.position = back * (1.0 - Engine.get_physics_interpolation_fraction())


## Where the model is drawn this frame (the body itself is at global_position).
func visual_position() -> Vector3:
	return smooth.global_position if smooth != null else global_position


func set_model(m: CharModel) -> void:
	model = m
	model_pivot.add_child(m)


func face(dir: Vector3, instant: bool = false, delta: float = 0.016, turn_speed: float = 14.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() < 0.0001:
		return
	facing = d.normalized()
	var target := atan2(facing.x, facing.z)
	if instant:
		model_pivot.rotation.y = target
	else:
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target, clamp(delta * turn_speed, 0.0, 1.0))


func speed_mult() -> float:
	var k := 1.0
	if statuses.has("slow"):
		k *= slow_factor
	if statuses.has("chill"):
		k *= 1.0 - 0.15 * int(statuses["chill"]["n"])
	if statuses.has("haste"):
		k *= 1.3
	if statuses.has("enrage"):
		k *= 1.15
	return k


# --- status effects --------------------------------------------------------------------------------
func has_status(id: String) -> bool:
	return statuses.has(id)


func status_time(id: String) -> float:
	return float(statuses[id]["t"]) if statuses.has(id) else 0.0


func status_power(id: String) -> float:
	return float(statuses[id]["p"]) if statuses.has(id) else 0.0


func status_stacks(id: String) -> int:
	return int(statuses[id]["n"]) if statuses.has(id) else 0


## Stunned, frozen or stopped in time: cannot do anything.
func is_held() -> bool:
	return statuses.has("stun") or statuses.has("freeze") or statuses.has("timestop")


func is_rooted() -> bool:
	return statuses.has("root") or is_held()


## How long control effects last on this body (1 = in full). The mighty shrug most of it off.
func cc_scale() -> float:
	return 1.0


## Statuses that cannot take hold of this body at all.
func status_immune(_id: String) -> bool:
	return false


## What this body's blows are worth right now.
func dmg_out_mult() -> float:
	var k := 1.0
	if statuses.has("might"):
		k *= 1.0 + maxf(float(statuses["might"]["p"]), 0.25)
	if statuses.has("enrage"):
		k *= 1.3
	if statuses.has("curse"):
		k *= 0.75
	return k


func _say_resist() -> void:
	if _resist_said <= 0.0 and is_instance_valid(level):
		_resist_said = 0.8
		FxLib.play(level, "st_resist", center())


## Put a status on this body. Returns false if it could not take hold.
func add_status(id: String, time: float, power: float = 0.0, source = null) -> bool:
	if not alive or time <= 0.0 or not Status.DEFS.has(id):
		return false
	var def: Dictionary = Status.DEFS[id]
	if status_immune(id):
		_say_resist()
		return false
	if def.get("hard", false):
		if cc_immune > 0.0 and not statuses.has(id):
			_say_resist()
			return false
		time *= cc_scale()
		if time < 0.12:
			_say_resist()
			return false
	# what the elements do to each other
	match id:
		"burn":
			if statuses.has("wet"):
				clear_status("wet")
				_steam()
				return false
			if statuses.has("freeze") or statuses.has("chill"):
				clear_status("freeze")
				clear_status("chill")
				_steam()
				return false
		"chill", "freeze":
			if statuses.has("burn"):
				clear_status("burn")
				_steam()
				if id == "chill":
					return false
			if id == "chill" and statuses.has("freeze"):
				return false
		"wet":
			if statuses.has("burn"):
				clear_status("burn")
				_steam()
	var fresh := not statuses.has(id)
	if fresh:
		statuses[id] = {"t": 0.0, "p": 0.0, "n": 0, "src": null, "by": ""}
	var cur: Dictionary = statuses[id]
	cur["t"] = maxf(float(cur["t"]), time)
	cur["p"] = maxf(float(cur["p"]), power)
	if source != null:
		cur["src"] = source
		cur["by"] = spoken_of(source)          # the name stays when the one who laid it is gone
	var most: int = int(def.get("stack", 1))
	cur["n"] = mini(int(cur["n"]) + 1, most)
	if id == "chill":
		# cold on something drenched takes hold all at once; three stacks freeze
		if statuses.has("wet"):
			cur["n"] = most
		if int(cur["n"]) >= most and not status_immune("freeze") and cc_immune <= 0.0:
			clear_status("chill", true)
			return add_status("freeze", 2.2, 0.0, source)
	if id == "shield":
		shield = maxf(shield, power)
		shield_max = maxf(shield_max, shield)
	if fresh:
		_status_begin(id)
	elif id == "chill" or id == "bleed":
		_status_fx_once(id)
	_refresh_tint()
	return true


func clear_status(id: String, quiet: bool = true) -> void:
	if not statuses.has(id):
		return
	var def: Dictionary = Status.DEFS[id]
	statuses.erase(id)
	for n in _st_nodes.get(id, []):
		if is_instance_valid(n):
			if n is CPUParticles3D:
				(n as CPUParticles3D).emitting = false
				n.create_tween().tween_callback(n.queue_free).set_delay(1.2)
			else:
				n.queue_free()
	_st_nodes.erase(id)
	if def.get("hard", false) and alive:
		cc_immune = maxf(cc_immune, cc_rest())
	if id == "shield":
		if shield <= 0.0 and not quiet and is_instance_valid(level):
			FxLib.play(level, "shield_break", center(), {"color": def["color"]})
		shield = 0.0
		shield_max = 0.0
	if id == "freeze" or id == "timestop":
		_set_frozen(false)
	if id == "stealth" and model:
		model.set_ghostly(1.0)
	_refresh_tint()
	on_status_end(id)


## How long after a control effect ends before another can take hold.
func cc_rest() -> float:
	return 4.0


## Wash off what ails this body (every bad status). Returns how many went.
func cleanse() -> int:
	var n := 0
	for id in statuses.keys():
		if Status.DEFS[id].get("bad", false):
			clear_status(id)
			n += 1
	if n > 0 and is_instance_valid(level):
		FxLib.play(level, "st_cleanse", global_position)
	return n


func on_status_begin(_id: String) -> void:
	pass


func on_status_end(_id: String) -> void:
	pass


func _steam() -> void:
	if is_instance_valid(level):
		FxLib.play(level, "steam", center(), {"quiet": true})
		Sfx.play_at("ignite", global_position, -12.0, 1.6)


func _status_fx_once(id: String) -> void:
	var fx_id := String(Status.DEFS[id].get("fx", ""))
	if fx_id != "" and is_instance_valid(level):
		FxLib.play(level, fx_id, center() if fx_id != "st_root" and fx_id != "st_freeze" else global_position, {"color": Status.DEFS[id]["color"], "dir": facing})


func _wear(id: String, n: Node) -> void:
	if not _st_nodes.has(id):
		_st_nodes[id] = []
	_st_nodes[id].append(n)


func _status_begin(id: String) -> void:
	var def: Dictionary = Status.DEFS[id]
	_status_fx_once(id)
	if smooth == null:
		on_status_begin(id)
		return
	# what the body wears while the status lasts
	var rig_id := String(def.get("rig", ""))
	if rig_id != "" and model != null:
		var rig := RigFx.new()
		rig.setup(model, def["color"], "full")
		rig.color2 = def["color"]
		rig.density = 46.0
		add_child(rig)
		rig.set_effects([rig_id])
		_wear(id, rig)
	match id:
		"freeze", "timestop":
			_set_frozen(true)
			if id == "freeze" and Assets.has_prop("fx_ice_spikes"):
				var ice := Assets.prop("fx_ice_spikes", body_height * 0.75, "h")
				ice.scale = Vector3(1.0, 0.05, 1.0)
				smooth.add_child(ice)
				ice.create_tween().tween_property(ice, "scale", Vector3(radius * 2.6, 1.0, radius * 2.6), 0.14).set_ease(Tween.EASE_OUT)
				_wear(id, ice)
		"root":
			if Assets.has_prop("fx_root_spikes"):
				var roots := Assets.prop("fx_root_spikes", body_height * 0.45, "h")
				roots.scale = Vector3(1.0, 0.05, 1.0)
				smooth.add_child(roots)
				roots.create_tween().tween_property(roots, "scale", Vector3(radius * 3.0, 1.0, radius * 3.0), 0.14).set_ease(Tween.EASE_OUT)
				_wear(id, roots)
		"stun":
			var stars := FxLib.emitter("st_stun", {"local": true})
			if stars != null:
				stars.position = Vector3(0, body_height + 0.25, 0)
				smooth.add_child(stars)
				_wear(id, stars)
		"shield":
			var bubble := FxParts.shell(smooth, Vector3.ZERO, 1.0, 1.0, def["color"], 0.0, 1.0, 0.45)
			bubble.position = Vector3(0, body_height * 0.5, 0)
			bubble.scale = Vector3.ONE * maxf(body_height * 0.54, radius * 1.4)
			_wear(id, bubble)
		"poison":
			var bub := FxLib.emitter("st_poison", {"local": false, "n": 4.0})
			if bub != null:
				bub.position = Vector3(0, body_height * 0.7, 0)
				smooth.add_child(bub)
				_wear(id, bub)
		"regen":
			var mend := FxLib.emitter("st_regen", {"n": 5.0})
			if mend != null:
				mend.position = Vector3(0, body_height * 0.4, 0)
				smooth.add_child(mend)
				_wear(id, mend)
		"haste", "fury", "might":
			var up := FxLib.emitter("st_regen", {"n": 5.0, "color": def["color"]})
			if up != null:
				up.position = Vector3(0, 0.2, 0)
				smooth.add_child(up)
				_wear(id, up)
		"stealth":
			if model:
				model.set_ghostly(0.35)
	on_status_begin(id)


## Frozen and time-stopped bodies stop mid-motion.
func _set_frozen(on: bool) -> void:
	if model and model.anim:
		if on:
			model.anim.advance(0.0)       # held in the pose of its clip, never in the bind pose it was built in
			model.anim.pause()
		elif alive:
			model.anim.play()


func _refresh_tint() -> void:
	if model == null:
		return
	var best := 0.0
	var c := Color(1, 1, 1)
	var flick := 0.0
	for id in statuses:
		var def: Dictionary = Status.DEFS[id]
		var k := float(def.get("tint", 0.0))
		if id == "chill":
			k *= float(statuses[id]["n"]) / 3.0 + 0.34
		if k > best:
			best = k
			c = def["color"]
			flick = float(def.get("flicker", 0.0))
	model.set_tint(c, best, flick)


func tick_status(delta: float) -> void:
	invulnerable = max(0.0, invulnerable - delta)
	stagger = max(0.0, stagger - delta)
	cc_immune = max(0.0, cc_immune - delta)
	_resist_said = max(0.0, _resist_said - delta)
	knock = knock.move_toward(Vector3.ZERO, delta * 28.0)
	if statuses.is_empty():
		return
	_st_moved += G.flat_dist(global_position, _st_last)
	_st_last = global_position
	for id in statuses.keys():
		var cur: Dictionary = statuses[id]
		cur["t"] = float(cur["t"]) - delta
		if float(cur["t"]) <= 0.0:
			clear_status(id)
	if statuses.has("shield") and shield <= 0.0:
		clear_status("shield", false)
	_st_tick += delta
	if _st_tick < 0.5 or not alive:
		return
	_st_tick = 0.0
	_st_jolt += 1
	var moved := _st_moved > 1.0
	_st_moved = 0.0
	for id in ["burn", "poison", "bleed", "shock"]:
		if not statuses.has(id) or not alive:
			continue
		var cur: Dictionary = statuses[id]
		var src = cur["src"] if cur["src"] != null and is_instance_valid(cur["src"]) else null
		var dmg := float(cur["p"]) * 0.5
		match id:
			"bleed":
				dmg *= float(cur["n"]) * (1.5 if moved else 1.0)
				if is_instance_valid(level):
					FxLib.play(level, "bleed_drip", global_position + Vector3(0, body_height * 0.5, 0), {"quiet": true})
			"shock":
				if _st_jolt % 2 != 0:
					continue
				dmg *= 2.0 * (1.4 if statuses.has("wet") else 1.0)
				_jolt(dmg, src)
		if dmg > 0.0:
			take_damage(dmg, src, Vector3.ZERO, {"dot": true, "status": id, "by": String(cur.get("by", ""))})
	if statuses.has("regen") and alive:
		heal(float(statuses["regen"]["p"]) * 0.5)


## A shock jolting: a twitch, and a leap to others nearby if this body is drenched.
func _jolt(dmg: float, src) -> void:
	if not is_instance_valid(level):
		return
	FxLib.play(level, "st_shock", global_position, {"quiet": false})
	if cc_scale() >= 1.0:
		stagger = maxf(stagger, 0.12)
	if not statuses.has("wet"):
		return
	var others: Array = level.enemies if team == "enemy" else (level.heroes + level.allies)
	var leaps := 0
	for o in others:
		if o == self or not is_instance_valid(o) or not o.alive or leaps >= 3:
			continue
		if G.flat_dist(o.global_position, global_position) > 6.0 or o.has_status("shock"):
			continue
		leaps += 1
		FxLib.play(level, "chain_zap", global_position, {"to": o.global_position})
		var by: String = String(statuses["shock"].get("by", "")) if statuses.has("shock") else ""
		o.take_damage(dmg * 0.6, src, Vector3.ZERO, {"dot": true, "status": "shock", "by": by})
		o.add_status("shock", 2.0, float(statuses["shock"]["p"]) * 0.6 if statuses.has("shock") else 0.0, src)
	if leaps >= 2:
		FxLib.play(level, "overcharge", global_position)


func apply_slow(factor: float, time: float) -> bool:
	slow_factor = min(slow_factor if statuses.has("slow") else 1.0, factor)
	return add_status("slow", time)


func apply_burn(dps: float, time: float, source) -> bool:
	return add_status("burn", time, dps, source)


func apply_poison(dps: float, time: float, source) -> bool:
	return add_status("poison", time, dps, source)


func modify_incoming(amount: float, _source, _opts: Dictionary) -> float:
	return amount


## What is worn takes its share of a blow: after every multiplier and the ward, before health is lost.
## Returns what is left for the body. Nothing is worn here; the hero's armour answers (Hero.soak_after_ward).
func soak_after_ward(dmg: float, _source, _opts: Dictionary) -> float:
	return dmg


## Returns the damage actually dealt.
func take_damage(amount: float, source, kb_dir: Vector3 = Vector3.ZERO, opts: Dictionary = {}) -> float:
	if not alive:
		return 0.0
	var dot: bool = opts.get("dot", false)
	if invulnerable > 0.0 and not dot:
		on_evade(source, opts)
		return 0.0
	var dmg := modify_incoming(amount, source, opts) * damage_taken_mult
	if statuses.has("weak"):
		dmg *= 1.25
	if statuses.has("fracture"):          # what cannot bleed is cracked instead (Tune.MARKS)
		dmg *= 1.0 + float(Tune.MARKS["fracture_taken"])
	if statuses.has("enrage"):
		dmg *= 1.15
	if statuses.has("bless"):
		dmg *= 0.8
	# a real blow on something frozen shatters the ice: half again as much, and the freeze is over
	var shattered := statuses.has("freeze") and not dot and dmg > 0.0
	if shattered:
		dmg *= 1.5
	dmg = max(dmg, 0.0)
	# a ward takes the damage first
	if shield > 0.0 and dmg > 0.0:
		var soak := minf(shield, dmg)
		shield -= soak
		dmg -= soak
		if not dot and is_instance_valid(level):
			FxLib.play(level, "block", center(), {"color": Status.DEFS["shield"]["color"]})
		if shield <= 0.0:
			clear_status("shield", false)
		if dmg <= 0.0:
			return 0.0
	# what is worn takes its share of what got past the ward (a blow the ward took whole never reaches it)
	dmg = soak_after_ward(dmg, source, opts)
	if shattered:
		clear_status("freeze")
		if is_instance_valid(level):
			FxLib.play(level, "st_shatter", global_position)
	hp -= dmg
	if kb_dir.length_squared() > 0.0001:
		knock += G.flat(kb_dir).normalized() * float(opts.get("kb", 5.0))
	if not opts.get("dot", false):
		if model:
			model.flash(0.9 if opts.get("crit", false) else 0.6)
		if opts.get("stagger", 0.0) > 0.0:
			stagger = max(stagger, float(opts["stagger"]))
	last_hit_opts = opts
	damaged.emit(self, dmg, source)
	on_damaged(dmg, source, opts)
	if hp <= 0.0:
		if cheat_death(source, opts, dmg):
			return dmg
		hp = 0.0
		alive = false
		died_with = statuses.keys()
		if shattered:
			died_with.append("shatter")
		drop_statuses()
		on_death(source, opts)
		died.emit(self, source)
	return dmg


## What a patch of ground is called when it is to blame (Zone.effect: every effect a zone can have).
const ZONE_BLAME := {"burn": "burning ground", "poison": "a spore cloud", "chill": "a chilling mist",
	"shock": "a lightning field", "wet": "standing water", "weak": "a sundering hex", "curse": "a cursed circle",
	"bleed": "a pool of blood", "root": "grasping roots", "heal": "a healing circle", "slow": "a clinging mire",
	"pull": "a gravity well"}


## What a status that hurts over time is called when it is to blame: a noun, so that the death screen reads
## "Killed by burns from the Horned Skull" (Status.DEFS names are adjectives: "Burning", "Poisoned"). Fractured and
## Withered hurt nothing by themselves; they have their nouns too, should a death ever be laid on them.
const STATUS_BLAME := {"burn": "burns", "poison": "poison", "bleed": "bleeding", "shock": "shocks",
	"fracture": "a fracture", "wither": "withering"}

## What blame says when it can name nothing; the play log's death line then says named false (Main.on_hero_death).
const UNBLAMED := "a blow from nowhere"


## Whether this source is a foe that blame names (a living foe's own blow, or one it called up): the play log's
## hit_taken says so in "foe", so that damage with no foe behind it can be counted whatever its words.
static func is_foe(source) -> bool:
	return source != null and is_instance_valid(source) and source is Actor and source.team == "enemy"


## How a sentence names a being: a foe known by its kind takes "the" ("the Horned Skull"); a name of its own stands
## as it is (a hero, a Chaos Lord, "What was Aldric", "The Pit Warden"). "" for anything that is not a being.
static func spoken_of(who) -> String:
	if who == null or not is_instance_valid(who) or not (who is Actor):
		return ""
	var n: String = String(who.display_name)
	if who.team != "enemy" or who.get("is_lord") == true or n.begins_with("What was ") or n.begins_with("The "):
		return n
	return "the " + n


## Who or what is to blame for damage on this body, in the words the death screen, the Memorial and the play log
## show: "your own spark" for what this body did to itself; a foe by its name (its summoner's, if a living one called
## it up, as Dungeon.on_hero_death gives the embers); for damage over time what hurt and who laid it ("burns from
## the Horned Skull"), or the ground by what it does ("burning ground"); "a keg"; "a spike trap"; a Volatile foe's
## corpse going off ("the corpse of the Volatile Goblin Scout"). UNBLAMED when it can name nothing. Never empty.
func blame(source, opts: Dictionary) -> String:
	var src = source if source != null and is_instance_valid(source) else null
	if src == self:
		return "your own spark"
	if is_foe(src):
		var foe = src
		var summoner = foe.get("summoner")
		if summoner != null and is_instance_valid(summoner) and summoner.alive:
			foe = summoner
		return String(foe.display_name)
	var by: String = String(opts.get("by", ""))
	if opts.has("status"):
		var id: String = String(opts["status"])
		var named: String = String(STATUS_BLAME.get(id, String(Status.DEFS[id]["name"]).to_lower()
			if Status.DEFS.has(id) else id))
		return named if by == "" else "%s from %s" % [named, by]
	if opts.has("zone"):
		return String(ZONE_BLAME.get(String(opts["zone"]), "tainted ground"))
	if opts.get("keg", false):
		return "a keg"
	match String(opts.get("cause", "")):
		"spikes":
			return "a spike trap"
		"volatile":
			return "a Volatile corpse" if by == "" else "the corpse of %s" % by
	if src is Actor:
		return String(src.display_name)
	return UNBLAMED


## Everything worn for a status comes off (death, leaving the level).
func drop_statuses() -> void:
	for id in _st_nodes.keys():
		for n in _st_nodes[id]:
			if is_instance_valid(n):
				n.queue_free()
	_st_nodes.clear()
	statuses.clear()
	shield = 0.0
	if model:
		model.set_tint(Color(1, 1, 1), 0.0, 0.0)


func heal(amount: float) -> void:
	if not alive:
		return
	if statuses.has("poison"):
		amount *= 0.6
	if statuses.has("curse"):
		amount *= 0.5
	hp = min(max_hp, hp + amount)


func on_damaged(_amount: float, _source, _opts: Dictionary) -> void:
	pass


## Asked at the moment a blow would kill. Answer true (having put some health back) to live. `dealt` is what
## the blow took: after every multiplier, the ward and what is worn.
func cheat_death(_source, _opts: Dictionary, _dealt: float) -> bool:
	return false


## A blow passed through this body while it could not be hurt.
func on_evade(_source, _opts: Dictionary) -> void:
	# a blow passing through something that cannot be hurt just now
	if _resist_said <= 0.0 and is_instance_valid(level):
		_resist_said = 0.35
		FxLib.play(level, "st_invuln", center(), {"quiet": true})


## Squash and stretch: the body flattens for an instant and springs back (landings, heavy blows).
func _squash(amount: float = 0.2, time: float = 0.25) -> void:
	if model_pivot == null:
		return
	var base := model_pivot.scale
	var k := base.x
	var t := create_tween()
	t.tween_property(model_pivot, "scale", Vector3(k * (1.0 + amount * 0.6), k * (1.0 - amount), k * (1.0 + amount * 0.6)), time * 0.3).set_ease(Tween.EASE_OUT)
	t.tween_property(model_pivot, "scale", Vector3(k * (1.0 - amount * 0.25), k * (1.0 + amount * 0.4), k * (1.0 - amount * 0.25)), time * 0.3)
	t.tween_property(model_pivot, "scale", base, time * 0.4).set_ease(Tween.EASE_OUT)


func on_death(_killer, _opts: Dictionary) -> void:
	pass


func center() -> Vector3:
	return global_position + Vector3(0, body_height * 0.55, 0)


## The same point on the model as it is drawn this frame (for anything pinned to it on screen).
func visual_center() -> Vector3:
	return visual_position() + Vector3(0, body_height * 0.55 + (model_pivot.position.y if model_pivot != null else 0.0), 0)


func move_body(vel: Vector3, _delta: float) -> void:
	velocity = Vector3(vel.x + knock.x, 0.0, vel.z + knock.z)
	move_and_slide()
	if global_position.y != 0.0:
		global_position.y = 0.0


var _jam_t := 0.0
var _jam_pos := Vector3.ZERO


## Geometry must never hold a body hostage. If something is trying to move, has not moved for a
## while and cannot move in any direction at all, it is wedged: lift it to open ground nearby.
func unstick_check(trying: bool, delta: float) -> void:
	if trying and global_position.distance_to(_jam_pos) < 0.004:
		_jam_t += delta
		if _jam_t > 0.7:
			_jam_t = 0.0
			var free_dirs := 0
			for i in 8:
				var d := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * 0.3
				if not test_move(global_transform, d):
					free_dirs += 1
			if free_dirs == 0 and is_instance_valid(level):
				var p := level.random_open_near(global_position, 1.8)
				global_position = Vector3(p.x, 0.0, p.z)
	else:
		_jam_t = 0.0
	_jam_pos = global_position
