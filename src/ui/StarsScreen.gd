class_name StarsScreen
extends Modal
## The Orrery: the shared constellation of 277 stars. Three branches, one per being, bridged
## where neighbours meet. Embers alone never open it: stars also want triumphs and time lived.

var read_only := false
var selected := "core"
var zoom := 0.52
var pan := Vector2.ZERO
var _drag := false
var _panel_w := 500.0
var _name: Label
var _kind: Label
var _desc: Label
var _cost: Label
var _why: Label
var _buy: Button
var _bank: Label
var _nav_cd := 0.0
var _pulse := 0.0


func _ready() -> void:
	UI.full(self)
	var side := UI.panel(Color(0.04, 0.04, 0.06, 0.95), Color(1.0, 0.55, 0.15, 0.4), 22)
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -_panel_w
	add_child(side)
	var v := UI.vbox(10)
	side.add_child(v)
	v.add_child(UI.label("THE ORRERY", 40, G.C_EMBER_HOT, true))
	_bank = UI.label("", 24, G.C_EMBER)
	v.add_child(_bank)
	v.add_child(UI.rule())
	_name = UI.label("", 30, G.C_BONE, true)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size.x = _panel_w - 60
	v.add_child(_name)
	_kind = UI.label("", 18, G.C_DIM)
	v.add_child(_kind)
	_desc = UI.wrapped("", 22, G.C_BONE, _panel_w - 60)
	_desc.custom_minimum_size.y = 130
	v.add_child(_desc)
	_cost = UI.label("", 24, G.C_EMBER_HOT)
	v.add_child(_cost)
	_why = UI.wrapped("", 19, Color(1.0, 0.5, 0.45), _panel_w - 60)
	_why.custom_minimum_size.y = 60
	v.add_child(_why)
	_buy = UI.button("Kindle", _on_buy, 26, _panel_w - 60)
	v.add_child(_buy)
	v.add_child(UI.button("Leave", close, 24, _panel_w - 60))
	v.add_child(UI.rule())
	for b in Stars.BRANCHES:
		var gate_txt := "%s: %d triumphs, %d min lived, %d stars" % [G.BEINGS[b]["name"], int(Save.meta["triumphs"].get(b, 0)),
			int(float(Save.meta["playtime"].get(b, 0.0)) / 60.0), Stars.owned_in(b)]
		v.add_child(UI.label(gate_txt, 17, G.BEINGS[b]["color"]))
	v.add_child(UI.wrapped("Tiers 3+ need 1 triumph, 5+ need 3 and 15 minutes, 7+ need 6 and 45 minutes, for that branch's being. A triumph is an elite, champion, Chaos Lord or boss slain. Other beings' stars count at half strength.", 16, G.C_DIM, _panel_w - 60))
	v.add_child(UI.wrapped("Drag to pan, wheel to zoom, arrows or stick to move between stars.", 16, G.C_DIM, _panel_w - 60))
	_refresh()
	_buy.grab_focus.call_deferred()


func _map_center() -> Vector2:
	return Vector2((size.x - _panel_w) * 0.5, size.y * 0.5)


func _to_screen(p: Vector2) -> Vector2:
	return _map_center() + (p + pan) * zoom


func _refresh() -> void:
	var n: Dictionary = Stars.nodes[selected]
	_bank.text = "%d embers banked" % int(Save.bank["embers"])
	_name.text = n["name"]
	var branch: String = n["branch"]
	var owner_txt := "The First Ember"
	if G.BEINGS.has(branch):
		owner_txt = "%s · tier %d %s" % [G.BEINGS[branch]["title"], int(n["tier"]), String(n["kind"])]
	elif branch.begins_with("bridge"):
		var sides: Array = n.get("sides", [])
		owner_txt = "Bridge · %s and %s · tier %d %s" % [G.BEINGS[sides[0]]["name"], G.BEINGS[sides[1]]["name"], int(n["tier"]), String(n["kind"])]
	_kind.text = owner_txt
	_desc.text = Stars.describe(selected)
	var owned := Stars.owned(selected)
	_cost.text = "Kindled" if owned else "%d embers" % int(n["cost"])
	var why := "" if owned else Stars.blocked_reason(selected)
	_why.text = why
	_buy.disabled = owned or why != "" or read_only
	_buy.text = "Kindle" if not read_only else "Kindle at the Orrery in Lastlight"
	queue_redraw()


func _on_buy() -> void:
	if read_only:
		return
	if Stars.buy(selected):
		Sfx.play("buy", -2.0)
		if G.main:
			G.main.stars_changed()
	else:
		Sfx.play("deny", -8.0)
	_refresh()


func _process(delta: float) -> void:
	_pulse += delta
	_nav_cd = max(0.0, _nav_cd - delta)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length() > 0.5 and _nav_cd <= 0.0:
		_nav_cd = 0.16
		_navigate(dir.normalized())
	queue_redraw()


func _navigate(dir: Vector2) -> void:
	var from: Vector2 = Stars.nodes[selected]["pos"]
	var best := ""
	var best_score := 1e12
	for id in Stars.order:
		if id == selected:
			continue
		var d: Vector2 = Stars.nodes[id]["pos"] - from
		var l := d.length()
		if l < 1.0:
			continue
		var c := d.normalized().dot(dir)
		if c < 0.35:
			continue
		var score := l * (1.0 + 2.5 * (1.0 - c))
		if score < best_score:
			best_score = score
			best = id
	if best != "":
		selected = best
		Sfx.play("ui_move", -16.0)
		# keep the chosen star in view
		var sp := _to_screen(Stars.nodes[selected]["pos"])
		var area := Rect2(80, 80, size.x - _panel_w - 160, size.y - 160)
		if not area.has_point(sp):
			pan = -Stars.nodes[selected]["pos"]
		_refresh()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb: InputEventMouseButton = ev
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom = clamp(zoom * 1.12, 0.3, 1.6)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom = clamp(zoom / 1.12, 0.3, 1.6)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit := _pick(mb.position)
				if hit != "":
					if hit == selected and mb.double_click:
						_on_buy()
					selected = hit
					Sfx.play("ui_move", -14.0)
					_refresh()
				else:
					_drag = true
			else:
				_drag = false
	elif ev is InputEventMouseMotion and _drag:
		var mm: InputEventMouseMotion = ev
		pan += mm.relative / zoom
	elif ev is InputEventScreenDrag:
		var sd: InputEventScreenDrag = ev
		pan += sd.relative / zoom


func _pick(at: Vector2) -> String:
	var best := ""
	var best_d := 26.0
	for id in Stars.order:
		var d := _to_screen(Stars.nodes[id]["pos"]).distance_to(at)
		if d < best_d:
			best_d = d
			best = id
	return best


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.012, 0.03, 0.97))
	# faint rings, one per tier
	var c := _to_screen(Vector2.ZERO)
	for t in range(1, Stars.TIERS + 1):
		draw_arc(c, (130.0 + t * 92.0) * zoom, 0, TAU, 96, Color(1, 1, 1, 0.035), 1.0)
	# links
	for id in Stars.order:
		var n: Dictionary = Stars.nodes[id]
		var a := _to_screen(n["pos"])
		for other in n["links"]:
			if String(other) < id:
				continue
			var b := _to_screen(Stars.nodes[other]["pos"])
			var both: bool = Stars.owned(id) and Stars.owned(other)
			var one: bool = Stars.owned(id) or Stars.owned(other)
			var col := Color(1.0, 0.75, 0.35, 0.9) if both else (Color(1.0, 0.6, 0.25, 0.4) if one else Color(1, 1, 1, 0.07))
			draw_line(a, b, col, 2.4 if both else 1.2)
	# stars
	for id in Stars.order:
		var n: Dictionary = Stars.nodes[id]
		var p := _to_screen(n["pos"])
		if p.x < -40 or p.y < -40 or p.x > size.x - _panel_w + 40 or p.y > size.y + 40:
			continue
		var kind: String = n["kind"]
		var r := 6.0
		if kind == "notable":
			r = 9.5
		elif kind == "keystone":
			r = 14.0
		elif kind == "core":
			r = 18.0
		r *= clamp(zoom / 0.52, 0.7, 1.8)
		var base := Color(0.8, 0.8, 0.85)
		var branch: String = n["branch"]
		var bi := Stars.BRANCHES.find(branch)
		if bi >= 0:
			base = Stars.BRANCH_COLORS[bi]
		elif branch.begins_with("bridge"):
			base = Color(0.95, 0.9, 0.7)
		elif kind == "core":
			base = G.C_EMBER_HOT
		if Stars.owned(id):
			draw_circle(p, r + 5.0, Color(base.r, base.g, base.b, 0.22))
			draw_circle(p, r, base)
			draw_circle(p, r * 0.45, Color(1, 1, 1, 0.9))
		else:
			var open: bool = Stars.blocked_reason(id) == "" if _near_owned(n) else false
			if open:
				var pulse := 0.6 + 0.4 * sin(_pulse * 4.0)
				draw_circle(p, r + 3.0, Color(base.r, base.g, base.b, 0.25 * pulse))
				draw_circle(p, r, Color(0.05, 0.05, 0.08))
				draw_arc(p, r, 0, TAU, 24, Color(base.r, base.g, base.b, 0.95), 2.2)
			else:
				draw_circle(p, r, Color(0.07, 0.07, 0.1))
				draw_arc(p, r, 0, TAU, 20, Color(base.r, base.g, base.b, 0.3 if _near_owned(n) else 0.14), 1.2)
		if kind == "keystone":
			draw_arc(p, r + 4.0, 0, TAU, 28, Color(base.r, base.g, base.b, 0.5), 1.4)
	var sp := _to_screen(Stars.nodes[selected]["pos"])
	draw_arc(sp, 24.0 + 3.0 * sin(_pulse * 5.0), 0, TAU, 40, Color(1, 1, 1, 0.9), 2.0)
	# branch names
	var f := UI.title_font()
	for i in Stars.BRANCHES.size():
		var ang := deg_to_rad(-90.0 + i * 120.0)
		var lp := _to_screen(Vector2(cos(ang), sin(ang)) * 980.0)
		var txt: String = G.BEINGS[Stars.BRANCHES[i]]["title"]
		draw_string(f, lp - Vector2(180, 0), txt, HORIZONTAL_ALIGNMENT_CENTER, 360, 26, Stars.BRANCH_COLORS[i])
	draw_string(UI.body_font(), Vector2(40, 50), "%d of %d stars kindled" % [Save.data["stars"]["owned"].size(), Stars.count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, G.C_BONE)


func _near_owned(n: Dictionary) -> bool:
	for l in n["links"]:
		if Stars.owned(l):
			return true
	return false
