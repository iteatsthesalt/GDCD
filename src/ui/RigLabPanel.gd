class_name RigLabPanel
extends Modal
## Controls for the Rig Lab: character, clips, the ten effects, emitter focus, sliders.

var lab: RigLab
var _char: Label
var _clips: GridContainer
var _fx_buttons: Dictionary = {}
var _focus_buttons: Dictionary = {}
var _color_btn: Button
var _spin_btn: Button
var _armour_btn: Button
var _recipe: Label
var _drag := false


func _ready() -> void:
	UI.full(self)
	pauses = false
	# left: character and clips
	var left := UI.panel(Color(0.04, 0.04, 0.06, 0.9), Color(1.0, 0.55, 0.15, 0.35), 18)
	left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	left.offset_right = 420
	add_child(left)
	var lv := UI.vbox(8)
	left.add_child(lv)
	lv.add_child(UI.label("RIG LAB", 38, G.C_EMBER_HOT, true))
	lv.add_child(UI.wrapped("Motion, Mixamo names, bone-driven effects. Every character here is a Meshy model on Meshy's Mixamo skeleton.", 16, G.C_DIM, 380))
	lv.add_child(UI.rule())
	_char = UI.label("", 26, G.C_BONE, true)
	lv.add_child(_char)
	var nav := UI.hbox(8)
	lv.add_child(nav)
	nav.add_child(UI.button("< Prev", func(): lab.show_char(lab.index - 1), 20, 186))
	nav.add_child(UI.button("Next >", func(): lab.show_char(lab.index + 1), 20, 186))
	lv.add_child(UI.label("CLIPS", 16, G.C_DIM))
	_clips = GridContainer.new()
	_clips.columns = 2
	_clips.add_theme_constant_override("h_separation", 8)
	_clips.add_theme_constant_override("v_separation", 6)
	lv.add_child(_clips)
	lv.add_child(UI.label("SPEED", 16, G.C_DIM))
	lv.add_child(UI.slider(1.0, func(v): lab.speed = v, 0.1, 2.5, 0.05))
	_spin_btn = UI.button("Turntable: on", func():
		lab.spin = not lab.spin
		_spin_btn.text = "Turntable: %s" % ("on" if lab.spin else "off"), 20, 380)
	lv.add_child(_spin_btn)
	# a playable being can be dressed in each form of its armour, or shown bare
	_armour_btn = UI.button("", func():
		lab.set_armour((lab.armour + 1) % (Gear.FORMS + 1))
		_sync(), 20, 380)
	lv.add_child(_armour_btn)
	lv.add_child(UI.button("Effects Lab  ·  every effect in the game", func(): G.main.swap_lab_panel(true), 20, 380))
	lv.add_child(UI.button("Back to title", func(): G.main.to_title(), 22, 380))
	# right: effects
	var right := UI.panel(Color(0.04, 0.04, 0.06, 0.9), Color(1.0, 0.55, 0.15, 0.35), 18)
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -470
	add_child(right)
	var rv := UI.vbox(7)
	right.add_child(rv)
	rv.add_child(UI.label("EFFECTS", 16, G.C_DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	rv.add_child(grid)
	for id in RigFx.EFFECTS:
		var eid: String = id
		var b := UI.button(RigFx.LABELS[id][0], func():
			lab.toggle_effect(eid)
			_sync(), 20, 208)
		b.tooltip_text = RigFx.LABELS[id][1]
		grid.add_child(b)
		_fx_buttons[id] = b
	rv.add_child(UI.label("EMIT FROM", 16, G.C_DIM))
	var frow := GridContainer.new()
	frow.columns = 3
	frow.add_theme_constant_override("h_separation", 6)
	frow.add_theme_constant_override("v_separation", 6)
	rv.add_child(frow)
	for f in RigFx.FOCUS_ORDER:
		var fid: String = f
		var fb := UI.button(fid.capitalize() if fid != "full" else "Full body", func():
			lab.focus = fid
			lab.apply()
			_sync(), 18, 136)
		frow.add_child(fb)
		_focus_buttons[f] = fb
	rv.add_child(UI.label("DENSITY", 16, G.C_DIM))
	rv.add_child(UI.slider(80.0, func(v):
		lab.density = v
		lab.apply(), 12.0, 220.0, 4.0))
	rv.add_child(UI.label("NOISE", 16, G.C_DIM))
	rv.add_child(UI.slider(0.45, func(v):
		lab.noise_amt = v
		lab.apply(), 0.0, 1.0, 0.05))
	rv.add_child(UI.label("SIZE", 16, G.C_DIM))
	rv.add_child(UI.slider(1.0, func(v):
		lab.size_k = v
		lab.apply(), 0.4, 2.0, 0.05))
	_color_btn = UI.button("", func():
		lab.color_i = (lab.color_i + 1) % RigLab.COLORS.size()
		lab.apply()
		_sync(), 20, 424)
	rv.add_child(_color_btn)
	_recipe = UI.wrapped("", 15, G.C_DIM, 424)
	rv.add_child(_recipe)
	lab.changed = _rebuild
	_rebuild()
	focus_first()


func _rebuild() -> void:
	_char.text = "%s   (%d / %d)" % [String(lab.ids[lab.index]).replace("_", " ").capitalize(), lab.index + 1, lab.ids.size()]
	for c in _clips.get_children():
		c.queue_free()
	for c in lab.clips():
		var cid: String = c
		_clips.add_child(UI.button(cid, func():
			lab.play(cid)
			_sync(), 18, 186))
	_sync()


func _sync() -> void:
	for id in _fx_buttons:
		var on: bool = lab.effects_on.has(id)
		_fx_buttons[id].add_theme_color_override("font_color", G.C_EMBER_HOT if on else G.C_BONE)
		_fx_buttons[id].text = ("ON  " if on else "") + RigFx.LABELS[id][0]
	for f in _focus_buttons:
		_focus_buttons[f].add_theme_color_override("font_color", G.C_EMBER_HOT if lab.focus == f else G.C_BONE)
	_color_btn.text = "Color: %s" % RigLab.COLOR_NAMES[lab.color_i]
	_color_btn.add_theme_color_override("font_color", RigLab.COLORS[lab.color_i])
	_recipe.text = lab.recipe()
	var being := lab.being_shown()
	_armour_btn.disabled = being == ""
	if being == "":
		_armour_btn.text = "Armour: playable beings only"
	elif lab.armour == 0:
		_armour_btn.text = "Armour: off (the bare body)"
	else:
		_armour_btn.text = "Armour: %s %s" % [Gear.SETS[being]["forms"][lab.armour - 1], Gear.ROMAN[lab.armour - 1]]
		_armour_btn.add_theme_color_override("font_color", Gear.form_color(being, lab.armour))


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_drag = ev.pressed
	elif ev is InputEventMouseMotion and _drag:
		lab.holder.rotation.y += ev.relative.x * 0.01
		lab.spin = false
		_spin_btn.text = "Turntable: off"
	elif ev is InputEventScreenDrag:
		lab.holder.rotation.y += ev.relative.x * 0.01
