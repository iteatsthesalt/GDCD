class_name FxLabPanel
extends Modal
## The Effects Lab: every effect in the library, by group or by search. Pick one to play it on the
## stage and read what it is built from (its parts), where the game uses it and what it costs.

const TINTS := [["Its own colours", Color(0, 0, 0, 0)], ["Ember", Color(1.0, 0.55, 0.15)], ["Teal", Color(0.25, 0.95, 0.85)],
	["Crimson", Color(1.0, 0.2, 0.25)], ["Violet", Color(0.75, 0.4, 1.0)], ["Frost", Color(0.55, 0.85, 1.0)], ["Gold", Color(1.0, 0.85, 0.4)]]

var lab: RigLab
var cat := ""
var query := ""
var picked := ""
var loop := false
var tint_i := 0
var slow := false
var shown: Array = []            # ids in the list right now
var plays := 0
var _list: VBoxContainer
var _cat_buttons: Dictionary = {}
var _fx_buttons: Dictionary = {}
var _name: Label
var _where: Label
var _use: Label
var _parts: Label
var _facets: Label
var _cost: Label
var _count: Label
var _loop_btn: Button
var _tint_btn: Button
var _slow_btn: Button
var _filter_btn: Button
var _loop_t := 0.0


func _ready() -> void:
	UI.full(self)
	pauses = false
	# left: groups, search, the list
	var left := UI.panel(Color(0.04, 0.04, 0.06, 0.92), Color(1.0, 0.55, 0.15, 0.35), 18)
	left.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	left.offset_right = 470
	add_child(left)
	var lv := UI.vbox(8)
	left.add_child(lv)
	lv.add_child(UI.label("EFFECTS LAB", 38, G.C_EMBER_HOT, true))
	lv.add_child(UI.wrapped("Every effect in the game is a short list of parts (particles, rings, marks, light, sound, camera). Pick a group or type to search.", 16, G.C_DIM, 430))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	lv.add_child(grid)
	var all_b := UI.button("All", func(): pick_cat(""), 15, 138)
	grid.add_child(all_b)
	_cat_buttons[""] = all_b
	for c in FxLib.CATS:
		var cid: String = c[0]
		var b := UI.button(String(c[1]), func(): pick_cat(cid), 15, 138)
		b.clip_text = true
		grid.add_child(b)
		_cat_buttons[cid] = b
	var find := LineEdit.new()
	find.placeholder_text = "search: fire, slash, sound thunder, screen …"
	find.add_theme_font_size_override("font_size", 18)
	find.text_changed.connect(func(t: String): search(t))
	lv.add_child(find)
	_count = UI.label("", 15, G.C_DIM)
	lv.add_child(_count)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 300)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	_list = UI.vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var foot := UI.hbox(8)
	lv.add_child(foot)
	foot.add_child(UI.button("Rig Lab", func(): G.main.swap_lab_panel(false), 20, 205))
	foot.add_child(UI.button("Back to title", func(): G.main.to_title(), 20, 205))
	# right: the effect that is picked
	var right := UI.panel(Color(0.04, 0.04, 0.06, 0.92), Color(1.0, 0.55, 0.15, 0.35), 18)
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -480
	add_child(right)
	var rv := UI.vbox(9)
	right.add_child(rv)
	_name = UI.label("", 30, G.C_EMBER_HOT, true)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size.x = 430
	rv.add_child(_name)
	_where = UI.wrapped("", 16, G.C_DIM, 430)
	rv.add_child(_where)
	rv.add_child(UI.rule())
	rv.add_child(UI.label("WHERE THE GAME USES IT", 15, G.C_DIM))
	_use = UI.wrapped("", 19, G.C_BONE, 430)
	rv.add_child(_use)
	rv.add_child(UI.label("WHAT IT IS MADE OF", 15, G.C_DIM))
	_parts = UI.wrapped("", 17, G.C_BONE, 430)
	rv.add_child(_parts)
	_facets = UI.wrapped("", 15, G.C_BONE, 430)
	rv.add_child(_facets)
	_cost = UI.wrapped("", 15, G.C_DIM, 430)
	rv.add_child(_cost)
	rv.add_child(UI.rule())
	rv.add_child(UI.button("Play again", func(): play(), 22, 430))
	_loop_btn = UI.button("", func():
		loop = not loop
		_sync(), 20, 430)
	rv.add_child(_loop_btn)
	_tint_btn = UI.button("", func():
		tint_i = (tint_i + 1) % TINTS.size()
		_sync()
		play(), 20, 430)
	rv.add_child(_tint_btn)
	_slow_btn = UI.button("", func():
		slow = not slow
		Engine.time_scale = 0.25 if slow else 1.0
		_sync(), 20, 430)
	rv.add_child(_slow_btn)
	_filter_btn = UI.button("", func():
		Save.settings["filter"] = (int(Save.settings.get("filter", 0)) + 1) % PostFx.FILTERS.size()
		Save.mark()
		G.main.apply_settings()
		_sync(), 20, 430)
	rv.add_child(_filter_btn)
	rv.add_child(UI.wrapped("Screen effects, flashing, rumble and blood follow your Settings. The same list, with every item of the reference this pass worked from, is in docs/EFFECTS.md.", 14, G.C_DIM, 430))
	pick_cat("")
	focus_first()


func _exit_tree() -> void:
	if slow:
		Engine.time_scale = 1.0


func pick_cat(c: String) -> void:
	cat = c
	_refill()


func search(text: String) -> void:
	query = text.strip_edges().to_lower()
	_refill()


## Does an effect match the search? Every word must be found in its name, group, use or parts.
static func matches(id: String, q: String) -> bool:
	if q == "":
		return true
	var e: Dictionary = FxLib.all()[id]
	var hay := ("%s %s %s %s %s %s" % [id.replace("_", " "), String(e["name"]), String(e["cat"]), String(e["use"]), FxLib.describe(id),
		FxLib.facet_lines(id)]).to_lower()
	for word in q.split(" ", false):
		if hay.find(word) < 0:
			return false
	return true


func _refill() -> void:
	for c in _list.get_children():
		c.queue_free()
	_fx_buttons.clear()
	shown.clear()
	var defs := FxLib.all()
	var ids: Array = FxLib.ids(cat)
	ids.sort_custom(func(a, b): return String(defs[a]["name"]) < String(defs[b]["name"]))
	for id in ids:
		if not matches(id, query):
			continue
		var eid: String = id
		shown.append(eid)
		var b := UI.button(String(defs[eid]["name"]), func(): pick(eid), 18, 410)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_list.add_child(b)
		_fx_buttons[eid] = b
	_count.text = "%d of %d effects" % [shown.size(), defs.size()]
	if shown.is_empty():
		picked = ""
	if not shown.has(picked) and shown.size() > 0:
		pick(shown[0])
	else:
		_sync()


func pick(id: String) -> void:
	if not FxLib.has(id):
		return
	picked = id
	_sync()
	play()


func play() -> bool:
	if picked == "" or lab == null or not is_instance_valid(lab):
		return false
	plays += 1
	_loop_t = 0.0
	var played: bool = lab.play_fx(picked, 0.0, TINTS[tint_i][1])
	_sync()                         # the count on the panel includes this one
	return played


func _process(delta: float) -> void:
	if loop and picked != "":
		_loop_t += delta / maxf(Engine.time_scale, 0.05)
		if _loop_t > 2.2:
			play()


func _sync() -> void:
	for c in _cat_buttons:
		_cat_buttons[c].add_theme_color_override("font_color", G.C_EMBER_HOT if c == cat else G.C_BONE)
	for id in _fx_buttons:
		_fx_buttons[id].add_theme_color_override("font_color", G.C_EMBER_HOT if id == picked else G.C_BONE)
	_loop_btn.text = "Repeat: %s" % ("on" if loop else "off")
	_tint_btn.text = "Tint: %s" % String(TINTS[tint_i][0])
	_slow_btn.text = "Slow motion: %s" % ("on" if slow else "off")
	_filter_btn.text = "Screen filter: %s" % String(PostFx.FILTERS[clampi(int(Save.settings.get("filter", 0)), 0, PostFx.FILTERS.size() - 1)])
	if picked == "" or not FxLib.has(picked):
		_name.text = "Nothing matches"
		_where.text = ""
		_use.text = ""
		_parts.text = ""
		_facets.text = ""
		_cost.text = ""
		return
	var e: Dictionary = FxLib.all()[picked]
	var group := String(e["cat"])
	for c in FxLib.CATS:
		if String(c[0]) == group:
			group = String(c[1])
	_name.text = String(e["name"])
	_where.text = "%s   ·   id  %s" % [group, picked]
	_use.text = String(e["use"]).capitalize() if String(e["use"]).length() < 2 else String(e["use"]).substr(0, 1).to_upper() + String(e["use"]).substr(1)
	if picked.begins_with("cam_") and picked != "cam_death":
		_use.text += "  (Shown alone here; in play it rides on other effects.)"
	_parts.text = FxLib.describe(picked)
	_facets.text = FxLib.facet_lines(picked)
	var c2 := FxLib.cost(picked)
	var times := int(FxLib.played.get(picked, 0))
	_cost.text = "Cost %d  (%s)   ·   %d %s   ·   played %s this session" % [c2, "light" if c2 < 40 else ("medium" if c2 < 110 else "heavy"),
		(e["parts"] as Array).size(), "part" if (e["parts"] as Array).size() == 1 else "parts", "once" if times == 1 else "%d times" % times]
