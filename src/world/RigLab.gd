class_name RigLab
extends Level
## Lumen Rig, in engine. Put any of the game's Meshy characters on the stage, play any of its
## clips, and switch the ten bone-driven effects on and off, with the same emitter presets
## (full body, hands, feet, head, spine) and the same density / noise / size controls.

const COLORS := [Color(0.88, 0.48, 0.27), Color(1.0, 0.55, 0.15), Color(0.2, 0.95, 0.85), Color(0.95, 0.15, 0.2),
	Color(0.75, 0.4, 1.0), Color(0.5, 0.85, 1.0), Color(1.0, 0.85, 0.35), Color(0.5, 1.0, 0.4)]
const COLOR_NAMES := ["Copper", "Ember", "Teal", "Crimson", "Violet", "Ice", "Gold", "Venom"]

var ids: Array = []
var index := 0
var model: CharModel
var rig: RigFx
var holder: Node3D
var anchor: Node3D
var clip := "idle"
var speed := 1.0
var spin := true
var color_i := 0
var effects_on: Array = ["aura", "trail"]
var focus := "hands"
var size_k := 1.0
var density := 80.0
var noise_amt := 0.45
var changed: Callable
var fx_mode := false             # the Effects Lab: library effects on the stage instead of a character
var last_fx := ""
var armour := 1                  # the form of its set a playable being wears on the stage (0 = the bare body)
var worn: GearRig


func setup_lab() -> void:
	biome = "lab"
	danger = false
	Sfx.set_space("lab")
	setup_environment("mine")
	env.environment.ambient_light_energy = 0.9
	env.environment.fog_density = 0.008
	env.environment.volumetric_fog_enabled = false
	env.environment.background_color = Color(0.03, 0.035, 0.045)
	glow_base = 0.7
	apply_bloom()
	env.environment.ssao_enabled = false
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-40, 150, 0)
	fill.visible = false             # the stage has its own key and rim lights
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 3.6
	cyl.bottom_radius = 3.8
	cyl.height = 0.3
	cyl.radial_segments = 64
	disc.mesh = cyl
	disc.name = "Floor"
	disc.position.y = -0.15
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.12)
	m.roughness = 0.95
	m.metallic = 0.0
	disc.material_override = m
	add_child(disc)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 3.55
	torus.outer_radius = 3.62
	ring.mesh = torus
	ring.material_override = Fx.glow_mat(COLORS[0], 1.3)
	ring.position.y = 0.02
	ring.name = "Ring"
	add_child(ring)
	var key := SpotLight3D.new()
	key.light_energy = 4.0
	key.spot_range = 16.0
	key.spot_angle = 38.0
	key.shadow_enabled = true
	key.position = Vector3(2.5, 5.5, 5.0)
	add_child(key)
	key.look_at(Vector3(0, 1.0, 0))
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.5, 0.7, 1.0)
	rim.light_energy = 3.0
	rim.omni_range = 9.0
	rim.position = Vector3(-2.5, 2.6, -3.2)
	add_child(rim)
	holder = Node3D.new()
	add_child(holder)
	anchor = Node3D.new()
	add_child(anchor)
	cam.mode = "fixed"               # a stage shot from the front, not the play camera
	cam.cam.fov = 40.0
	cam.target = anchor
	cam.offset = Vector3(0, 0.55, 5.4)
	for b in G.BEING_ORDER:              # the playable beings first, in their own order
		var first := String(G.BEINGS[b]["model"])
		if Assets.chars.has(first):
			ids.append(first)
	var rest: Array = Assets.chars.keys()
	rest.sort()
	for id in rest:
		if not ids.has(id):
			ids.append(id)
	show_char(0)
	cam.snap()


func show_char(i: int) -> void:
	if ids.is_empty():
		return
	index = wrapi(i, 0, ids.size())
	if rig:
		rig.queue_free()
	if worn != null and is_instance_valid(worn):
		worn.queue_free()
	worn = null
	if model:
		model.queue_free()
	Assets.clear_cache()      # one character in memory at a time
	var tall := -1.0             # a playable being stands as tall as it does in play
	var b := being_shown()
	if b != "":
		tall = float(G.BEINGS[b].get("height", -1.0))
	model = Assets.character(ids[index], tall)
	holder.add_child(model)
	var h: float = model.height
	anchor.position = Vector3(0, h * 0.5 - 0.9, 0)
	cam.zoom_target = clamp(h / 1.8, 0.75, 1.7)
	rig = RigFx.new()
	rig.setup(model, COLORS[color_i], focus)
	rig.size = size_k
	rig.density = density
	rig.noise_amt = noise_amt
	add_child(rig)
	rig.set_effects(effects_on)
	if not model.has_clip(clip):
		clip = "idle"
	play(clip)
	set_armour(armour)
	if changed.is_valid():
		changed.call()


## The being whose body is on the stage ("" for everything that is not playable).
func being_shown() -> String:
	if ids.is_empty():
		return ""
	for b in G.BEINGS:
		if String(G.BEINGS[b]["model"]) == String(ids[index]):
			return b
	return ""


## Dress the being on the stage in a form of its armour: 1..3, or 0 for the bare body.
## (The Knight keeps his sword in hand either way.)
func set_armour(form: int) -> void:
	armour = clampi(form, 0, Gear.FORMS)
	if worn != null and is_instance_valid(worn):
		worn.clear()
		worn.queue_free()
	worn = null
	var b := being_shown()
	if b == "" or model == null or model.placeholder:
		return
	var st := Gear.fresh()
	for slot in Gear.SLOTS:
		if armour == 0:
			Gear.change(st, slot, 0)
		else:
			st[slot]["dur"][armour - 1] = Gear.dur_max(slot, armour)
			Gear.change(st, slot, armour)
	worn = GearRig.new()
	add_child(worn)
	worn.setup(model, b, st)


## The Effects Lab shares the stage: the character steps off, the camera stands back, and library
## effects are played in the middle of a wider floor.
func set_fx_mode(on: bool) -> void:
	fx_mode = on
	holder.visible = not on
	if rig:
		rig.set_effects([] if on else effects_on)
	var floor_disc := get_node_or_null("Floor") as MeshInstance3D
	if floor_disc:
		floor_disc.scale = Vector3(2.4, 1.0, 2.4) if on else Vector3.ONE
		# effects are judged on the kind of floor they will be seen on: lit dungeon stone, not a black stage
		var m := StandardMaterial3D.new()
		m.roughness = 0.95
		if on:
			m.albedo_color = Color(1.5, 1.5, 1.55)
			var t := Assets.texture("tex_mine_floor")
			if t != null:
				m.albedo_texture = t
				m.uv1_triplanar = true
				m.uv1_scale = Vector3(0.25, 0.25, 0.25)
				var nt := Assets.texture("tex_mine_floor_n")
				if nt != null:
					m.normal_enabled = true
					m.normal_texture = nt
			else:
				m.albedo_color = Color(0.3, 0.3, 0.33)
		else:
			m.albedo_color = Color(0.1, 0.1, 0.12)
		floor_disc.material_override = m
	env.environment.ambient_light_energy = 1.5 if on else 0.9
	env.environment.background_color = Color(0.05, 0.055, 0.07) if on else Color(0.03, 0.035, 0.045)
	var ring := get_node_or_null("Ring") as MeshInstance3D
	if ring:
		ring.visible = not on
	if on:
		anchor.position = Vector3(0, 1.1, 0)
		cam.offset = Vector3(0, 1.7, 11.5)
		cam.zoom_target = 1.0
	else:
		cam.offset = Vector3(0, 0.55, 5.4)
		if model:
			anchor.position = Vector3(0, model.height * 0.5 - 0.9, 0)
			cam.zoom_target = clamp(model.height / 1.8, 0.75, 1.7)
	cam.snap()


## Play a library effect on the stage (at `x` metres left or right of the middle).
func play_fx(id: String, x: float = 0.0, col: Color = Color(0, 0, 0, 0), quiet: bool = false) -> bool:
	var p := Vector3(x, 0, 0)
	last_fx = id
	return FxLib.play(self, id, p, {"dir": Vector3(0, 0, 1), "to": p + Vector3(2.6, 1.2, 0), "color": col if col.a > 0.0 else COLORS[color_i], "quiet": quiet})


func clips() -> Array:
	return model.clips.keys() if model else []


func play(c: String) -> void:
	clip = c
	if model:
		model.play(c, speed, 0.15, true)


func toggle_effect(id: String) -> void:
	if effects_on.has(id):
		effects_on.erase(id)
	else:
		effects_on.append(id)
	rig.set_effects(effects_on)


func apply() -> void:
	## Push color / focus / size / density / noise to the rig.
	rig.color = COLORS[color_i]
	rig.focus = focus
	rig.size = size_k
	rig.density = density
	rig.noise_amt = noise_amt
	rig.refresh()
	var ring := get_node_or_null("Ring")
	if ring:
		ring.material_override = Fx.glow_mat(COLORS[color_i], 1.3)


func recipe() -> String:
	## The current shot as text, the way the studio writes it.
	return "\n".join([
		"Lumen Rig shot (Godot)",
		"character %s · clip %s @ %.2fx" % [ids[index], clip, speed],
		"effects %s" % (", ".join(effects_on) if effects_on.size() > 0 else "none"),
		"emitters %s" % focus,
		"density %d  noise %.2f  size %.2f" % [int(density), noise_amt, size_k],
		"Bones use mixamorig names. Effects read the posed skeleton every frame.",
	])


func _process(delta: float) -> void:
	if spin and holder:
		holder.rotation.y += delta * 0.35
	if model and model.anim and not model.anim.is_playing():
		model.play(clip, speed, 0.1, true)
	if model and model.anim:
		model.anim.speed_scale = speed
