class_name RiseScreen
extends Modal
## Rise from Ashes: other worlds, other deaths of the same being, gathered into one more body.
## Slow cross-faded vistas with a line of narration each; any button moves on.

var lines: Array = []
var on_done: Callable
var _i := -1
var _t := 0.0
var _pics: Array = []
var _cur := 0
var _label: Label
var _hint: Label
var _order: Array = []
var _done := false


static func make_rise(text_lines: Array, done: Callable) -> RiseScreen:
	var r := RiseScreen.new()
	r.lines = text_lines
	r.on_done = done
	r.closable = false
	return r


func _ready() -> void:
	UI.full(self)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0)
	add_child(UI.full(bg))
	for i in 2:
		var p := UI.picture(null)
		UI.full(p)
		p.modulate.a = 0.0
		add_child(p)
		_pics.append(p)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	add_child(UI.full(shade))
	_label = UI.label("", 44, G.C_BONE, true)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_left = 220
	_label.offset_right = -220
	_label.offset_top = 520
	_label.add_theme_constant_override("outline_size", 10)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_child(_label)
	_hint = UI.label("press any button", 18, Color(1, 1, 1, 0.45))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.position += Vector2(-240, -50)
	add_child(_hint)
	for k in Assets.textures:
		if String(k).begins_with("vista_"):
			_order.append(k)
	_order.shuffle()
	Sfx.play("rise", -2.0)
	_next()


func _next() -> void:
	if _done:
		return
	_i += 1
	if _i >= lines.size():
		_done = true
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.6)
		t.tween_callback(func():
			if on_done.is_valid():
				on_done.call()
			closed.emit()
			queue_free())
		return
	_t = 0.0
	var old: TextureRect = _pics[_cur]
	_cur = 1 - _cur
	var cur: TextureRect = _pics[_cur]
	if _order.size() > 0:
		cur.texture = Assets.texture(_order[_i % _order.size()])
	cur.scale = Vector2.ONE
	move_child(cur, 2)
	var t2 := create_tween()
	t2.set_parallel(true)
	t2.tween_property(cur, "modulate:a", 0.85, 1.1)
	t2.tween_property(old, "modulate:a", 0.0, 1.1)
	_label.modulate.a = 0.0
	_label.text = String(lines[_i])
	t2.tween_property(_label, "modulate:a", 1.0, 0.9).set_delay(0.3)


func _process(delta: float) -> void:
	_t += delta
	var cur: TextureRect = _pics[_cur]
	cur.pivot_offset = cur.size * 0.5
	cur.scale = Vector2.ONE * (1.0 + 0.012 * _t)
	if _t > 5.6 or (G.autotest and _t > 0.3):
		_next()


func _input(ev: InputEvent) -> void:
	if _done or _t < 0.45:
		return
	var go := false
	if ev is InputEventKey and ev.pressed and not ev.echo:
		go = true
	elif ev is InputEventMouseButton and ev.pressed:
		go = true
	elif ev is InputEventJoypadButton and ev.pressed:
		go = true
	elif ev is InputEventScreenTouch and ev.pressed:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		_next()
