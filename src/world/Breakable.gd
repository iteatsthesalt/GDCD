class_name Breakable
extends StaticBody3D
## Things that can be smashed: crates, urns, glowing fungus, bone piles. And ember kegs, which burn
## a short fuse when struck and then explode, lighting every other keg (and spore cloud) in reach.
## Anyone's blow will do: yours, a golem's slam, a stray bolt.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

const KINDS := {
	"crate": {"name": "Crate", "prop": "prop_crate", "size": 1.05, "axis": "h", "r": 0.62, "hp": 14.0, "fx": "break_wood", "loot": 0.55},
	"urn": {"name": "Burial urn", "prop": "prop_urn", "size": 1.3, "axis": "h", "r": 0.42, "hp": 6.0, "fx": "break_pot", "loot": 0.65, "haunt": 0.08},
	"keg": {"name": "Ember keg", "prop": "prop_ember_keg", "size": 1.1, "axis": "h", "r": 0.5, "hp": 1.0, "fx": "break_wood", "loot": 0.0, "volatile": true},
	"shroom_teal": {"name": "Glowcap", "prop": "cave_mushrooms_teal", "size": 1.4, "axis": "h", "r": 0.6, "hp": 10.0, "fx": "break_mushroom", "loot": 0.35,
		"color": Color(0.2, 0.95, 0.85), "cloud": 0.3},
	"shroom_crimson": {"name": "Bloodcap", "prop": "cave_mushrooms_crimson", "size": 1.4, "axis": "h", "r": 0.6, "hp": 10.0, "fx": "break_mushroom", "loot": 0.35,
		"color": Color(1.0, 0.3, 0.35), "cloud": 0.3},
	"rubble": {"name": "Rubble", "prop": "cave_rubble", "size": 2.0, "axis": "w", "r": 0.9, "hp": 30.0, "fx": "break_rubble", "loot": 0.25, "low": true},
	"stalagmite": {"name": "Stalagmites", "prop": "cave_stalagmites", "size": 2.5, "axis": "h", "r": 0.8, "hp": 40.0, "fx": "break_rubble", "loot": 0.2},
	"bones": {"name": "Bone pile", "prop": "cata_bones", "size": 1.7, "axis": "w", "r": 0.7, "hp": 8.0, "fx": "break_bones", "loot": 0.4, "rise": 0.1, "low": true},
}
const BLAST := 3.7               # metres: how far a keg's explosion reaches
const FUSE := 0.9
const HAUNTS := "ghost"          # the kind that comes out of a sort with a "haunt" chance
const RISES := "skeleton"        # the kind that gets up out of a sort with a "rise" chance

var level: Level
var kind := "crate"
var def: Dictionary = {}
var hp := 10.0
var radius := 0.5
var broken := false
var volatile := false
var fuse := -1.0
var color := Color(1.0, 0.55, 0.15)
var model: Node3D
var _lit_by
var _auto := false               # lit by the hero's own fire, which lights by itself: it spares him (light_fuse)
var _blocked: Array = []
var _wobble: Tween


## The kinds of foe that can come out of this sort of thing when it breaks (see Level.later_ids).
static func looses(sort: String) -> Array:
	var out: Array = []
	var d: Dictionary = KINDS.get(sort, {})
	if float(d.get("haunt", 0.0)) > 0.0:
		out.append(HAUNTS)
	if float(d.get("rise", 0.0)) > 0.0:
		out.append(RISES)
	return out


func setup(lvl: Level, kind_id: String, pos: Vector3, turn: float = 0.0) -> Breakable:
	level = lvl
	kind = kind_id if KINDS.has(kind_id) else "crate"
	def = KINDS[kind]
	hp = float(def["hp"])
	radius = float(def["r"])
	volatile = def.get("volatile", false)
	color = def.get("color", Color(1.0, 0.55, 0.15))
	position = Vector3(pos.x, 0.0, pos.z)
	rotation.y = turn
	return self


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	model = Assets.prop(String(def["prop"]), float(def["size"]), String(def["axis"]))
	add_child(model)
	if not def.get("low", false):
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius * 0.9
		cyl.height = 1.6
		cs.shape = cyl
		cs.position.y = 0.8
		add_child(cs)
		# foes path round it while it stands
		var c := level.to_cell(global_position)
		if level.in_grid(c) and not level.is_blocked(global_position):
			level.block_cell(c, true)
			_blocked.append(c)
	if def.has("color"):
		var l := FxFlicker.new()
		l.light_color = color
		l.base = 1.5
		l.pulse = true
		l.speed = 1.6
		l.amount = 0.18
		l.omni_range = 6.0
		l.omni_attenuation = 1.5
		l.shadow_enabled = false
		l.position.y = 1.1
		add_child(l)
	if volatile:
		var glow := FxFlicker.new()
		glow.light_color = Color(1.0, 0.45, 0.12)
		glow.base = 0.7
		glow.omni_range = 3.5
		glow.shadow_enabled = false
		glow.position.y = 0.8
		add_child(glow)
	level.breakables.append(self)


## A blow lands on it. `rel` is which way the blow was travelling (for the flying pieces).
func hit(dmg: float, by = null, rel: Vector3 = Vector3.ZERO) -> void:
	if broken:
		return
	if volatile:
		light_fuse(by)
		return
	hp -= dmg
	if hp <= 0.0:
		smash(by, rel)
		return
	Sfx.play_at("hit_bone" if kind == "urn" or kind == "bones" else "hit", global_position, -8.0, 1.2)
	if _wobble and _wobble.is_valid():
		_wobble.kill()
	_wobble = create_tween()
	_wobble.tween_property(model, "rotation:z", 0.12, 0.05)
	_wobble.tween_property(model, "rotation:z", -0.08, 0.08)
	_wobble.tween_property(model, "rotation:z", 0.0, 0.08)


## Something unseen gives it a shove (the catacombs).
func rattle() -> void:
	if broken or model == null:
		return
	if _wobble and _wobble.is_valid():
		_wobble.kill()
	_wobble = create_tween()
	for i in 4:
		_wobble.tween_property(model, "rotation:z", 0.1 if i % 2 == 0 else -0.08, 0.07)
	_wobble.tween_property(model, "rotation:z", 0.0, 0.1)


func _unblock() -> void:
	for c in _blocked:
		level.block_cell(c, false)
	_blocked.clear()
	level.breakables.erase(self)
	collision_layer = 0


func smash(by = null, rel: Vector3 = Vector3.ZERO) -> void:
	if broken:
		return
	broken = true
	_unblock()
	var dir := G.flat(rel).normalized() if rel.length_squared() > 0.01 else Vector3.ZERO
	FxLib.play(level, String(def["fx"]), global_position, {"dir": dir, "color": color})
	if G.chance(float(def.get("loot", 0.0))):
		level.drop_embers(global_position + Vector3(0, 0.4, 0), G.rng.randi_range(1, 2 + level.level_scale))
	if G.chance(float(def.get("cloud", 0.0))):
		# a burst cap sometimes leaves its spores hanging in the air: harmful to anything, and it burns
		level.add_zone(global_position, 1.9, 3.5, 3.0 + level.level_scale, "poison", color, "all", null)
	if level.danger and G.chance(float(def.get("haunt", 0.0))):
		FxLib.play(level, "apparition", global_position)
		var g := level.spawn_enemy(HAUNTS, level.random_open_near(global_position, 1.5), {"awake": true})
		if g:
			g.xp *= 0.5
	if level.danger and G.chance(float(def.get("rise", 0.0))):
		FxLib.play(level, "necro_rise", global_position)
		var s := level.spawn_enemy(RISES, level.random_open_near(global_position, 1.2), {"awake": true})
		if s:
			s.xp *= 0.5
	queue_free()


## A keg has been struck: a moment to get clear, shown on the ground, then it goes up. auto: lit by the hero's fire
## that lights by itself (Level.ignite), not by a blow he meant; the kegs it sets off in turn are lit the same way.
func light_fuse(by = null, quick: bool = false, auto: bool = false) -> void:
	if broken or fuse >= 0.0 or not volatile:
		return
	fuse = 0.3 if quick else FUSE
	_lit_by = by
	_auto = auto
	FxLib.play(level, "keg_fuse", global_position)
	Fx.telegraph(level.fx, global_position, "circle", fuse, Color(1.0, 0.35, 0.15), BLAST)


func _physics_process(delta: float) -> void:
	if fuse < 0.0 or broken:
		return
	fuse -= delta
	model.scale = Vector3.ONE * (1.0 + 0.06 * sin(fuse * 40.0))
	if fuse <= 0.0:
		explode()


func explode() -> void:
	if broken:
		return
	broken = true
	_unblock()
	var at := global_position
	var by = _lit_by if _lit_by != null and is_instance_valid(_lit_by) else null
	FxLib.play(level, "fire_explosion", at)
	var force := 26.0 + level.level_scale * 9.0
	for a in level.enemies + level.heroes + level.allies:
		if not is_instance_valid(a) or not a.alive:
			continue
		var d := G.flat_dist(a.global_position, at)
		if d > BLAST + a.radius:
			continue
		var k := clampf(1.25 - d / BLAST, 0.35, 1.0)
		var dealt := 0.0
		# the hero whose own fire lit it by itself takes Tune.SELF_HARM's share, is never killed by it and is not
		# set burning (as a spore cloud's blast spares heroes the burn)
		var own: bool = _auto and a == by
		if own:
			dealt = a.take_damage(a.max_hp * 0.18 * k * float(Tune.SELF_HARM["own_spark"]), by, a.global_position - at,
				{"kb": 11.0, "keg": true, "nonlethal": true})
		elif a is Hero:
			dealt = a.take_damage(a.max_hp * 0.18 * k, by, a.global_position - at, {"kb": 11.0, "keg": true})
		else:
			dealt = a.take_damage(force * k, by, a.global_position - at, {"kb": 11.0, "stagger": 0.6, "keg": true})
		# the fire follows only a blast that landed: a dodge through it, or a ward that took it all, does not burn
		if dealt > 0.0 and not own:
			a.add_status("burn", 2.5, 2.0 + level.level_scale, by)
	var ground: Zone = level.add_zone(at, 2.0, 3.0, 4.0 + level.level_scale, "burn", Color(1.0, 0.5, 0.15), "all", by)
	if _auto and by is Hero:
		ground.spares = by          # nor does the ground it leaves kill the hero whose own fire lit it
	# everything else that can break nearby breaks, and other kegs catch (a beat later, so it runs as a chain)
	for b in level.breakables.duplicate():
		if not is_instance_valid(b) or b == self or b.broken:
			continue
		if G.flat_dist(b.global_position, at) > BLAST + 0.6:
			continue
		if b.volatile:
			b.light_fuse(by, true, _auto)
		else:
			b.smash(by, b.global_position - at)
	level.ignite(at, BLAST, by, _auto)
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(level):
		level.breakables.erase(self)
