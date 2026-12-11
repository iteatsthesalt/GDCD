class_name Hud
extends Control
## Everything drawn over the game while you play: health, stamina, flasks, embers carried and
## banked, the prompt for whatever is in reach, boss bars, the map, banners and toasts.

var main
var fade := 0.0                  # 1 = black
var _hurt := 0.0
var _toasts: Array = []          # [text, color, time_left, total]
var _banner := ""
var _banner_sub := ""
var _banner_t := 0.0
var _banner_len := 3.6
var boss_ref
var _vignette: GradientTexture2D
var _beat := 0.0
var _ember_shown := 0.0
var _bank_shown := 0.0
var show_help := 12.0
var _hp_lag := 1.0
var _hp_seen := 1.0
var _heal_flash := 0.0
var _hurt_arcs: Array = []       # [screen direction, seconds left]
var _gains: Array = []           # [amount, seconds left]
var _level_t := 0.0
var _level_n := 0
var _combo_seen := 0
var _combo_punch := 0.0
var _jolt := Vector2.ZERO        # the whole HUD kicks when you are hit
var counts: Dictionary = {}      # what the HUD has been asked to show (self-test)
var _art_flash := 0.0            # the Ember Art has just filled
var record_texts := false        # self-test (ScreenRules): keep where each string of a frame was drawn
var texts: Array = []            # with record_texts on: [text, rect] of every string drawn in the last frame


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 0, 0, 0), Color(1, 0, 0, 0), Color(0.9, 0.0, 0.05, 1.0)])
	_vignette = GradientTexture2D.new()
	_vignette.gradient = g
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(0.5, 0.5)
	_vignette.fill_to = Vector2(1.0, 1.0)
	_vignette.width = 256
	_vignette.height = 256


func hurt_flash() -> void:
	_hurt = 1.0
	_jolt = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 9.0


## A blow landed from this side of the screen (right / up): an arc on that side for a moment.
func hurt_from(dir: Vector2) -> void:
	counts["hurt_from"] = int(counts.get("hurt_from", 0)) + 1
	if dir.length_squared() < 0.01:
		return
	_hurt_arcs.append([dir.normalized(), 0.9])
	if _hurt_arcs.size() > 6:
		_hurt_arcs.pop_front()


## Embers just picked up: "+n" by the counter (picked up close together, they add into one).
## The Ember Art is full: its bar flashes and says which button spends it.
func art_ready() -> void:
	_art_flash = 1.0
	counts["art_ready"] = int(counts.get("art_ready", 0)) + 1


func gained(n: int) -> void:
	counts["gained"] = int(counts.get("gained", 0)) + 1
	if _gains.size() > 0 and float(_gains[-1][1]) > 1.0:
		_gains[-1][0] = int(_gains[-1][0]) + n
		_gains[-1][1] = 1.6
	else:
		_gains.append([n, 1.6])
	if _gains.size() > 4:
		_gains.pop_front()


func leveled(n: int) -> void:
	counts["leveled"] = int(counts.get("leveled", 0)) + 1
	_level_t = 1.6
	_level_n = n


func toast(text: String, color: Color = G.C_BONE, time: float = 3.5) -> void:
	_toasts.append([text, color, time, time])
	if _toasts.size() > 5:
		_toasts.pop_front()


func banner(title: String, sub: String = "", time: float = 3.6) -> void:
	_banner = title
	_banner_sub = sub
	_banner_t = time
	_banner_len = time


func _process(delta: float) -> void:
	_hurt = max(0.0, _hurt - delta * 2.2)
	_banner_t = max(0.0, _banner_t - delta)
	_heal_flash = max(0.0, _heal_flash - delta * 1.6)
	_level_t = max(0.0, _level_t - delta)
	_combo_punch = max(0.0, _combo_punch - delta * 5.0)
	_art_flash = max(0.0, _art_flash - delta * 0.8)
	_jolt = _jolt.lerp(Vector2.ZERO, clampf(delta * 14.0, 0.0, 1.0))
	for a in _hurt_arcs:
		a[1] = float(a[1]) - delta
	_hurt_arcs = _hurt_arcs.filter(func(a): return float(a[1]) > 0.0)
	for g in _gains:
		g[1] = float(g[1]) - delta
	_gains = _gains.filter(func(g): return float(g[1]) > 0.0)
	for t in _toasts:
		t[2] -= delta
	_toasts = _toasts.filter(func(t): return t[2] > 0.0)
	var hero = main.hero if main else null
	if hero and is_instance_valid(hero):
		_ember_shown = lerp(_ember_shown, float(main.carried_embers()), clamp(delta * 8.0, 0.0, 1.0))
		_bank_shown = lerp(_bank_shown, float(Save.bank["embers"]), clamp(delta * 6.0, 0.0, 1.0))
		var k: float = hero.hp / max(hero.max_hp, 1.0)
		_hp_lag = max(k, _hp_lag - delta * 0.5)
		if k > _hp_seen + 0.02:
			_heal_flash = 1.0            # health went up: the bar flashes green
		_hp_seen = k
		if hero.hits_run > _combo_seen:
			_combo_punch = 1.0
		_combo_seen = hero.hits_run
		if hero.alive and k < 0.3 and not get_tree().paused:
			_beat -= delta
			if _beat <= 0.0:
				_beat = 0.9
				Sfx.play("heartbeat", -6.0)
		if not get_tree().paused:
			show_help = max(0.0, show_help - delta)
	queue_redraw()


func _text(pos: Vector2, text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, title: bool = false) -> void:
	var f := UI.title_font() if title else UI.body_font()
	if record_texts and color.a > 0.01 and text != "":
		# where the string lands: pos is the start of its baseline, or of the width it is aligned in
		var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var x: float = pos.x
		if width > 0.0 and align == HORIZONTAL_ALIGNMENT_RIGHT:
			x = pos.x + width - w
		elif width > 0.0 and align == HORIZONTAL_ALIGNMENT_CENTER:
			x = pos.x + (width - w) * 0.5
		texts.append([text, Rect2(x, pos.y - f.get_ascent(size), w, f.get_height(size))])
	draw_string_outline(f, pos, text, align, width, size, 6, Color(0, 0, 0, 0.75 * color.a))
	draw_string(f, pos, text, align, width, size, color)


func _bar(rect: Rect2, k: float, color: Color, lag: float = -1.0) -> void:
	draw_rect(Rect2(rect.position - Vector2(2, 2), rect.size + Vector2(4, 4)), Color(0, 0, 0, 0.75))
	draw_rect(rect, Color(0.09, 0.08, 0.09, 0.95))
	if lag > k:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamp(lag, 0.0, 1.0), rect.size.y)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamp(k, 0.0, 1.0), rect.size.y)), color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clamp(k, 0.0, 1.0), rect.size.y * 0.35)), Color(1, 1, 1, 0.12))


func _draw() -> void:
	var sz := size
	if record_texts:
		texts.clear()
	var hero = main.hero if main else null
	var playing: bool = main != null and main.in_play() and hero != null and is_instance_valid(hero)
	if playing:
		_draw_threats(hero, sz)
		_draw_hurt_arcs(sz)
		_draw_lock(sz)
		if _jolt.length_squared() > 0.25 and Save.settings.get("shake", true):
			draw_set_transform(_jolt)
		_draw_vitals(hero)
		_draw_embers(sz)
		draw_set_transform(Vector2.ZERO)
		_draw_combo(hero, sz)
		_draw_prompt(hero, sz)
		_draw_map(sz)
		_draw_companion(sz)
		_draw_boss(sz)
		if show_help > 0.0:
			var a: float = clamp(show_help / 2.0, 0.0, 1.0)
			_text(Vector2(40, sz.y - 34), main.controls_hint(), 20, Color(G.C_DIM.r, G.C_DIM.g, G.C_DIM.b, a))
		# pain
		var hpk: float = hero.hp / max(hero.max_hp, 1.0)
		var low: float = 0.0
		if hero.alive and hpk < 0.3:
			low = 0.22 + 0.12 * sin(Time.get_ticks_msec() * 0.006)
		var v: float = max(_hurt * 0.55, low)
		# with screen effects on, the rim of the screen is the screen shader's (PostFx: it knows which
		# side the blow came from); this flat one is what is left when they are switched off
		if v > 0.01 and not PostFx.enabled():
			draw_texture_rect(_vignette, Rect2(Vector2.ZERO, sz), false, Color(1, 1, 1, v))
	# toasts
	var y := sz.y * 0.3
	for t in _toasts:
		var a2: float = clamp(float(t[2]) / 0.5, 0.0, 1.0) * clamp((float(t[3]) - float(t[2])) / 0.2, 0.0, 1.0)
		var c: Color = t[1]
		for line in String(t[0]).split("\n"):
			_text(Vector2(40, y), line, 24, Color(c.r, c.g, c.b, a2))
			y += 32
		y += 10
	# banner
	if _banner_t > 0.0:
		var age := _banner_len - _banner_t
		var a3: float = clamp(age / 0.5, 0.0, 1.0) * clamp(_banner_t / 0.8, 0.0, 1.0)
		var by := sz.y * 0.27
		draw_rect(Rect2(0, by - 78, sz.x, 150), Color(0, 0, 0, 0.45 * a3))
		draw_rect(Rect2(sz.x * 0.5 - 260 * a3, by + 18, 520 * a3, 2), Color(G.C_EMBER.r, G.C_EMBER.g, G.C_EMBER.b, a3))
		_text(Vector2(0, by), _banner, 66, Color(G.C_EMBER_HOT.r, G.C_EMBER_HOT.g, G.C_EMBER_HOT.b, a3), HORIZONTAL_ALIGNMENT_CENTER, sz.x, true)
		if _banner_sub != "":
			_text(Vector2(0, by + 56), _banner_sub, 26, Color(G.C_BONE.r, G.C_BONE.g, G.C_BONE.b, a3), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if fade > 0.001:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, clamp(fade, 0.0, 1.0)))
		if fade > 0.97 and main and main.loading_text != "":
			_text(Vector2(0, sz.y * 0.5), main.loading_text, 30, Color(G.C_DIM.r, G.C_DIM.g, G.C_DIM.b, 0.9), HORIZONTAL_ALIGNMENT_CENTER, sz.x, true)


## The mark on the foe the camera is locked to.
func _draw_lock(sz: Vector2) -> void:
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl) or not lvl.cam.locked():
		return
	var e = lvl.cam.lock
	var view: Camera3D = lvl.cam.cam
	var p: Vector3 = e.visual_center()
	if view.is_position_behind(p):
		return
	var s: Vector2 = view.unproject_position(p)
	if s.x < -40.0 or s.y < -40.0 or s.x > sz.x + 40.0 or s.y > sz.y + 40.0:
		return
	var dist: float = max(view.global_position.distance_to(p), 0.5)
	var r: float = clamp(190.0 * float(e.radius + 0.5) / dist, 13.0, 46.0) * (sz.y / 1080.0)
	var pulse: float = 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.008)
	var col := Color(G.C_EMBER_HOT.r, G.C_EMBER_HOT.g, G.C_EMBER_HOT.b, 0.95)
	var dark := Color(0, 0, 0, 0.55)
	for i in 4:
		# four small brackets around it, like the corners of a frame turned on its point
		var a := PI * 0.25 + i * PI * 0.5
		var out := Vector2(cos(a), sin(a))
		var tip := s + out * r * pulse
		var side := Vector2(-out.y, out.x) * r * 0.42
		var pts := PackedVector2Array([tip - out * r * 0.3 + side, tip, tip - out * r * 0.3 - side])
		draw_polyline(pts, dark, 5.0, true)
		draw_polyline(pts, col, 2.5, true)
	draw_circle(s, 2.6 * (sz.y / 1080.0), col)
	# what is on it
	_status_row(e, s + Vector2(-r, r * 1.25), 24.0)


## Arrows at the edge of the view for foes that are about to strike from where you cannot see.
func _draw_threats(hero, sz: Vector2) -> void:
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl) or not hero.alive:
		return
	var view: Camera3D = lvl.cam.cam
	var f: Vector3 = lvl.cam.forward_flat()
	var rt: Vector3 = lvl.cam.right_flat()
	var mid := sz * 0.5
	var ring: float = min(sz.x, sz.y) * 0.34
	for e in lvl.enemies:
		if not is_instance_valid(e) or not e.alive or e.get("winding") != true or e.get("hostile") == false:
			continue
		var to: Vector3 = G.flat(e.global_position - hero.global_position)
		var d := to.length()
		if d > 13.0 or d < 0.05:
			continue
		var p: Vector3 = e.visual_center()
		if not view.is_position_behind(p):
			var s: Vector2 = view.unproject_position(p)
			if s.x > sz.x * 0.04 and s.x < sz.x * 0.96 and s.y > 0.0 and s.y < sz.y:
				continue            # in plain sight: its own wind-up is the warning
		var dir := Vector2(rt.dot(to), -f.dot(to)).normalized()     # screen-wise: up is ahead
		var at := mid + dir * ring
		var side := Vector2(-dir.y, dir.x)
		var k: float = clamp(1.0 - d / 13.0, 0.25, 1.0)
		var a: float = 0.55 + 0.4 * sin(Time.get_ticks_msec() * 0.02)
		var col := Color(1.0, 0.25, 0.2, a * (0.5 + 0.5 * k))
		var w: float = (16.0 + 14.0 * k) * (sz.y / 1080.0)
		draw_colored_polygon(PackedVector2Array([at + dir * w, at - dir * w * 0.5 + side * w * 0.8, at - dir * w * 0.1,
			at - dir * w * 0.5 - side * w * 0.8]), col)


func _draw_vitals(hero) -> void:
	var x := 40.0
	var y := 34.0
	var life: Dictionary = hero.life
	var lvl: int = int(life.get("level", 1))
	_text(Vector2(x, y + 22), "%s" % hero.display_name, 30, G.C_BONE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var name_w := UI.title_font().get_string_size(hero.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_text(Vector2(x + name_w + 22, y + 22), "LEVEL %d" % lvl, 20, G.C_EMBER_HOT)
	var w: float = clamp(300.0 + hero.max_hp * 1.0, 340.0, 620.0)
	var hpk: float = hero.hp / max(hero.max_hp, 1.0)
	var hp_col := Color(0.82, 0.14, 0.16)
	if hpk < 0.3 and hero.alive:
		hp_col = hp_col.lerp(Color(1.0, 0.45, 0.4), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))      # close to death: the bar pulses
	if hero.has_status("poison"):
		hp_col = hp_col.lerp(Color(0.45, 0.8, 0.3), 0.55)
	var hp_rect := Rect2(x, y + 36, w, 22)
	_bar(hp_rect, hpk, hp_col, _hp_lag)
	if _heal_flash > 0.0:
		draw_rect(Rect2(hp_rect.position, Vector2(w * clamp(hpk, 0.0, 1.0), hp_rect.size.y)), Color(0.5, 1.0, 0.6, 0.5 * _heal_flash))
	if hero.shield > 0.0:
		# a ward sits over the health it is protecting
		var sk: float = clamp(hero.shield / max(hero.max_hp, 1.0), 0.0, 1.0)
		draw_rect(Rect2(hp_rect.position, Vector2(w * sk, hp_rect.size.y)), Color(0.4, 0.8, 1.0, 0.45))
		draw_rect(Rect2(hp_rect.position, Vector2(w * sk, hp_rect.size.y)), Color(0.6, 0.9, 1.0, 0.9), false, 2.0)
	if _level_t > 0.0:
		# a level gained: a band of light runs along the bars
		var lk: float = 1.0 - _level_t / 1.6
		var bx: float = x + (w + 80.0) * lk - 40.0
		draw_rect(Rect2(bx, y + 30, 60, 62), Color(1.0, 0.85, 0.45, 0.5 * sin(PI * lk)))
		draw_rect(Rect2(x - 4, y + 32, w + 8, 30), Color(1.0, 0.85, 0.45, 0.9 * (1.0 - lk)), false, 2.0)
	_text(Vector2(x + 8, y + 54), "%d / %d" % [int(ceil(hero.hp)), int(hero.max_hp)], 16, Color(1, 1, 1, 0.9))
	_draw_gear(hero, Vector2(x + w + 18.0, y + 32.0))
	var sw: float = clamp(200.0 + hero.max_stamina * 1.2, 260.0, 520.0)
	_bar(Rect2(x, y + 66, sw, 12), hero.stamina / max(hero.max_stamina, 1.0), Color(0.35, 0.85, 0.45))
	_draw_art(hero, Vector2(x + sw + 18, y + 64))
	if not hero.dive:
		_bar(Rect2(x, y + 86, 300, 5), float(life.get("xp", 0.0)) / max(hero.xp_needed(), 1.0), Color(0.95, 0.75, 0.3))
	# flasks
	for i in hero.max_flasks:
		var r := Rect2(x + i * 34, y + 102, 24, 30)
		var full: bool = i < hero.flasks
		draw_rect(Rect2(r.position + Vector2(7, -5), Vector2(10, 7)), Color(0.5, 0.4, 0.3) if full else Color(0.2, 0.2, 0.2))
		draw_rect(r, Color(1.0, 0.6, 0.15) if full else Color(0.14, 0.13, 0.13))
		draw_rect(r, Color(0, 0, 0, 0.8), false, 2.0)
		if full:
			draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(6, 14)), Color(1, 1, 1, 0.3))
	if hero.has_weapon:
		_text(Vector2(x + hero.max_flasks * 34 + 14, y + 124), "EMBERBRAND", 18, G.C_EMBER_HOT)
	# what is on you: one picture each, with its time running out underneath and its name on the first few
	_status_row(hero, Vector2(x, y + 144), 34.0, true)


## The armour: one square for each of the four places, beside the health they protect. Each shows the
## piece worn there and, along its foot, what that piece has left. A failing piece pulses red, a broken
## one goes dark with a stroke through it, and a spark sits on one that is tempered and can be reforged.
func _draw_gear(hero, at: Vector2) -> void:
	if hero.gear.is_empty():
		return
	counts["gear_drawn"] = Gear.SLOTS.size()
	var t := Time.get_ticks_msec() * 0.001
	for i in Gear.SLOTS.size():
		var slot: String = Gear.SLOTS[i]
		var r := Rect2(at + Vector2(i * 36.0, 0.0), Vector2(30, 30))
		var f := Gear.form(hero.gear, slot)
		var whole: bool = Gear.intact(hero.gear, slot)
		var low: bool = Gear.low(hero.gear, slot)
		var col: Color = Gear.form_color(hero.being, maxi(f, 1))
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.75))
		draw_rect(r, Color(0.09, 0.08, 0.09, 0.95))
		var tex := Assets.texture("icon_%s_t%d" % [Gear.asset(hero.being, slot), maxi(f, 1)])
		if tex != null:
			var tint := Color(1, 1, 1, 1.0) if whole else Color(0.35, 0.3, 0.3, 0.7)
			if low:
				tint = Color(1.0, 0.75, 0.6).lerp(Color(1.0, 0.4, 0.3), 0.5 + 0.5 * sin(t * 7.0))
			draw_texture_rect(tex, r.grow(-1.0), false, tint)
		if whole:
			var k: float = Gear.health(hero.gear, slot)
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4.0), Vector2(r.size.x * k, 4.0)), Color(1.0, 0.45, 0.3) if low else col)
			draw_rect(r, Color(col.r, col.g, col.b, 0.8), false, 1.5)
		else:
			draw_line(r.position + Vector2(3, 3), r.end - Vector2(3, 3), Color(1.0, 0.3, 0.25, 0.9), 2.5)
			draw_rect(r, Color(1.0, 0.3, 0.25, 0.7), false, 1.5)
		if whole and Gear.ready(hero.gear, slot):
			draw_circle(r.position + Vector2(r.size.x - 3.0, 3.0), 4.0 + 1.5 * sin(t * 5.0), G.C_EMBER_HOT)


## The Ember Art: a short bar beside the stamina. It fills as you fight, glows when it is ready
## (with the button that spends it), and runs down while the art burns.
func _draw_art(hero, at: Vector2) -> void:
	var a: Dictionary = Hero.ARTS[hero.being]
	var col: Color = a["color"]
	var r := Rect2(at, Vector2(132, 16))
	var burning: bool = hero.art_t > 0.0
	var k: float = hero.art_t / float(a["time"]) if burning else hero.art / 100.0
	var ready: bool = hero.art >= 100.0 and not burning
	draw_rect(r, Color(0.04, 0.04, 0.06, 0.8))
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(k, 0.0, 1.0), r.size.y - 4)),
		col.lightened(0.25) if burning or ready else Color(col.r, col.g, col.b, 0.75))
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	draw_rect(r, Color(col.r, col.g, col.b, (0.55 + 0.45 * pulse) if ready else 0.5), false, 3.0 if ready else 2.0)
	if _art_flash > 0.0:
		var g := 6.0 + 16.0 * (1.0 - _art_flash)
		draw_rect(r.grow(g), Color(col.r, col.g, col.b, 0.8 * _art_flash), false, 3.0)
	var label: String = String(a["name"]).to_upper()
	if ready:
		label = "%s %s" % [main.key_hint("art"), label]
	_text(r.position + Vector2(r.size.x + 10, 14), label, 15, col.lightened(0.35) if ready or burning else Color(0.8, 0.8, 0.8, 0.6))


## The statuses on something, as a row of pictures. Returns the width drawn.
func _status_row(a, at: Vector2, px: float, names: bool = false) -> float:
	if a == null or not is_instance_valid(a) or a.statuses.is_empty():
		return 0.0
	var tex := Status.icons()
	var sx := at.x
	var shown := 0
	for id in Status.ORDER:
		if not a.statuses.has(id):
			continue
		var def: Dictionary = Status.DEFS[id]
		var cur: Dictionary = a.statuses[id]
		var left := float(cur["t"])
		var bad: bool = def.get("bad", false)
		var c: Color = def["color"]
		var r := Rect2(sx, at.y, px, px)
		var blink := 1.0 if left > 1.2 else 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.02)
		draw_rect(r, Color(0.05, 0.04, 0.06, 0.85))
		draw_rect(r, Color(c.r, c.g, c.b, 0.9 * blink) if bad else Color(c.r, c.g, c.b, 0.55 * blink), false, 2.0)
		if tex != null:
			draw_texture_rect_region(tex, Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), Status.icon_rect(id), Color(c.r, c.g, c.b, blink))
		else:
			_text(r.position + Vector2(4, px * 0.7), String(def["name"]).substr(0, 2), int(px * 0.5), c)
		# time left: a bar that empties (ten seconds fills it)
		draw_rect(Rect2(sx, at.y + px + 2, px * clampf(left / 10.0, 0.04, 1.0), 3), Color(c.r, c.g, c.b, 0.9))
		var n := int(cur["n"])
		if n > 1:
			_text(Vector2(sx + px - 12, at.y + px - 3), str(n), int(px * 0.5), Color(1, 1, 1))
		sx += px + 6
		shown += 1
		if names and shown <= 3:
			var label := String(def["name"]).to_upper()
			_text(Vector2(sx, at.y + px * 0.68), label, 15, Color(c.r, c.g, c.b, 0.95))
			sx += UI.body_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 12
	return sx - at.x


## Red arcs on the side of the screen each recent blow came from.
func _draw_hurt_arcs(sz: Vector2) -> void:
	var mid := sz * 0.5
	var ring: float = min(sz.x, sz.y) * 0.3
	for a in _hurt_arcs:
		var dir: Vector2 = a[0]
		var k: float = clamp(float(a[1]) / 0.9, 0.0, 1.0)
		var ang := dir.angle()
		var pts := PackedVector2Array()
		for i in 13:
			var t := ang + (float(i) / 12.0 - 0.5) * 0.9
			pts.append(mid + Vector2(cos(t), sin(t)) * ring * (1.0 + 0.06 * (1.0 - k)))
		draw_polyline(pts, Color(0, 0, 0, 0.45 * k), 13.0 * (sz.y / 1080.0), true)
		draw_polyline(pts, Color(1.0, 0.16, 0.12, 0.85 * k), 7.0 * (sz.y / 1080.0), true)


## The run of blows you have landed without being hit.
func _draw_combo(hero, sz: Vector2) -> void:
	if hero.hits_run < 3:
		return
	var k: float = clamp(hero.hits_t / 0.8, 0.0, 1.0)
	var big := int(54 + 26 * _combo_punch + min(hero.hits_run, 40) * 0.5)
	var c := G.C_BONE.lerp(G.C_EMBER_HOT, clampf(hero.hits_run / 20.0, 0.0, 1.0))
	var x := sz.x - 300.0
	var y := sz.y * 0.42
	_text(Vector2(x, y), "%d" % hero.hits_run, big, Color(c.r, c.g, c.b, k), HORIZONTAL_ALIGNMENT_RIGHT, 200, true)
	_text(Vector2(x + 210, y - 6), "HITS", 20, Color(G.C_DIM.r, G.C_DIM.g, G.C_DIM.b, k))
	draw_rect(Rect2(x + 210, y + 4, 60 * clamp(hero.hits_t / 3.0, 0.0, 1.0), 3), Color(c.r, c.g, c.b, 0.8 * k))


func _draw_embers(sz: Vector2) -> void:
	var x := sz.x - 40.0
	var dive: bool = main.diving
	var carried := int(round(_ember_shown))
	_text(Vector2(x - 400, 56), "%d" % carried, 44, G.C_EMBER_HOT, HORIZONTAL_ALIGNMENT_RIGHT, 400, true)
	# what was just picked up, drifting up from the count
	var gy := 56.0
	for g in _gains:
		var gk: float = clamp(float(g[1]) / 0.5, 0.0, 1.0)
		var rise: float = (1.6 - float(g[1])) * 16.0
		_text(Vector2(x - 620, gy - rise), "+%d" % int(g[0]), 26, Color(1.0, 0.75, 0.3, gk), HORIZONTAL_ALIGNMENT_RIGHT, 100)
		gy += 26.0
	_text(Vector2(x - 400, 82), "EMBERS EARNED THIS DIVE" if dive else "EMBERS CARRIED · LOST IF YOU DIE", 15, G.C_EMBER, HORIZONTAL_ALIGNMENT_RIGHT, 400)
	_text(Vector2(x - 400, 116), "%d banked" % int(round(_bank_shown)), 22, G.C_DIM, HORIZONTAL_ALIGNMENT_RIGHT, 400)
	_text(Vector2(x - 400, 146), main.place_name(), 20, G.C_BONE, HORIZONTAL_ALIGNMENT_RIGHT, 400, true)
	var tags: Array = []
	if Save.mode() == G.Mode.CHAOS:
		tags.append("CHAOS")
	if Save.heat() > 0:
		tags.append("HEAT %d" % Save.heat())
	var ch: float = float(main.life.get("chaos", 0.0)) if main.life.size() > 0 else 0.0
	if ch > 0.05:
		tags.append("chaos +%.1f" % ch)
	var lk: float = float(main.life.get("luck", 0.0)) if main.life.size() > 0 else 0.0
	if lk > 0.05:
		tags.append("luck +%.1f" % lk)
	if tags.size() > 0:
		_text(Vector2(x - 400, 172), " · ".join(tags), 16, Color(1.0, 0.4, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, 400)


func _draw_prompt(hero, sz: Vector2) -> void:
	var it = hero.interact_target
	if it == null or not is_instance_valid(it) or hero.busy():
		return
	var reason: String = it.blocked_reason(hero)
	var key: String = main.key_hint("interact")
	var text: String = ("%s   %s" % [key, it.prompt]) if reason == "" else reason
	if it.hold > 0.0 and reason == "":
		text = "hold %s   %s" % [key, it.prompt]
	var f := UI.body_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 48.0
	var r := Rect2(sz.x * 0.5 - w * 0.5, sz.y - 190, w, 52)
	draw_rect(r, Color(0.04, 0.04, 0.06, 0.86))
	draw_rect(r, Color(G.C_EMBER.r, G.C_EMBER.g, G.C_EMBER.b, 0.7 if reason == "" else 0.25), false, 2.0)
	if it.hold > 0.0 and hero.interact_hold > 0.0:
		draw_rect(Rect2(r.position.x, r.end.y - 5, r.size.x * clamp(hero.interact_hold / it.hold, 0.0, 1.0), 5), G.C_EMBER_HOT)
	_text(Vector2(r.position.x, r.position.y + 35), text, 26, G.C_BONE if reason == "" else Color(1.0, 0.45, 0.4), HORIZONTAL_ALIGNMENT_CENTER, w)


func _draw_boss(sz: Vector2) -> void:
	if boss_ref == null or not is_instance_valid(boss_ref) or not boss_ref.alive:
		return
	var w: float = min(900.0, sz.x * 0.5)
	var x := sz.x * 0.5 - w * 0.5
	var y := sz.y - 118.0
	_text(Vector2(x, y - 12), boss_ref.display_name, 30, G.C_BONE, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var title_txt: String = String(boss_ref.def.get("title", ""))
	if boss_ref.is_lord:
		title_txt = "Chaos Lord · carrying %d of your embers" % boss_ref.held_embers
	_text(Vector2(x, y - 12), title_txt, 18, G.C_DIM, HORIZONTAL_ALIGNMENT_RIGHT, w)
	_bar(Rect2(x, y, w, 18), boss_ref.hp / max(boss_ref.max_hp, 1.0), Color(0.85, 0.2, 0.3))
	for t in boss_ref.phases:
		draw_rect(Rect2(x + w * float(t) - 1, y - 3, 2, 24), Color(1, 1, 1, 0.6))
	# why this boss is weaker than his kind (the Warden that waits for the Emberbrand): under the row of his statuses
	# (26 px pictures and their timers, y + 26 to y + 57), so a long row never runs under it
	if boss_ref.bar_note != "":
		_text(Vector2(x, y + 78), boss_ref.bar_note, 18, G.C_DIM, HORIZONTAL_ALIGNMENT_RIGHT, w)
	if boss_ref.shield > 0.0:
		draw_rect(Rect2(x, y, w * clamp(boss_ref.shield / max(boss_ref.max_hp, 1.0), 0.0, 1.0), 18), Color(0.4, 0.8, 1.0, 0.5))
	_status_row(boss_ref, Vector2(x, y + 26), 26.0)


func _draw_companion(sz: Vector2) -> void:
	var c = main.companion
	if c == null or not is_instance_valid(c):
		return
	var x := 40.0
	var y := sz.y - 120.0
	_text(Vector2(x, y), "%s   %s swap" % [c.display_name, main.key_hint("swap")], 20, G.C_BONE if c.alive else Color(0.6, 0.3, 0.3))
	if c.alive:
		_bar(Rect2(x, y + 10, 260, 12), c.hp / max(c.max_hp, 1.0), Color(0.7, 0.14, 0.16))
	else:
		_text(Vector2(x, y + 26), "ended", 18, Color(0.8, 0.3, 0.3))


func _draw_map(sz: Vector2) -> void:
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl) or not (lvl is Dungeon):
		return
	var d: Dungeon = lvl
	var box_w := 280.0
	var box_h := 190.0
	var k: float = min(box_w / d.W, box_h / d.H)
	var ox := sz.x - 40.0 - d.W * k
	var oy := sz.y - 40.0 - d.H * k
	draw_rect(Rect2(ox - 8, oy - 8, d.W * k + 16, d.H * k + 16), Color(0.02, 0.02, 0.03, 0.55))
	for key in d.discovered:
		if key is Vector2i:
			var c: Vector2i = key
			if d.room_of[c.y * d.W + c.x] == -1:
				draw_rect(Rect2(ox + c.x * k, oy + c.y * k, k, k), Color(0.45, 0.45, 0.5, 0.7))
	for r in d.rooms:
		if not d.discovered.has("room_%d" % int(r["id"])):
			continue
		var rect: Rect2i = r["rect"]
		var col := Color(0.5, 0.5, 0.55, 0.8)
		match String(r["kind"]):
			"start": col = Color(0.55, 0.65, 0.8, 0.85)
			"exit": col = Color(0.2, 0.85, 0.8, 0.9)
			"boss": col = Color(0.85, 0.2, 0.3, 0.9)
			"well": col = Color(1.0, 0.6, 0.2, 0.95)
			"chest": col = Color(0.85, 0.75, 0.3, 0.85)
			"den": col = Color(0.4, 0.8, 0.5, 0.85)
		draw_rect(Rect2(ox + rect.position.x * k, oy + rect.position.y * k, rect.size.x * k, rect.size.y * k), col)
	# a Chaos Lord's room, found or not: a red dot at its centre, so that a player can choose to go round it
	for r in d.rooms:
		if r.has("lord"):
			var lr: Rect2i = r["rect"]
			var at := Vector2(ox + (lr.position.x + lr.size.x * 0.5) * k, oy + (lr.position.y + lr.size.y * 0.5) * k)
			draw_circle(at, 5.0, Color(1.0, 0.15, 0.2, 0.95))
	var hero = main.hero
	if hero and is_instance_valid(hero):
		var hp := Vector2(ox + hero.global_position.x / 4.0 * k, oy + hero.global_position.z / 4.0 * k)
		# the map keeps north up; the wedge shows which way the camera is looking
		var fwd: Vector3 = d.cam.forward_flat()
		var look := Vector2(fwd.x, fwd.z)
		var across := Vector2(-look.y, look.x)
		draw_colored_polygon(PackedVector2Array([hp, hp + look * 22.0 + across * 12.0, hp + look * 22.0 - across * 12.0]), Color(1, 1, 1, 0.22))
		draw_circle(hp, 4.5, Color(0, 0, 0))
		draw_circle(hp, 3.2, Color(1, 1, 1))
