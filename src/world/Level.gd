class_name Level
extends Node3D
## Base for every playable space (surface town, dungeon floors, Dive). Owns the actors, the
## navigation grid, interactables, pickups, lighting and the camera.

var heroes: Array = []
var enemies: Array = []
var allies: Array = []           # tamed beasts and other AI friends
var interactables: Array = []
var pickups: Array = []
var zones: Array = []            # ground fields in force (fire, spore clouds ...)
var breakables: Array = []       # crates, urns, mushrooms, kegs
var fx: Node3D
var props_root: Node3D
var cam: CameraRig
var env: WorldEnvironment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var grid: AStarGrid2D
var grid_origin := Vector2.ZERO
var grid_size := Vector2i.ZERO
var biome := "mine"
var glow_base := 1.0             # this place's bloom strength, before the player's Bloom setting
var danger := true               # false in the town
var level_scale := 1             # enemy level for this place
var cold := false                # breath shows in the air (the town under snow)
var flames: Array = []           # where the braziers burn (they flare when the room shakes)
var ambience: Ambience           # what hangs in the air here, and the weather


func _init() -> void:
	# a menu that pauses the game stops the place under it, with everything in it (foes, shots, statuses, hazards,
	# the heroes, the camera, its clocks). Main, its parent, runs always (its menus, the HUD and the fades must),
	# and a child left to inherit would run on too
	process_mode = Node.PROCESS_MODE_PAUSABLE
	fx = Node3D.new()
	fx.name = "Fx"
	add_child(fx)
	props_root = Node3D.new()
	props_root.name = "Props"
	add_child(props_root)
	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)


# --- environment ---------------------------------------------------------------------------------
const PALETTES := {
	"town": {"ambient": Color(0.46, 0.42, 0.56), "ambient_e": 0.8, "fog": Color(0.1, 0.08, 0.14), "fog_d": 0.008,
		"sun": Color(0.62, 0.68, 1.0), "sun_e": 0.6, "bg": Color(0.02, 0.02, 0.05), "glow": 0.9},
	"mine": {"ambient": Color(0.36, 0.43, 0.48), "ambient_e": 0.42, "fog": Color(0.03, 0.08, 0.1), "fog_d": 0.011,
		"sun": Color(0.6, 0.8, 0.9), "sun_e": 0.28, "bg": Color(0.0, 0.01, 0.015), "glow": 1.0},
	"cata": {"ambient": Color(0.5, 0.38, 0.35), "ambient_e": 0.42, "fog": Color(0.1, 0.03, 0.03), "fog_d": 0.011,
		"sun": Color(1.0, 0.7, 0.58), "sun_e": 0.28, "bg": Color(0.015, 0.0, 0.0), "glow": 1.0},
	"root": {"ambient": Color(0.44, 0.38, 0.52), "ambient_e": 0.45, "fog": Color(0.07, 0.03, 0.11), "fog_d": 0.011,
		"sun": Color(0.82, 0.66, 1.0), "sun_e": 0.28, "bg": Color(0.01, 0.0, 0.02), "glow": 1.1},
}


## Whether the light shafts in the fog are drawn (High graphics only).
## "--no-volumetric-fog" after "--" forces them off.
static func volumetric_fog_ok() -> bool:
	return not ("--no-volumetric-fog" in OS.get_cmdline_user_args())


## Godot 4.6 changed how volumetric fog is laid over the picture: the light scattered by the fog
## used to be scaled down by how thick the fog was, and now it is added in full. In fog as thin
## as this that is several times brighter (about ten times close to a lamp, three times across a
## room), which would wash these dark floors out. So from 4.6 on the fog scatters this much less.
static func fog_scatter() -> float:
	var v: Dictionary = Engine.get_version_info()
	if int(v.get("major", 4)) == 4 and int(v.get("minor", 0)) < 6:
		return 1.0
	return 0.18


## The Bloom slider in Settings (1.0 = as designed). Godot composites bloom differently from 4.6
## on (before tone mapping instead of after), so the same numbers can read a little softer
## there: the slider is the one control for it.
static func bloom_setting() -> float:
	return clampf(float(Save.settings.get("bloom", 1.0)), 0.0, 2.0)


## Applies the Bloom setting to this place; Settings calls it while the slider moves.
func apply_bloom() -> void:
	if env and env.environment:
		env.environment.glow_intensity = glow_base * bloom_setting()


## What casts shadows at each graphics setting (0 Low, 1 Medium, 2 High). The one place that decides it:
## the sun below, the lamps of add_light and Hub._lamp, and the hero's lantern all read it.
##   sun_passes  0: the sun casts no shadow. 2 or 4: in how many passes its shadow is drawn.
##   sun_reach   how far from the camera the sun's shadow is drawn, in metres.
##   lantern     the hero's lantern: "off", "dual" (two half-spheres) or "cube" (six sides).
##   lamps       lamps that ask for a shadow: "off", "dual" or "cube".
## Shadows redraw every model they touch, so they were four fifths of all triangles in a frame. Until
## 29 November 2026 High was {4, 60.0, "cube", "cube"} and Medium {4, 60.0, "off", "off"}. Measured in one
## view of the Crimson Ossuary at High: 24.6 million triangles a frame then, 12.7 million with the plan below.
static func shadow_plan(quality: int) -> Dictionary:
	match clampi(quality, 0, 2):
		0:
			return {"sun_passes": 0, "sun_reach": 30.0, "lantern": "off", "lamps": "off"}
		1:
			return {"sun_passes": 2, "sun_reach": 30.0, "lantern": "off", "lamps": "off"}
	return {"sun_passes": 2, "sun_reach": 30.0, "lantern": "dual", "lamps": "dual"}


## Give a lamp or lantern the kind of shadow a plan names: "off", "dual" or "cube".
static func apply_omni_shadow(light: OmniLight3D, kind: String) -> void:
	light.shadow_enabled = kind != "off"
	light.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if kind == "cube" else OmniLight3D.SHADOW_DUAL_PARABOLOID


func setup_environment(palette_name: String) -> void:
	var p: Dictionary = PALETTES.get(palette_name, PALETTES["mine"])
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = p["bg"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = p["ambient"]
	e.ambient_light_energy = p["ambient_e"]
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	# bloom: every emissive particle, trail and telegraph in the game leans on this
	e.glow_enabled = true
	glow_base = p["glow"]
	e.glow_intensity = glow_base * bloom_setting()
	e.glow_strength = 0.9
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 1.0)
	e.set_glow_level(3, 0.9)
	e.set_glow_level(4, 0.5)
	e.fog_enabled = true
	e.fog_light_color = p["fog"]
	e.fog_density = p["fog_d"]
	e.fog_sky_affect = 1.0
	var q: int = int(Save.settings.get("quality", 2))
	if q >= 1:
		e.ssao_enabled = true
		e.ssao_radius = 1.2
		e.ssao_intensity = 2.2
	if q >= 2 and volumetric_fog_ok():
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = p["fog_d"] * 0.9
		e.volumetric_fog_albedo = (p["fog"] as Color).lightened(0.5) * fog_scatter()
		e.volumetric_fog_length = 46.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.0
	env = WorldEnvironment.new()
	env.environment = e
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.light_color = p["sun"]
	sun.light_energy = p["sun_e"]
	sun.rotation_degrees = Vector3(-62, 28, 0)
	var plan: Dictionary = shadow_plan(q)
	sun.shadow_enabled = int(plan["sun_passes"]) > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if int(plan["sun_passes"]) >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = float(plan["sun_reach"])
	sun.shadow_blur = 1.5
	add_child(sun)
	# The sun only reaches walls that face it. Seen from above that never mattered; from eye level
	# the walls that face away are half the picture, so a second, softer light comes from the
	# other side. It casts no shadows.
	fill = DirectionalLight3D.new()
	fill.light_color = (p["sun"] as Color).lerp(p["ambient"], 0.4)
	fill.light_energy = float(p["sun_e"]) * 0.95
	fill.rotation_degrees = Vector3(-35, 208, 0)
	fill.shadow_enabled = false
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)


func add_light(pos: Vector3, color: Color, energy: float = 2.0, light_range: float = 8.0, shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.4
	apply_omni_shadow(l, String(shadow_plan(int(Save.settings.get("quality", 2)))["lamps"]) if shadows else "off")
	l.light_volumetric_fog_energy = 1.4
	add_child(l)
	l.position = pos
	return l


# --- navigation grid -----------------------------------------------------------------------------
func make_grid(origin: Vector2, size: Vector2i) -> void:
	grid_origin = origin
	grid_size = size
	grid = AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2(1, 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()


func to_cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x - grid_origin.x)), int(floor(p.z - grid_origin.y)))


func to_world(c: Vector2i) -> Vector3:
	return Vector3(grid_origin.x + c.x + 0.5, 0.0, grid_origin.y + c.y + 0.5)


func in_grid(c: Vector2i) -> bool:
	return grid != null and c.x >= 0 and c.y >= 0 and c.x < grid_size.x and c.y < grid_size.y


func block_cell(c: Vector2i, solid: bool = true) -> void:
	if in_grid(c):
		grid.set_point_solid(c, solid)


func block_rect(center: Vector3, half_x: float, half_z: float) -> void:
	var a := to_cell(center - Vector3(half_x, 0, half_z))
	var b := to_cell(center + Vector3(half_x, 0, half_z))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			block_cell(Vector2i(x, y))


func is_blocked(p: Vector3) -> bool:
	if grid == null:
		return false
	var c := to_cell(p)
	return not in_grid(c) or grid.is_point_solid(c)


func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if grid == null:
		out.append(to)
		return out
	var a := to_cell(from)
	var b := to_cell(to)
	if not in_grid(a) or not in_grid(b):
		out.append(to)
		return out
	if grid.is_point_solid(b):
		b = _nearest_open(b)
	if grid.is_point_solid(a):
		a = _nearest_open(a)
	var cells := grid.get_id_path(a, b)
	for i in range(1, cells.size()):
		out.append(to_world(cells[i]))
	if out.is_empty():
		# Already as close as the grid can take us. Finish on the goal itself, unless it hangs
		# over a pit (something flying, someone mid-dodge): then hold at the edge.
		out.append(to_world(b) if is_pit(to) else to)
	return out


func _nearest_open(c: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if in_grid(n) and not grid.is_point_solid(n):
					return n
	return c


func has_los(a: Vector3, b: Vector3) -> bool:
	if grid == null:
		return true
	var d := G.flat(b - a)
	var steps := int(ceil(d.length() / 0.5))
	for i in range(1, steps):
		if is_blocked(a + d * (float(i) / steps)):
			return false
	return true


func random_open_near(center: Vector3, radius: float, tries: int = 20) -> Vector3:
	for i in tries:
		var a := G.rng.randf() * TAU
		var p := center + Vector3(cos(a), 0, sin(a)) * G.rng.randf_range(radius * 0.3, radius)
		if not is_blocked(p):
			return p
	return center


# --- actors --------------------------------------------------------------------------------------
func targets_for(team: String) -> Array:
	## Everything a member of `team` may hit.
	if team == "enemy":
		var out: Array = []
		out.append_array(heroes)
		out.append_array(allies)
		return out
	return enemies


func nearest(list: Array, pos: Vector3, max_dist: float = 999.0):
	var best = null
	var best_d := max_dist
	for a in list:
		if not is_instance_valid(a) or not a.alive:
			continue
		var d := G.flat_dist(a.global_position, pos)
		if d < best_d:
			best_d = d
			best = a
	return best


func in_radius(list: Array, pos: Vector3, r: float) -> Array:
	var out: Array = []
	for a in list:
		if is_instance_valid(a) and a.alive and G.flat_dist(a.global_position, pos) <= r + a.radius:
			out.append(a)
	return out


## Targets inside a melee arc in front of `origin`.
func in_arc(list: Array, origin: Vector3, dir: Vector3, reach: float, angle_deg: float) -> Array:
	var out: Array = []
	var d := G.flat(dir).normalized()
	var cos_half := cos(deg_to_rad(angle_deg * 0.5))
	for a in list:
		if not is_instance_valid(a) or not a.alive:
			continue
		var to: Vector3 = G.flat(a.global_position - origin)
		var dist := to.length()
		if dist > reach + a.radius:
			continue
		if dist < 0.6 or to.normalized().dot(d) >= cos_half:
			out.append(a)
	return out


func add_interactable(i: Node) -> void:
	interactables.append(i)


func remove_interactable(i: Node) -> void:
	interactables.erase(i)


func nearest_interactable(pos: Vector3):
	var best = null
	var best_d := 999.0
	for i in interactables:
		if not is_instance_valid(i) or not i.enabled:
			continue
		var d := G.flat_dist(i.global_position, pos)
		if d <= i.reach and d < best_d:
			best_d = d
			best = i
	return best


func drop_embers(pos: Vector3, amount: int) -> void:
	if amount <= 0:
		return
	var pieces: int = clamp(int(ceil(amount / 12.0)), 1, 9)
	var left := amount
	for i in pieces:
		var share: int = int(ceil(float(left) / (pieces - i)))
		left -= share
		var e := Pickup.new()
		e.setup("ember", share)
		add_child(e)
		var a := G.rng.randf() * TAU
		e.global_position = pos + Vector3(0, 0.4, 0)
		e.launch(Vector3(cos(a), 0, sin(a)) * G.rng.randf_range(1.0, 3.2))
		pickups.append(e)


# --- combat plumbing -----------------------------------------------------------------------------
var tokens_max := 1              # how many melee attackers may commit at once ("one lead lunge")
var _tokens: Array = []


func take_token(e) -> bool:
	_tokens = _tokens.filter(func(t): return is_instance_valid(t) and t.alive)
	if _tokens.has(e):
		return true
	if _tokens.size() < tokens_max:
		_tokens.append(e)
		return true
	return false


func release_token(e) -> void:
	_tokens.erase(e)


func is_pit(_p: Vector3) -> bool:
	return false


func add_zone(pos: Vector3, radius: float, life: float, dps: float, effect: String, color: Color,
		who: String = "hero", source = null) -> Zone:
	var z := Zone.new()
	z.setup(self, pos, radius, life, dps, effect, color, who, source)
	add_child(z)
	return z


## What hangs in the air here (and the room's sound). Call once the place is built.
func start_ambience() -> void:
	if ambience != null:
		return
	ambience = Ambience.new()
	add_child(ambience)
	ambience.setup(self)


## What is underfoot at a place: the sound of a step on it ("stone", "dirt", "soft", "wet"), the
## colour of the dust it kicks up, and whether it takes footprints or splashes.
func ground_at(pos: Vector3) -> Dictionary:
	for z in zones:
		if is_instance_valid(z) and z.effect == "wet" and G.flat_dist(z.global_position, pos) < z.radius:
			return {"sound": "wet", "dust": Color(0.55, 0.62, 0.7, 0.2), "splash": true}
	match biome:
		"root":
			return {"sound": "soft", "dust": Color(0.45, 0.4, 0.52, 0.34), "prints": true, "print_color": Color(0.03, 0.02, 0.05, 0.6)}
		"cata":
			return {"sound": "stone", "dust": Color(0.62, 0.58, 0.52, 0.38)}
	return {"sound": "stone", "dust": Color(0.5, 0.53, 0.6, 0.36)}


## Fire at a place: any spore cloud it touches goes up (see Zone.detonate), and kegs catch. auto: the hero's fire
## that lights by itself (the Emberbrand's hit, the Cinderstorm), which spares the hero who lit it (Tune.SELF_HARM).
func ignite(pos: Vector3, radius: float, by = null, auto: bool = false) -> int:
	var n := 0
	for z in zones.duplicate():
		if is_instance_valid(z) and z.effect == "poison" and G.flat_dist(z.global_position, pos) < z.radius + radius:
			z.detonate(by, auto)
			n += 1
	for b in breakables.duplicate():
		if is_instance_valid(b) and b.volatile and not b.broken and G.flat_dist(b.global_position, pos) < radius + 0.6:
			b.light_fuse(by, false, auto)
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive and G.flat_dist(e.global_position, pos) < radius + e.radius:
			e.scorched(by)           # a Deathless thing lying there does not get up from fire
	return n


## Hurt whatever breakable things stand in a circle (crates, urns, kegs). Returns how many were hit.
func hit_breakables(pos: Vector3, radius: float, dmg: float, by = null, dir: Vector3 = Vector3.ZERO, arc_deg: float = 360.0) -> int:
	var n := 0
	for b in breakables.duplicate():
		if not is_instance_valid(b) or b.broken:
			continue
		var rel: Vector3 = G.flat(b.global_position - pos)
		if rel.length() > radius + b.radius:
			continue
		if arc_deg < 359.0 and rel.length() > 0.6 and dir.length_squared() > 0.001:
			if rad_to_deg(G.flat(dir).normalized().angle_to(rel.normalized())) > arc_deg * 0.5 + 12.0:
				continue
		b.hit(dmg, by, rel)
		n += 1
	return n


## Every model that can first be needed after this place is built, by id. Main reads them all while the
## loading screen still hides the place (Main.read_later), because a model first needed in the middle of play
## is read from disk then and there, and the game stands still while it is:
##   the whole armour of each hero here (a piece broken now can be mended here; the town adds what its forge's
##   stand can show, Hub.later_ids); and, where there is danger,
##   what falls to the ground, the models effects are made of, what the foes here can bring into a fight and
##   what the breakables here can loose, with what that can bring in turn.
## What the place is built with is not in the list: that was read when it was built. Textures that can first be
## needed later are listed apart (later_textures).
func later_ids() -> Array:
	var ids: Array = []
	for h in heroes:
		if is_instance_valid(h):
			for row in GearRig.fits(h.being):
				ids.append(String(row["asset"]))
	if danger:
		ids.append_array(Pickup.MODELS.values())
		for id in Assets.props:
			if String(id).begins_with("fx_"):
				ids.append(String(id))
		var kinds: Array = []
		for e in enemies + allies:
			if is_instance_valid(e):
				kinds.append_array(Enemy.brings(e.type_id))
		for b in breakables:
			if is_instance_valid(b):
				kinds.append_array(Breakable.looses(b.kind))
		for k in with_brought(kinds):
			ids.append_array(Enemy.model_ids(String(k)))
	var out: Array = []
	for id in ids:
		if not out.has(id):
			out.append(id)
	return out


## Every texture that can first be needed after this place is built, by id: read with the models of later_ids
## behind the loading screen (Main.read_later), for the same reason. A place of its own has none; the town has what
## its forge's stand can show (Hub.later_textures).
func later_textures() -> Array:
	return []


## These kinds of foe and every kind each of them can bring in turn (Enemy.brings), each once: a kind loosed by
## a breakable comes out in the middle of play, and what it can call or split into comes out with it.
static func with_brought(kinds: Array) -> Array:
	var out: Array = []
	for k in kinds:
		var more: Array = [String(k)]
		more.append_array(Enemy.brings(String(k)))
		for c in more:
			if not out.has(c):
				out.append(c)
	return out


func spawn_enemy(type_id: String, pos: Vector3, opts: Dictionary = {}) -> Enemy:
	var e := Enemy.new()
	add_child(e)
	e.global_position = Vector3(pos.x, 0.0, pos.z)
	e.setup(type_id, self, opts)
	if e.team == "hero":
		allies.append(e)
	else:
		enemies.append(e)
	return e


func living_heroes() -> Array:
	return heroes.filter(func(h): return is_instance_valid(h) and h.alive)


func chaos() -> float:
	## Chaos carried by the current life: more and meaner things in the dark.
	if G.main and G.main.life.size() > 0:
		return float(G.main.life.get("chaos", 0.0))
	return 0.0


func on_hero_death(_hero, _killer, _opts: Dictionary) -> void:
	pass


func on_enemy_death(_enemy, _killer) -> void:
	pass


func hero_fell(_hero, _pit_pos: Vector3) -> void:
	pass
