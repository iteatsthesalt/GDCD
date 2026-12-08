class_name GearRig
extends Node
## What a being is seen wearing: every worn, unbroken armour piece as its own Meshy model, carried by a
## bone of the rig. Gear.gd holds the rules; this draws their result and nothing else.
##
## Where a piece sits comes from res://data/armour_fit.json (written by tools/armour_fit.py): for
## each piece the bone that carries it and its place on the body in the rest pose. Shoulder and limb
## pieces are one model worn twice, the second time mirrored.
##
## The three forms of a piece are one shape. The first wears the textures it was made with, the
## second the textures of its Meshy re-skin, the third a Meshy-made material laid over the piece's own
## sculpted detail, with the bright parts of that material glowing.
##
## The Knight is in plate of his own: his body is one of the owner's own knights, a model that is armoured
## already, so the fit table lists no piece of his set to draw on him. What it lists for him is what he
## carries, the owner's sword and shield. His set is still his (Gear.gd does not know the difference), and
## the Armourer's stand still shows it: the table keeps those rows apart, under "stands".

const FIT_PATH := "res://data/armour_fit.json"
const CLAD_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base_albedo : source_color, filter_linear_mipmap;      // the piece's own first skin: its light and dark
uniform sampler2D base_orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D clad : source_color, filter_linear_mipmap, repeat_enable;   // the material it is clad in
uniform float clad_scale = 1.6;
uniform float detail = 0.6;
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float glow_from = 0.6;
uniform float glow_power = 1.2;
uniform float metal = 0.8;
uniform float rough = 0.3;
varying vec3 opos;
varying vec3 onrm;
void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}
void fragment() {
	vec3 w = pow(abs(normalize(onrm)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = opos * clad_scale;
	vec3 c = texture(clad, p.zy).rgb * w.x + texture(clad, p.xz).rgb * w.y + texture(clad, p.xy).rgb * w.z;
	vec3 own = texture(base_albedo, UV).rgb;
	float lum = dot(own, vec3(0.299, 0.587, 0.114));
	float shade = mix(1.0, clamp(lum * 2.0, 0.3, 1.3), detail);
	ALBEDO = c * shade;
	ROUGHNESS = mix(rough, texture(base_orm, UV).g, 0.4);
	METALLIC = metal;
	NORMAL_MAP = texture(base_normal, UV).rgb;
	float bright = max(c.r, max(c.g, c.b));
	float g = smoothstep(glow_from, 1.0, bright);
	EMISSION = c * glow.rgb * g * glow_power * (0.75 + 0.25 * sin(TIME * 2.2 + opos.y * 6.0));
}
"""
## Third forms: the Meshy-made material each being's pieces are clad in, and how it catches the light.
const CLAD := {
	"knight": {"tex": "tex_arm_knight_t3", "scale": 0.9, "glow": Color(1.0, 0.85, 0.5), "from": 0.8, "power": 0.6, "metal": 0.7, "rough": 0.3, "detail": 0.6},
	"nightfox": {"tex": "tex_arm_fox_t3", "scale": 0.6, "glow": Color(0.7, 0.9, 1.0), "from": 0.55, "power": 2.2, "metal": 0.5, "rough": 0.28, "detail": 0.5},
	"unwritten": {"tex": "tex_arm_nil_t3", "scale": 0.5, "glow": Color(1.0, 0.75, 0.25), "from": 0.2, "power": 5.0, "metal": 0.35, "rough": 0.4, "detail": 0.45},
}
const ASKEW := Vector3(0.12, 0.05, -0.16)        # how a failing piece hangs (radians about its own axes)

static var _fits: Dictionary = {}
static var _stands: Dictionary = {}     # a being in plate of its own -> the rows of its set, for the Armourer's stand
static var _wearers: Dictionary = {}    # the owner's two characters -> the rows of the owner's pieces they wear
static var _fits_loaded := false
static var _mats: Dictionary = {}
static var _made: Dictionary = {}       # meshes made from a piece's mesh (a part of it, its mirror image), made once
static var _clad_shader: Shader

var model: CharModel
var being := ""
var st: Dictionary = {}
var shown: Dictionary = {}            # slot -> the form drawn there (0 = nothing)
var hanging: Dictionary = {}          # slot -> drawn askew
var _parts: Dictionary = {}           # slot -> [{"att", "holder", "base", "meshes"}]
var _blade: Node3D                    # the Knight's sword, if this rig carries one
var _shield: Node3D                   # and his shield
## Two points along the sword's edge in the sword model's own units, for the ribbon of a swing. A row of the fit
## table may name its own ("blade"); without one the grip is taken to be at the origin and the blade to run up +y.
var _blade_pts: Array = [Vector3(0, 0.15, 0), Vector3(0, 0.93, 0)]


# --- the fit table ------------------------------------------------------------------------------------
## Every placement of a being's set: [{slot, asset, bone, mirrored, basis, origin}, ...].
static func fits(being_id: String) -> Array:
	if not _fits_loaded:
		_fits_loaded = true
		if FileAccess.file_exists(FIT_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(FIT_PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				_fits = parsed.get("beings", {})
				_stands = parsed.get("stands", {})
				_wearers = parsed.get("wearers", {})
	return _fits.get(being_id, [])


## The rows of a being's set as the Armourer's stand shows it. For most beings that is what they wear; a being
## in plate of its own (the Knight) has its set listed apart.
static func stand_rows(being_id: String) -> Array:
	var worn := fits(being_id)            # reads the table once
	return _stands.get(being_id, worn)


## The ids of the textures the Armourer's stand can come to show for a being, each once. The stand shows the next
## form of every piece of its set (Hub.forge_changed), and the skin of a form is made with textures read the first
## time it is needed (skin): three of the piece's own for a second form, the being's clad texture for a third. Those
## the game has none of are left out.
static func stand_textures(being_id: String) -> Array:
	var out: Array = []
	for row in stand_rows(being_id):
		if not Gear.SLOTS.has(String(row["slot"])):    # what a being carries is not on the stand
			continue
		for part in ["albedo", "orm", "normal"]:
			var id := "skin_%s_t2_%s" % [String(row["asset"]), part]
			if Assets.textures.has(id) and not out.has(id):
				out.append(id)
	if CLAD.has(being_id):
		var clad := String(CLAD[being_id]["tex"])
		if Assets.textures.has(clad) and not out.has(clad):
			out.append(clad)
	return out


static func reload_fits() -> void:
	_fits_loaded = false
	_fits = {}
	_stands = {}
	_wearers = {}


# --- the owner's own pieces on the owner's own characters -------------------------------------------------
## The rows for one of the two characters the owner made: where each of the owner's un-rigged pieces is worn
## or held. The same kind of row as a being's set.
static func worn_rows(who: String) -> Array:
	fits("")                                              # reads the table once
	return _wearers.get(who, [])


## Put those pieces on that character: the Armourer in her own armour, the Demon with his sword and shield.
## They stay as they were made: no forms, no wear, no mending. Returns what went on:
## [{"slot", "asset", "bone", "att", "meshes"}, ...]; a row whose bone or model is missing is left out.
static func wear(m: CharModel, who: String) -> Array:
	var out: Array = []
	if m == null or m.skel == null:
		return out
	var skel_in := Transform3D.IDENTITY
	var n: Node3D = m.skel
	while n != null and n != m.inst:
		skel_in = n.transform * skel_in
		n = n.get_parent() as Node3D
	for row in worn_rows(who):
		var bone := m.bone_index(String(row["bone"]))
		if bone == -1:
			continue
		var meshes: Array = []
		var inst := piece(who, String(row["asset"]), 1, meshes, row)
		if inst == null:
			continue
		var att := BoneAttachment3D.new()
		m.skel.add_child(att)
		att.bone_idx = bone
		var holder := Node3D.new()
		att.add_child(holder)
		holder.transform = (skel_in * m.skel.get_bone_global_rest(bone)).affine_inverse() * placement(row, inst)
		holder.add_child(inst)
		for mi in meshes:
			m.adopt(mi)
		out.append({"slot": String(row["slot"]), "asset": String(row["asset"]), "bone": String(row["bone"]), "att": att, "meshes": meshes})
	return out


static func _xform(row: Dictionary) -> Transform3D:
	var b: Array = row["basis"]
	var o: Array = row["origin"]
	return Transform3D(Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8])), Vector3(o[0], o[1], o[2]))


# --- materials ------------------------------------------------------------------------------------------
## The skin of a form of a piece for one surface. Made once, shared by everything that wears it.
static func skin(being_id: String, asset: String, form: int, surface: int, src: Material) -> Material:
	var key := "%s|%d|%d" % [asset, form, surface]
	if _mats.has(key):
		return _mats[key]
	var out: Material = src
	var base := src as BaseMaterial3D
	if base != null:
		if form == 3 and CLAD.has(being_id) and Assets.texture(String(CLAD[being_id]["tex"])) != null:
			var c: Dictionary = CLAD[being_id]
			if _clad_shader == null:
				_clad_shader = Shader.new()
				_clad_shader.code = CLAD_SHADER
			var sm := ShaderMaterial.new()
			sm.shader = _clad_shader
			sm.set_shader_parameter("base_albedo", base.albedo_texture)
			sm.set_shader_parameter("base_orm", base.roughness_texture)
			sm.set_shader_parameter("base_normal", base.normal_texture)
			sm.set_shader_parameter("clad", Assets.texture(String(c["tex"])))
			sm.set_shader_parameter("clad_scale", float(c["scale"]))
			sm.set_shader_parameter("detail", float(c["detail"]))
			sm.set_shader_parameter("glow", c["glow"])
			sm.set_shader_parameter("glow_from", float(c["from"]))
			sm.set_shader_parameter("glow_power", float(c["power"]))
			sm.set_shader_parameter("metal", float(c["metal"]))
			sm.set_shader_parameter("rough", float(c["rough"]))
			out = sm
		else:
			var m := base.duplicate() as BaseMaterial3D
			m.cull_mode = BaseMaterial3D.CULL_DISABLED          # a shell is seen from inside as well
			if form == 2:
				var alb := Assets.texture("skin_%s_t2_albedo" % asset)
				var orm := Assets.texture("skin_%s_t2_orm" % asset)
				var nrm := Assets.texture("skin_%s_t2_normal" % asset)
				if alb != null:
					m.albedo_texture = alb
				if orm != null:
					m.metallic_texture = orm
					m.roughness_texture = orm
				if nrm != null:
					m.normal_texture = nrm
			out = m
	_mats[key] = out
	return out


# --- meshes made from a piece's mesh ------------------------------------------------------------------------
## Where a mesh sits inside its piece model.
static func _local_of(inst: Node3D, mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = mi
	while n != null:
		t = n.transform * t
		if n == inst:
			break
		n = n.get_parent() as Node3D
	return t


static func _triangles(arr: Array) -> PackedInt32Array:
	if arr[Mesh.ARRAY_INDEX] != null:
		return arr[Mesh.ARRAY_INDEX]
	var idx := PackedInt32Array()
	idx.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	for i in idx.size():
		idx[i] = i
	return idx


## The part of a mesh on one side of a level across the piece, so that one model can hang from two bones
## (a cuirass: the breastplate from the chest, its skirt from the hips).
## `cut` = {"axis": 0..2, "at": level in the piece's own units, "keep": "above" or "below"}.
## Returns null if the mesh cannot be read back (then the piece is worn whole).
static func cut_mesh(src: Mesh, local: Transform3D, cut: Dictionary, tag: String = "") -> Mesh:
	var axis := clampi(int(cut.get("axis", 1)), 0, 2)
	var at := float(cut.get("at", 0.0))
	var above := String(cut.get("keep", "above")) == "above"
	var key := "cut|%s|%d|%.4f|%s" % [tag if tag != "" else str(src.get_instance_id()), axis, at, above]
	if _made.has(key):
		return _made[key]
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		if arr.size() <= Mesh.ARRAY_INDEX or arr[Mesh.ARRAY_VERTEX] == null:
			return null
		var verts: PackedVector3Array = local * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var level := PackedFloat32Array()
		level.resize(verts.size())
		for i in verts.size():
			level[i] = verts[i][axis]
		var idx := _triangles(arr)
		var kept := PackedInt32Array()
		kept.resize(idx.size())
		var k := 0
		var limit := at * 3.0
		for t in range(0, idx.size() - 2, 3):
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			if ((level[a] + level[b] + level[c]) >= limit) == above:
				kept[k] = a
				kept[k + 1] = b
				kept[k + 2] = c
				k += 3
		kept.resize(maxi(k, 3))                     # a surface cannot be empty: one triangle of no size stands in
		if k == 0:
			kept[0] = 0
			kept[1] = 0
			kept[2] = 0
		arr[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	_made[key] = out
	return out


## The mirror image of a mesh: left for right in the piece's own space. A twin (the other shoulder, the other
## leg) wears this on an ordinary placement. A mirroring placement would be less work, but these skins are
## seen from both sides, and a two-sided skin on a mirrored model is lit from the wrong side.
## Returns null if the mesh cannot be read back (then the twin falls back to the mirroring placement).
static func mirror_mesh(src: Mesh, local: Transform3D, tag: String = "") -> Mesh:
	var key := "mirror|%s" % (tag if tag != "" else str(src.get_instance_id()))
	if _made.has(key):
		return _made[key]
	var flip := local.affine_inverse() * Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * local
	var turn := Transform3D(flip.basis.inverse().transposed(), Vector3.ZERO)
	var fb := flip.basis
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		if arr.size() <= Mesh.ARRAY_INDEX or arr[Mesh.ARRAY_VERTEX] == null:
			return null
		arr[Mesh.ARRAY_VERTEX] = flip * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if arr[Mesh.ARRAY_NORMAL] != null:
			arr[Mesh.ARRAY_NORMAL] = turn * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		if arr[Mesh.ARRAY_TANGENT] != null:
			var tan: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for i in range(0, tan.size() - 3, 4):
				var t := fb * Vector3(tan[i], tan[i + 1], tan[i + 2])
				tan[i] = t.x
				tan[i + 1] = t.y
				tan[i + 2] = t.z
				tan[i + 3] = -tan[i + 3]                 # the mirror turns the surface's handedness over
			arr[Mesh.ARRAY_TANGENT] = tan
		var idx := _triangles(arr)
		for i in range(0, idx.size() - 2, 3):            # and its winding
			var b := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = b
		arr[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	_made[key] = out
	return out


## One piece model wearing the skin of a form. Returns the instance and fills `meshes`.
## `row` is its row of the fit table, if it has one: a "cut" there keeps one part of the model, and a
## mirrored row gets the mirror image of the mesh (the instance then carries the meta "twin_made").
static func piece(being_id: String, asset: String, form: int, meshes: Array, row: Dictionary = {}) -> Node3D:
	if not Assets.has_prop(asset):
		return null
	var ps := Assets.scene(Assets.props[asset]["path"])
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	var cut: Dictionary = row.get("cut", {})
	var twin := bool(row.get("mirrored", false))
	var found: Array = []
	var twins: Array = []
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var local := _local_of(inst, mi)
		# what is made from this mesh is kept under the piece's name, not the mesh's own identity: between places
		# the models are dropped and loaded again, and a twin or a part must not be made (and kept) once more
		var tag := "%s#%d" % [asset, found.size()]
		if not cut.is_empty():
			tag += "|%d|%.4f|%s" % [int(cut.get("axis", 1)), float(cut.get("at", 0.0)), String(cut.get("keep", "above"))]
			var part := cut_mesh(mi.mesh, local, cut, tag)
			if part != null:
				mi.mesh = part
			elif String(cut.get("keep", "above")) == "below":
				inst.free()                               # it cannot be cut: the other row wears the piece whole
				return null
		if twin:
			var image := mirror_mesh(mi.mesh, local, tag)
			if image == null:
				twin = false
			twins.append(image)
		found.append(mi)
	for i in found.size():
		var mi: MeshInstance3D = found[i]
		if twin:
			mi.mesh = twins[i]
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, skin(being_id, asset, form, s, mi.mesh.surface_get_material(s)))
		meshes.append(mi)
	inst.set_meta("twin_made", twin)
	return inst


## Where a row of the fit table puts the instance made for it.
static func placement(row: Dictionary, inst: Node3D) -> Transform3D:
	var xf := _xform(row)
	if bool(inst.get_meta("twin_made", false)):
		xf.basis.x = -xf.basis.x                # the mesh is the mirror image already; the placement must not mirror it again
	return xf


# --- on a rig ---------------------------------------------------------------------------------------------
func setup(m: CharModel, being_id: String, state: Dictionary) -> void:
	model = m
	being = being_id
	st = state
	refresh()
	_carry_blade()


func usable() -> bool:
	return model != null and is_instance_valid(model) and model.skel != null and not st.is_empty() and Gear.has_set(being)


## Where the skeleton sits inside the model (the model root carries the height scale).
func _skel_in_model() -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = model.skel
	while n != null and n != model.inst:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


func _attach(row: Dictionary, form: int) -> Dictionary:
	var bone := model.bone_index(String(row["bone"]))
	if bone == -1:
		return {}
	var meshes: Array = []
	var inst := piece(being, String(row["asset"]), form, meshes, row)
	if inst == null:
		return {}
	var att := BoneAttachment3D.new()
	model.skel.add_child(att)
	att.bone_idx = bone
	var holder := Node3D.new()
	att.add_child(holder)
	var base := (_skel_in_model() * model.skel.get_bone_global_rest(bone)).affine_inverse() * placement(row, inst)
	holder.transform = base
	holder.add_child(inst)
	for mi in meshes:
		model.adopt(mi)
	return {"att": att, "holder": holder, "base": base, "meshes": meshes}


func _take_off(slot: String) -> void:
	for part in _parts.get(slot, []):
		for mi in part["meshes"]:
			model.release(mi)
		if is_instance_valid(part["att"]):
			part["att"].queue_free()
	_parts.erase(slot)
	shown[slot] = 0
	hanging.erase(slot)


## Make what is drawn match the gear: put on, take off, change form, hang loose.
func refresh() -> void:
	if not usable():
		return
	for slot in Gear.SLOTS:
		var want := Gear.form(st, slot) if Gear.intact(st, slot) else 0
		if want == 0 and Gear.form(st, slot) > 0:
			_read_skin(slot, Gear.form(st, slot))
		if int(shown.get(slot, 0)) != want:
			_take_off(slot)
			if want > 0:
				var parts: Array = []
				for row in fits(being):
					if String(row["slot"]) == slot:
						var part := _attach(row, want)
						if not part.is_empty():
							parts.append(part)
				_parts[slot] = parts
				shown[slot] = want if parts.size() > 0 else 0
		var loose := want > 0 and Gear.low(st, slot)
		if loose != bool(hanging.get(slot, false)):
			hanging[slot] = loose
			for part in _parts.get(slot, []):
				var tilt := Transform3D(Basis.from_euler(ASKEW if loose else Vector3.ZERO), Vector3.ZERO)
				(part["holder"] as Node3D).transform = (part["base"] as Transform3D) * tilt


## A broken piece is not drawn, but it can be patched at a well or mended in the middle of play, and then it is
## drawn in the skin of its form at once. The textures that skin is made with (see skin) are read here, when the
## rig is set up with the piece broken, which is while a place is built, so that they are not read from disk at
## the well. A piece that breaks later was drawn before: its textures are kept already (Assets._tex_cache).
## The first form is the piece's own material, read with the model: it has nothing of its own to read.
func _read_skin(slot: String, form: int) -> void:
	if form == 3 and CLAD.has(being):
		Assets.texture(String(CLAD[being]["tex"]))
	if form != 2:
		return
	for row in fits(being):
		if String(row["slot"]) == slot:
			for part in ["albedo", "orm", "normal"]:
				Assets.texture("skin_%s_t2_%s" % [String(row["asset"]), part])


func count_drawn() -> int:
	var n := 0
	for slot in _parts:
		n += (_parts[slot] as Array).size()
	return n


## The middle of a worn piece in the world (the hero's chest if nothing is drawn there).
func where(slot: String) -> Vector3:
	var parts: Array = _parts.get(slot, [])
	if parts.is_empty() or not is_instance_valid(parts[0]["holder"]):
		return model.global_position + Vector3(0, model.height * 0.6, 0)
	var sum := Vector3.ZERO
	for part in parts:
		sum += (part["holder"] as Node3D).global_position
	return sum / float(parts.size())


## The piece in a slot has broken: what is drawn there comes off the body and flies.
## Returns how many models were thrown.
func break_off(slot: String, away: Vector3, into: Node, floor_y: float) -> int:
	var parts: Array = _parts.get(slot, [])
	var n := 0
	for part in parts:
		var holder: Node3D = part["holder"]
		if not is_instance_valid(holder) or into == null:
			continue
		for mi in part["meshes"]:
			model.release(mi)
		var gt := holder.global_transform
		var drop := Drop.new()
		into.add_child(drop)
		drop.global_position = gt.origin
		holder.get_parent().remove_child(holder)
		drop.add_child(holder)
		holder.global_transform = gt           # the drop itself only turns and shrinks; the piece keeps its size and facing
		var side := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		drop.vel = (G.flat(away).normalized() * randf_range(2.6, 4.2) + side * 1.4) + Vector3(0, randf_range(3.6, 5.2), 0)
		drop.spin_axis = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
		drop.spin = randf_range(5.0, 9.0)
		drop.floor_y = floor_y
		n += 1
		if is_instance_valid(part["att"]):
			part["att"].queue_free()
	_parts.erase(slot)
	shown[slot] = 0
	hanging.erase(slot)
	return n


func clear() -> void:
	for slot in _parts.keys():
		_take_off(slot)
	for held in [_blade, _shield]:
		if held != null and is_instance_valid(held):
			held.get_parent().queue_free()
	_blade = null
	_shield = null


# --- the Knight's sword and shield --------------------------------------------------------------------------
## What a being carries: the rows of the fit table with the slot "weapon" (in a hand) and "shield" (on a
## forearm). The Knight's are the owner's own sword and shield, two parts of one model, each cut from it by
## its row. They are not armour: they do not wear, break or change form.
func _carry_blade() -> void:
	if not usable():
		return
	for row in fits(being):
		var slot := String(row["slot"])
		if slot == "weapon" and _blade == null:
			_blade = _carry(row)
			if _blade != null and row.has("blade"):
				var b: Array = row["blade"]
				_blade_pts = [Vector3(b[0][0], b[0][1], b[0][2]), Vector3(b[1][0], b[1][1], b[1][2])]
		elif slot == "shield" and _shield == null:
			_shield = _carry(row)


## One carried model on its bone. Returns the node that holds it (in the model's own units), or null.
func _carry(row: Dictionary) -> Node3D:
	var bone := model.bone_index(String(row["bone"]))
	if bone == -1:
		return null
	var meshes: Array = []
	var inst := piece(being, String(row["asset"]), 1, meshes, row)
	if inst == null:
		return null
	var att := BoneAttachment3D.new()
	model.skel.add_child(att)
	att.bone_idx = bone
	var holder := Node3D.new()
	att.add_child(holder)
	holder.transform = (_skel_in_model() * model.skel.get_bone_global_rest(bone)).affine_inverse() * placement(row, inst)
	holder.add_child(inst)
	for mi in meshes:
		model.adopt(mi)
	return holder


func has_blade() -> bool:
	return _blade != null and is_instance_valid(_blade)


func has_shield() -> bool:
	return _shield != null and is_instance_valid(_shield)


## Two points along the blade, from near the guard to near the tip, for the sword's ribbon of light.
func blade_points() -> Array:
	var gt := _blade.global_transform
	return [gt * (_blade_pts[0] as Vector3), gt * (_blade_pts[1] as Vector3)]


# --- off the body -------------------------------------------------------------------------------------------
## A set standing by itself (the Armourer's stand): the pieces where they would sit on the body, on a
## wooden post instead of a body. `forms` says which form of each piece to show: {slot: 1..3} (0 = leave it off).
static func stand(being_id: String, forms: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "ArmourStand"
	var top := 0.0
	var mid := Vector3.ZERO
	var n := 0
	for row in stand_rows(being_id):
		var slot := String(row["slot"])
		if not Gear.SLOTS.has(slot):          # what a being carries is not on the stand
			continue
		var f := int(forms.get(slot, 0))
		if f <= 0:
			continue
		var meshes: Array = []
		var inst := piece(being_id, String(row["asset"]), f, meshes, row)
		if inst == null:
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		holder.transform = placement(row, inst)
		holder.add_child(inst)
		top = maxf(top, holder.position.y)
		if slot == "chest" or slot == "head":
			mid += holder.position
			n += 1
	if n > 0:
		# the post and its crossbar
		mid /= float(n)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.22, 0.15, 0.09)
		wood.roughness = 0.9
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.035
		pm.bottom_radius = 0.05
		pm.height = top
		post.mesh = pm
		post.material_override = wood
		post.position = Vector3(mid.x, top * 0.5, mid.z)
		root.add_child(post)
		var foot := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.26
		fm.bottom_radius = 0.3
		fm.height = 0.07
		foot.mesh = fm
		foot.material_override = wood
		foot.position = Vector3(mid.x, 0.035, mid.z)
		root.add_child(foot)
	return root


## A piece that has broken off: it flies, falls, bounces once or twice, lies there and is gone.
class Drop extends Node3D:
	const GRAVITY := 19.0
	var vel := Vector3.ZERO
	var spin_axis := Vector3.UP
	var spin := 6.0
	var floor_y := 0.0
	var life := 5.0
	var _t := 0.0
	var _rest := false

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		if not _rest:
			vel.y -= GRAVITY * delta
			global_position += vel * delta
			rotate(spin_axis, spin * delta)
			if global_position.y <= floor_y + 0.14 and vel.y < 0.0:
				global_position.y = floor_y + 0.14
				if absf(vel.y) < 1.8:
					_rest = true
				else:
					vel = Vector3(vel.x * 0.5, -vel.y * 0.32, vel.z * 0.5)
					spin *= 0.5
		if _t > life - 0.8:
			scale = Vector3.ONE * maxf((life - _t) / 0.8, 0.01)
