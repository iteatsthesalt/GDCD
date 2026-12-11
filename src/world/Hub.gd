class_name Hub
extends Level
## Lastlight: the town above the Root. Nothing here can hurt you. It grows as banked embers are
## spent, remembers everyone who ended below, and has exactly one road out.

const GATE_Z := 20.0
const HOLE := Vector3(0, 0, 38)
const TIER_NEED := [400, 1600, 5000]

var tier := 0
var npc: CharModel
var collapsing := false
var _body: StaticBody3D
var _beasts: Array = []
var spawn_point := Vector3(0, 0, -9.5)
var orrery_pos := Vector3(13.5, 0, -7)
var forge_pos := Vector3(-14.6, 0, -2.4)
var _forge_it: Interactable
var _forge_stand: Node3D
const ARMOURER_AT := Vector3(-0.95, 0, 0.75)              # where the Armourer stands, from the forge
const COLLECTION := ["user_samurai_armour", "user_samurai_boots", "user_katana", "user_lava_sword", "user_lava_shield"]
var armourer: CharModel
var codex: CharModel                                     # the owner's Codex, reading the names on the Memorial
var codex_it: Interactable
var armourer_wears: Array = []                           # what GearRig.wear put on her: the user's own pieces
var collection_pos := Vector3(-18.7, 0, 1.95)
var _collection: Node3D
var _collection_it: Interactable
var _collection_shown: Array = []
var _trees: Array = []
var _rustle_t := 0.0


func setup_hub() -> void:
	biome = "town"
	danger = false
	level_scale = 1
	tier = int(Save.world.get("hub_tier", 0))
	setup_environment("town")
	_night_sky()
	start_ambience()
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	make_grid(Vector2(-30, -28), Vector2i(60, 82))
	_ground()
	_bounds()
	_rampart()
	_town()
	_systems()
	_forge()
	_sinkhole()
	_tamed()


# --- ground and limits ---------------------------------------------------------------------------
## Earth in the town takes footprints; rain turns it to splashing mud and snow lies on it.
func ground_at(_pos: Vector3) -> Dictionary:
	if ambience != null and ambience.wet > 0.35:
		return {"sound": "wet", "dust": Color(0.55, 0.62, 0.7, 0.2), "splash": true, "prints": true, "print_color": Color(0.02, 0.03, 0.05, 0.55)}
	if cold:
		return {"sound": "soft", "dust": Color(0.9, 0.93, 1.0, 0.4), "prints": true, "print_color": Color(0.5, 0.56, 0.68, 0.5), "snow": true}
	return {"sound": "dirt", "dust": Color(0.5, 0.45, 0.4, 0.36), "prints": true}


func _mat(tex_id: String, uv: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := Assets.texture(tex_id)
	if t:
		m.albedo_texture = t
	var n := Assets.texture(tex_id + "_n")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv, uv, uv)
	m.roughness = 0.9
	return m


func _slab(center: Vector3, size: Vector2, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The town is the one place under an open sky. Seen from eye level it needs one: a dark dome,
## a scatter of stars, and a low ember glow to the south where the road ends. (Nothing in it
## moves, so the engine works out its reflection once.)
const SKY_SHADER := """
shader_type sky;
uniform vec3 top : source_color = vec3(0.010, 0.012, 0.035);
uniform vec3 low : source_color = vec3(0.075, 0.055, 0.120);
uniform vec3 ember : source_color = vec3(0.30, 0.13, 0.05);
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(low, top, pow(up, 0.5));
	col += ember * pow(clamp(d.z, 0.0, 1.0), 3.0) * pow(1.0 - up, 6.0) * 0.6;
	vec3 g = d * 150.0;
	float r = hash(floor(g));
	float star = step(0.994, r) * smoothstep(0.5, 0.05, length(fract(g) - 0.5));
	col += vec3(0.85, 0.9, 1.0) * star * (0.4 + 2.2 * fract(r * 91.7)) * smoothstep(0.03, 0.3, d.y);
	COLOR = col;
}
"""


func _night_sky() -> void:
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var sky := Sky.new()
	sky.sky_material = mat
	var e := env.environment
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.fog_sky_affect = 0.3           # the far ground melts into haze; the stars above it stay sharp
	e.volumetric_fog_sky_affect = 0.15


func _ground() -> void:
	# wide enough that its edge is lost in the haze from anywhere you can stand
	_slab(Vector3(0, -0.03, 12), Vector2(560, 560), _mat("tex_town_dirt", 0.3, Color(1.25, 1.2, 1.15)))
	_slab(Vector3(0, 0.0, -1), Vector2(48, 42), _mat("tex_town_cobble", 0.42, Color(0.85, 0.83, 0.8)))
	_slab(Vector3(0, 0.0, 33), Vector2(10, 26), _mat("tex_town_cobble", 0.42, Color(0.7, 0.68, 0.66)))


func _wall(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	_body.add_child(cs)
	block_rect(center, size.x * 0.5, size.z * 0.5)


func _bounds() -> void:
	_wall(Vector3(0, 3, -22.5), Vector3(52, 6, 1))
	_wall(Vector3(-24.5, 3, -1), Vector3(1, 6, 44))
	_wall(Vector3(24.5, 3, -1), Vector3(1, 6, 44))
	_wall(Vector3(-14.5, 3, GATE_Z + 0.5), Vector3(19, 6, 1))
	_wall(Vector3(14.5, 3, GATE_Z + 0.5), Vector3(19, 6, 1))
	_wall(Vector3(-5.5, 3, 33), Vector3(1, 6, 26))
	_wall(Vector3(5.5, 3, 33), Vector3(1, 6, 26))
	_wall(Vector3(0, 3, 46.5), Vector3(12, 6, 1))


## A run of rampart from `a` to `b` (the line its face stands on), looking toward `into`.
func _wall_run(id: String, a: Vector3, b: Vector3, into: Vector3) -> void:
	var run := a.distance_to(b)
	var n: int = maxi(1, int(round(run / 5.2)))
	var piece := run / n + 0.02              # a hair of overlap, so no light shows between them
	var back: Vector3 = -into * Assets.prop_size(id, piece, "x").z * 0.5
	for i in n:
		var w := Assets.prop(id, piece, "x")
		props_root.add_child(w)
		w.position = a.lerp(b, (i + 0.5) / n) + back
		w.rotation.y = atan2(into.x, into.z)


## The town's limits were always there to walk into. With the camera at eye level they have to
## be something to look at: a Meshy rampart on the lines the plaza stops at, two gate towers
## where the road leaves, and trees and rubble along the road itself.
func _rampart() -> void:
	var id := "town_wall" if Assets.has_prop("town_wall") else "kit_cata_wall"
	if Assets.has_prop(id):
		_wall_run(id, Vector3(-24, 0, -22), Vector3(24, 0, -22), Vector3(0, 0, 1))
		_wall_run(id, Vector3(-24, 0, 20), Vector3(-24, 0, -22), Vector3(1, 0, 0))
		_wall_run(id, Vector3(24, 0, -22), Vector3(24, 0, 20), Vector3(-1, 0, 0))
		_wall_run(id, Vector3(-7.7, 0, 20), Vector3(-24, 0, 20), Vector3(0, 0, -1))
		_wall_run(id, Vector3(24, 0, 20), Vector3(7.7, 0, 20), Vector3(0, 0, -1))
	if Assets.has_prop("town_gate_tower"):
		for sx in [-1.0, 1.0]:
			var tower := put("town_gate_tower", Vector3(6.45 * sx, 0, 20.7), 10.5, "h", PI)
			_lamp(tower, Color(1.0, 0.72, 0.4), 2.2, 9.0, 5.2)
			_wall(Vector3(6.45 * sx, 3, 20.7), Vector3(2.7, 6, 3.5))
	# the road south: no wall, only what grows and what has fallen
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	for sx in [-1.0, 1.0]:
		for z in [24.5, 34.5, 40.0, 45.5]:
			put("town_tree", Vector3(sx * r.randf_range(7.4, 9.2), 0, z + r.randf_range(-1.0, 1.0)), r.randf_range(6.0, 8.0), "h", r.randf() * TAU)
		for z in [22.6, 27.5, 32.0, 37.0, 42.8]:
			put("cave_rubble", Vector3(sx * r.randf_range(5.9, 6.5), 0, z + r.randf_range(-0.8, 0.8)), r.randf_range(1.5, 2.5), "w", r.randf() * TAU)
	for x in [-6.0, -2.2, 2.0, 5.8]:
		put("cave_rubble", Vector3(x, 0, 47.6 + r.randf_range(-0.4, 0.6)), r.randf_range(1.8, 2.8), "w", r.randf() * TAU)
	put("town_tree", Vector3(-3.4, 0, 50.5), 7.5, "h", 0.8)
	put("town_tree", Vector3(4.6, 0, 51.5), 6.8, "h", 2.9)


func put(id: String, pos: Vector3, target: float, axis: String = "h", rot: float = 0.0, block_r: float = 0.0) -> Node3D:
	var n := Assets.prop(id, target, axis)
	props_root.add_child(n)
	n.position = pos
	n.rotation.y = rot
	if block_r > 0.0:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = block_r
		cyl.height = 4.0
		cs.shape = cyl
		cs.position = Vector3(pos.x, 2.0, pos.z)
		_body.add_child(cs)
		block_rect(pos, block_r, block_r)
	return n


func _lamp(node: Node3D, color: Color, energy: float, light_range: float, height: float, shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.4
	Level.apply_omni_shadow(l, String(Level.shadow_plan(int(Save.settings.get("quality", 2)))["lamps"]) if shadows else "off")
	l.light_volumetric_fog_energy = 1.6
	l.position.y = height
	node.add_child(l)
	return l


# --- the town itself: grows with every tier ------------------------------------------------------
func _town() -> void:
	var warm := Color(1.0, 0.72, 0.4)
	# houses along the north edge
	var ha := put("town_house_a", Vector3(-12, 0, -19.5), 10.5, "h", 0.0)
	ambience.attach(ha, "amb_chimney", Vector3(1.2, 9.6, 0))
	_lamp(ha, warm, 1.6 + tier * 0.5, 10.0, 3.0)
	_wall(Vector3(-12, 3, -19.5), Vector3(5.5, 6, 4.5))
	var hb := put("town_house_b", Vector3(10.5, 0, -19.2), 13.0, "x", 0.0)
	ambience.attach(hb, "amb_chimney", Vector3(-2.5, 7.4, 0))
	_lamp(hb, warm, 1.6 + tier * 0.5, 11.0, 3.0)
	_wall(Vector3(10.5, 3, -19.2), Vector3(13, 6, 6))
	if tier >= 2:
		var hc := put("town_house_a", Vector3(21, 0, -6), 9.0, "h", -PI * 0.5)
		_lamp(hc, warm, 2.0, 9.0, 3.0)
		_wall(Vector3(21, 3, -6), Vector3(4.5, 6, 5))
		var hd := put("town_house_b", Vector3(-20.5, 0, 9), 11.0, "x", PI * 0.5)
		_lamp(hd, warm, 2.0, 9.0, 3.0)
		_wall(Vector3(-20.5, 3, 9), Vector3(5.5, 6, 11))
	# the lantern tower: dark until the town can afford to light it
	var tower := put("town_lantern_tower", Vector3(-20.5, 0, -15), 14.0, "h", 0.3, 1.6)
	if tier >= 3:
		_lamp(tower, Color(1.0, 0.8, 0.5), 6.0, 34.0, 11.5, true)
		var beacon := Fx.emitter(G.C_EMBER_HOT, 30, 2.4, 0.3, 0.6, 1.2, 2.6)
		beacon.position = Vector3(0, 11.5, 0)
		tower.add_child(beacon)
	# trees and clutter
	for t in [[Vector3(-21, 0, 16), 7.5, 0.4], [Vector3(21, 0, -15.5), 7.0, 2.0], [Vector3(20.5, 0, 3.5), 6.0, 4.0], [Vector3(-9, 0, 30), 7.0, 1.0], [Vector3(10, 0, 27), 6.5, 3.0]]:
		var tree := put("town_tree", t[0], t[1], "h", t[2], 0.9 if abs(t[0].x) < 24 and t[0].z < GATE_Z else 0.0)
		_lamp(tree, warm, 1.3 + tier * 0.3, 7.0, 3.2)
		_trees.append([t[0], float(t[1])])
		ambience.attach(tree, "amb_leaves", Vector3(0, float(t[1]) * 0.6, 0))
	put("town_barrels", Vector3(-3.5, 0, -19.5), 2.2, "h", 0.5, 1.2)
	put("town_barrels", Vector3(19, 0, 16.5), 2.0, "h", 2.2, 1.1)
	# street lamps: more of them burn as the town recovers
	var lamps := [Vector3(-4.2, 0, 19), Vector3(4.2, 0, 19), Vector3(-8, 0, -3), Vector3(8, 0, -3), Vector3(-8, 0, 11), Vector3(8, 0, 11), Vector3(-17, 0, 0), Vector3(17, 0, 9)]
	for i in lamps.size():
		var lamp := put("town_lamp", lamps[i], 4.2, "h", PI if lamps[i].x > 0 else 0.0, 0.3)
		if i < 2 + tier * 2:
			_lamp(lamp, warm, 3.0, 11.0, 3.6, i < 2)
			var glow := FxParts.flame(0.2, warm, false, false)
			glow.position = Vector3(0, 3.45, 0)
			lamp.add_child(glow)
			ambience.attach(lamp, "amb_moths", Vector3(0, 3.5, 0))
	if tier >= 1:
		put("town_banner", Vector3(-10.4, 0, 19.6), 5.0, "h", 0.0)
		put("town_banner", Vector3(10.4, 0, 19.6), 5.0, "h", 0.0)
	if tier >= 2:
		put("town_banner", Vector3(-3.2, 0, -14.5), 4.6, "h", 0.0)
		put("town_banner", Vector3(3.2, 0, -14.5), 4.6, "h", 0.0)
	# faint embers always drift over the plaza
	ambience.attach(self, "amb_embers", Vector3(0, 0.6, 0), {"box": Vector3(20.0, 0.3, 20.0), "n": 40.0, "life": 6.0})


func _station(prop_id: String, pos: Vector3, target: float, axis: String, rot: float, block_r: float, color: Color,
		prompt: String, cb: Callable, reach: float = 3.2, light_h: float = 2.2) -> Interactable:
	var it := Interactable.new()
	add_child(it)
	it.position = pos
	var model := Assets.prop(prop_id, target, axis)
	model.rotation.y = rot
	it.add_child(model)
	it.setup(prompt, cb, 0.0, reach)
	_lamp(it, color, 2.6, 9.0, light_h)
	var motes := Fx.emitter(color, 10, 1.8, 0.13, 0.9, 0.8, 2.2)
	motes.position.y = light_h * 0.6
	it.add_child(motes)
	add_interactable(it)
	if block_r > 0.0:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = block_r
		cyl.height = 4.0
		cs.shape = cyl
		cs.position = Vector3(pos.x, 2.0, pos.z)
		_body.add_child(cs)
		block_rect(pos, block_r, block_r)
	return it


func _systems() -> void:
	# the cocoon every incarnation climbs out of
	_station("sys_cocoon", Vector3(0, 0, -14), 4.2, "h", 0.0, 1.5, G.C_TEAL, "The Cocoon · wake another being",
		func(_h): G.main.open_beings(), 3.4, 2.6)
	# the Lamplighter
	npc = Assets.character("warden", 1.78)
	var holder := Interactable.new()
	add_child(holder)
	holder.position = Vector3(4.2, 0, -11)
	holder.add_child(npc)
	npc.rotation.y = -0.5
	npc.play("idle")
	holder.setup("Talk to the Lamplighter", func(_h): G.main.talk("The Lamplighter", lamplighter_lines()), 0.0, 2.8)
	add_interactable(holder)
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.75, 0.4)
	lantern.light_energy = 2.0
	lantern.omni_range = 6.0
	lantern.position = Vector3(0.3, 1.0, 0.3)
	holder.add_child(lantern)
	# the Orrery: the shared constellation
	_station("sys_orrery", Vector3(13.5, 0, -7), 4.4, "h", 0.0, 1.2, Color(0.75, 0.6, 1.0), "The Orrery · kindle stars with banked embers",
		func(_h): G.main.open_stars(), 3.4, 3.0)
	# the Memorial
	_station("sys_memorial_wall", Vector3(-13, 0, -11.5), 9.0, "x", 0.0, 0.0, Color(0.9, 0.8, 0.6), "The Memorial · every life that ended",
		func(_h): G.main.open_memorial(), 4.5, 2.4)
	_wall(Vector3(-13, 3, -11.8), Vector3(9, 6, 1.4))
	# Codex, a paladin unmade (the owner's own Codex, on the humanoid rig made for him on the Meshy website)
	if Assets.has_char("user_codex"):
		codex = Assets.character("user_codex", 1.86)
		codex_it = Interactable.new()
		add_child(codex_it)
		codex_it.position = Vector3(-10.2, 0, -7.6)
		codex_it.add_child(codex)
		codex.rotation.y = 0.55
		codex.play("idle")
		codex_it.setup("Talk to Codex", func(_h): G.main.talk("Codex", codex_lines()), 0.0, 2.6)
		add_interactable(codex_it)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4
		cyl.height = 4.0
		cs.shape = cyl
		cs.position = Vector3(-10.2, 2.0, -7.6)
		_body.add_child(cs)
		block_rect(Vector3(-10.2, 0, -7.6), 0.4, 0.4)
	put("sys_memorial", Vector3(-7.8, 0, -8.6), 2.8, "h", 0.3, 0.9)
	if Assets.has_prop("prop_knight_statue"):
		var statue := put("prop_knight_statue", Vector3(-18.6, 0, -7.2), 3.6, "h", 0.7, 0.7)
		_lamp(statue, Color(0.7, 0.8, 1.0), 1.2, 6.0, 3.0)
	# the Ordeal Board: mode and heat
	_station("town_board", Vector3(-12, 0, 6.5), 3.4, "h", PI * 0.5, 0.9, Color(1.0, 0.7, 0.4), "The Ordeal Board · mode and heat",
		func(_h): G.main.open_board(), 3.2, 2.6)
	# the old well: roots lead from here to every Ember Well you have kindled
	_station("town_well", Vector3(0, 0, 3), 4.0, "h", 0.0, 1.5, G.C_EMBER, "The Old Well · follow the roots down",
		func(_h): G.main.open_travel(), 3.4, 2.4)
	# apothecary (tier 1)
	if tier >= 1:
		_station("town_stall", Vector3(13, 0, 7), 5.4, "x", -PI * 0.5, 0.0, Color(0.6, 1.0, 0.7), "The Apothecary · boons for this life",
			func(_h): G.main.open_stall(), 3.6, 2.4)
		_wall(Vector3(13.4, 3, 7), Vector3(3.0, 6, 5.4))
	else:
		put("town_barrels", Vector3(13, 0, 7), 2.4, "h", 1.0, 1.2)
	# the Dive
	var arch_pos := Vector3(17.5, 0, 15)
	var dive := _station("prop_gothic_arch", arch_pos, 6.0, "h", -0.6, 0.0, Color(0.4, 0.6, 1.0), "The Dive · go down without consequence",
		func(_h): G.main.start_dive(), 3.4, 2.6)
	var disc := MeshInstance3D.new()
	disc.mesh = Fx.sector_mesh(1.7, 360.0, 36)
	disc.material_override = Fx.glow_mat(Color(0.3, 0.55, 1.0, 0.45), 1.6, false)
	disc.position = Vector3(0, 0.06, 0)
	dive.add_child(disc)


# --- the Armourer's forge ------------------------------------------------------------------------
## Where armour is mended, changed for another form and reforged: a fire, an anvil, and a stand that
## wears what the waking being's set could become next.
func _forge() -> void:
	var it := Interactable.new()
	add_child(it)
	it.position = forge_pos
	it.setup("The Armourer's Forge · mend, change and reforge armour", func(_h): G.main.open_armourer(), 0.0, 3.4)
	add_interactable(it)
	_forge_it = it
	# the fire
	var brazier := Assets.prop("cata_brazier", 1.6, "h")
	brazier.position = Vector3(-1.1, 0, -1.0)
	it.add_child(brazier)
	var fire := FxParts.flame(0.5, G.C_EMBER, 1.8, true)
	fire.position = Vector3(-1.1, 1.42, -1.0)
	it.add_child(fire)
	_lamp(it, G.C_EMBER, 2.2, 9.0, 2.3)
	var motes := Fx.emitter(G.C_EMBER_HOT, 10, 1.8, 0.13, 0.9, 0.8, 2.2)
	motes.position = Vector3(-1.1, 1.7, -1.0)
	it.add_child(motes)
	# the anvil on its stump
	it.add_child(_anvil())
	var crate := Assets.prop("prop_crate", 0.8, "h")
	crate.position = Vector3(-2.1, 0, 0.1)
	crate.rotation.y = 0.4
	it.add_child(crate)
	# the sign of the forge, on the ground in front of it
	var sig := Assets.texture("armourer_sigil")
	if sig != null:
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(3.6, 3.6)
		mark.mesh = plane
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.albedo_texture = sig
		mm.albedo_color = Color(1.0, 0.62, 0.28, 0.5)
		mark.material_override = mm
		mark.position = Vector3(1.2, 0.05, 0.3)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.add_child(mark)
	# the Armourer herself, at her anvil: the user's own Samurai, made with the Meshy Agent, on the humanoid rig
	# Meshy's website gave her (her clips were carried onto it by tools/retarget.py). She wears the user's own
	# un-rigged pieces: the lacquered armour, the greaves, the serrated blade at her hip.
	if Assets.has_char("user_samurai"):
		armourer = Assets.character("user_samurai", 1.84)         # 1.84 m to the top of her hair: about 1.66 m of her
		armourer.position = ARMOURER_AT
		armourer.rotation.y = PI * 0.5 - 0.3
		it.add_child(armourer)
		armourer.play("idle")
		armourer_wears = GearRig.wear(armourer, "user_samurai")
	# nobody walks through the fire, the anvil, the stand or the Armourer
	for spot in [[Vector3(-1.1, 0, -1.0), 0.6], [Vector3(-0.2, 0, 0.1), 0.6], [Vector3(-1.6, 0, 1.5), 0.6], [ARMOURER_AT, 0.45 if armourer != null else 0.0]]:
		if float(spot[1]) <= 0.0:
			continue
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(spot[1])
		cyl.height = 4.0
		cs.shape = cyl
		var at: Vector3 = forge_pos + (spot[0] as Vector3)
		cs.position = Vector3(at.x, 2.0, at.z)
		_body.add_child(cs)
		block_rect(at, float(spot[1]), float(spot[1]))
	forge_changed()
	_collection_row()


# --- the Armourer's collection ---------------------------------------------------------------------
## What the Armourer took from a demon below, on a rack beside her forge, and anything of hers she is not
## wearing (her armour on a stand, her greaves on a block, her blade on the rack: only if they could not be
## put on her). Every piece is one of the user's own models, made with the Meshy Agent.
func _collection_row() -> void:
	var worn := {}
	for w in armourer_wears:
		worn[String(w["asset"])] = true
	var have := 0
	for id in COLLECTION:
		if Assets.has_prop(id) and not worn.has(id):
			have += 1
	if have == 0:
		return
	var root := Node3D.new()
	root.name = "Collection"
	root.position = collection_pos
	root.rotation.y = PI * 0.5                           # it faces the plaza
	add_child(root)
	_collection = root
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.13, 0.08)
	wood.roughness = 0.9
	# the lacquered armour on its stand
	if Assets.has_prop("user_samurai_armour") and not worn.has("user_samurai_armour"):
		_timber(root, wood, Vector3(-1.05, 0.75, -0.06), Vector3(0.09, 1.5, 0.09))
		_timber(root, wood, Vector3(-1.05, 1.4, -0.06), Vector3(0.8, 0.07, 0.07))
		_timber(root, wood, Vector3(-1.05, 0.04, -0.06), Vector3(0.6, 0.08, 0.5))
		_shown(root, "user_samurai_armour", 0.95, Vector3(-1.05, 0.6, 0.02))
	# the greaves on a block
	if Assets.has_prop("user_samurai_boots") and not worn.has("user_samurai_boots"):
		_timber(root, wood, Vector3(-0.2, 0.09, 0.0), Vector3(0.7, 0.18, 0.5))
		_shown(root, "user_samurai_boots", 0.5, Vector3(-0.2, 0.18, 0.0))
	# the blades on a rack, the shield leaning against it
	_timber(root, wood, Vector3(0.42, 0.8, -0.06), Vector3(0.09, 1.6, 0.09))
	_timber(root, wood, Vector3(1.58, 0.8, -0.06), Vector3(0.09, 1.6, 0.09))
	_timber(root, wood, Vector3(1.0, 1.56, -0.06), Vector3(1.3, 0.07, 0.07))
	_timber(root, wood, Vector3(1.0, 0.04, -0.06), Vector3(1.4, 0.08, 0.4))
	if Assets.has_prop("user_katana") and not worn.has("user_katana"):
		_shown(root, "user_katana", 1.05, Vector3(0.7, 0.46, 0.04))
	if Assets.has_prop("user_knight_sword"):
		_shown(root, "user_knight_sword", 1.15, Vector3(0.7, 0.36, 0.04))
	if Assets.has_prop("user_lava_sword"):
		_shown(root, "user_lava_sword", 1.25, Vector3(1.32, 0.26, 0.04))
	if Assets.has_prop("user_lava_shield"):
		var shield := _shown(root, "user_lava_shield", 0.95, Vector3(1.0, 0.0, 0.42))
		shield.rotation.x = -0.28
	_lamp(root, Color(1.0, 0.8, 0.55), 1.8, 7.0, 2.5)
	_wall(Vector3(collection_pos.x, 3, collection_pos.z - 0.1), Vector3(1.0, 6, 3.2))
	var plaque := Interactable.new()
	add_child(plaque)
	plaque.position = collection_pos + Vector3(1.2, 0, 0)
	plaque.setup("The Armourer's Collection · look closer", func(_h): G.main.talk("The Armourer", collection_lines()), 0.0, 2.4)
	add_interactable(plaque)
	_collection_it = plaque


func _timber(parent: Node3D, mat: Material, at: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)


func _shown(parent: Node3D, id: String, height: float, at: Vector3) -> Node3D:
	var n := Assets.prop(id, height, "h")
	n.position = at
	parent.add_child(n)
	_collection_shown.append(id)
	return n


func codex_lines() -> Array:
	return [
		"I was a paladin. I can still recite every page of the Codex I swore to, and not one of them holds.",
		"I read the names on this wall each night. Everyone who climbed out of the Cocoon and went down again. Yours will be here.",
		"Below, knights the moss took still keep their oaths. One of them carries a shield with a name I almost know. Do not let it sing to you.",
	]


func collection_lines() -> Array:
	var lines := []
	if armourer_wears.is_empty():
		lines.append("The black lacquer and the greaves came over the sea with me. So did the serrated blade.")
	else:
		lines.append("The black lacquer and the greaves I wear came over the sea with me. So did the serrated blade at my hip.")
	if Assets.has_prop("user_knight_sword"):
		lines.append("The old knight's sword the roots gave back. I cleaned what would come clean and left the rest to grow.")
	lines.append("The burning sword and the shield I took from a scaled demon in the Crimson Ossuary. Its kin still carry theirs down there.")
	lines.append("None of it is yours to wear. Yours I mend, change and reforge, at the anvil.")
	return lines


func _anvil() -> Node3D:
	var root := Node3D.new()
	root.name = "Anvil"
	root.position = Vector3(-0.2, 0, 0.1)
	root.rotation.y = 0.35
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.13, 0.08)
	wood.roughness = 0.9
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.13, 0.15)
	iron.metallic = 0.85
	iron.roughness = 0.42
	var stump := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.32
	sm.bottom_radius = 0.36
	sm.height = 0.5
	stump.mesh = sm
	stump.material_override = wood
	stump.position.y = 0.25
	root.add_child(stump)
	# foot, waist, face and horn
	for part in [[Vector3(0.5, 0.12, 0.3), Vector3(0, 0.56, 0)], [Vector3(0.26, 0.2, 0.2), Vector3(0, 0.72, 0)],
			[Vector3(0.78, 0.17, 0.3), Vector3(0, 0.9, 0)]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.material_override = iron
		mi.position = part[1]
		root.add_child(mi)
	var horn := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.01
	hm.bottom_radius = 0.085
	hm.height = 0.36
	hm.radial_segments = 12
	horn.mesh = hm
	horn.material_override = iron
	horn.rotation.z = -PI * 0.5
	horn.position = Vector3(0.57, 0.9, 0)
	root.add_child(horn)
	return root


## What can first be needed after the town is built (see Level.later_ids), and the set the stand beside the anvil
## can show for each hero here: the stand is built again in the set of the hero played whenever the forge does
## something, after a swap (Tab) that is the other hero's, and a being in plate of its own (the Knight) shows a set
## on it that it does not wear (GearRig.stand_rows). The textures the stand's forms are made with are read ahead
## too (later_textures).
func later_ids() -> Array:
	var ids: Array = super()
	for h in heroes:
		if is_instance_valid(h):
			for row in GearRig.stand_rows(h.being):
				if not ids.has(String(row["asset"])):
					ids.append(String(row["asset"]))
	return ids


## The textures the stand beside the anvil can come to show for each hero here (GearRig.stand_textures), each once.
## The stand shows the next form of every piece, and the skin of a second or third form is made with textures that
## are read the first time it is needed: without this, the first reforge, or the first press after a swap (Tab),
## would read them from disk in the middle of play.
func later_textures() -> Array:
	var ids: Array = super()
	for h in heroes:
		if is_instance_valid(h):
			for id in GearRig.stand_textures(h.being):
				if not ids.has(id):
					ids.append(id)
	return ids


## The stand beside the anvil wears the next form of every piece of the waking being's set (the last
## form, once you have it). Called when the forge is built and whenever the forge has done something.
func forge_changed(what: String = "", slot: String = "") -> void:
	if _forge_it == null:
		return
	var being := "knight"
	if G.main and not G.main.life.is_empty():
		being = String(G.main.life.get("being", "knight"))
	if _forge_stand != null and is_instance_valid(_forge_stand):
		_forge_stand.queue_free()
	_forge_stand = null
	if Gear.has_set(being):
		var st := Gear.state(being)
		var forms := {}
		for s in Gear.SLOTS:
			forms[s] = mini(Gear.best(st, s) + 1, Gear.FORMS)
		_forge_stand = GearRig.stand(being, forms)
		_forge_stand.position = Vector3(-1.6, 0.0, 1.5)
		_forge_stand.rotation.y = PI * 0.5
		_forge_it.add_child(_forge_stand)
		if what != "":
			var f := Gear.form(st, slot) if slot != "" else 1
			FxLib.play(self, "gear_reforge" if what == "reforge" else "gear_mend", forge_pos + Vector3(-0.2, 1.15, 0.1),
				{"color": Gear.form_color(being, maxi(f, 1))})


func lamplighter_lines() -> Array:
	var deaths: int = int(Save.meta.get("deaths", 0))
	var bank: int = int(Save.bank.get("embers", 0))
	var lines: Array = []
	if deaths == 0 and not bool(Save.world.get("sinkhole_open", false)):
		lines.append("Out of the cocoon and still upright. Most are not, the first time.")
		lines.append("There is one road out of Lastlight. South, through the gate. Take it and you will learn why nobody else does.")
		lines.append("Whatever you find down there: embers you carry are not embers you own. Not until a well has them.")
	elif deaths == 0:
		lines.append("So the ground opened for you too. It does that. It wants things brought to it.")
		lines.append("Find an Ember Well below and bank what you carry. Banked embers come back here. Carried embers come back in something else's belly.")
	else:
		lines.append("Again. The Root rebuilds you from every self of yours that died somewhere else. It is not kindness. It is appetite.")
		lines.append("That makes %d of you in the wall behind me. I light a candle for each. I am running short of candles." % deaths)
		var lords: Array = Save.world.get("chaos_lords", [])
		if lords.size() > 0:
			var l: Dictionary = lords[lords.size() - 1]
			lines.append("%s still walks %s with %d of your embers in it. Things that feed on you remember the taste." % [
				String(l.get("name", "Something")), G.FLOORS[clampi(int(l.get("floor", 0)), 0, G.FLOORS.size() - 1)]["name"], int(l.get("embers", 0))])
		if Save.world.get("pits", []).size() > 0:
			lines.append("And one of you fell. A fall leaves a pit, and the pit keeps the body, and the body keeps what it carried. Go near and it will pull at your own.")
	if String(Save.world["weapon"].get("state", "buried")) == "lost":
		lines.append("Emberbrand left your hand when you did. It waits below, on the floor where you lost it, if it does not turn up sooner.")
	if bank > 0:
		lines.append("You have %d embers banked. The Orrery will take them. Mind that the dark notices big spenders: the next one of you wakes luckier, and to worse." % bank)
	if tier < 3:
		lines.append("The town wakes as embers are spent: %d more and another light comes on." % max(0, TIER_NEED[tier] - int(Save.bank.get("spent_total", 0))))
	else:
		lines.append("The tower burns again. I did not think I would see it.")
	return lines


# --- the one road out ----------------------------------------------------------------------------
func _sinkhole() -> void:
	if not bool(Save.world.get("sinkhole_open", false)):
		return
	_open_hole(false)


func _open_hole(fresh: bool) -> void:
	var disc := MeshInstance3D.new()
	disc.mesh = Fx.sector_mesh(5.6, 360.0, 48)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = m
	disc.position = HOLE + Vector3(0, 0.03, 0)
	add_child(disc)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 5.3
	torus.outer_radius = 5.9
	rim.mesh = torus
	rim.material_override = Fx.glow_mat(Color(0.2, 0.9, 0.95, 0.5), 1.3, false)
	rim.scale = Vector3(1, 0.1, 1)
	rim.position = HOLE + Vector3(0, 0.05, 0)
	add_child(rim)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var p := HOLE + Vector3(cos(a), 0, sin(a)) * G.rng.randf_range(5.6, 6.6)
		if abs(p.x) < 4.6:
			put("cave_rubble", p, G.rng.randf_range(1.2, 2.2), "w", a)
	var mist := Fx.emitter(Color(0.3, 0.9, 1.0), 40, 3.0, 0.4, 4.0, 2.2, 1.2)
	mist.position = HOLE + Vector3(0, -1.0, 0)
	add_child(mist)
	ambience.attach(self, "amb_updraft", HOLE + Vector3(0, -0.5, 0), {"color": Color(0.3, 0.9, 1.0), "n": 30.0, "box": Vector3(4.0, 0.2, 4.0)})
	add_light(HOLE + Vector3(0, 1.2, 0), Color(0.3, 0.9, 1.0), 3.0, 14.0)
	var it := Interactable.new()
	add_child(it)
	it.position = HOLE + Vector3(0, 0, -6.4)
	it.setup("Step off the edge", func(h): _jump(h), 0.7, 3.0)
	add_interactable(it)
	if fresh:
		Fx.burst(fx, HOLE + Vector3(0, 0.5, 0), Color(0.7, 0.65, 0.6), 120, 12.0, 1.6, 0.4, -4.0, 85.0)


func _physics_process(delta: float) -> void:
	var hero = G.player
	if hero == null or not is_instance_valid(hero) or collapsing:
		return
	# brush past a tree and it sheds a few leaves
	_rustle_t -= delta
	if _rustle_t <= 0.0 and hero.velocity.length() > 2.0:
		for t in _trees:
			if G.flat_dist(t[0], hero.global_position) < 2.6:
				_rustle_t = 1.6
				FxLib.play(self, "leaf_rustle", (t[0] as Vector3) + Vector3(0, float(t[1]) * 0.55, 0), {"quiet": true})
				Sfx.play_at("step_soft", t[0], -12.0, 0.7)
				break
	if npc and is_instance_valid(npc):
		var to: Vector3 = G.flat(hero.global_position - npc.global_position)
		if to.length() < 9.0:
			npc.rotation.y = lerp_angle(npc.rotation.y, atan2(to.x, to.z), clamp(delta * 3.0, 0.0, 1.0))
	if hero.busy():
		return
	if not bool(Save.world.get("sinkhole_open", false)):
		if hero.global_position.z > HOLE.z - 2.5:
			_collapse(hero)
	elif G.flat_dist(hero.global_position, HOLE) < 4.8:
		# nobody stands on a hole
		_jump(hero)


func _collapse(hero) -> void:
	## The opening: the road gives way. Nothing warns you the first time.
	collapsing = true
	hero.set_state(Hero.St.CINEMATIC)
	hero.model.play("idle")
	hero.velocity = Vector3.ZERO
	Sfx.play("collapse", 0.0)
	Sfx.stop_music(1.0)
	Fx.telegraph(fx, hero.global_position, "circle", 1.5, Color(0.9, 0.5, 0.3), 5.6)
	var t := create_tween()
	t.tween_method(func(v): cam.shake(v), 0.15, 0.9, 1.5)
	t.tween_callback(func():
		Save.world["sinkhole_open"] = true
		Save.mark()
		var c: Vector3 = hero.global_position
		Fx.burst(fx, c + Vector3(0, 0.4, 0), Color(0.75, 0.7, 0.65), 140, 12.0, 1.6, 0.4, -4.0, 85.0)
		var disc := MeshInstance3D.new()
		disc.mesh = Fx.sector_mesh(5.6, 360.0, 48)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0, 0, 0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		disc.material_override = m
		disc.position = Vector3(c.x, 0.03, c.z)
		add_child(disc)
		hero.model.play_from("death", 0.3, 0.7, 0.1)
		G.main.fall_to_floor(hero, 0))


func _jump(hero) -> void:
	if collapsing:
		return
	collapsing = true
	hero.set_state(Hero.St.CINEMATIC)
	Sfx.play("fall", -2.0)
	var t := create_tween()
	t.tween_property(hero, "global_position", HOLE + Vector3(0, 0, -1.5), 0.35)
	t.tween_callback(func(): G.main.fall_to_floor(hero, 0))


# --- company -------------------------------------------------------------------------------------
func _tamed() -> void:
	var list: Array = Save.data.get("tamed", [])
	var shown: int = min(list.size(), 5)
	for i in shown:
		var entry: Dictionary = list[list.size() - 1 - i]
		var p := Vector3(-17.0 + G.rng.randf_range(-3, 3), 0, 13.0 + G.rng.randf_range(-3.5, 3.5))
		var e := spawn_enemy("crab", p, {"tamed": true, "iri": bool(entry.get("iri", false)), "leader": null})
		e.display_name = String(entry.get("name", "Dragon Crab"))
		e.hostile = false
		e.set_state(Enemy.St.SLEEP)
		_beasts.append(e)
