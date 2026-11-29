class_name Touch
extends Control
## On-screen controls for touch screens: a floating stick on the left, action buttons on the
## right, and a drag anywhere else on the right half turns the camera.

const LOOK_RAD := 0.0052         # radians of turn per pixel dragged, at look speed 1

const BUTTONS := [
	["lock", Vector2(-275, -435), 46.0, "LOCK", Color(1.0, 0.85, 0.55)],
	["attack", Vector2(-170, -190), 86.0, "ATK", Color(1.0, 0.6, 0.2)],
	["heavy", Vector2(-330, -120), 62.0, "HVY", Color(1.0, 0.35, 0.25)],
	["dodge", Vector2(-120, -360), 62.0, "ROLL", Color(0.6, 0.8, 1.0)],
	["flask", Vector2(-300, -300), 54.0, "FLASK", Color(0.6, 1.0, 0.6)],
	["interact", Vector2(-470, -220), 54.0, "USE", Color(1.0, 0.9, 0.5)],
	["swap", Vector2(-460, -80), 46.0, "SWAP", Color(0.8, 0.6, 1.0)],
	["art", Vector2(-430, -350), 50.0, "ART", Color(1.0, 0.75, 0.3)],
]

var active := false
var move := Vector2.ZERO
var interact_held := false
var _pressed: Dictionary = {}
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _fingers: Dictionary = {}       # touch index -> button name
var _look_id := -1                  # the finger that is turning the camera


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = bool(Save.settings.get("touch", false)) or DisplayServer.is_touchscreen_available()
	visible = active


func set_active(on: bool) -> void:
	active = on
	visible = on
	if not on:
		move = Vector2.ZERO
		_stick_id = -1
		_look_id = -1
		_fingers.clear()
		interact_held = false


func take() -> Dictionary:
	var out := _pressed.duplicate()
	_pressed.clear()
	return out


func _button_at(pos: Vector2) -> String:
	for b in BUTTONS:
		var c: Vector2 = size + b[1]
		if pos.distance_to(c) <= float(b[2]) * 1.15:
			return b[0]
	return ""


func _input(ev: InputEvent) -> void:
	if not active:
		return
	if G.main and G.main.ui_blocks_input():
		return
	if ev is InputEventScreenTouch:
		var t: InputEventScreenTouch = ev
		if t.pressed:
			if t.position.x > size.x - 110 and t.position.y < 110:
				var p := InputEventAction.new()
				p.action = "pause"
				p.pressed = true
				Input.parse_input_event(p)
				return
			var name_hit := _button_at(t.position)
			if name_hit != "":
				_fingers[t.index] = name_hit
				if name_hit == "swap" or name_hit == "lock":
					var a := InputEventAction.new()
					a.action = name_hit
					a.pressed = true
					Input.parse_input_event(a)
				else:
					_pressed[name_hit] = true
				if name_hit == "interact":
					interact_held = true
			elif t.position.x < size.x * 0.5 and _stick_id == -1:
				_stick_id = t.index
				_stick_origin = t.position
				_stick_pos = t.position
			elif t.position.x >= size.x * 0.5 and _look_id == -1:
				_look_id = t.index          # a finger on open screen to the right: it turns the view
		else:
			if t.index == _look_id:
				_look_id = -1
			if t.index == _stick_id:
				_stick_id = -1
				move = Vector2.ZERO
			if _fingers.has(t.index):
				if _fingers[t.index] == "interact":
					interact_held = false
				_fingers.erase(t.index)
		queue_redraw()
	elif ev is InputEventScreenDrag:
		var d: InputEventScreenDrag = ev
		if d.index == _stick_id:
			_stick_pos = d.position
			var v := (_stick_pos - _stick_origin) / 90.0
			move = v.limit_length(1.0)
			queue_redraw()
		elif d.index == _look_id and G.main and G.main.in_play() and G.main.level:
			var k: float = LOOK_RAD * float(Save.settings.get("look", 1.0))
			var inv: float = -1.0 if bool(Save.settings.get("invert_y", false)) else 1.0
			G.main.level.cam.look(d.relative.x * k, d.relative.y * k * inv)


func _draw() -> void:
	if not active:
		return
	var f := UI.body_font()
	for b in BUTTONS:
		var c: Vector2 = size + b[1]
		var col: Color = b[4]
		var held: bool = _fingers.values().has(b[0])
		draw_circle(c, float(b[2]), Color(col.r, col.g, col.b, 0.34 if held else 0.14))
		draw_arc(c, float(b[2]), 0, TAU, 40, Color(col.r, col.g, col.b, 0.7), 2.5)
		draw_string(f, c + Vector2(-float(b[2]), 7), b[3], HORIZONTAL_ALIGNMENT_CENTER, float(b[2]) * 2.0, 20, Color(1, 1, 1, 0.85))
	if _stick_id != -1:
		draw_circle(_stick_origin, 90.0, Color(1, 1, 1, 0.08))
		draw_arc(_stick_origin, 90.0, 0, TAU, 40, Color(1, 1, 1, 0.4), 2.0)
		draw_circle(_stick_origin + move * 90.0, 38.0, Color(1, 1, 1, 0.3))
	draw_string(f, Vector2(size.x - 86, 62), "II", HORIZONTAL_ALIGNMENT_CENTER, 60, 34, Color(1, 1, 1, 0.6))
