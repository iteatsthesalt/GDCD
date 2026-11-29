class_name CharModel
extends Node3D
## Wrapper around a rigged Meshy character: animation by logical name, hit flash, rim aura,
## and bone lookups for bone-driven VFX (hand trails, auras).

const LOOPING := ["idle", "walk", "run"]
const RIM_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 rim_color : source_color = vec4(0.2, 1.0, 0.9, 1.0);
uniform float rim_power = 3.0;
uniform float strength = 0.0;
uniform float flash = 0.0;
uniform float pulse = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);   // a status colouring the whole body; a = how much
uniform float tint_flicker = 0.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float p = 1.0 + pulse * sin(TIME * 4.0);
	float f2 = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float fl = 1.0 - tint_flicker * 0.5 * (0.5 + 0.5 * sin(TIME * 23.0 + sin(TIME * 7.0) * 3.0));
	float tk = tint.a * (0.22 + 0.78 * f2) * fl;
	ALBEDO = rim_color.rgb * f * strength * p + vec3(1.0, 0.95, 0.85) * flash + tint.rgb * tk;
	ALPHA = clamp(f * strength * p + flash + tk, 0.0, 1.0);
}
"""
const DISSOLVE_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool has_tex = false;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float amount = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.1, 1.0);
void fragment() {
	vec4 a = albedo;
	if (has_tex) {
		a *= texture(albedo_tex, UV);
	}
	float n = texture(noise_tex, UV * 2.5).r * 0.65 + texture(noise_tex, UV * 7.0).g * 0.35;
	float th = amount * 1.25 - 0.12;
	if (n < th) {
		discard;
	}
	float edge = 1.0 - smoothstep(th, th + 0.09, n);
	ALBEDO = mix(a.rgb, vec3(0.03, 0.025, 0.02), smoothstep(0.0, 0.7, amount) * 0.7);
	EMISSION = edge_color.rgb * edge * 5.0 * step(0.0005, amount);
	ROUGHNESS = 0.9;
}
"""

var info: Dictionary = {}
var inst: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var meshes: Array[MeshInstance3D] = []
var clips: Dictionary = {}
var current := ""
var placeholder := false
var height := 1.8
var _rim: ShaderMaterial
var _flash_tween: Tween
var _bone_cache: Dictionary = {}
static var _rim_shader: Shader
static var _dissolve_shader: Shader


func setup(instance: Node3D, asset_info: Dictionary, scale_factor: float) -> void:
	info = asset_info
	inst = instance
	add_child(inst)
	inst.scale = inst.scale * scale_factor
	height = float(info.get("height", 1.8)) * scale_factor
	var players := inst.find_children("*", "AnimationPlayer", true, false)
	if players.size() > 0:
		anim = players[0]
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if skels.size() > 0:
		skel = skels[0]
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		meshes.append(m)
		(m as MeshInstance3D).extra_cull_margin = 2.0
		# Tie every skinned mesh to the skeleton by name. Since Godot 4.6 a mesh no longer finds
		# its parent skeleton by default, and whether an imported scene spells the path out
		# depends on which engine version imported it and how the project was upgraded. Left to
		# chance, the result is a character frozen in its T-pose while its bones animate unseen.
		var mi := m as MeshInstance3D
		if skel != null and mi.skin != null and mi.skeleton.is_empty():
			mi.skeleton = mi.get_path_to(skel)
	if anim:
		var have := anim.get_animation_list()
		var wanted: Dictionary = info.get("anims", {})
		for logical in wanted:
			var clip := _resolve(String(wanted[logical]), have)
			if clip != "":
				clips[logical] = clip
	_make_rim()


func setup_placeholder(h: float) -> void:
	placeholder = true
	height = h
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = h * 0.2
	cap.height = h
	mi.mesh = cap
	mi.position.y = h * 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.45, 0.55)
	mi.material_override = m
	add_child(mi)
	meshes.append(mi)
	_make_rim()


func _resolve(want: String, have: PackedStringArray) -> String:
	if have.has(want):
		return want
	var low := want.to_lower()
	for h in have:
		if h.to_lower() == low:
			return h
	for h in have:
		if h.to_lower().ends_with(low) or h.to_lower().begins_with(low):
			return h
	return ""


func _make_rim() -> void:
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = RIM_SHADER
	_rim = ShaderMaterial.new()
	_rim.shader = _rim_shader
	for m in meshes:
		m.material_overlay = _rim


## Something worn on the rig (an armour piece, a sword) joins the body: from now on it flashes when
## the body is hit, takes its tints and auras, fades with it and burns away with it.
func adopt(mi: MeshInstance3D) -> void:
	if mi == null or meshes.has(mi):
		return
	meshes.append(mi)
	mi.extra_cull_margin = 2.0
	if _rim:
		mi.material_overlay = _rim
	mi.transparency = meshes[0].transparency if meshes.size() > 1 else 0.0


## ...and leaves it again (taken off, or broken off).
func release(mi: MeshInstance3D) -> void:
	meshes.erase(mi)
	if is_instance_valid(mi):
		mi.material_overlay = null
		mi.transparency = 0.0


## Run once per asset: loop the locomotion clips and remove baked forward travel so that
## gameplay code owns the movement.
func fix_animations() -> void:
	if anim == null:
		return
	for logical in clips:
		var a: Animation = anim.get_animation(clips[logical])
		if a == null:
			continue
		a.loop_mode = Animation.LOOP_LINEAR if LOOPING.has(logical) else Animation.LOOP_NONE
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var path := String(a.track_get_path(t))
			if not path.to_lower().ends_with("hips"):
				continue
			var n := a.track_get_key_count(t)
			if n < 2:
				continue
			var first: Vector3 = a.track_get_key_value(t, 0)
			for k in n:
				var v: Vector3 = a.track_get_key_value(t, k)
				a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


func has_clip(logical: String) -> bool:
	return clips.has(logical)


func clip_length(logical: String, fallback: float = 0.6) -> float:
	if anim and clips.has(logical):
		return anim.get_animation(clips[logical]).length
	return fallback


## Plays a logical animation. Returns its real duration in seconds at the given speed.
func play(logical: String, speed: float = 1.0, blend: float = 0.14, restart: bool = false) -> float:
	if anim == null or not clips.has(logical):
		current = logical
		return clip_length(logical) / max(speed, 0.01)
	var clip: String = clips[logical]
	if current == logical and anim.is_playing() and not restart:
		anim.speed_scale = speed
		return anim.get_animation(clip).length / max(speed, 0.01)
	current = logical
	anim.speed_scale = speed
	anim.play(clip, blend)
	if restart:
		anim.seek(0.0, true)
	return anim.get_animation(clip).length / max(speed, 0.01)


## Starts a clip part-way in. Meshy library clips carry long lead-ins and settles; gameplay code
## jumps straight to the part that matters (clip times come from tools/anim_timing.py).
func play_from(logical: String, start: float, speed: float = 1.0, blend: float = 0.06) -> void:
	current = logical
	if anim == null or not clips.has(logical):
		return
	var clip: String = clips[logical]
	var length: float = anim.get_animation(clip).length
	anim.speed_scale = speed
	anim.play(clip, blend)
	anim.seek(clamp(start, 0.0, max(length - 0.02, 0.0)), true)


func stop_at_end(logical: String) -> void:
	if anim and clips.has(logical):
		var a := anim.get_animation(clips[logical])
		anim.play(clips[logical])
		anim.seek(max(a.length - 0.02, 0.0), true)
		anim.pause()


func flash(amount: float = 0.85, time: float = 0.16) -> void:
	if _rim == null:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_rim.set_shader_parameter("flash", amount)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v): _rim.set_shader_parameter("flash", v), amount, 0.0, time)


func set_aura(color: Color, strength: float, pulse: float = 0.0) -> void:
	if _rim == null:
		return
	_rim.set_shader_parameter("rim_color", color)
	_rim.set_shader_parameter("strength", strength)
	_rim.set_shader_parameter("pulse", pulse)


func set_ghostly(alpha: float) -> void:
	for m in meshes:
		m.transparency = clamp(1.0 - alpha, 0.0, 1.0)


## A status colouring the whole body (frozen blue, burning orange ...). amount 0 takes it off.
func set_tint(color: Color, amount: float, flicker: float = 0.0) -> void:
	if _rim == null:
		return
	_rim.set_shader_parameter("tint", Color(color.r, color.g, color.b, clampf(amount, 0.0, 1.0)))
	_rim.set_shader_parameter("tint_flicker", flicker)


## The body burns away: its surface is eaten by noise with a glowing edge until nothing is left.
## Returns the time it takes, so the caller knows when to free the body.
func dissolve(time: float = 0.9, edge: Color = Color(1.0, 0.5, 0.1)) -> float:
	if _dissolve_shader == null:
		_dissolve_shader = Shader.new()
		_dissolve_shader.code = DISSOLVE_SHADER
	var mats: Array = []
	for m in meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			var sm := ShaderMaterial.new()
			sm.shader = _dissolve_shader
			sm.set_shader_parameter("noise_tex", FxParts.tex("n_cloud"))
			sm.set_shader_parameter("edge_color", edge)
			if src is BaseMaterial3D:
				var bm := src as BaseMaterial3D
				sm.set_shader_parameter("albedo", bm.albedo_color)
				if bm.albedo_texture != null:
					sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
					sm.set_shader_parameter("has_tex", true)
			m.set_surface_override_material(i, sm)
			mats.append(sm)
			FxParts.keep(sm, time + 5.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _rim:
		_rim.set_shader_parameter("strength", 0.0)
		_rim.set_shader_parameter("tint", Color(1, 1, 1, 0))
	var t := create_tween()
	t.tween_method(func(v: float):
		for sm in mats:
			sm.set_shader_parameter("amount", v), 0.0, 1.0, time)
	return time


func bone_index(hint: String) -> int:
	if skel == null:
		return -1
	if _bone_cache.has(hint):
		return _bone_cache[hint]
	var found := -1
	var low := hint.to_lower()
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).to_lower() == low:
			found = i
			break
	if found == -1:
		# Mixamo-named rigs: "mixamorig:RightHand" is imported as "mixamorig_RightHand"
		for i in skel.get_bone_count():
			var bn := skel.get_bone_name(i).to_lower()
			if bn.ends_with("_" + low) or bn.ends_with(":" + low):
				found = i
				break
	if found == -1:
		for i in skel.get_bone_count():
			if skel.get_bone_name(i).to_lower().contains(low):
				found = i
				break
	_bone_cache[hint] = found
	return found


## World position of a bone (falls back to a point on the body when there is no skeleton).
func bone_pos(hint: String, fallback_height: float = 0.6) -> Vector3:
	var i := bone_index(hint)
	if i == -1:
		return global_position + Vector3(0, height * fallback_height, 0)
	return (skel.global_transform * skel.get_bone_global_pose(i)).origin


func bone_xform(hint: String) -> Transform3D:
	var i := bone_index(hint)
	if i == -1:
		return global_transform.translated_local(Vector3(0, height * 0.6, 0))
	return skel.global_transform * skel.get_bone_global_pose(i)
