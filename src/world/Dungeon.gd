class_name Dungeon
extends Level
## One floor of the persistent world (or one depth of a Dive). The layout comes from the world
## seed, so every life walks the same halls; what changes is who died there, what they lost,
## and what has been feeding on it since.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

const SLOT_W := 7
const SLOT_H := 6
const VOID := 0
const FLOOR := 1
const PIT := 2
const TALL := 4.4                # top of the built wall: the Meshy wall kit stands against it
const CRAG := 10.5               # the rock goes on up above that and is lost in the dark

const ENCOUNTERS := {
	"mine": [
		["goblin", "goblin", "goblin", "slinger"],
		["slime", "slime", "bat", "bat"],
		["bat", "bat", "bat", "bat", "slinger"],
		["goblin", "goblin", "sporepod", "sporepod"],
		["slime", "slime", "slime", "sporepod"],
		["golem_emerald", "goblin", "goblin"],
		["golem_topaz", "slinger", "slinger"],
		["gloomtaken", "goblin", "goblin", "slinger"],
		["mosscap", "mosscap", "goblin", "slinger"],
		["slime_behemoth", "mosscap", "mosscap"],
		["gearblade", "goblin", "goblin"],
	],
	"cata": [
		["skeleton", "skeleton", "skeleton", "archer"],
		["cultist", "skeleton", "skeleton"],
		["skull", "skull", "skull"],
		["skeleton", "skeleton", "archer", "archer", "bat", "bat"],
		["crimsontaken", "archer", "archer"],
		["golem_obsidian", "skeleton", "skeleton"],
		["golem_amethyst", "cultist"],
		["demon_lava", "skull", "skull"],
		["drixelax", "imp", "imp"],
		["imp", "imp", "imp", "skull"],
		["cultist", "cultist", "skull", "skull"],
		["wraith_archer", "wraith_archer", "skeleton"],
		["flame_warden", "skeleton", "skeleton"],
		["claude_knight", "skull", "skull"],
		["gearblade", "wraith_archer"],
	],
	"root": [
		["beastfolk", "sporepod", "sporepod"],
		["gloomtaken", "crimsontaken"],
		["cultist", "cultist", "gloomtaken"],
		["golem_sapphire", "slime", "slime"],
		["golem_frost", "skull", "skull"],
		["beastfolk", "beastfolk", "bat", "bat"],
		["crimsontaken", "gloomtaken", "archer", "slinger"],
		["sporepod", "sporepod", "sporepod", "skull", "skull"],
		["barkhulk", "sporepod", "sporepod"],
		["drixelax", "drixelax", "crimsontaken"],
		["mossbound", "mossbound", "mosscap"],
		["abbot", "myc_warden", "myc_warden"],
		["valkyrie", "sporepod", "sporepod"],
		["sillaex", "myc_warden", "mosscap"],
	],
}
const BIOME_LIGHT := {"mine": Color(0.25, 0.9, 0.95), "cata": Color(1.0, 0.5, 0.25), "root": Color(0.8, 0.45, 1.0)}
# the Meshy ground / wall textures are very dark (coal, dried blood): lift them so play stays readable
const FLOOR_TINT := {"mine": 2.0, "cata": 1.7, "root": 1.5}
const WALL_TINT := {"mine": 2.2, "cata": 2.2, "root": 1.4}
const KIT_TINT := {"mine": 1.7, "cata": 1.5, "root": 1.3}      # the wall kit: half the picture at eye level, and dark as made
const WELL_FLOORS := [1, 2, 3, 4]

var floor_index := 0
var info: Dictionary = {}
var dive := false
var depth := 0
var rng := RandomNumberGenerator.new()
var W := 0
var H := 0
var cells := PackedByteArray()
var room_of := PackedInt32Array()
var rooms: Array = []
var start_room := 0
var exit_room := 0
var well_room := -1
var hero_room := -2
var boss: Enemy
var boss_id := ""
var exit_it: Interactable
var title := ""
var discovered: Dictionary = {}
var _body: StaticBody3D
var _taken: Array = []          # [pos, radius] of things already placed
var _gates: Array = []
var _facade_depth := 0.0
var _shell_low: SurfaceTool      # while the walls are being built: the built wall,
var _shell_high: SurfaceTool     # the rock above it,
var _occ_v := PackedVector3Array()   # and what hides the rooms behind them
var _occ_i := PackedInt32Array()
var _kit_lit := false
var _links: Dictionary = {}
var _spawn_done := false
## The visit's tally, for the play log's floor_exit line (see PlayLog.gd): what the party did here from the moment
## the place was built until it is left. Hero, Save and Main add to it; close_visit writes it once.
var tally: Dictionary = {}
var _visit_closed := false


# --- setup ---------------------------------------------------------------------------------------
func setup_floor(index: int) -> void:
	_open_tally()
	floor_index = index
	info = G.FLOORS[index]
	biome = info["biome"]
	title = info["name"]
	boss_id = info["boss"]
	level_scale = int(info["level"]) + int(Save.world.get("cycle", 0)) * 4
	rng.seed = int(Save.world["seed"]) + index * 7919 + int(Save.world.get("cycle", 0)) * 104729
	tokens_max = 2 if Save.mode() == G.Mode.CHAOS else 1
	_build(info["rooms"])


func setup_dive(dive_depth: int, hero_level: int) -> void:
	_open_tally()
	dive = true
	depth = dive_depth
	biome = ["mine", "cata", "root"][(dive_depth - 1) % 3]
	title = "The Dive · Depth %d" % dive_depth
	boss_id = ""
	floor_index = -1
	info = {"name": title, "biome": biome, "rooms": Vector2i(3, 2), "boss": "", "level": 1}
	level_scale = max(1, int(round(hero_level * 0.8)) + dive_depth - 1)
	rng.randomize()
	tokens_max = 1
	_build(Vector2i(3, 2))


## A new visit: nothing counted yet, the life's level as it comes in.
func _open_tally() -> void:
	tally = {"game_s": 0.0, "level_in": _life_level(), "kills": 0, "kills_by": {}, "elites": 0, "dealt": 0.0,
		"taken": 0.0, "healed": 0.0, "flasks": 0, "embers_gained": 0, "embers_banked": 0, "embers_lost": 0,
		"gear_broke": [], "lords_met": 0}
	_visit_closed = false


## The level of the life being played (the lead's), or 0 with none.
func _life_level() -> int:
	if G.main != null and G.main.life.size() > 0:
		return int(G.main.life.get("level", 1))
	return 0


## The visit ends: the play log gets its floor_exit line, once. why is exit (a deeper floor or Dive depth), town,
## title, death, fell or dive_end. A second call (the death, then the town or the title it leads to) does nothing.
func close_visit(why: String) -> void:
	if _visit_closed or tally.is_empty():
		return
	_visit_closed = true
	var line := {"floor": floor_index, "why": why,
		"game_s": int(round(float(tally["game_s"]))),
		"level_in": int(tally["level_in"]),
		"level_out": _life_level(),
		"kills": int(tally["kills"]),
		"kills_by": tally["kills_by"],
		"elites": int(tally["elites"]),
		"dealt": int(round(float(tally["dealt"]))),
		"taken": int(round(float(tally["taken"]))),
		"healed": int(round(float(tally["healed"]))),
		"flasks": int(tally["flasks"]),
		"embers_gained": int(tally["embers_gained"]),
		"embers_banked": int(tally["embers_banked"]),
		"embers_lost": int(tally["embers_lost"]),
		"gear_broke": tally["gear_broke"],
		"lords_met": int(tally["lords_met"])}
	if dive:
		# a depth of the Dive: what its embers come to is known only when the Dive ends (Main.settle_dive)
		line["depth"] = depth
		G.main.dive_visits.append(line)
		return
	PlayLog.event("floor_exit", line)


func _build(grid_rooms: Vector2i) -> void:
	danger = true
	setup_environment(biome)
	_generate(grid_rooms)
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	make_grid(Vector2.ZERO, Vector2i(W * 4, H * 4))
	grid.fill_solid_region(Rect2i(0, 0, W * 4, H * 4), true)
	for cy in H:
		for cx in W:
			var c := cell(cx, cy)
			if c == FLOOR:
				grid.fill_solid_region(Rect2i(cx * 4, cy * 4, 4, 4), false)
	_build_floor()
	_build_shell()
	_build_pits()
	_decorate()
	start_ambience()
	_fixtures()
	_spawn_all()
	_world_memory()


# --- layout --------------------------------------------------------------------------------------
func cell(cx: int, cy: int) -> int:
	if cx < 0 or cy < 0 or cx >= W or cy >= H:
		return VOID
	return cells[cy * W + cx]


func open(cx: int, cy: int) -> bool:
	return cell(cx, cy) != VOID


func _put(cx: int, cy: int, v: int, room: int = -1) -> void:
	if cx < 0 or cy < 0 or cx >= W or cy >= H:
		return
	if cells[cy * W + cx] == VOID or v == PIT:
		cells[cy * W + cx] = v
		if room >= 0 or room_of[cy * W + cx] < 0:
			room_of[cy * W + cx] = room


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / 4.0)), int(floor(p.z / 4.0)))


func room_at(p: Vector3) -> int:
	var c := cell_of(p)
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return -1
	return room_of[c.y * W + c.x]


func is_pit(p: Vector3) -> bool:
	var c := cell_of(p)
	return cell(c.x, c.y) == PIT


func is_blocked(p: Vector3) -> bool:
	# pits stop feet, not arrows or eyes
	if is_pit(p):
		return false
	return super.is_blocked(p)


func random_open_near(center: Vector3, radius: float, tries: int = 24) -> Vector3:
	for i in tries:
		var a := G.rng.randf() * TAU
		var p := center + Vector3(cos(a), 0, sin(a)) * G.rng.randf_range(radius * 0.3, radius)
		if not super.is_blocked(p) and not is_pit(p):
			return p
	return center


func _generate(gr: Vector2i) -> void:
	var cols := gr.x
	var rows := gr.y
	W = cols * SLOT_W + 2
	H = rows * SLOT_H + 2
	cells.resize(W * H)
	cells.fill(VOID)
	room_of.resize(W * H)
	room_of.fill(-1)
	rooms.clear()
	var start_slot := Vector2i(rng.randi_range(0, cols - 1), 0)
	var exit_slot := start_slot
	var far := -1
	for sy in rows:
		for sx in cols:
			var d: int = abs(sx - start_slot.x) + abs(sy - start_slot.y)
			if d > far or (d == far and rng.randf() < 0.5):
				far = d
				exit_slot = Vector2i(sx, sy)
	for sy in rows:
		for sx in cols:
			var id := rooms.size()
			var slot := Vector2i(sx, sy)
			var w := rng.randi_range(4, 5)
			var h := rng.randi_range(3, 4)
			if slot == exit_slot and boss_id != "":
				w = 6
				h = 5
			var ox := 1 + sx * SLOT_W
			var oy := 1 + sy * SLOT_H
			var x0 := ox + rng.randi_range(1, SLOT_W - w)
			var y0 := oy + rng.randi_range(1, SLOT_H - h)
			var r := {"id": id, "slot": slot, "rect": Rect2i(x0, y0, w, h), "kind": "normal", "links": [], "dist": 0,
				"awake": false, "enemies": [], "center": Vector3((x0 + w * 0.5) * 4.0, 0, (y0 + h * 0.5) * 4.0)}
			rooms.append(r)
			for y in range(y0, y0 + h):
				for x in range(x0, x0 + w):
					_put(x, y, FLOOR, id)
			if slot == start_slot:
				start_room = id
			if slot == exit_slot:
				exit_room = id
	# spanning tree (random DFS) plus a few loops
	var visited := {start_room: true}
	var stack := [start_room]
	var edges: Array = []
	while stack.size() > 0:
		var cur: int = stack[stack.size() - 1]
		var s: Vector2i = rooms[cur]["slot"]
		var options: Array = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = s + d
			if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows:
				continue
			var nid: int = n.y * cols + n.x
			if not visited.has(nid):
				options.append(nid)
		if options.is_empty():
			stack.pop_back()
			continue
		var pick: int = options[rng.randi_range(0, options.size() - 1)]
		visited[pick] = true
		edges.append([cur, pick])
		stack.append(pick)
	for sy in rows:
		for sx in cols:
			var a: int = sy * cols + sx
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var n: Vector2i = Vector2i(sx, sy) + d
				if n.x >= cols or n.y >= rows:
					continue
				var b: int = n.y * cols + n.x
				var has := false
				for e in edges:
					if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
						has = true
				# never give the exit a second door: bosses fight in a sealed room
				if not has and rng.randf() < 0.28 and a != exit_room and b != exit_room:
					edges.append([a, b])
	for e in edges:
		_connect(e[0], e[1])
		rooms[e[0]]["links"].append(e[1])
		rooms[e[1]]["links"].append(e[0])
	# distances from the start
	var queue := [start_room]
	var seen := {start_room: 0}
	while queue.size() > 0:
		var cur: int = queue.pop_front()
		for n in rooms[cur]["links"]:
			if not seen.has(n):
				seen[n] = int(seen[cur]) + 1
				queue.append(n)
	for r in rooms:
		r["dist"] = int(seen.get(r["id"], 1))
	rooms[start_room]["kind"] = "start"
	rooms[exit_room]["kind"] = "boss" if boss_id != "" else "exit"
	# roles for the dead ends
	var dead: Array = []
	for r in rooms:
		if r["links"].size() == 1 and r["id"] != start_room and r["id"] != exit_room:
			dead.append(r["id"])
	dead.sort_custom(func(a, b): return int(rooms[a]["dist"]) > int(rooms[b]["dist"]))
	var wants_well: bool = dive or WELL_FLOORS.has(floor_index)
	if wants_well:
		if dead.size() > 0:
			well_room = dead.pop_front()
		else:
			var best := -1
			for r in rooms:
				if r["kind"] == "normal" and (best == -1 or int(r["dist"]) > int(rooms[best]["dist"])):
					best = r["id"]
			well_room = best
		if well_room >= 0:
			rooms[well_room]["kind"] = "well"
	for id in dead:
		rooms[id]["kind"] = "chest"
	var normals: Array = []
	for r in rooms:
		if r["kind"] == "normal":
			normals.append(r["id"])
	if normals.size() > 2 and (floor_index >= 1 or dive):
		var den: int = normals[rng.randi_range(0, normals.size() - 1)]
		rooms[den]["kind"] = "den"
		normals.erase(den)
	# pits: holes into the dark in the middle of a couple of rooms
	var pit_rooms := 1 if floor_index <= 0 else 2
	for i in pit_rooms:
		if normals.is_empty():
			break
		var rid: int = normals[rng.randi_range(0, normals.size() - 1)]
		normals.erase(rid)
		var rect: Rect2i = rooms[rid]["rect"]
		if rect.size.x < 5 or rect.size.y < 3:
			continue
		var px := rect.position.x + rng.randi_range(1, rect.size.x - 3)
		var py := rect.position.y + rng.randi_range(1, rect.size.y - 2)
		_put(px, py, PIT, rid)
		if rng.randf() < 0.6:
			_put(px + 1, py, PIT, rid)
		rooms[rid]["pit"] = true


func _connect(a: int, b: int) -> void:
	var ra: Rect2i = rooms[a]["rect"]
	var rb: Rect2i = rooms[b]["rect"]
	var sa: Vector2i = rooms[a]["slot"]
	var sb: Vector2i = rooms[b]["slot"]
	if sa.y == sb.y:
		if sa.x > sb.x:
			var t := ra
			ra = rb
			rb = t
			sb = sa
		var row_a := rng.randi_range(ra.position.y, ra.end.y - 1)
		var row_b := rng.randi_range(rb.position.y, rb.end.y - 1)
		var x_mid := 1 + sb.x * SLOT_W
		for x in range(ra.end.x, x_mid + 1):
			_put(x, row_a, FLOOR)
		for y in range(min(row_a, row_b), max(row_a, row_b) + 1):
			_put(x_mid, y, FLOOR)
		for x in range(x_mid, rb.position.x):
			_put(x, row_b, FLOOR)
	else:
		if sa.y > sb.y:
			var t2 := ra
			ra = rb
			rb = t2
			sb = sa
		var col_a := rng.randi_range(ra.position.x, ra.end.x - 1)
		var col_b := rng.randi_range(rb.position.x, rb.end.x - 1)
		var y_mid := 1 + sb.y * SLOT_H
		for y in range(ra.end.y, y_mid + 1):
			_put(col_a, y, FLOOR)
		for x in range(min(col_a, col_b), max(col_a, col_b) + 1):
			_put(x, y_mid, FLOOR)
		for y in range(y_mid, rb.position.y):
			_put(col_b, y, FLOOR)


# --- geometry ------------------------------------------------------------------------------------
func _tri_mat(tex_id: String, uv: float = 0.25, tint: Color = Color.WHITE, rough: float = 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := Assets.texture(tex_id)
	if t:
		m.albedo_texture = t
	var n := Assets.texture(tex_id + "_n")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
		m.normal_scale = 1.1
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv, uv, uv)
	m.roughness = rough
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	for v in [[a, ca], [b, cb], [c, cc], [a, ca], [c, cc], [d, cd]]:
		st.set_normal(n)
		st.set_color(v[1])
		st.add_vertex(v[0])


func _build_floor() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := RandomNumberGenerator.new()
	shade.seed = rng.seed + 5
	var kit := "kit_%s_wall" % biome
	var skirt: float = Assets.prop_size(kit, 4.02, "x").z if Assets.has_prop(kit) else 0.0
	for cy in H:
		for cx in W:
			if cell(cx, cy) != FLOOR:
				continue
			var x := cx * 4.0
			var z := cy * 4.0
			var k := shade.randf_range(0.82, 1.0)
			var col := Color(k, k, k)
			_quad(st, Vector3(x, 0, z), Vector3(x + 4, 0, z), Vector3(x + 4, 0, z + 4), Vector3(x, 0, z + 4), Vector3.UP, col, col, col, col)
			# The wall kit is not a flat slab: between its posts the face sits well back. The floor
			# runs on under the kit, or there would be a strip of nothing at the foot of every wall.
			# (The two directions lie at slightly different depths so that where they cross in a
			# corner they never share a plane.)
			if skirt > 0.0:
				var ya := -0.012
				var yb := -0.024
				if not open(cx, cy - 1):
					_quad(st, Vector3(x - skirt, ya, z - skirt), Vector3(x + 4 + skirt, ya, z - skirt), Vector3(x + 4 + skirt, ya, z), Vector3(x - skirt, ya, z), Vector3.UP, col, col, col, col)
				if not open(cx, cy + 1):
					_quad(st, Vector3(x - skirt, ya, z + 4), Vector3(x + 4 + skirt, ya, z + 4), Vector3(x + 4 + skirt, ya, z + 4 + skirt), Vector3(x - skirt, ya, z + 4 + skirt), Vector3.UP, col, col, col, col)
				if not open(cx - 1, cy):
					_quad(st, Vector3(x - skirt, yb, z), Vector3(x, yb, z), Vector3(x, yb, z + 4), Vector3(x - skirt, yb, z + 4), Vector3.UP, col, col, col, col)
				if not open(cx + 1, cy):
					_quad(st, Vector3(x + 4, yb, z), Vector3(x + 4 + skirt, yb, z), Vector3(x + 4 + skirt, yb, z + 4), Vector3(x + 4, yb, z + 4), Vector3.UP, col, col, col, col)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var ft: float = FLOOR_TINT[biome]
	mi.material_override = _tri_mat("tex_%s_floor" % biome, 0.25, Color(ft, ft, ft))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _block_h(cx: int, cy: int) -> float:
	if cell(cx, cy) != VOID:
		return 0.0
	# Every wall stands full height: the camera is down in the rooms, not above them.
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if open(cx + dx, cy + dy):
				return TALL
	return -1.0


## The footprint of one wall block: its cell, cut back wherever a wall-kit piece stands in front.
func _block_rect(cx: int, cy: int) -> Rect2:
	var inset := maxf(_facade_depth - 0.06, 0.0)
	var x0 := cx * 4.0
	var x1 := x0 + 4.0
	var z0 := cy * 4.0
	var z1 := z0 + 4.0
	if open(cx - 1, cy):
		x0 += inset
	if open(cx + 1, cy):
		x1 -= inset
	if open(cx, cy - 1):
		z0 += inset
	if open(cx, cy + 1):
		z1 -= inset
	return Rect2(x0, z0, x1 - x0, z1 - z0)


## One upright piece of wall between two points on the ground. It goes into three things at once:
## the built wall (up to TALL, throws shadows), the rock above it (up to CRAG, fading into the
## dark, throws none, so the floor is lit as it always was) and the occluder that stops the
## renderer drawing rooms hidden behind it.
func _wall_face(a: Vector2, b: Vector2, n: Vector3) -> void:
	if a.distance_to(b) < 0.005:
		return
	var foot := Color(0.7, 0.7, 0.72)
	var lit := Color(1, 1, 1)
	var dim := Color(0.6, 0.6, 0.64)
	var gone := Color(0.0, 0.0, 0.0)
	_quad(_shell_low, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, TALL, b.y), Vector3(a.x, TALL, a.y), n, foot, foot, lit, lit)
	_quad(_shell_high, Vector3(a.x, TALL, a.y), Vector3(b.x, TALL, b.y), Vector3(b.x, CRAG, b.y), Vector3(a.x, CRAG, a.y), n, dim, dim, gone, gone)
	var k := _occ_v.size()
	_occ_v.append_array(PackedVector3Array([Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, CRAG, b.y), Vector3(a.x, CRAG, a.y)]))
	_occ_i.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))


## The side of block (cx, cy) that looks toward `d`.
func _shell_side(cx: int, cy: int, d: Vector2i, r: Rect2) -> void:
	var n := Vector3(d.x, 0, d.y)
	var a: Vector2
	var b: Vector2
	if d.y != 0:
		var z := r.end.y if d.y > 0 else r.position.y
		a = Vector2(r.position.x, z)
		b = Vector2(r.end.x, z)
	else:
		var x := r.end.x if d.x > 0 else r.position.x
		a = Vector2(x, r.position.y)
		b = Vector2(x, r.end.y)
	if open(cx + d.x, cy + d.y):
		_wall_face(a, b, n)
		return
	if _block_h(cx + d.x, cy + d.y) <= 0.0:
		return                       # the outer dark: nobody ever stands there to see it
	# Another block. Only the slivers its own cut-back footprint leaves showing are needed
	# (they close the corners behind the ends of the wall-kit pieces).
	var o := _block_rect(cx + d.x, cy + d.y)
	if d.y != 0:
		if o.position.x > a.x + 0.005:
			_wall_face(a, Vector2(minf(o.position.x, b.x), a.y), n)
		if o.end.x < b.x - 0.005:
			_wall_face(Vector2(maxf(o.end.x, a.x), a.y), b, n)
	else:
		if o.position.y > a.y + 0.005:
			_wall_face(a, Vector2(a.x, minf(o.position.y, b.y)), n)
		if o.end.y < b.y - 0.005:
			_wall_face(Vector2(a.x, maxf(o.end.y, a.y)), b, n)


func _build_shell() -> void:
	var facade := "kit_%s_wall" % biome
	var has_facade := Assets.has_prop(facade)
	_facade_depth = Assets.prop_size(facade, 4.02, "x").z if has_facade else 0.0
	_shell_low = SurfaceTool.new()
	_shell_low.begin(Mesh.PRIMITIVE_TRIANGLES)
	_shell_high = SurfaceTool.new()
	_shell_high.begin(Mesh.PRIMITIVE_TRIANGLES)
	_occ_v = PackedVector3Array()
	_occ_i = PackedInt32Array()
	var cap := Color(0.2, 0.2, 0.22)
	for cy in range(-1, H + 1):
		for cx in range(-1, W + 1):
			if _block_h(cx, cy) <= 0.0:
				continue
			var r := _block_rect(cx, cy)
			# a lid at the top of the built wall, so each block throws a solid block's shadow
			_quad(_shell_low, Vector3(r.position.x, TALL, r.position.y), Vector3(r.end.x, TALL, r.position.y), Vector3(r.end.x, TALL, r.end.y),
				Vector3(r.position.x, TALL, r.end.y), Vector3.UP, cap, cap, cap, cap)
			for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				_shell_side(cx, cy, d, r)
			# collision for anything that touches walkable ground (tall enough to stop the camera too)
			if open(cx + 1, cy) or open(cx - 1, cy) or open(cx, cy + 1) or open(cx, cy - 1) or open(cx + 1, cy + 1) or open(cx - 1, cy - 1) or open(cx + 1, cy - 1) or open(cx - 1, cy + 1):
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(4, 12, 4)
				cs.shape = box
				cs.position = Vector3(cx * 4.0 + 2, 6, cy * 4.0 + 2)
				_body.add_child(cs)
	var wt: float = WALL_TINT[biome]
	var mat := _tri_mat("tex_%s_wall" % biome, 0.25, Color(wt, wt, wt))
	var mi := MeshInstance3D.new()
	mi.mesh = _shell_low.commit()
	mi.material_override = mat
	add_child(mi)
	var up := MeshInstance3D.new()
	up.mesh = _shell_high.commit()
	up.material_override = mat
	up.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(up)
	_shell_low = null
	_shell_high = null
	# Rooms on the far side of a wall are not drawn at all (the wall kit is dense geometry, and a
	# camera at head height can have a whole floor of it inside its field of view).
	if _occ_i.size() > 0 and not ("--no-occlusion" in OS.get_cmdline_user_args()):
		var shape := ArrayOccluder3D.new()
		shape.set_arrays(_occ_v, _occ_i)
		var occ := OccluderInstance3D.new()
		occ.occluder = shape
		add_child(occ)
	# The Meshy wall kit is the face of every wall, whichever way it looks. Each piece is 4.02 m
	# long, so neighbours overlap by a hair; the pieces across the grain sit 2 cm proud so that
	# where two meet at an outside corner their faces never lie in the same plane.
	if has_facade:
		var half := _facade_depth * 0.5
		for cy in H:
			for cx in W:
				if not open(cx, cy):
					continue
				var mx := cx * 4.0 + 2.0
				var mz := cy * 4.0 + 2.0
				if not open(cx, cy - 1):
					_facade_piece(facade, Vector3(mx, 0.0, cy * 4.0 - half), 0.0)
				if not open(cx, cy + 1):
					_facade_piece(facade, Vector3(mx, 0.0, cy * 4.0 + 4.0 + half), PI)
				if not open(cx - 1, cy):
					_facade_piece(facade, Vector3(cx * 4.0 - half + 0.02, 0.0, mz), PI * 0.5)
				if not open(cx + 1, cy):
					_facade_piece(facade, Vector3(cx * 4.0 + 4.0 + half - 0.02, 0.0, mz), -PI * 0.5)


func _facade_piece(id: String, pos: Vector3, turn: float) -> void:
	var piece := Assets.prop(id, 4.02, "x")
	props_root.add_child(piece)
	piece.position = pos
	piece.rotation.y = turn
	if not _kit_lit:
		# every piece shares one material: lift it once (to a set level, so doing it again on
		# the next floor changes nothing)
		_kit_lit = true
		var k: float = KIT_TINT[biome]
		for mi in piece.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for s in (mesh.get_surface_count() if mesh != null else 0):
				var mat := mesh.surface_get_material(s) as BaseMaterial3D
				if mat != null:
					mat.albedo_color = Color(k, k, k)


func _build_pits() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var top := Color(0.55, 0.55, 0.58)
	var deep := Color(0.0, 0.0, 0.0)
	var glow_col: Color = BIOME_LIGHT[biome]
	for cy in H:
		for cx in W:
			if cell(cx, cy) != PIT:
				continue
			any = true
			var x0 := cx * 4.0
			var x1 := x0 + 4.0
			var z0 := cy * 4.0
			var z1 := z0 + 4.0
			for s in [[Vector2i(0, -1), Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, 1)],
					[Vector2i(0, 1), Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3(0, 0, -1)],
					[Vector2i(-1, 0), Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(1, 0, 0)],
					[Vector2i(1, 0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(-1, 0, 0)]]:
				var d: Vector2i = s[0]
				if cell(cx + d.x, cy + d.y) == PIT:
					continue
				var a: Vector3 = s[1]
				var b: Vector3 = s[2]
				_quad(st, Vector3(a.x, -12, a.z), Vector3(b.x, -12, b.z), b, a, s[3], deep, deep, top, top)
			# pathing treats the hole as solid; feet find out otherwise
			grid.fill_solid_region(Rect2i(cx * 4, cy * 4, 4, 4), true)
			var glow := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(4, 4)
			glow.mesh = pm
			glow.material_override = Fx.glow_mat(Color(glow_col.r, glow_col.g, glow_col.b, 0.5), 0.9, false)
			glow.position = Vector3(x0 + 2, -11.5, z0 + 2)
			add_child(glow)
			# the breath of the pit: sparks lifting out of the dark
			var mist := FxLib.emitter("amb_updraft", {"color": glow_col})
			if mist != null:
				mist.position = Vector3(x0 + 2, -1.2, z0 + 2)
				add_child(mist)
			add_light(Vector3(x0 + 2, -1.5, z0 + 2), glow_col, 1.6, 7.0)
	if any:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var wt: float = WALL_TINT[biome]
		mi.material_override = _tri_mat("tex_%s_wall" % biome, 0.25, Color(wt, wt, wt))
		add_child(mi)


# --- placing things ------------------------------------------------------------------------------
func _free(pos: Vector3, r: float) -> bool:
	if super.is_blocked(pos) or is_pit(pos):
		return false
	for t in _taken:
		if G.flat_dist(t[0], pos) < float(t[1]) + r:
			return false
	return true


func _take(pos: Vector3, r: float) -> void:
	_taken.append([pos, r])


func _room_spot(rid: int, margin: float, r: float, tries: int = 30):
	var rect: Rect2i = rooms[rid]["rect"]
	for i in tries:
		var p := Vector3(G.rng.randf_range(rect.position.x * 4.0 + margin, rect.end.x * 4.0 - margin), 0,
			G.rng.randf_range(rect.position.y * 4.0 + margin, rect.end.y * 4.0 - margin))
		if _free(p, r):
			return p
	return null


func _wall_spot(rid: int, r: float, tries: int = 30):
	## A spot hugging one of the room's walls (decor belongs at the edges; the middle is for fighting).
	var rect: Rect2i = rooms[rid]["rect"]
	for i in tries:
		var side := rng.randi_range(0, 3)
		var p: Vector3
		# `r` is the prop's collision radius: it sits flush against the wall so that nothing
		# can squeeze (and wedge) between the two
		var d: float = max(r - 0.12, 0.3)
		if side == 0:
			p = Vector3(rng.randf_range(rect.position.x * 4.0 + 2.0, rect.end.x * 4.0 - 2.0), 0, rect.position.y * 4.0 + d)
			var c := cell_of(p)
			if open(c.x, c.y - 1) or open(cell_of(p + Vector3(r + 1.0, 0, 0)).x, c.y - 1) or open(cell_of(p - Vector3(r + 1.0, 0, 0)).x, c.y - 1):
				continue
		elif side == 1:
			p = Vector3(rect.position.x * 4.0 + d, 0, rng.randf_range(rect.position.y * 4.0 + 2.0, rect.end.y * 4.0 - 2.0))
			var c2 := cell_of(p)
			if open(c2.x - 1, c2.y) or open(c2.x - 1, cell_of(p + Vector3(0, 0, r + 1.0)).y) or open(c2.x - 1, cell_of(p - Vector3(0, 0, r + 1.0)).y):
				continue
		elif side == 3:
			# the south wall too: with the camera down in the room it is as much in view as the others
			p = Vector3(rng.randf_range(rect.position.x * 4.0 + 2.0, rect.end.x * 4.0 - 2.0), 0, rect.end.y * 4.0 - d)
			var c4 := cell_of(p)
			if open(c4.x, c4.y + 1) or open(cell_of(p + Vector3(r + 1.0, 0, 0)).x, c4.y + 1) or open(cell_of(p - Vector3(r + 1.0, 0, 0)).x, c4.y + 1):
				continue
		else:
			p = Vector3(rect.end.x * 4.0 - d, 0, rng.randf_range(rect.position.y * 4.0 + 2.0, rect.end.y * 4.0 - 2.0))
			var c3 := cell_of(p)
			if open(c3.x + 1, c3.y) or open(c3.x + 1, cell_of(p + Vector3(0, 0, r + 1.0)).y) or open(c3.x + 1, cell_of(p - Vector3(0, 0, r + 1.0)).y):
				continue
		if _free(p, r + 0.5):
			return p
	return null


func place(id: String, pos: Vector3, target: float, axis: String = "h", rot: float = 0.0, block_r: float = 0.0) -> Node3D:
	var n := Assets.prop(id, target, axis)
	props_root.add_child(n)
	n.position = pos
	n.rotation.y = rot
	if block_r > 0.0:
		_block(pos, block_r)
	return n


## Something that can be smashed (see Breakable): a crate, a keg, an urn, glowing fungus, a bone pile.
func breakable(kind: String, pos: Vector3, turn: float = 0.0) -> Breakable:
	var b := Breakable.new().setup(self, kind, pos, turn)
	props_root.add_child(b)
	return b


## A few of them together against a wall: a stack of crates with a keg among them, a row of urns.
func _stack(rid: int, kinds: Array, r: float) -> void:
	var p = _wall_spot(rid, r)
	if p == null:
		return
	breakable(String(kinds[0]), p, rng.randf() * TAU)
	_take(p, r + 0.5)
	for i in range(1, kinds.size()):
		var a := rng.randf() * TAU
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.0, 1.5)
		if _free(q, 0.55) and not is_pit(q):
			breakable(String(kinds[i]), q, rng.randf() * TAU)
			_take(q, 0.9)


func _block(pos: Vector3, r: float) -> void:
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 4.0
	cs.shape = cyl
	cs.position = Vector3(pos.x, 2.0, pos.z)
	_body.add_child(cs)
	var ir := int(ceil(r))
	var c := to_cell(pos)
	for dy in range(-ir, ir + 1):
		for dx in range(-ir, ir + 1):
			var cc := c + Vector2i(dx, dy)
			if G.flat_dist(to_world(cc), pos) <= r + 0.2:
				block_cell(cc)


func _decorate() -> void:
	var light_col: Color = BIOME_LIGHT[biome]
	for r in rooms:
		var rid: int = r["id"]
		var rect: Rect2i = r["rect"]
		var area := rect.size.x * rect.size.y
		# one soft fill light per room so nothing reads as a black hole
		add_light(r["center"] + Vector3(0, 6.0, 0), light_col.lerp(Color(1, 1, 1), 0.55), 0.45, max(rect.size.x, rect.size.y) * 3.4)
		var n_decor := 3 + int(area / 5.0)
		for i in n_decor:
			match biome:
				"mine":
					_decor_mine(rid)
				"cata":
					_decor_cata(rid)
				_:
					_decor_root(rid)
	# pillars against the long side walls
	var pillar := "kit_%s_pillar" % biome
	if Assets.has_prop(pillar):
		for r in rooms:
			var rect: Rect2i = r["rect"]
			for side in [0, 1]:
				if rng.randf() < 0.3:
					continue
				var cx := rect.position.x - 1 if side == 0 else rect.end.x
				for cy in range(rect.position.y, rect.end.y, 2):
					if open(cx, cy):
						continue
					var x := rect.position.x * 4.0 + 0.3 if side == 0 else rect.end.x * 4.0 - 0.3
					var p := Vector3(x, 0, cy * 4.0 + 2.0)
					if biome == "cata":
						place(pillar, p + Vector3(0.25 if side == 0 else -0.25, 0, 0), 4.0, "h", 0.0)
					else:
						place(pillar, p, 4.3, "h", PI * 0.5 if side == 0 else -PI * 0.5)


func _lit(node: Node3D, color: Color, energy: float, light_range: float, height: float, motes: bool = true) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.5
	l.shadow_enabled = false
	l.position.y = height
	node.add_child(l)
	if motes:
		var m := Fx.emitter(color, 6, 1.8, 0.1, 0.5, 0.5, 1.6)
		m.position.y = height * 0.8
		node.add_child(m)


func _decor_mine(rid: int) -> void:
	var roll := rng.randf()
	if roll < 0.22:
		var p = _wall_spot(rid, 0.8)
		if p != null:
			var n := place("cave_crystals", p, rng.randf_range(1.8, 2.8), "h", rng.randf() * TAU, 0.8)
			_lit(n, Color(0.3, 0.6, 1.0), 2.0, 7.0, 1.6)
			_take(p, 1.3)
	elif roll < 0.45:
		var p = _wall_spot(rid, 0.6)
		if p != null:
			if rng.randf() < 0.5:
				breakable("shroom_teal", p, rng.randf() * TAU)
			else:
				var n := place("cave_mushrooms_teal", p, rng.randf_range(1.2, 2.1), "h", rng.randf() * TAU, 0.6)
				_lit(n, Color(0.2, 0.95, 0.85), 1.6, 6.0, 1.2)
			_take(p, 1.1)
	elif roll < 0.63:
		var p = _wall_spot(rid, 0.8)
		if p != null:
			if rng.randf() < 0.5:
				breakable("stalagmite", p, rng.randf() * TAU)
			else:
				place("cave_stalagmites", p, rng.randf_range(2.0, 3.2), "h", rng.randf() * TAU, 0.8)
			_take(p, 1.2)
	elif roll < 0.8:
		var p = _room_spot(rid, 2.0, 1.2)
		if p != null:
			if rng.randf() < 0.3:
				breakable("keg", p, rng.randf() * TAU)     # a keg out in the open: lure something next to it
			else:
				breakable("rubble", p, rng.randf() * TAU)
			_take(p, 1.0)
	elif roll < 0.87:
		var p = _wall_spot(rid, 1.1)
		if p != null:
			place("prop_mine_cart", p, 2.3, "w", rng.randf() * TAU, 1.1)
			_take(p, 1.6)
	else:
		_stack(rid, [["crate", "crate", "keg"], ["crate", "keg"], ["crate", "crate"], ["keg", "keg"]][rng.randi_range(0, 3)], 0.7)


func _decor_cata(rid: int) -> void:
	var roll := rng.randf()
	if roll < 0.24:
		var p = _wall_spot(rid, 0.6)
		if p != null:
			var n := place("cata_brazier", p, 2.2, "h", rng.randf() * TAU, 0.6)
			_lit(n, Color(1.0, 0.55, 0.25), 1.7, 8.0, 2.2, false)
			var flame := FxParts.flame(0.55, Color(1.0, 0.6, 0.2), false, true)
			flame.position.y = 2.05
			n.add_child(flame)
			n.add_child(Sfx.loop_at("amb_fire", -15.0, 9.0))
			flames.append(p + Vector3(0, 2.05, 0))
			_take(p, 1.2)
	elif roll < 0.46:
		var p = _room_spot(rid, 1.6, 1.2)
		if p != null:
			if rng.randf() < 0.55:
				breakable("bones", p, rng.randf() * TAU)
			else:
				place("cata_bones", p, rng.randf_range(1.3, 2.3), "w", rng.randf() * TAU)
			_take(p, 1.0)
	elif roll < 0.62:
		var p = _wall_spot(rid, 1.2)
		if p != null:
			place("cata_sarcophagus", p, 2.6, "x", [0.0, PI * 0.5][rng.randi_range(0, 1)], 1.2)
			_take(p, 1.8)
	elif roll < 0.78:
		var p = _wall_spot(rid, 0.6)
		if p != null:
			breakable("shroom_crimson", p, rng.randf() * TAU)
			_take(p, 1.1)
	elif roll < 0.9:
		var p = _room_spot(rid, 3.0, 1.0)
		if p != null:
			place("kit_cata_pillar", p, 4.0, "h", 0.0, 0.55)
			_take(p, 1.3)
	else:
		_stack(rid, [["urn", "urn", "urn"], ["urn", "urn"], ["urn", "crate"]][rng.randi_range(0, 2)], 0.5)


func _decor_root(rid: int) -> void:
	var roll := rng.randf()
	if roll < 0.24:
		var p = _wall_spot(rid, 0.9)
		if p != null:
			var n := place("root_tendrils", p, rng.randf_range(2.6, 3.8), "h", rng.randf() * TAU, 0.9)
			_lit(n, Color(0.7, 0.4, 1.0), 1.5, 6.5, 1.8)
			_take(p, 1.5)
	elif roll < 0.42:
		var p = _wall_spot(rid, 0.5)
		if p != null:
			var n := place("root_censer", p, 2.3, "h", rng.randf() * TAU, 0.5)
			_lit(n, Color(0.85, 0.5, 1.0), 2.2, 7.5, 1.9)
			_take(p, 1.1)
	elif roll < 0.6:
		var p = _wall_spot(rid, 0.6)
		if p != null:
			breakable(["shroom_teal", "shroom_crimson"][rng.randi_range(0, 1)], p, rng.randf() * TAU)
			_take(p, 1.1)
	elif roll < 0.76:
		var p = _wall_spot(rid, 0.8)
		if p != null:
			var n := place("cave_crystals", p, rng.randf_range(1.8, 2.8), "h", rng.randf() * TAU, 0.8)
			_lit(n, Color(0.4, 0.55, 1.0), 1.8, 6.5, 1.6)
			_take(p, 1.3)
	elif roll < 0.86 and Assets.has_prop("prop_mandala"):
		# the network dreams on its walls
		var rect: Rect2i = rooms[rid]["rect"]
		var cx := rng.randi_range(rect.position.x, rect.end.x - 1)
		if not open(cx, rect.position.y - 1):
			var n := place("prop_mandala", Vector3(cx * 4.0 + 2.0, 1.1, rect.position.y * 4.0 + 0.12), 3.4, "x")
			_lit(n, Color(0.8, 0.5, 1.0), 1.4, 5.0, 1.2, false)
	else:
		var p = _room_spot(rid, 2.0, 1.2)
		if p != null:
			place("cave_rubble", p, rng.randf_range(1.6, 2.4), "w", rng.randf() * TAU)
			_take(p, 1.0)


# --- fixtures: entry, exit, wells, chests, traps -------------------------------------------------
func entry_point() -> Vector3:
	return rooms[start_room]["center"]


func _fixtures() -> void:
	var light_col: Color = BIOME_LIGHT[biome]
	# where you land
	var sp: Vector3 = entry_point()
	_take(sp, 3.0)
	var shaft := SpotLight3D.new()
	shaft.light_color = Color(0.75, 0.82, 1.0)
	shaft.light_energy = 5.0
	shaft.spot_range = 22.0
	shaft.spot_angle = 22.0
	shaft.light_volumetric_fog_energy = 3.0
	shaft.shadow_enabled = false
	shaft.position = sp + Vector3(0, 16, 0)
	shaft.rotation_degrees = Vector3(-90, 0, 0)
	add_child(shaft)
	for i in 4:
		var rp := sp + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		if G.flat_dist(rp, sp) > 1.6 and _free(rp, 0.8):
			place("cave_rubble", rp, rng.randf_range(1.2, 2.2), "w", rng.randf() * TAU)
	if dive:
		var leave := _fixture("sys_rootway", sp + Vector3(0, 0, -3.5), 2.6, "w", Color(1.0, 0.8, 0.5), "Leave the Dive (keep what you earned)", 0.8,
			func(_h): G.main.end_dive(false))
		leave.reach = 2.6
	# the way down
	var exit_r: Dictionary = rooms[exit_room]
	var ep: Vector3 = exit_r["center"]
	var erect: Rect2i = exit_r["rect"]
	ep.z = erect.position.y * 4.0 + 3.0
	_take(ep, 3.2)
	var next_name := "the surface"
	if dive:
		next_name = "Depth %d" % (depth + 1)
	elif floor_index + 1 < G.FLOORS.size():
		next_name = G.FLOORS[floor_index + 1]["name"]
	var prompt := "Descend to %s" % next_name
	if not dive and floor_index == G.FLOORS.size() - 1:
		prompt = "Let the Root carry you home"
	exit_it = _fixture("sys_rootway", ep, 3.6, "w", light_col, prompt, 0.9, func(_h): G.main.descend())
	exit_it.reach = 3.2
	exit_it.can_use = func(_h):
		if boss and is_instance_valid(boss) and boss.alive:
			return "%s bars the way." % boss.display_name
		return ""
	if Assets.has_prop("root_tendrils"):
		place("root_tendrils", ep + Vector3(0, 0, -1.6), 4.2, "h", 0.0)
	# the Ember Well: the only place carried embers become safe
	if well_room >= 0:
		var wp: Vector3 = rooms[well_room]["center"]
		_take(wp, 3.4)
		if Assets.has_prop("kit_%s_floor" % biome):
			place("kit_%s_floor" % biome, wp + Vector3(0, -0.72, 0), 6.5, "w")
		var well := _fixture("sys_ember_well", wp, 3.0, "w", G.C_EMBER, "Ember Well", 0.0, func(h): G.main.open_well(h, self))
		well.reach = 3.4
		_block(wp, 1.5)
		var fire := FxLib.emitter("amb_embers", {"box": Vector3(1.4, 0.2, 1.4), "n": 30.0})
		if fire != null:
			fire.position = wp + Vector3(0, 1.2, 0)
			add_child(fire)
	# chests in the dead ends
	var chest_i := 0
	for r in rooms:
		if r["kind"] != "chest" and not (r["kind"] == "den"):
			continue
		var cp = _room_spot(r["id"], 3.0, 1.6)
		if cp == null:
			cp = r["center"]
		_chest(cp, chest_i)
		chest_i += 1
	# spike traps in corridors, basins in rooms
	var traps := 0
	var trap_budget := 3 + floor_index if not dive else 3
	for cy in H:
		for cx in W:
			if traps >= trap_budget:
				break
			if cell(cx, cy) != FLOOR or room_of[cy * W + cx] != -1:
				continue
			if rng.randf() > 0.09:
				continue
			# only in straight corridor pieces
			var ns := open(cx, cy - 1) and open(cx, cy + 1) and not open(cx - 1, cy) and not open(cx + 1, cy)
			var ew := open(cx - 1, cy) and open(cx + 1, cy) and not open(cx, cy - 1) and not open(cx, cy + 1)
			if not ns and not ew:
				continue
			var tp := Vector3(cx * 4.0 + 2.0, 0, cy * 4.0 + 2.0)
			var trap := SpikeTrap.new()
			trap.setup(self, tp, 3.2, 10.0 + level_scale * 2.5, rng.randf() * 3.0)
			add_child(trap)
			_take(tp, 2.2)
			traps += 1
	if biome != "mine" and Assets.has_prop("prop_hazard_basin"):
		for r in rooms:
			if r["kind"] != "normal" or rng.randf() > 0.4:
				continue
			var bp = _room_spot(r["id"], 3.5, 2.2)
			if bp == null:
				continue
			place("prop_hazard_basin", bp, 3.0, "w", 0.0, 1.5)
			_take(bp, 2.6)
			var col := Color(1.0, 0.15, 0.2) if biome == "cata" else Color(0.5, 1.0, 0.4)
			add_zone(bp, 2.5, 0.0, 5.0 + level_scale * 1.2, "burn" if biome == "cata" else "poison", col, "all")
	# the boss holds court on a throne
	if boss_id != "":
		var throne := "prop_throne_crimson" if biome == "cata" else "prop_throne_teal"
		var tp2: Vector3 = exit_r["center"]
		tp2.z = erect.position.y * 4.0 + 7.5
		if Assets.has_prop(throne):
			var th := place(throne, tp2, 4.6, "h", 0.0, 1.1)
			_lit(th, light_col, 2.4, 9.0, 3.0)
			_take(tp2, 2.4)
		if biome == "root" and Assets.has_prop("root_heart"):
			var hp := place("root_heart", Vector3(tp2.x, 0, erect.position.y * 4.0 + 3.2), 5.5, "h", 0.0, 2.0)
			_lit(hp, Color(1.0, 0.4, 0.8), 3.0, 12.0, 3.0)
			_take(hp.position, 3.0)
			exit_it.global_position = Vector3(tp2.x + 7.0, 0, erect.position.y * 4.0 + 3.0)


func _fixture(prop_id: String, pos: Vector3, target: float, axis: String, color: Color, prompt: String, hold: float, cb: Callable) -> Interactable:
	var it := Interactable.new()
	add_child(it)
	it.position = pos
	var model := Assets.prop(prop_id, target, axis)
	it.add_child(model)
	it.setup(prompt, cb, hold, 2.6)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 2.4
	l.omni_range = 8.0
	l.shadow_enabled = false
	l.position.y = 1.5
	it.add_child(l)
	var motes := Fx.emitter(color, 10, 1.6, 0.14, 1.0, 0.9, 2.0)
	motes.position.y = 0.4
	it.add_child(motes)
	add_interactable(it)
	return it


func _chest(pos: Vector3, i: int) -> void:
	var key := "chest_f%d_%d_c%d" % [floor_index, i, int(Save.world.get("cycle", 0))]
	var opened: bool = not dive and Save.is_opened(key)
	_take(pos, 1.8)
	_block(pos, 0.8)
	if opened:
		var husk := place("sys_chest", pos, 1.5, "w", 0.0)
		husk.scale *= Vector3(1.0, 0.72, 1.0)
		return
	var holder: Array = [null]
	var it := _fixture("sys_chest", pos, 1.5, "w", Color(1.0, 0.8, 0.4), "Open the chest", 0.5, func(h):
		var chest: Interactable = holder[0]
		chest.enabled = false
		remove_interactable(chest)
		if not dive:
			Save.set_opened(key)
		var luck_k: float = 1.0 + h.luck * 0.3
		drop_embers(pos + Vector3(0, 0.5, 0), int((40 + G.rng.randi_range(0, 50)) * (1.0 + 0.3 * (level_scale - 1)) * luck_k))
		if G.chance(0.45 + h.luck * 0.1):
			drop_pickup("flask", pos + Vector3(0.8, 0, 0.8))
		Sfx.play_at("chest", pos, -2.0)
		FxLib.play(self, "chest_open", pos + Vector3(0, 0.4, 0), {"color": Color(1.0, 0.85, 0.4)})
		for c in chest.get_children():
			if c is OmniLight3D or c is CPUParticles3D:
				c.queue_free())
	holder[0] = it


func drop_pickup(kind: String, pos: Vector3, amount: int = 1) -> void:
	var p := Pickup.new()
	p.setup(kind, amount)
	add_child(p)
	p.global_position = Vector3(pos.x, 0.4, pos.z)
	p.launch(Vector3(G.rng.randf_range(-1.5, 1.5), 0, G.rng.randf_range(-1.5, 1.5)))
	pickups.append(p)
	if kind != "ember" and kind != "xp":
		# something worth having: a thin pillar of light so it is not lost in the fight
		FxLib.play(self, "loot_beam", Vector3(pos.x, 0.0, pos.z), {"color": Color(1.0, 0.85, 0.4), "quiet": true})


# --- population ----------------------------------------------------------------------------------
## A pack's threat: the sum of its foes' base health × the sum of their base damage / 1000 (Tune.ENCOUNTER).
static func pack_threat(types: Array) -> float:
	var hp := 0.0
	var dmg := 0.0
	for t in types:
		var def: Dictionary = Enemy.TYPES[String(t)]
		hp += float(def["hp"])
		dmg += float(def["dmg"])
	return hp * dmg / 1000.0


## The threat a room of this floor level, this far from the way in, may hold (Tune.ENCOUNTER).
static func room_budget(level_n: int, dist: int, chaos_mode: bool, chaos_k: float) -> float:
	var e: Dictionary = Tune.ENCOUNTER
	var b: float = float(e["base"]) + float(e["per_level"]) * (level_n - 1) \
		+ float(e["per_dist"]) * mini(dist, int(e["dist_cap"]))
	return b * (1.0 + (float(e["chaos_mode"]) if chaos_mode else 0.0)) * (1.0 + float(e["chaos_point"]) * chaos_k)


## The foes of each room, one list of kinds for each dist given, from a generator of its own seeded with seed: a
## pack of the biome within the room's budget, then the biome's fill foe up to it (Tune.ENCOUNTER, Tune.ROLES).
static func plan_rooms(biome_id: String, level_n: int, dists: Array, seed: int, chaos_mode: bool,
		chaos_k: float) -> Array:
	var e: Dictionary = Tune.ENCOUNTER
	var gen := RandomNumberGenerator.new()
	gen.seed = seed
	var pool: Array = ENCOUNTERS[biome_id]
	var fill: String = String(e["fill"][biome_id])
	var cheapest: Array = pool[0]
	for pack in pool:
		if pack_threat(pack) < pack_threat(cheapest):
			cheapest = pack
	var rolled := false          # the one brute roll of a floor of level brute_from to brute_until - 1
	var out: Array = []
	for d in dists:
		var budget := room_budget(level_n, int(d), chaos_mode, chaos_k)
		var picked: Array = []
		if level_n >= int(e["brute_from"]) and level_n < int(e["brute_until"]) and not rolled \
				and int(d) >= int(e["brute_dist"]):
			rolled = true
			if gen.randf() < float(e["brute_chance"]):
				var heavy: Array = []
				for p in pool:
					if _has_brute(p) and pack_threat(p) <= float(e["brute_over"]) * budget:
						heavy.append(p)
				picked = _draw_pack(gen, heavy)
		if picked.is_empty():
			var brutes_free: bool = level_n >= int(e["brute_until"])
			var fits: Array = []
			for p in pool:
				if (brutes_free or not _has_brute(p)) and pack_threat(p) <= float(e["over"]) * budget:
					fits.append(p)
			picked = _draw_pack(gen, fits if not fits.is_empty() else [cheapest])
		var foes: Array = picked.duplicate()
		while foes.size() < int(e["max_foes"]) and pack_threat(foes + [fill]) <= budget:
			foes.append(fill)
		out.append(foes)
	return out


## One of these packs, drawn with weight equal to its threat; [] when there are none.
static func _draw_pack(gen: RandomNumberGenerator, packs: Array) -> Array:
	var total := 0.0
	for p in packs:
		total += pack_threat(p)
	var x := gen.randf() * total
	for p in packs:
		x -= pack_threat(p)
		if x < 0.0:
			return p
	return packs.back() if not packs.is_empty() else []


static func _has_brute(pack: Array) -> bool:
	for t in pack:
		if String(Tune.ROLES.get(String(t), "")) == "brute":
			return true
	return false


func _spawn_all() -> void:
	var chaos_k := chaos()
	var chaos_mode: bool = Save.mode() == G.Mode.CHAOS
	var cycle := int(Save.world.get("cycle", 0))
	var champ_key := "champ_f%d_c%d" % [floor_index, cycle]
	# the rooms the plan fills, and their foes: not the boss, the den, an unbeaten well's champion, nor floor 0's
	# first rooms
	var plan_ids: Array = []
	var dists: Array = []
	for r in rooms:
		var k: String = r["kind"]
		if k == "start" or k == "boss" or k == "den" or (k == "well" and not dive and not Save.is_opened(champ_key)):
			continue
		if not dive and floor_index == 0 and int(r["dist"]) <= 1:
			continue
		plan_ids.append(int(r["id"]))
		dists.append(int(r["dist"]))
	var plan_seed: int = rng.randi() if dive else int(Save.world["seed"]) + floor_index * 7919 + cycle * 104729 + 31337
	var plans := plan_rooms(biome, level_scale, dists, plan_seed, chaos_mode, chaos_k)
	for r in rooms:
		var rid: int = r["id"]
		var kind: String = r["kind"]
		if kind == "start":
			continue
		if kind == "boss":
			if not dive and not Save.boss_dead(boss_id + "_c%d" % int(Save.world.get("cycle", 0))):
				var rect: Rect2i = r["rect"]
				var bp := Vector3(r["center"].x, 0, rect.position.y * 4.0 + 10.5)
				boss = spawn_enemy(boss_id, bp, {"room": rid})
				boss.face(Vector3(0, 0, 1), true)
				r["enemies"].append(boss)
			continue
		# the plan's foes (Chaos mode and the life's Chaos are in its budget); floor 0's first rooms: two goblins
		var at := plan_ids.find(rid)
		var list: Array = (plans[at] as Array).duplicate() if at >= 0 else ["goblin", "goblin"]
		if kind == "well":
			if not dive and not Save.is_opened(champ_key):
				list = ["champion_gloom" if biome != "cata" else "champion_crimson"]
				if biome == "root":
					list.append("champion_crimson")
		if kind == "den":
			list = ["crab", "crab"] if rng.randf() < 0.5 else ["crab", "crab", "crab"]
		var elites := 0
		for t in list:
			var p = _room_spot(rid, 2.5, 1.2)
			if p == null:
				p = random_open_near(r["center"], 4.0)
			var opts := {"room": rid}
			var big: bool = String(t).begins_with("golem") or String(t).begins_with("champion") or bool((Enemy.TYPES.get(String(t), {}) as Dictionary).get("big", false))
			var elite_chance: float = 0.05 + 0.03 * maxi(floor_index, 0) + 0.04 * chaos_k + (0.03 if chaos_mode else 0.0)
			if not big and t != "crab" and elites < 2 and int(r["dist"]) > 1 and G.chance(elite_chance):
				opts["affix"] = Enemy.AFFIX_ORDER[G.rng.randi_range(0, Enemy.AFFIX_ORDER.size() - 1)]
				elites += 1
			var e := spawn_enemy(String(t), p, opts)
			e.face(Vector3(G.rng.randf_range(-1, 1), 0, G.rng.randf_range(-1, 1)), true)
			r["enemies"].append(e)
			_take(p, 1.0)
	_spawn_done = true


func _world_memory() -> void:
	if dive:
		return
	# Chaos Lords: whatever killed a past life here, fat on that life's embers
	for l in Save.lords_on(floor_index):
		var options: Array = []
		for r in rooms:
			if r["kind"] == "normal" or r["kind"] == "chest":
				options.append(r["id"])
		# each lord in a room of its own while there are rooms enough: two together are a wall, and the map's
		# mark names one lord a room
		var free: Array = options.filter(func(i): return not rooms[i].has("lord"))
		if not free.is_empty():
			options = free
		var rid: int = options[G.rng.randi_range(0, options.size() - 1)] if options.size() > 0 else exit_room
		var p = _room_spot(rid, 3.0, 1.5)
		if p == null:
			p = rooms[rid]["center"]
		var type_id: String = String(l.get("type", "goblin"))
		if not Enemy.TYPES.has(type_id):
			type_id = "goblin"
		# what it was when it killed comes back with it; an affix the game no longer knows is dropped
		var affix: String = String(l.get("affix", ""))
		if not Enemy.AFFIXES.has(affix):
			affix = ""
		var e := spawn_enemy(type_id, p, {"room": rid, "lord": l, "level": max(level_scale, int(l.get("level", 1))), "affix": affix})
		rooms[rid]["enemies"].append(e)
		rooms[rid]["lord"] = e.display_name          # the map marks the room, found or not (Hud._draw_map)
		tally["lords_met"] = int(tally["lords_met"]) + 1
	# pits left by lives that fell, each with something standing guard over what was lost
	for pit in Save.pits_on(floor_index):
		var pos := _valid_spot(Vector3(float(pit["x"]), 0, float(pit["z"])))
		_pit_marker(pos)
		var being: String = String(pit.get("being", "knight"))
		var e := spawn_enemy("corpse", pos + Vector3(1.6, 0, 0.8), {"room": room_at(pos), "corpse": pit, "model": G.BEINGS[being]["model"] if G.BEINGS.has(being) else G.BEINGS["knight"]["model"]})
		e.set_meta("pit", pit)
	# monuments to the lives that ended here; they wear away as new lives begin
	for m in Save.monuments_on(floor_index):
		_monument(m)
	# Emberbrand
	var weapon: Dictionary = Save.world["weapon"]
	var state: String = String(weapon.get("state", "buried"))
	if state == "buried" and floor_index == 0:
		_weapon_shrine(entry_point() + Vector3(0, 0, -5.0))
	elif state == "lost":
		var luck := 0.0
		if G.main and G.main.life.size() > 0:
			luck = float(G.main.life.get("luck", 0.0))
		if sword_here(weapon, floor_index, luck, G.rng.randf()):
			var options2: Array = []
			for r in rooms:
				if r["kind"] == "chest" or r["kind"] == "normal":
					options2.append(r["id"])
			if options2.size() > 0:
				var rid2: int = options2[G.rng.randi_range(0, options2.size() - 1)]
				var wp = _room_spot(rid2, 3.0, 1.6)
				if wp != null:
					_weapon_shrine(wp)
					weapon["misses"] = 0
		else:
			weapon["misses"] = int(weapon.get("misses", 0)) + 1


## Whether the lost Emberbrand waits on the floor being entered (its record Save.world["weapon"], the life's Luck and a
## roll from 0 to 1): always on the floor where it was lost, surely after Tune.SWORD's sure_after floors without it,
## and otherwise when the roll falls under its chance and the Luck's share. A record from before the floor was kept
## has none (-9: no floor).
static func sword_here(weapon: Dictionary, floor_i: int, luck: float, roll: float) -> bool:
	var s: Dictionary = Tune.SWORD
	if floor_i == int(weapon.get("floor", -9)):
		return true
	if int(weapon.get("misses", 0)) >= int(s["sure_after"]):
		return true
	return roll < float(s["chance"]) + luck * float(s["luck"])


func _valid_spot(p: Vector3) -> Vector3:
	if not super.is_blocked(p) and not is_pit(p):
		return p
	var c := to_cell(p)
	var n := _nearest_open(c)
	return to_world(n)


func _pit_marker(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = Fx.sector_mesh(2.2, 360.0, 40)
	ring.material_override = Fx.glow_mat(Color(0.2, 1.0, 0.85, 0.35), 1.4, false)
	ring.position = Vector3(pos.x, 0.04, pos.z)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta("pit_marker", true)
	add_child(ring)
	var core := MeshInstance3D.new()
	core.mesh = Fx.sector_mesh(1.3, 360.0, 32)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0, 0, 0)
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = cm
	core.position = Vector3(0, 0.02, 0)
	ring.add_child(core)
	var motes := Fx.emitter(G.C_TEAL, 24, 2.4, 0.16, 1.6, 1.8, 2.0)
	ring.add_child(motes)
	var l := OmniLight3D.new()
	l.light_color = G.C_TEAL
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position.y = 1.0
	ring.add_child(l)


func _monument(m: Dictionary) -> void:
	var born: int = int(m.get("lives", 0))
	var age: int = int(Save.world["lives_begun"]) - born
	var wear: float = clamp(1.0 - 0.11 * age, 0.25, 1.0)
	var pos := _valid_spot(Vector3(float(m["x"]), 0, float(m["z"])))
	if not _free(pos, 0.9):
		pos = random_open_near(pos, 2.5)
	_take(pos, 1.2)
	var it := Interactable.new()
	add_child(it)
	it.position = pos
	var model := Assets.prop("sys_memorial", 2.2 * wear, "h")
	model.rotation.z = (1.0 - wear) * 0.25
	it.add_child(model)
	var embers: int = int(m.get("embers", 0))
	var text := "Remember %s" % String(m.get("name", "someone"))
	if embers > 0:
		text = "Reclaim %d embers from %s" % [embers, String(m.get("name", "someone"))]
	var l := OmniLight3D.new()
	l.light_color = G.C_EMBER if embers > 0 else Color(0.7, 0.75, 0.9)
	l.light_energy = 1.4 * wear + (1.0 if embers > 0 else 0.0)
	l.omni_range = 5.0
	l.position.y = 1.4
	it.add_child(l)
	# a cold flame stands on every memorial (warm while it still holds embers)
	var cold_fire := FxParts.flame(0.24, G.C_EMBER if embers > 0 else Color(0.3, 0.9, 0.85), 0.0, false)
	cold_fire.position.y = 2.2 * wear + 0.05
	it.add_child(cold_fire)
	it.setup(text, func(h):
		FxLib.play(self, "spirit_flame", pos + Vector3(0, 2.2 * wear, 0))
		G.main.toast("%s · level %d\n%s" % [String(m.get("name", "")), int(m.get("level", 1)), String(m.get("epitaph", ""))], G.C_BONE, 5.0)
		if int(m.get("embers", 0)) > 0:
			drop_embers(pos + Vector3(0, 1, 0), int(m["embers"]))
			m["embers"] = 0
			# its embers given back, the flame on it goes cold
			if is_instance_valid(cold_fire):
				cold_fire.queue_free()
			var gone_cold := FxParts.flame(0.24, Color(0.3, 0.9, 0.85), 0.0, false)
			gone_cold.position.y = 2.2 * wear + 0.05
			it.add_child(gone_cold)
			Save.mark()
			it.prompt = "Remember %s" % String(m.get("name", "someone"))
			l.light_color = Color(0.7, 0.75, 0.9)
		elif not it.has_meta("read"):
			it.set_meta("read", true)
			h.gain_xp(8.0 * int(m.get("level", 1)))
		Sfx.play("ui_open", -6.0), 0.0, 2.4)
	add_interactable(it)


func _weapon_shrine(pos: Vector3) -> void:
	_take(pos, 2.0)
	var holder: Array = [null]
	var it := Interactable.new()
	add_child(it)
	it.position = pos
	var rubble := Assets.prop("cave_rubble", 2.4, "w")
	it.add_child(rubble)
	var sword := Assets.prop("item_sword", 2.3, "h")
	sword.position.y = 0.25
	sword.rotation.z = 0.12
	it.add_child(sword)
	var l := OmniLight3D.new()
	l.light_color = G.C_EMBER
	l.light_energy = 4.0
	l.omni_range = 10.0
	l.position.y = 1.6
	it.add_child(l)
	var motes := Fx.emitter(G.C_EMBER_HOT, 26, 1.8, 0.16, 0.6, 1.5, 2.6)
	motes.position.y = 1.0
	it.add_child(motes)
	var draw := func(h):
		it.enabled = false
		remove_interactable(it)
		h.pick_up_weapon()
		sword.queue_free()
		motes.emitting = false
		l.light_energy = 0.6
		Save.add_deed(h.life, "Drew Emberbrand")
		G.main.banner("EMBERBRAND", "It burns for you now. It will not burn for whoever kills you.")
	it.setup("Draw Emberbrand", draw, 0.9, 2.8)
	add_interactable(it)
	holder[0] = it


# --- frame ---------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	# game time, less in slow motion. Not while a menu pauses the game: the place stops under it (Level._init), and
	# this with it
	if not tally.is_empty():
		tally["game_s"] = float(tally["game_s"]) + delta
	var hero = G.player
	if hero == null or not is_instance_valid(hero) or not _spawn_done:
		return
	var rid := room_at(hero.global_position)
	var c := cell_of(hero.global_position)
	discovered[c] = true
	if rid != hero_room:
		hero_room = rid
		if rid >= 0:
			_enter_room(rid)


func _enter_room(rid: int) -> void:
	var r: Dictionary = rooms[rid]
	discovered["room_%d" % rid] = true
	if r["awake"]:
		return
	r["awake"] = true
	var delay := 0.15
	for e in r["enemies"]:
		if is_instance_valid(e) and e.alive and e.hostile:
			e.wake(delay)
			delay += G.rng.randf_range(0.1, 0.35)
	if r["kind"] == "boss" and boss and is_instance_valid(boss) and boss.alive:
		_seal(rid)
	# Chaos gives no breathing room: the neighbours come too
	if Save.mode() == G.Mode.CHAOS:
		for n in r["links"]:
			var nr: Dictionary = rooms[n]
			if not nr["awake"] and nr["kind"] != "boss" and nr["kind"] != "den":
				nr["awake"] = true
				for e in nr["enemies"]:
					if is_instance_valid(e) and e.alive and e.hostile:
						e.wake(G.rng.randf_range(1.5, 3.5))


func _seal(rid: int) -> void:
	var rect: Rect2i = rooms[rid]["rect"]
	var col: Color = BIOME_LIGHT[biome]
	for cy in range(rect.position.y - 1, rect.end.y + 1):
		for cx in range(rect.position.x - 1, rect.end.x + 1):
			if rect.has_point(Vector2i(cx, cy)) or cell(cx, cy) != FLOOR:
				continue
			var gate := StaticBody3D.new()
			gate.collision_layer = 1
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(4, 8, 4)
			cs.shape = box
			gate.add_child(cs)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(3.9, 3.4, 3.9)
			mi.mesh = bm
			mi.material_override = Fx.glow_mat(Color(col.r, col.g, col.b, 0.22), 1.6, false)
			mi.position.y = -2.3
			gate.add_child(mi)
			add_child(gate)
			gate.position = Vector3(cx * 4.0 + 2, 4, cy * 4.0 + 2)
			grid.fill_solid_region(Rect2i(cx * 4, cy * 4, 4, 4), true)
			_gates.append([gate, Vector2i(cx, cy)])
	Sfx.play("slam", -4.0, 0.7)


func _unseal() -> void:
	for g in _gates:
		if is_instance_valid(g[0]):
			g[0].queue_free()
		var c: Vector2i = g[1]
		grid.fill_solid_region(Rect2i(c.x * 4, c.y * 4, 4, 4), false)
	_gates.clear()


# --- deaths --------------------------------------------------------------------------------------
func on_enemy_death(enemy, killer) -> void:
	var heroes_alive := living_heroes()
	for h in heroes_alive:
		h.gain_xp(enemy.xp if enemy.team == "enemy" else 0.0)
	var credit = killer if killer is Hero else G.player
	if credit and is_instance_valid(credit) and credit is Hero and enemy.team == "enemy":
		credit.on_kill(enemy)
	if enemy.team != "enemy":
		return
	# the visit's tally: every foe that died here, by its kind, whoever ended it
	tally["kills"] = int(tally["kills"]) + 1
	var by_kind: Dictionary = tally["kills_by"]
	by_kind[enemy.type_id] = int(by_kind.get(enemy.type_id, 0)) + 1
	if enemy.affix != "":
		tally["elites"] = int(tally["elites"]) + 1
	var life: Dictionary = credit.life if credit and is_instance_valid(credit) and credit is Hero else {}
	var luck: float = credit.luck if credit and is_instance_valid(credit) and credit is Hero else 0.0
	var total: int = enemy.ember_drop + enemy.held_embers
	drop_embers(enemy.global_position, total)
	var flask_chance := 0.04 + 0.02 * luck
	if enemy.affix != "":
		flask_chance = 0.35
	if enemy.is_boss or enemy.is_champion or enemy.is_lord:
		flask_chance = 1.0
	if G.chance(flask_chance):
		drop_pickup("flask", enemy.global_position)
	if enemy.affix != "" or enemy.is_champion or enemy.is_lord:
		FxLib.play(self, "triumph", enemy.global_position + Vector3(0, 0.3, 0))
	if dive or life.is_empty():
		return
	var being: String = String(life.get("being", "knight"))
	if enemy.affix != "":
		life["elite_kills"] = int(life.get("elite_kills", 0)) + 1
		Save.add_triumph(being, 1)
	if enemy.is_champion:
		Save.set_opened("champ_f%d_c%d" % [floor_index, int(Save.world.get("cycle", 0))])
		# the embers of the lives it took (on_hero_death's "hoard") come back with it, in whichever cycle it fed
		var hoard_key: String = champ_hoard_key(floor_index)
		var champ_hoard: int = int(Save.world.get("boss_hoard", {}).get(hoard_key, 0))
		if champ_hoard > 0:
			drop_embers(enemy.global_position, champ_hoard)
			Save.world["boss_hoard"][hoard_key] = 0
		Save.add_triumph(being, 2)
		Save.add_deed(life, "Felled %s" % enemy.display_name)
		G.main.banner("CHAMPION FELLED", enemy.display_name)
	if enemy.is_lord:
		Save.remove_chaos_lord(String(enemy.lord.get("id", "")))
		# the map's mark of its room goes with it, unless another lord stands there too
		if enemy.room >= 0 and enemy.room < rooms.size():
			var still: Array = (rooms[enemy.room]["enemies"] as Array).filter(func(o): return is_instance_valid(o) \
				and o != enemy and o.alive and o.is_lord)
			if still.is_empty():
				rooms[enemy.room].erase("lord")
			else:
				rooms[enemy.room]["lord"] = still[0].display_name
		life["lords_slain"] = int(life.get("lords_slain", 0)) + 1
		Save.add_triumph(being, 2)
		Save.add_deed(life, "Slew %s" % enemy.display_name)
		G.main.banner("CHAOS LORD SLAIN", "%s · %d embers return to the living" % [enemy.display_name, enemy.held_embers])
		Sfx.play("levelup", -2.0, 0.8)
	if enemy.type_id == "corpse" and enemy.has_meta("pit"):
		var pit: Dictionary = enemy.get_meta("pit")
		Save.world["pits"] = Save.world["pits"].filter(func(p): return p != pit)
		Save.mark()
		Save.add_deed(life, "Laid %s to rest" % String(pit.get("name", "a past self")))
		for c in get_children():
			if c.has_meta("pit_marker") and G.flat_dist(c.global_position, enemy.global_position) < 8.0:
				c.queue_free()
		G.main.toast("The pit closes. What it kept is yours again.", G.C_TEAL)
	if enemy.is_boss:
		PlayLog.event("boss_dead", {"boss": boss_id})
		Save.world["boss_dead"][boss_id + "_c%d" % int(Save.world.get("cycle", 0))] = true
		life["boss_kills"] = int(life.get("boss_kills", 0)) + 1
		Save.add_triumph(being, 3)
		Save.add_deed(life, "Destroyed %s" % enemy.display_name)
		var hoard: int = int(Save.world.get("boss_hoard", {}).get(boss_id, 0))
		if hoard > 0:
			drop_embers(enemy.global_position, hoard)
			Save.world["boss_hoard"][boss_id] = 0
		Save.mark()
		Save.write()
		_unseal()
		G.main.on_boss_dead(enemy)
	Save.mark()


## What a death to this foe does with the life's embers, on a floor that holds lords_here Chaos Lords (the governor,
## Tune.LORD): "hoard" for a boss or a champion (never crowned: they keep it and drop it when they fall), "grow" for a
## lord (it keeps them too), "corpse" for a fallen body, "feed" when the floor already holds max_per_floor lords (the
## strongest takes them), else "crown" (the foe becomes a lord). on_hero_death follows it.
static func lord_fate(killer: Enemy, lords_here: int) -> String:
	if killer.is_boss or killer.is_champion:
		return "hoard"
	if killer.is_lord:
		return "grow"
	if killer.type_id == "corpse":
		return "corpse"
	if lords_here >= int(Tune.LORD["max_per_floor"]):
		return "feed"
	return "crown"


## Where a floor's champion keeps the embers of the lives it took (boss_hoard). The floor's, not the cycle's: a
## champion guards an optional well and can outlive the cycle in which it fed, and what it took waits for it.
static func champ_hoard_key(floor_i: int) -> String:
	return "champ_hoard_f%d" % floor_i


## What the death screen says when the floor is full and the strongest lord takes the embers: the foe that killed by
## the name it shows (an elite's affix too), and the lord by the name it shows.
static func feed_words(killer: Enemy, carried: int, lord: Dictionary) -> String:
	return "The %s that killed you gives the %d embers you carried to %s." % [killer.display_name, carried,
		Enemy.lord_shown_name(lord)]


func on_hero_death(hero, killer, opts: Dictionary) -> void:
	if dive:
		G.main.end_dive(true, "death")
		return
	var life: Dictionary = hero.life
	var carried: int = int(life.get("embers", 0))
	var killer_name: String = hero.blame(killer, opts)          # every death names something to blame
	var cause := String(opts.get("cause", "wounds"))
	var pos: Vector3 = hero.global_position
	var monument_embers := 0
	var fate := ""
	var by := {"type": "", "lord": false}          # for the play log's death line: the foe's kind, and was it a lord
	tally["embers_lost"] = int(tally["embers_lost"]) + carried
	if killer and is_instance_valid(killer) and killer is Enemy and killer.team == "enemy":
		var k: Enemy = killer
		if k.summoner and is_instance_valid(k.summoner) and k.summoner.alive:
			k = k.summoner
		by = {"type": String(k.type_id), "lord": k.is_lord}
		fate = "%s keeps your %d embers. Kill it and they are yours again." % [k.display_name, carried]
		match lord_fate(k, Save.lords_on(floor_index).size()):
			"hoard":
				# a boss or a champion is never crowned: it keeps what it took, and gives it back when it falls
				var key: String = boss_id if k.is_boss else champ_hoard_key(floor_index)
				if not Save.world.has("boss_hoard"):
					Save.world["boss_hoard"] = {}
				Save.world["boss_hoard"][key] = int(Save.world["boss_hoard"].get(key, 0)) + carried
				fate = "%s adds your %d embers to its hoard." % [k.display_name, carried]
			"grow":
				# it has done this before, and grows
				for l in Save.world["chaos_lords"]:
					if String(l.get("id", "")) == String(k.lord.get("id", "")):
						l["embers"] = int(l.get("embers", 0)) + carried
						l["kills"] = int(l.get("kills", 1)) + 1
				k.held_embers += carried
			"corpse":
				k.held_embers += carried
				if k.has_meta("pit"):
					k.get_meta("pit")["embers"] = k.held_embers
			_:
				# "crown" or "feed": the governor (Save.crown_or_feed) crowns the killer, or gives what it took to the
				# strongest lord of a full floor; a life that carried nothing makes neither
				var seed_v: int = int(Time.get_unix_time_from_system()) + G.rng.randi() % 9999
				var lord := {"id": "lord_%d" % seed_v, "floor": floor_index, "type": k.type_id, "affix": k.affix,
					"name": G.chaos_lord_name(String(k.def["name"]), seed_v), "embers": carried, "level": level_scale,
					"victim": String(life.get("name", "")), "kills": 1}
				var took: Dictionary = Save.crown_or_feed(lord)
				if took.is_empty():
					pass          # nothing carried, nothing taken: the fate below says so
				elif String(took.get("id", "")) == String(lord["id"]):
					PlayLog.event("lord_crowned", {"type": String(k.type_id), "affix": String(k.affix),
						"floor": floor_index, "embers": carried})
					k.crown(took)
					Fx.text(fx, k.center() + Vector3(0, 1.6, 0), k.display_name, Color(1.0, 0.3, 0.3), 46, 2.0, 3.5)
					Sfx.play("lord", -1.0)
					fate = ("The %s that killed you is now %s, a Chaos Lord, and it carries your %d embers through"
						+ " %s.") % [String(k.def["name"]), k.display_name, carried, title]
				else:
					# the floor is full: the strongest lord takes them, and so does its body if it stands here
					var took_id: String = String(took.get("id", ""))
					for e in enemies:
						if is_instance_valid(e) and e.is_lord and String(e.lord.get("id", "")) == took_id:
							e.held_embers += carried
					fate = feed_words(k, carried, took)
	else:
		# no hand to take them: the embers sink into the stone that marks the place
		monument_embers = carried
		fate = "Your %d embers sank into the stone that marks where you ended. They wait there." % carried
	if carried <= 0:
		fate = "You carried nothing. Nothing was taken."
	life["embers"] = carried
	Save.world["monuments"].append({"floor": floor_index, "x": pos.x, "z": pos.z, "name": String(life.get("name", "")),
		"level": int(life.get("level", 1)), "lives": int(Save.world["lives_begun"]), "embers": monument_embers,
		"epitaph": "Ended by %s in %s." % [killer_name, title]})
	if Save.world["monuments"].size() > 40:
		Save.world["monuments"].pop_front()
	if bool(life.get("weapon", false)):
		Save.world["weapon"] = {"state": "lost", "floor": floor_index, "misses": 0}
	Save.note_mercy(floor_index)          # Ashen Mercy: another death in a row on this floor
	var entry := Save.end_life(life, cause, killer_name, title)
	entry["fate"] = fate
	by["named"] = killer_name != Actor.UNBLAMED          # the death line says whether it named anything to blame
	G.main.on_hero_death(hero, entry, by)
	if living_heroes().is_empty():
		close_visit("death")          # in Chaos the other hero may fight on: the visit goes on with it


func hero_fell(hero, pit_pos: Vector3) -> void:
	if dive:
		G.main.end_dive(true, "fell")
		return
	var life: Dictionary = hero.life
	var carried: int = int(life.get("embers", 0))
	tally["embers_lost"] = int(tally["embers_lost"]) + carried
	# the fall leaves a pit that keeps the body, and the body keeps the embers
	var c := cell_of(pit_pos)
	var best := pit_pos
	var best_d := 999.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if cell(c.x + dx, c.y + dy) == FLOOR:
				var p := Vector3((c.x + dx) * 4.0 + 2.0, 0, (c.y + dy) * 4.0 + 2.0)
				var d := G.flat_dist(p, pit_pos)
				if d < best_d:
					best_d = d
					best = p
	Save.world["pits"].append({"floor": floor_index, "x": best.x, "z": best.z, "being": String(life.get("being", "knight")),
		"name": String(life.get("name", "")), "level": int(life.get("level", 1)), "embers": carried})
	if Save.world["pits"].size() > 12:
		Save.world["pits"].pop_front()
	if bool(life.get("weapon", false)):
		Save.world["weapon"] = {"state": "lost", "floor": floor_index, "misses": 0}
	Save.note_mercy(floor_index)          # Ashen Mercy: a fall counts as a death on this floor
	var entry := Save.end_life(life, "fell", "the fall", title)
	entry["fate"] = "The fall left a pit. The pit keeps the body, and the body keeps your %d embers. Go near it carrying more and it will pull those out of you too." % carried
	G.main.on_hero_death(hero, entry)
	if living_heroes().is_empty():
		close_visit("fell")


func map_rooms() -> Array:
	return rooms
