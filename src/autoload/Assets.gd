extends Node
## Registry and loader for every Meshy-made asset (see res://data/assets.json, written by the
## asset pipeline). Normalises size, grounds models and builds animated characters.

var props: Dictionary = {}
var chars: Dictionary = {}
var textures: Dictionary = {}
var _scenes: Dictionary = {}
var _tex_cache: Dictionary = {}
var _fixed_anims: Dictionary = {}

## Loading, measured. A model is read from disk the first time it is needed, on the main thread: the game
## stands still meanwhile. While a place is built that is a wait behind the loading screen; in the middle of
## play it is a hitch the player feels (so a place reads what it can need later before it is shown: see
## Level.later_ids). `loads` and `load_ms` count the reads and the time they took; `reads` names each one
## until someone takes the names away: Main does after building a place, PlayLog does in play, where each
## becomes a "model_read" line.
var loads := 0
var load_ms := 0
var reads: Array = []         # of {"file": <res path>, "ms": <time>}
## How many placeholders were made since the game started: a box or a capsule put where a model is missing from
## the registry or from disk. The game plays on with them, but they are cheap to draw: the load probe fails on any.
var placeholders := 0
## How many times a model could not be read from disk since the game started (scene() came back empty). A piece of
## armour that cannot be read is not drawn at all, and no placeholder stands in for it: this counts it.
var unread := 0


func _ready() -> void:
	var path := "res://data/assets.json"
	if not FileAccess.file_exists(path):
		push_warning("assets.json missing")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		props = parsed.get("props", {})
		chars = parsed.get("chars", {})
		textures = parsed.get("textures", {})


func has_prop(id: String) -> bool:
	return props.has(id) and ResourceLoader.exists(props[id]["path"])


func has_char(id: String) -> bool:
	return chars.has(id) and ResourceLoader.exists(chars[id]["path"])


func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		if ResourceLoader.exists(path):
			var began: int = Time.get_ticks_msec()
			_scenes[path] = load(path)
			var took: int = Time.get_ticks_msec() - began
			loads += 1
			load_ms += took
			reads.append({"file": path, "ms": took})
		else:
			_scenes[path] = null
		if _scenes[path] == null:
			unread += 1             # not on disk, or not imported: nothing of it will be drawn
	return _scenes[path]


## Drop cached scenes between places so only what the current place uses stays in memory
## (all assets together are well over a gigabyte of meshes and textures).
func clear_cache() -> void:
	_scenes.clear()
	# a scene loaded again from disk has untouched clips: they must be fixed (looped, root motion
	# removed) again. Doing it twice to a scene that was still alive is harmless.
	_fixed_anims.clear()


func preload_list(ids: Array) -> void:
	for id in ids:
		if props.has(id):
			scene(props[id]["path"])
		elif chars.has(id):
			scene(chars[id]["path"])


## A static Meshy model, scaled so that `target` metres matches the chosen axis
## ("h" height, "w" widest horizontal side, "x", "z"), standing on y = 0 and centred in XZ.
func prop(id: String, target: float, axis: String = "h") -> Node3D:
	var holder := Node3D.new()
	holder.name = id
	if not has_prop(id):
		holder.add_child(_placeholder(target))
		return holder
	var info: Dictionary = props[id]
	var ps := scene(info["path"])
	if ps == null:
		holder.add_child(_placeholder(target))
		return holder
	var inst: Node3D = ps.instantiate()
	holder.add_child(inst)
	var b: Array = info.get("aabb", [-1, -1, -1, 1, 1, 1])
	var mn := Vector3(b[0], b[1], b[2])
	var mx := Vector3(b[3], b[4], b[5])
	var size := mx - mn
	var ref := size.y
	match axis:
		"w": ref = max(size.x, size.z)
		"x": ref = size.x
		"z": ref = size.z
		"max": ref = max(size.x, max(size.y, size.z))
	var s: float = target / max(ref, 0.0001)
	inst.scale = Vector3.ONE * s
	inst.position = Vector3(-(mn.x + mx.x) * 0.5 * s, -mn.y * s, -(mn.z + mx.z) * 0.5 * s)
	holder.set_meta("size", size * s)
	return holder


func prop_size(id: String, target: float, axis: String = "h") -> Vector3:
	if not props.has(id):
		return Vector3.ONE * target
	var b: Array = props[id].get("aabb", [-1, -1, -1, 1, 1, 1])
	var size := Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2])
	var ref := size.y
	match axis:
		"w": ref = max(size.x, size.z)
		"x": ref = size.x
		"z": ref = size.z
		"max": ref = max(size.x, max(size.y, size.z))
	return size * (target / max(ref, 0.0001))


## A rigged, animated Meshy character. `height` <= 0 keeps the height it was rigged at.
func character(id: String, height: float = -1.0) -> CharModel:
	var cm := CharModel.new()
	cm.name = "Model_" + id
	if not has_char(id):
		placeholders += 1
		cm.setup_placeholder(height if height > 0.0 else 1.8)
		return cm
	var info: Dictionary = chars[id]
	var ps := scene(info["path"])
	if ps == null:
		placeholders += 1
		cm.setup_placeholder(height if height > 0.0 else 1.8)
		return cm
	var inst: Node3D = ps.instantiate()
	var rig_h: float = float(info.get("height", 1.8))
	cm.setup(inst, info, (height / rig_h) if height > 0.0 else 1.0)
	if not _fixed_anims.has(id):
		_fixed_anims[id] = true
		cm.fix_animations()
	return cm


## A static Meshy creature (no skeleton) wrapped as a CharModel, so it shares the hit flash,
## rim aura and bone-fallback logic with rigged characters. Its motion is procedural.
func creature(id: String, height: float, axis: String = "h") -> CharModel:
	var cm := CharModel.new()
	cm.name = "Model_" + id
	if not has_prop(id):
		placeholders += 1
		cm.setup_placeholder(height)
		return cm
	var holder := prop(id, height, axis)
	var size: Vector3 = holder.get_meta("size", Vector3.ONE * height)
	cm.setup(holder, {"height": size.y}, 1.0)
	return cm


func texture(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	var t: Texture2D = null
	if textures.has(id) and ResourceLoader.exists(textures[id]):
		t = load(textures[id])
	_tex_cache[id] = t
	return t


func _placeholder(target: float) -> MeshInstance3D:
	placeholders += 1
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(target * 0.6, target, target * 0.6)
	mi.mesh = box
	mi.position.y = target * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.3, 0.4)
	mi.material_override = m
	return mi
