class_name Zone
extends Node3D
## A patch of ground that does something to whoever stands in it: fire, spore clouds, ice, a
## lightning field, a hex, a pool of blood, a healing circle, a gravity well.
##
## effect: burn | poison | slow | weak | chill | shock | wet | bleed | curse | root | heal | pull
## A spore cloud that fire reaches goes up at once (see detonate): fire fields, explosions, a
## burning foe dying, the Emberbrand cutting through it.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

## how each kind looks: the standing emitter (a library effect), the mark on the floor, its glow
const LOOK := {
	"burn": {"emit": "fire_ground", "mark": "d_scorch", "glow": 0.0, "light": 1.8, "loop": "amb_fire"},
	"poison": {"emit": "", "mark": "", "glow": 0.0, "light": 0.9, "cloud": true},
	"chill": {"emit": "st_chill", "mark": "d_frost", "glow": 1.3, "light": 1.0},
	"shock": {"emit": "static_crackle", "mark": "d_scorch", "glow": 0.0, "light": 1.2},
	"wet": {"emit": "", "mark": "d_puddle", "glow": 0.0, "light": 0.0},
	"weak": {"emit": "rune_burst", "mark": "d_circle_summon", "glow": 1.8, "light": 0.9},
	"curse": {"emit": "st_curse", "mark": "d_circle_summon", "glow": 1.8, "light": 0.9},
	"bleed": {"emit": "bubbles", "mark": "d_blood", "glow": 0.0, "light": 0.6},
	"root": {"emit": "corruption", "mark": "d_roots", "glow": 1.4, "light": 0.8},
	"heal": {"emit": "st_regen", "mark": "d_circle_holy", "glow": 1.6, "light": 1.2},
	"pull": {"emit": "", "mark": "d_circle_summon", "glow": 1.6, "light": 1.0, "well": true},
}

var level: Level
var radius := 2.0
var life := 4.0             # <= 0 means permanent
var dps := 6.0
var effect := ""
var hits := "hero"          # "hero" (heroes and their allies), "enemy" or "all"
var color := Color(0.4, 1.0, 0.5)
var source
var spares: Node = null     # the hero whose own fire made it by itself (a keg's ground): it never kills him
var pull := 0.0             # metres a second toward the middle (gravity wells)
var _tick := 0.0
var _heal_n := 0
var _age := 0.0
var _disc: MeshInstance3D
var _motes: CPUParticles3D
var _light: OmniLight3D
var _mark: Decal
var _extra: Array = []
var _ending := false


func setup(lvl: Level, pos: Vector3, r: float, duration: float, damage_per_second: float, fx_effect: String,
		col: Color, who: String = "hero", src = null) -> Zone:
	level = lvl
	radius = r
	life = duration
	dps = damage_per_second
	effect = fx_effect
	color = col
	hits = who
	source = src
	position = Vector3(pos.x, 0.0, pos.z)
	if effect == "pull":
		pull = 4.5
	return self


func _ready() -> void:
	var look: Dictionary = LOOK.get(effect, {})
	if effect == "pull" and is_instance_valid(level):
		# the air rushes in as the well opens
		FxLib.play(level, "implosion", global_position + Vector3(0, 0.7, 0), {"color": color, "scale": clampf(radius / 3.6, 0.8, 1.8)})
	_disc = MeshInstance3D.new()
	_disc.mesh = Fx.sector_mesh(radius, 360.0, 36)
	_disc.material_override = Fx.glow_mat(Color(color.r, color.g, color.b, 0.1), 0.9, false)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.position.y = 0.05
	add_child(_disc)
	# the rim, so the edge of the danger reads at a glance from eye level
	_motes = Fx.emitter(color, int(clamp(radius * radius * 4.0, 8, 48)), 1.3, 0.2, 0.1, 0.9, 1.6)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = radius * 0.97
	_motes.emission_ring_inner_radius = radius * 0.9
	_motes.emission_ring_height = 0.1
	_motes.position.y = 0.15
	add_child(_motes)
	var le := float(look.get("light", 1.2))
	if le > 0.0:
		var fl := FxFlicker.new()
		fl.light_color = color
		fl.base = le
		fl.amount = 0.3 if effect == "burn" or effect == "shock" else 0.12
		fl.pulse = effect != "burn" and effect != "shock"
		fl.speed = 9.0 if not fl.pulse else 2.0
		fl.omni_range = radius * 1.8 + 1.0
		fl.shadow_enabled = false
		fl.position.y = 0.8
		add_child(fl)
		_light = fl
	var mark_tex := String(look.get("mark", ""))
	if mark_tex != "" and not level.is_pit(global_position):
		var keep := life if life > 0.0 else 100000.0
		var glow := float(look.get("glow", 0.0))
		var mc := color if glow > 0.0 else Color(1, 1, 1)
		if effect == "wet":
			mc = Color(0.04, 0.07, 0.11, 0.6)
		# a glowing mark belongs to the field and goes with it; a stain stays on the floor after it
		var holder: Node = self if glow > 0.0 else level.fx
		_mark = FxParts.mark(holder, global_position, mark_tex, radius * 2.15, mc, keep + (12.0 if glow <= 0.0 else 0.4), glow, -1.0, 0.25 if glow > 0.0 else 0.0)
	var emit_id := String(look.get("emit", ""))
	if emit_id != "" and FxLib.has(emit_id):
		var n := clampf(radius * radius * 3.0, 6.0, 40.0)
		var e := FxLib.emitter(emit_id, {"shape": "ring", "radius": radius * 0.85, "inner": 0.0, "height": 0.2, "n": n, "color": color if effect != "burn" else Color(1.0, 0.6, 0.2)})
		if e != null:
			e.position.y = 0.15
			add_child(e)
			_extra.append(e)
	if look.get("cloud", false):
		# a spore cloud: slow billows you can see through, and a few bright spores in it
		var billow := FxParts.emitter({"tex": "p_smoke1", "mode": "mix", "n": clampf(radius * radius * 2.2, 6.0, 26.0), "life": 2.6, "speed": [0.1, 0.5],
			"size": [radius * 0.5, radius * 0.9], "color": Color(color.r * 0.55, color.g * 0.6, color.b * 0.45, 0.2), "grav": 0.12, "curve": "puff", "spin": 14.0,
			"shape": "ring", "radius": radius * 0.7, "inner": 0.0, "height": 0.5})
		billow.position.y = 0.7
		add_child(billow)
		_extra.append(billow)
		var sp := FxLib.emitter("amb_spores", {"shape": "ring", "radius": radius * 0.8, "inner": 0.0, "height": 1.0, "n": clampf(radius * radius * 2.0, 6.0, 20.0), "color": color})
		if sp != null:
			sp.position.y = 0.8
			add_child(sp)
			_extra.append(sp)
	if look.get("well", false):
		var swirl := FxParts.emitter({"tex": "p_dot", "n": 30.0, "life": 0.9, "speed": [0.0, 0.2], "size": [0.08, 0.16], "color": color, "grav": 0.4, "shape": "ring",
			"radius": radius * 0.95, "inner": radius * 0.7, "height": 0.3, "swirl": radius * 5.0, "pull": radius * 3.0, "energy": 2.4, "damp": [0.0, 0.0]})
		swirl.position.y = 0.4
		add_child(swirl)
		_extra.append(swirl)
		var core := FxParts.shell(self, global_position, 0.5, 0.5, color.darkened(0.3), 0.0, 0.0, 2.0)
		core.position = Vector3(0, 0.9, 0)
		_extra.append(core)
	var loop_id := String(look.get("loop", ""))
	if loop_id != "" and radius >= 1.5:
		add_child(Sfx.loop_at(loop_id, -10.0, 11.0))
	scale = Vector3(0.05, 1, 0.05)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT)
	if is_instance_valid(level):
		level.zones.append(self)
		if effect == "burn":
			level.ignite(global_position, radius, source)


func _targets() -> Array:
	var targets: Array = []
	if hits == "hero" or hits == "all":
		targets.append_array(level.heroes)
		targets.append_array(level.allies)
	if hits == "enemy" or hits == "all":
		targets.append_array(level.enemies)
	return targets


func _physics_process(delta: float) -> void:
	if _ending or not is_instance_valid(level):
		return
	_age += delta
	if life > 0.0 and _age >= life:
		end()
		return
	if pull > 0.0:
		for a in _targets():
			if not is_instance_valid(a) or not a.alive or a.get("flying") == true or a.get("is_boss") == true:
				continue
			var to: Vector3 = G.flat(global_position - a.global_position)
			var d := to.length()
			if d < radius + 1.5 and d > 0.4:
				a.knock += to / d * pull * delta * 6.0 * clampf(1.2 - d / (radius + 1.5), 0.2, 1.0)
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	if effect == "shock":
		# a field of lightning: a bolt comes down somewhere inside it twice a second
		var ang := randf() * TAU
		var at := global_position + Vector3(cos(ang), 0, sin(ang)) * radius * sqrt(randf())
		FxLib.play(level, "static_crackle", at, {"quiet": true})
		FxLib.play(level, "chain_zap", at + Vector3(randf_range(-1, 1), 3.5, randf_range(-1, 1)), {"to": at, "quiet": true})
	var src = source if source != null and is_instance_valid(source) else null
	for a in _targets():
		if not is_instance_valid(a) or not a.alive:
			continue
		if a.get("flying") == true:
			continue
		if G.flat_dist(a.global_position, global_position) > radius + a.radius * 0.5:
			continue
		if effect == "heal":
			a.heal(dps * 0.5)
			_heal_n += 1
			if _heal_n % 3 == 1:
				FxLib.play(level, "heal_light", a.global_position, {"quiet": _heal_n > 1, "scale": 0.8})
			continue
		var spared: bool = spares != null and a == spares
		if dps > 0.0:
			var opts := {"dot": true, "zone": effect}
			if spared:
				opts["nonlethal"] = true
			a.take_damage(dps * 0.5, src, Vector3.ZERO, opts)
		if spared:
			continue          # and it does not set him burning: a burn of his own would kill him a moment later
		if effect == "poison" and a is Hero:
			(a as Hero).breathe_spores(0.16)     # spore-sickness builds while you stand in it
		match effect:
			"slow": a.apply_slow(0.6, 1.0)
			"weak": a.add_status("weak", 1.5, 0.0, src)
			"burn": a.add_status("burn", 1.5, dps * 0.3, src)
			"poison": a.add_status("poison", 2.0, dps * 0.3, src)
			"chill": a.add_status("chill", 2.5, 0.0, src)
			"shock": a.add_status("shock", 2.0, dps * 0.3, src)
			"wet": a.add_status("wet", 3.0, 0.0, src)
			"bleed": a.add_status("bleed", 2.5, dps * 0.15, src)
			"curse": a.add_status("curse", 2.0, 0.0, src)
			"root": a.add_status("root", 1.2, 0.0, src)
			"pull": a.apply_slow(0.7, 0.8)


## Fire has reached a spore cloud: it goes up. Everyone in it is caught, whoever lit it. auto: the hero's fire that
## lights by itself lit it (Level.ignite), and the hero who lit it takes Tune.SELF_HARM's share.
func detonate(by = null, auto: bool = false) -> void:
	if _ending or effect != "poison":
		return
	var at := global_position
	FxLib.play(level, "fire_explosion", at, {"scale": clampf(radius / 3.2, 0.6, 1.5)})
	var src = by if by != null and is_instance_valid(by) else null
	for a in level.enemies + level.heroes + level.allies:
		if not is_instance_valid(a) or not a.alive or a.get("flying") == true:
			continue
		if G.flat_dist(a.global_position, at) > radius + a.radius:
			continue
		if a is Hero:
			# your own spark never kills you outright: a tenth of your health, and you are thrown clear; half that
			# for the hero whose own fire lit it by itself
			var share: float = float(Tune.SELF_HARM["own_spark"]) if auto and a == src else 1.0
			a.take_damage(a.max_hp * 0.1 * share, src, a.global_position - at, {"kb": 9.0, "nonlethal": true})
		else:
			a.take_damage(maxf(dps * 4.0, 14.0), src, a.global_position - at, {"kb": 9.0, "stagger": 0.5})
			a.add_status("burn", 3.0, maxf(dps * 0.5, 2.0), src)
	end()


func end() -> void:
	if _ending:
		return
	_ending = true
	if is_instance_valid(level):
		level.zones.erase(self)
	_motes.emitting = false
	for e in _extra:
		if is_instance_valid(e) and e is CPUParticles3D:
			(e as CPUParticles3D).emitting = false
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_disc, "transparency", 1.0, 0.5)
	if _light:
		t.tween_property(_light, "base", 0.0, 0.5)
	for e in _extra:
		if is_instance_valid(e) and e is MeshInstance3D:
			t.tween_property(e, "scale", Vector3.ONE * 0.01, 0.4)
	t.chain().tween_interval(2.8)
	t.chain().tween_callback(queue_free)


func _exit_tree() -> void:
	if is_instance_valid(level):
		level.zones.erase(self)
