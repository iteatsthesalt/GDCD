class_name Modal
extends Control
## A screen that sits over the game. Main keeps a stack of these and pauses the world under them.

signal closed

var pauses := true
var closable := true
var body: VBoxContainer
var panel_node: PanelContainer


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP


static func make(title: String, width: float = 900.0, dim: float = 0.74, subtitle: String = "") -> Modal:
	var m := Modal.new()
	UI.full(m)
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.01, dim)
	UI.full(bg)
	m.add_child(bg)
	var center := CenterContainer.new()
	UI.full(center)
	m.add_child(center)
	var p := UI.panel()
	p.custom_minimum_size.x = width
	center.add_child(p)
	m.panel_node = p
	m.body = UI.vbox(14)
	p.add_child(m.body)
	if title != "":
		m.body.add_child(UI.label(title, 42, G.C_EMBER_HOT, true))
		if subtitle != "":
			m.body.add_child(UI.wrapped(subtitle, 20, G.C_DIM, width - 60.0))
		m.body.add_child(UI.rule())
	return m


func close() -> void:
	if is_queued_for_deletion():
		return
	Sfx.play("ui_back", -10.0)
	closed.emit()
	queue_free()


func focus_first() -> void:
	_focus.call_deferred()


func _focus() -> void:
	if not is_inside_tree():
		return
	for b in find_children("*", "Button", true, false):
		if not b.disabled and b.is_visible_in_tree():
			b.grab_focus()
			return


func add(c: Control) -> Control:
	body.add_child(c)
	return c


func add_close(text: String = "Close") -> Button:
	var b := UI.button(text, close)
	body.add_child(b)
	return b
