class_name UI
extends RefCounted
## Shared look for every screen: bone-on-ink, ember for anything you can act on.

static var _title_font: Font
static var _body_font: Font


static func title_font() -> Font:
	if _title_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Palatino Linotype", "Book Antiqua", "Georgia", "DejaVu Serif", "Times New Roman", "serif"])
		f.font_weight = 600
		f.antialiasing = TextServer.FONT_ANTIALIASING_LCD
		_title_font = f
	return _title_font


static func body_font() -> Font:
	if _body_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Segoe UI", "Inter", "Helvetica Neue", "Noto Sans", "DejaVu Sans", "Arial", "sans-serif"])
		_body_font = f
	return _body_font


static func label(text: String, size: int = 24, color: Color = G.C_BONE, title: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font() if title else body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


static func wrapped(text: String, size: int = 22, color: Color = G.C_BONE, width: float = 0.0) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if width > 0.0:
		l.custom_minimum_size.x = width
	return l


static func box(color: Color = G.C_PANEL, border: Color = Color(1.0, 0.55, 0.15, 0.35), radius: int = 6, pad: int = 18, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func panel(color: Color = G.C_PANEL, border: Color = Color(1.0, 0.55, 0.15, 0.35), pad: int = 24) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, border, 8, pad))
	return p


static func button(text: String, cb: Callable, size: int = 26, min_w: float = 360.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, size * 2.1)
	b.add_theme_font_override("font", body_font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", G.C_BONE)
	b.add_theme_color_override("font_hover_color", G.C_EMBER_HOT)
	b.add_theme_color_override("font_focus_color", G.C_EMBER_HOT)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.43, 0.42))
	b.add_theme_stylebox_override("normal", box(Color(0.1, 0.1, 0.13, 0.9), Color(1, 1, 1, 0.08), 6, 10))
	b.add_theme_stylebox_override("hover", box(Color(0.16, 0.12, 0.1, 0.95), Color(1.0, 0.55, 0.15, 0.7), 6, 10))
	b.add_theme_stylebox_override("focus", box(Color(0.18, 0.12, 0.08, 0.95), Color(1.0, 0.6, 0.2, 1.0), 6, 10, 2))
	b.add_theme_stylebox_override("pressed", box(Color(0.3, 0.16, 0.06, 1.0), Color(1.0, 0.75, 0.3, 1.0), 6, 10, 2))
	b.add_theme_stylebox_override("disabled", box(Color(0.07, 0.07, 0.09, 0.8), Color(1, 1, 1, 0.04), 6, 10))
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func():
		Sfx.play("ui_click", -8.0)
		if cb.is_valid():
			cb.call())
	b.focus_entered.connect(func(): Sfx.play("ui_move", -16.0))
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	return b


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func spacer(h: float = 12.0, w: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	return c


static func rule(color: Color = Color(1.0, 0.55, 0.15, 0.4)) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 2)
	return r


static func slider(value: float, cb: Callable, min_v: float = 0.0, max_v: float = 1.0, step: float = 0.05) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(320, 30)
	s.value_changed.connect(func(v): cb.call(v))
	return s


static func picture(tex: Texture2D, min_size: Vector2 = Vector2.ZERO, cover: bool = true) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = min_size
	return t


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c
