class_name Pickup
extends Node3D
## Things on the ground that fly to the hero: ember tokens (carried, unbanked), flasks, XP motes.

const MODELS := {"ember": "item_ember_token", "flask": "item_flask"}    # the model each kind is shown as (see Level.later_ids)

var kind := "ember"
var amount := 1
var _vel := Vector3.ZERO
var _age := 0.0
var _visual: Node3D
var _light: OmniLight3D
var collected := false


func setup(k: String, n: int) -> void:
	kind = k
	amount = n


func _ready() -> void:
	match kind:
		"ember":
			var s: float = clamp(0.28 + amount * 0.012, 0.28, 0.6)
			if Assets.has_prop(MODELS["ember"]):
				_visual = Assets.prop(MODELS["ember"], s, "max")
			else:
				_visual = _orb(G.C_EMBER, s * 0.5)
			_glow(G.C_EMBER, 1.2, 2.6)
		"flask":
			_visual = Assets.prop(MODELS["flask"], 0.55, "h") if Assets.has_prop(MODELS["flask"]) else _orb(Color(1.0, 0.8, 0.3), 0.22)
			_glow(Color(1.0, 0.8, 0.4), 1.0, 2.4)
		_:
			_visual = _orb(G.C_TEAL, 0.16)
			_glow(G.C_TEAL, 0.8, 2.0)
	add_child(_visual)
	var motes := Fx.emitter(G.C_EMBER_HOT if kind != "xp" else G.C_TEAL, 5, 0.8, 0.09, 0.12, 0.6)
	add_child(motes)


func _orb(color: Color, r: float) -> Node3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = Fx.glow_mat(color, 3.0, false)
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


func _glow(color: Color, energy: float, light_range: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = light_range
	_light.shadow_enabled = false
	_light.position.y = 0.3
	add_child(_light)


func launch(v: Vector3) -> void:
	_vel = v + Vector3(0, 4.0, 0)


func _physics_process(delta: float) -> void:
	if collected:
		return
	_age += delta
	if _visual:
		_visual.rotation.y += delta * 2.4
		_visual.position.y = 0.12 + sin(_age * 3.0) * 0.06
	# toss arc, then rest
	if _vel.length_squared() > 0.01 or global_position.y > 0.05:
		_vel.y -= 14.0 * delta
		global_position += _vel * delta
		if global_position.y <= 0.0:
			global_position.y = 0.0
			_vel = Vector3.ZERO
	var hero = G.player
	if hero == null or not is_instance_valid(hero) or not hero.alive or _age < 0.45:
		return
	var to: Vector3 = hero.global_position - global_position
	var d := G.flat(to).length()
	var magnet: float = hero.pickup_radius if "pickup_radius" in hero else 3.5
	if d < magnet:
		var pull: float = lerp(16.0, 5.0, clamp(d / magnet, 0.0, 1.0))
		global_position += G.flat(to).normalized() * pull * delta
	if d < 0.9:
		collected = true
		hero.collect(self)
		queue_free()
