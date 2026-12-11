class_name Screens
extends RefCounted
## Builders for every menu and panel. Each returns a Modal for Main to push.


static func _portrait(id: String, size: float) -> Control:
	var path := "res://assets/ui/portraits/%s.jpg" % id
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", UI.box(Color(0.03, 0.03, 0.05), Color(1, 1, 1, 0.12), 6, 2))
	holder.custom_minimum_size = Vector2(size, size)
	if ResourceLoader.exists(path):
		holder.add_child(UI.picture(load(path), Vector2(size, size)))
	return holder


# --- title ---------------------------------------------------------------------------------------
static func title(main) -> Modal:
	var m := Modal.new()
	UI.full(m)
	m.closable = false
	var art := Assets.texture("ui_title")
	if art:
		m.add_child(UI.full(UI.picture(art)))
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.01, 0.01, 0.02, 0.96), Color(0.01, 0.01, 0.02, 0.7), Color(0.01, 0.01, 0.02, 0.1)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	m.add_child(UI.full(shade))
	var margin := MarginContainer.new()
	UI.full(margin)
	margin.add_theme_constant_override("margin_left", 110)
	margin.add_theme_constant_override("margin_top", 90)
	margin.add_theme_constant_override("margin_bottom", 60)
	m.add_child(margin)
	var col := UI.vbox(10)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(col)
	var t := UI.label("ASHROOT", 150, G.C_EMBER_HOT, true)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.0, 0.9))
	col.add_child(t)
	col.add_child(UI.label("ONE LIFE.  ONE CHARACTER.", 34, G.C_BONE, true))
	col.add_child(UI.spacer(34))
	var last = main.last_life()
	if last != null:
		col.add_child(UI.button("Continue as %s  ·  level %d" % [String(last["name"]), int(last["level"])], func(): main.continue_life(last), 28, 520))
	var any_past: bool = int(Save.meta.get("deaths", 0)) > 0 or Save.data["lives"].size() > 0
	col.add_child(UI.button("Rise from ashes" if any_past else "Begin", func(): main.open_beings(), 28, 520))
	col.add_child(UI.button("Rig Lab  ·  characters, clips and rig effects", func(): main.open_rig_lab(), 28, 520))
	col.add_child(UI.button("Effects Lab  ·  every effect in the game", func(): main.open_rig_lab(true), 28, 520))
	col.add_child(UI.button("The Memorial", func(): main.open_memorial(), 28, 520))
	col.add_child(UI.button("Settings", func(): main.open_settings(), 28, 520))
	col.add_child(UI.button("Quit", func(): main.quit_game(), 28, 520))
	col.add_child(UI.spacer(20))
	var deaths: int = int(Save.meta.get("deaths", 0))
	if deaths > 0:
		col.add_child(UI.label("%d lives ended   ·   %d embers banked   ·   %d of %d stars kindled" % [deaths, int(Save.bank["embers"]),
			Save.data["stars"]["owned"].size(), Stars.count()], 20, G.C_DIM))
	var foot := UI.label("Every model, texture, rig and animation in this game was made with Meshy.   v%s" % G.VERSION, 18, Color(0.7, 0.68, 0.66, 0.8))
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	foot.position = Vector2(110, -50)
	m.add_child(foot)
	m.focus_first()
	return m


# --- beings --------------------------------------------------------------------------------------
static func beings(main, heading: String = "WHO WAKES") -> Modal:
	var m := Modal.make(heading, 1500.0, 0.86, "Each being has one life at a time. When it ends, that character is gone; the being is made again at level one.")
	var row := UI.hbox(20)
	m.add(row)
	for id in G.BEING_ORDER:
		var b: Dictionary = G.BEINGS[id]
		var card := UI.panel(Color(0.06, 0.06, 0.085, 0.96), Color(b["color"].r, b["color"].g, b["color"].b, 0.5), 18)
		card.custom_minimum_size = Vector2(470, 0)
		row.add_child(card)
		var v := UI.vbox(8)
		card.add_child(v)
		var pc := CenterContainer.new()
		pc.add_child(_portrait(b["model"], 300.0))
		v.add_child(pc)
		v.add_child(UI.label(b["title"], 30, b["color"], true))
		v.add_child(UI.label("%s  ·  %s" % [b["name"], b["kind"]], 20, G.C_DIM))
		v.add_child(UI.wrapped(b["blurb"], 20, G.C_BONE, 430))
		v.add_child(UI.wrapped("%s: %s" % [b["special"], b["special_desc"]], 18, G.C_EMBER_HOT, 430))
		v.add_child(UI.label("Health %d   Stamina %d   Damage %d   Speed %.1f" % [int(b["hp"]), int(b["stamina"]), int(b["dmg"]), float(b["speed"])], 17, G.C_DIM))
		var tri: int = int(Save.meta["triumphs"].get(id, 0))
		var mins: int = int(float(Save.meta["playtime"].get(id, 0.0)) / 60.0)
		var inc: int = int(Save.meta["incarnations"].get(id, 0))
		v.add_child(UI.label("%d triumphs  ·  %d min lived  ·  %d incarnations" % [tri, mins, inc], 17, G.C_DIM))
		var living = Save.living_of(id)
		if living != null:
			var where := "Lastlight" if int(living.get("floor", -1)) < 0 else String(G.FLOORS[clampi(int(living["floor"]), 0, G.FLOORS.size() - 1)]["name"])
			v.add_child(UI.label("%s lives  ·  level %d  ·  %s" % [String(living["name"]), int(living["level"]), where], 19, Color(0.6, 1.0, 0.7)))
			v.add_child(UI.button("Continue", func(): main.continue_life(living), 24, 420))
		else:
			v.add_child(UI.label("No living %s. Incarnation %s waits." % [b["name"], G.roman(inc + 1)], 19, Color(1.0, 0.6, 0.5)))
			v.add_child(UI.button("Rise", func(): main.begin_life(id), 24, 420))
	m.add_close("Back")
	m.focus_first()
	return m


# --- pause / settings ----------------------------------------------------------------------------
static func pause(main) -> Modal:
	var m := Modal.make("PAUSED", 620.0)
	m.add(UI.button("Resume", m.close, 26, 560))
	m.add(UI.button("Constellation", func(): main.open_stars(true), 26, 560))
	m.add(UI.button("The Memorial", func(): main.open_memorial(), 26, 560))
	m.add(UI.button("Settings", func(): main.open_settings(), 26, 560))
	m.add(UI.button("Flag this moment (F9)", func(): PlayLog.flag_from_menu(m), 26, 560))
	m.add(UI.button("Leave to title (your life is kept)", func(): main.to_title(), 26, 560))
	m.add(UI.button("Quit game", func(): main.quit_game(), 26, 560))
	m.add(UI.wrapped(main.controls_hint(), 18, G.C_DIM, 560))
	m.focus_first()
	return m


static func settings(main) -> Modal:
	var m := Modal.make("SETTINGS", 760.0)
	var s: Dictionary = Save.settings
	for row in [["Master volume", "master"], ["Music", "music"], ["Effects", "sfx"]]:
		var h := UI.hbox(20)
		var l := UI.label(row[0], 24)
		l.custom_minimum_size.x = 260
		h.add_child(l)
		var key: String = row[1]
		h.add_child(UI.slider(float(s.get(key, 0.8)), func(v):
			Save.settings[key] = v
			Save.mark()
			Sfx.apply_volumes()))
		m.add(h)
	# bloom strength: 100% is the designed look; applied to the place you are in as it moves
	var bloom_row := UI.hbox(20)
	var bloom_label := UI.label("Bloom  %d%%" % int(round(float(s.get("bloom", 1.0)) * 100.0)), 24)
	bloom_label.custom_minimum_size.x = 260
	bloom_row.add_child(bloom_label)
	var on_bloom := func(v: float) -> void:
		Save.settings["bloom"] = v
		Save.mark()
		bloom_label.text = "Bloom  %d%%" % int(round(v * 100.0))
		main.apply_settings()
	bloom_row.add_child(UI.slider(float(s.get("bloom", 1.0)), on_bloom, 0.0, 2.0, 0.05))
	m.add(bloom_row)
	# how fast the mouse, the right stick or a finger turns the camera
	var look_row := UI.hbox(20)
	var look_label := UI.label("Look speed  %d%%" % int(round(float(s.get("look", 1.0)) * 100.0)), 24)
	look_label.custom_minimum_size.x = 260
	look_row.add_child(look_label)
	var on_look := func(v: float) -> void:
		Save.settings["look"] = v
		Save.mark()
		look_label.text = "Look speed  %d%%" % int(round(v * 100.0))
	look_row.add_child(UI.slider(float(s.get("look", 1.0)), on_look, 0.3, 2.5, 0.05))
	m.add(look_row)
	var toggles := [["Invert look up / down", "invert_y"], ["Camera swings round behind you as you run", "follow"],
		["Fullscreen", "fullscreen"], ["Touch controls", "touch"]]
	for tg in toggles:
		var key2: String = tg[1]
		var holder: Array = [null]
		var b := UI.button("", func():
			Save.settings[key2] = not bool(Save.settings.get(key2, false))
			Save.mark()
			main.apply_settings()
			holder[0].text = "%s:  %s" % [tg[0], "on" if bool(Save.settings[key2]) else "off"], 24, 700)
		b.text = "%s:  %s" % [tg[0], "on" if bool(s.get(key2, false)) else "off"]
		holder[0] = b
		m.add(b)
	var qh: Array = [null]
	var names := ["Low", "Medium", "High"]
	var qb := UI.button("", func():
		Save.settings["quality"] = (int(Save.settings.get("quality", 2)) + 1) % 3
		Save.mark()
		qh[0].text = "Graphics:  %s  (applies to the next place you enter)" % names[int(Save.settings["quality"])], 24, 700)
	qb.text = "Graphics:  %s" % names[clampi(int(s.get("quality", 2)), 0, 2)]
	qh[0] = qb
	m.add(qb)
	m.add(UI.button("Effects and accessibility …", func(): main.push(Screens.effects_settings(main)), 24, 700))
	m.add(UI.spacer(8))
	m.add(UI.button("Burn the save (everything, forever)", func(): main.confirm("BURN THE SAVE?",
		"The world, the bank, the constellation and the Memorial are erased. This cannot be undone.", "Burn it", func():
			Save.wipe()
			main.to_title()), 22, 700))
	m.add_close("Back")
	m.focus_first()
	return m


## How much the screen and the controller do. Nothing here changes the rules of the game.
static func effects_settings(main) -> Modal:
	var m := Modal.make("EFFECTS", 760.0, 0.74, "How much the screen, the speakers and the controller do. None of this changes the rules of the game.")
	var toggles := [["Screen effects (distortion, colour, blur, speed lines)", "post"], ["Flashes at full strength", "flash"], ["Screen shake", "shake"],
		["Controller rumble", "rumble"], ["Blood", "blood"], ["Damage numbers", "numbers"]]
	for tg in toggles:
		var key: String = tg[1]
		var holder: Array = [null]
		var b := UI.button("", func():
			Save.settings[key] = not bool(Save.settings.get(key, true))
			Save.mark()
			main.apply_settings()
			holder[0].text = "%s:  %s" % [tg[0], "on" if bool(Save.settings[key]) else "off"], 24, 700)
		b.text = "%s:  %s" % [tg[0], "on" if bool(Save.settings.get(key, true)) else "off"]
		holder[0] = b
		m.add(b)
	var grain_row := UI.hbox(20)
	var grain_label := UI.label("Film grain  %d%%" % int(round(float(Save.settings.get("grain", 0.0)) * 100.0)), 24)
	grain_label.custom_minimum_size.x = 260
	grain_row.add_child(grain_label)
	var on_grain := func(v: float) -> void:
		Save.settings["grain"] = v
		Save.mark()
		grain_label.text = "Film grain  %d%%" % int(round(v * 100.0))
		main.apply_settings()
	grain_row.add_child(UI.slider(float(Save.settings.get("grain", 0.0)), on_grain, 0.0, 1.0, 0.05))
	m.add(grain_row)
	var fh: Array = [null]
	var fb := UI.button("", func():
		Save.settings["filter"] = (int(Save.settings.get("filter", 0)) + 1) % PostFx.FILTERS.size()
		Save.mark()
		main.apply_settings()
		fh[0].text = "Screen filter:  %s" % String(PostFx.FILTERS[int(Save.settings["filter"])]), 24, 700)
	fb.text = "Screen filter:  %s" % String(PostFx.FILTERS[clampi(int(Save.settings.get("filter", 0)), 0, PostFx.FILTERS.size() - 1)])
	fh[0] = fb
	m.add(fb)
	m.add(UI.wrapped("With flashes off, bright bursts are dimmed and slowed. With screen effects off the picture is never bent, blurred or tinted; a plain red edge still shows when you are hurt.", 18, G.C_DIM, 700))
	m.add_close("Back")
	m.focus_first()
	return m


## Something the player has to be told once, with one button to go on.
static func notice(title_text: String, text: String, ok: String = "Go on") -> Modal:
	var m := Modal.make(title_text, 760.0)
	m.add(UI.wrapped(text, 24, G.C_BONE, 700))
	m.add(UI.spacer(6))
	m.add(UI.button(ok, m.close, 26, 700))
	m.focus_first()
	return m


static func confirm(title_text: String, text: String, yes: String, cb: Callable, no: String = "Cancel") -> Modal:
	var m := Modal.make(title_text, 760.0)
	m.add(UI.wrapped(text, 24, G.C_BONE, 700))
	m.add(UI.spacer(6))
	m.add(UI.button(no, m.close, 26, 700))
	m.add(UI.button(yes, func():
		m.close()
		cb.call(), 26, 700))
	m.focus_first()
	return m


# --- death ---------------------------------------------------------------------------------------
static func death(main, entry: Dictionary, fate: String) -> Modal:
	var m := Modal.make("", 980.0, 0.82)
	m.closable = false
	var being: String = String(entry.get("being", "knight"))
	var b: Dictionary = G.BEINGS[being]
	m.add(UI.label("%s HAS ENDED" % String(entry.get("name", "")).to_upper(), 56, Color(0.95, 0.25, 0.25), true))
	m.add(UI.rule(Color(0.95, 0.2, 0.2, 0.6)))
	var cause_line := "Killed by %s in %s." % [String(entry.get("killer", "the dark")), String(entry.get("where", ""))]
	if String(entry.get("cause", "")) == "fell":
		cause_line = "Fell into the dark in %s." % String(entry.get("where", ""))
	m.add(UI.wrapped(cause_line, 26, G.C_BONE, 920))
	m.add(UI.wrapped(fate, 22, G.C_EMBER_HOT, 920))
	var row := UI.hbox(26)
	m.add(row)
	row.add_child(_portrait(b["model"], 220.0))
	var v := UI.vbox(6)
	row.add_child(v)
	v.add_child(UI.label("Level %d %s   ·   lived %s" % [int(entry.get("level", 1)), b["title"], G.fmt_time(float(entry.get("playtime", 0.0)))], 22))
	v.add_child(UI.label("Slain: %d   ·   elites %d   ·   bosses %d   ·   Chaos Lords %d" % [int(entry.get("kills", 0)), int(entry.get("elite_kills", 0)),
		int(entry.get("boss_kills", 0)), int(entry.get("lords_slain", 0))], 20, G.C_DIM))
	v.add_child(UI.label("Embers lost: %d   ·   banked in this life: %d" % [int(entry.get("embers_lost", 0)), int(entry.get("embers_banked", 0))], 20, G.C_DIM))
	var deeds: Array = entry.get("deeds", [])
	if deeds.size() > 0:
		v.add_child(UI.wrapped("Deeds: " + ", ".join(deeds), 19, G.C_BONE, 660))
	if bool(entry.get("had_weapon", false)):
		v.add_child(UI.label("Emberbrand is lost below again.", 19, Color(1.0, 0.6, 0.4)))
	m.add(UI.wrapped("This character is gone. The world is exactly as you left it.", 20, G.C_DIM, 920))
	m.add(UI.button("Rise from ashes  ·  %s %s, level 1" % [b["name"], G.roman(int(Save.meta["incarnations"].get(being, 0)) + 1)], func(): main.begin_life(being), 26, 920))
	m.add(UI.button("Wake a different being", func(): main.open_beings(), 26, 920))
	m.add(UI.button("Rest at the title", func(): main.to_title(), 26, 920))
	m.focus_first()
	return m


# --- memorial ------------------------------------------------------------------------------------
static func memorial(_main) -> Modal:
	var list: Array = Save.data["memorial"]
	var m := Modal.make("THE MEMORIAL", 1240.0, 0.84, "%d lives have ended. None of them return." % list.size())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1180, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add(scroll)
	var v := UI.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	if list.is_empty():
		v.add_child(UI.wrapped("The wall is bare. Nobody has ended yet. Give it time.", 24, G.C_DIM, 1100))
	for e in list:
		var being: String = String(e.get("being", "knight"))
		var b: Dictionary = G.BEINGS.get(being, G.BEINGS["knight"])
		var card := UI.panel(Color(0.05, 0.05, 0.07, 0.95), Color(b["color"].r, b["color"].g, b["color"].b, 0.35), 14)
		v.add_child(card)
		var h := UI.hbox(18)
		card.add_child(h)
		h.add_child(_portrait(b["model"], 110.0))
		var c := UI.vbox(3)
		h.add_child(c)
		c.add_child(UI.label("%s   ·   level %d %s" % [String(e.get("name", "")), int(e.get("level", 1)), b["title"]], 26, b["color"], true))
		var how := "Killed by %s in %s" % [String(e.get("killer", "?")), String(e.get("where", "?"))]
		if String(e.get("cause", "")) == "fell":
			how = "Fell in %s" % String(e.get("where", "?"))
		c.add_child(UI.label(how, 20))
		c.add_child(UI.label("Slain %d · elites %d · bosses %d · lords %d · lived %s · %s" % [int(e.get("kills", 0)), int(e.get("elite_kills", 0)),
			int(e.get("boss_kills", 0)), int(e.get("lords_slain", 0)), G.fmt_time(float(e.get("playtime", 0.0))),
			"Chaos" if int(e.get("mode", 0)) == G.Mode.CHAOS else "Normal"], 17, G.C_DIM))
		c.add_child(UI.label("Embers lost %d · banked %d" % [int(e.get("embers_lost", 0)), int(e.get("embers_banked", 0))], 17, G.C_DIM))
		var deeds: Array = e.get("deeds", [])
		if deeds.size() > 0:
			c.add_child(UI.wrapped(", ".join(deeds), 17, G.C_EMBER_HOT, 960))
	m.add_close()
	m.focus_first()
	return m


# --- the Ordeal Board ----------------------------------------------------------------------------
static func board(main) -> Modal:
	var m := Modal.make("THE ORDEAL BOARD", 1000.0, 0.8, "How the dark treats you. Changes apply from the next place you enter.")
	var mode_label := UI.wrapped("", 21, G.C_BONE, 940)
	var heat_label := UI.wrapped("", 21, G.C_BONE, 940)
	var refresh := func():
		if Save.mode() == G.Mode.CHAOS:
			mode_label.text = "CHAOS  ·  Two beings descend together, a human and a beast. Swap between them at will; the other fights on its own. More enemies, two attackers at once, the next room always joins in. +25% embers. If both end, the expedition ends."
		else:
			mode_label.text = "NORMAL  ·  One being, alone. Rooms wake one at a time and only one enemy commits to a lunge at a time. Room to breathe."
		var h := Save.heat()
		heat_label.text = "HEAT %d  ·  Enemy health +%d%%. Ember gain +%d%%. Heat only makes things last longer; it does not make them smarter." % [h, h * 50, h * 10]
	m.add(mode_label)
	m.add(UI.button("Switch mode", func():
		Save.settings["mode"] = G.Mode.NORMAL if Save.mode() == G.Mode.CHAOS else G.Mode.CHAOS
		Save.mark()
		refresh.call()
		main.mode_changed(), 24, 940))
	m.add(UI.spacer(4))
	m.add(heat_label)
	var hrow := UI.hbox(12)
	m.add(hrow)
	hrow.add_child(UI.button("Cooler", func():
		Save.settings["heat"] = max(0, Save.heat() - 1)
		Save.mark()
		refresh.call(), 24, 464))
	hrow.add_child(UI.button("Hotter", func():
		Save.settings["heat"] = min(4, Save.heat() + 1)
		Save.mark()
		refresh.call(), 24, 464))
	m.add(UI.rule())
	var life: Dictionary = main.life
	m.add(UI.wrapped("This life carries Chaos %.1f and Luck %.1f. The next one will wake with Chaos %.1f and Luck %.1f, earned by %d embers spent since this life began." % [
		float(life.get("chaos", 0.0)), float(life.get("luck", 0.0)), float(Save.meta.get("next_chaos", 0.0)), float(Save.meta.get("next_luck", 0.0)),
		int(Save.bank.get("spent_window", 0))], 20, G.C_DIM, 940))
	var tier: int = int(Save.world.get("hub_tier", 0))
	var perks := ["The Apothecary opens (400 spent).", "The Dive shaft is braced: keep 75% of Dive embers when you fall (1,600 spent).", "The lantern tower is lit: every new life wakes with one more flask (5,000 spent)."]
	for i in perks.size():
		m.add(UI.wrapped(("LIT  ·  " if tier > i else "DARK  ·  ") + perks[i], 19, Color(0.6, 1.0, 0.7) if tier > i else G.C_DIM, 940))
	m.add_close()
	refresh.call()
	m.focus_first()
	return m


# --- travel --------------------------------------------------------------------------------------
static func travel(main) -> Modal:
	var m := Modal.make("THE OLD WELL", 900.0, 0.8, "Roots run from here to every Ember Well you have kindled. The road south is always open.")
	var any := false
	for i in G.FLOORS.size():
		if Save.is_opened("well_f%d" % i):
			any = true
			var idx := i
			m.add(UI.button("%s  ·  floor %s" % [G.FLOORS[i]["name"], G.roman(i + 1)], func(): main.travel_to(idx), 26, 840))
	if not any:
		m.add(UI.wrapped("No well below has been kindled yet. Bank embers at one and the roots will remember the way.", 23, G.C_DIM, 840))
	m.add_close("Step back")
	m.focus_first()
	return m


# --- Ember Well (in the dungeon) -----------------------------------------------------------------
static func well(main, hero, dungeon) -> Modal:
	var m := Modal.make("EMBER WELL", 900.0, 0.78)
	var carried: int = int(hero.life.get("embers", 0))
	var info := UI.wrapped("", 23, G.C_BONE, 840)
	m.add(info)
	var set_info := func():
		info.text = "You carry %d embers. The bank holds %d. What the well takes, nothing below can touch." % [int(hero.life.get("embers", 0)), int(Save.bank["embers"])]
	set_info.call()
	if dungeon.dive:
		m.add(UI.wrapped("Dive embers are counted when you leave.", 20, G.C_DIM, 840))
	else:
		var bank_btn := UI.button("Bank %d embers" % carried, Callable(), 26, 840)
		bank_btn.disabled = carried <= 0
		bank_btn.pressed.connect(func():
			var n: int = Save.deposit(hero.life)
			if n > 0:
				Sfx.play("deposit", -1.0)
				FxLib.play(dungeon, "well_pulse", dungeon.rooms[dungeon.well_room]["center"] + Vector3(0, 0.4, 0), {"quiet": true})
				main.hud.toast("%d embers banked. Safe." % n, G.C_EMBER_HOT)
				Save.set_opened("well_f%d" % dungeon.floor_index)
				Save.add_deed(hero.life, "Kindled the well of %s" % dungeon.title)
			bank_btn.text = "Bank 0 embers"
			bank_btn.disabled = true
			set_info.call())
		m.add(bank_btn)
	# resting also patches the worst piece of armour (Hero.rest), except in the Dive, whose armour is a copy. The
	# button promises it only when there is a piece to patch, on the hero or on the partner beside it
	var partner = null
	if main.companion and is_instance_valid(main.companion) and main.companion.alive:
		partner = main.companion
	var worn := func(h) -> bool: return h != null and not h.gear.is_empty() and Gear.repair_all_cost(h.gear) > 0
	var rest_text := "Rest  ·  refill health and flasks (once per visit)"
	if not dungeon.dive and (worn.call(hero) or worn.call(partner)):
		rest_text = "Rest  ·  refill health and flasks, patch the worst armour (once per visit)"
	var rest := UI.button(rest_text, Callable(), 26, 840)
	rest.disabled = dungeon.has_meta("rested")
	# the well's heat closes up one piece of armour: the worst one, by half, once a visit (made here, added after the
	# Rest, so that the Rest can set it to what the rest left)
	var all_whole := "Patch armour  ·  everything you wear is whole"
	var patch: Button = null
	if not hero.gear.is_empty():
		patch = UI.button("Patch armour  ·  the worst piece gets half its strength back (once per visit)", Callable(),
			26, 840)
	rest.pressed.connect(func():
		dungeon.set_meta("rested", true)
		PlayLog.event("rest", {"floor": dungeon.floor_index})
		var mended: Array = []          # the pieces the rest patched, by name, for its toast
		var rested_slot: String = hero.rest()
		if rested_slot != "":
			mended.append(Gear.worn_name(hero.being, hero.gear, rested_slot))
		if partner != null and is_instance_valid(partner) and partner.alive:
			var partner_slot: String = partner.rest()
			if partner_slot != "":
				mended.append(Gear.worn_name(partner.being, partner.gear, partner_slot))
		Sfx.play("flask", -2.0)
		rest.disabled = true
		main.hud.toast("Rested." + ("" if mended.is_empty() else " %s patched." % " and ".join(mended)),
			Color(0.6, 1.0, 0.6))
		# the Patch button follows what the rest left: nothing more to patch, it says so
		if patch != null and Gear.repair_all_cost(hero.gear) <= 0:
			patch.disabled = true
			patch.text = all_whole)
	m.add(rest)
	if patch != null:
		patch.disabled = dungeon.has_meta("patched") or Gear.repair_all_cost(hero.gear) <= 0
		if Gear.repair_all_cost(hero.gear) <= 0:
			patch.text = all_whole
		patch.pressed.connect(func():
			var slot: String = hero.patch_gear()
			if slot != "":
				dungeon.set_meta("patched", true)
				Sfx.play("parry", -6.0, 0.7)
				main.hud.toast("%s patched." % Gear.worn_name(hero.being, hero.gear, slot), G.C_EMBER_HOT)
			patch.disabled = true)
		m.add(patch)
	if not dungeon.dive:
		m.add(UI.button("Return to Lastlight", func():
			m.close()
			main.return_to_surface(), 26, 840))
	m.add_close("Stay below")
	m.focus_first()
	return m


# --- apothecary ----------------------------------------------------------------------------------
static func stall(main) -> Modal:
	var m := Modal.make("THE APOTHECARY", 960.0, 0.8, "Boons for this life only. Paid from the bank; the dark notices spending.")
	var life: Dictionary = main.life
	if not life.has("boons"):
		life["boons"] = {}
	var bank_l := UI.label("", 24, G.C_EMBER_HOT)
	m.add(bank_l)
	var items := [["flask", "Draught of the Deep", "+1 flask this life", 120], ["dmg", "Whetstone of Ash", "+8% damage this life", 150],
		["hp", "Marrow Tonic", "+20 max health this life", 130], ["luck", "Gambler's Knot", "+0.25 Luck this life", 200]]
	var buttons: Array = []
	var refresh := func():
		bank_l.text = "%d embers banked" % int(Save.bank["embers"])
		for i in items.size():
			var n: int = int(life["boons"].get(items[i][0], 0))
			var cost: int = int(items[i][3]) * (n + 1)
			buttons[i].text = "%s  ·  %s  ·  %d embers  (owned %d)" % [items[i][1], items[i][2], cost, n]
			buttons[i].disabled = int(Save.bank["embers"]) < cost or n >= 4
	for i in items.size():
		var idx := i
		var b := UI.button("", func():
			var n: int = int(life["boons"].get(items[idx][0], 0))
			var cost: int = int(items[idx][3]) * (n + 1)
			if Save.spend(cost, "apothecary"):
				life["boons"][items[idx][0]] = n + 1
				Save.mark()
				Sfx.play("buy", -3.0)
				main.boons_changed()
			refresh.call(), 23, 900)
		buttons.append(b)
		m.add(b)
	m.add_close("Leave")
	refresh.call()
	m.focus_first()
	return m


# --- talk ----------------------------------------------------------------------------------------
static func talk(speaker: String, lines: Array) -> Modal:
	var m := Modal.new()
	UI.full(m)
	var p := UI.panel(Color(0.03, 0.03, 0.05, 0.94), Color(1.0, 0.55, 0.15, 0.5), 26)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.custom_minimum_size = Vector2(1200, 0)
	p.position = Vector2(-600, -330)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	m.add_child(p)
	var v := UI.vbox(10)
	p.add_child(v)
	v.add_child(UI.label(speaker, 28, G.C_EMBER_HOT, true))
	var text := UI.wrapped("", 26, G.C_BONE, 1140)
	text.custom_minimum_size.y = 110
	v.add_child(text)
	var idx: Array = [0]
	var next_btn := UI.button("…", Callable(), 22, 300)
	var show := func():
		text.text = String(lines[idx[0]])
		next_btn.text = "Go on" if idx[0] < lines.size() - 1 else "Leave"
	next_btn.pressed.connect(func():
		idx[0] += 1
		if idx[0] >= lines.size():
			m.close()
		else:
			show.call())
	v.add_child(next_btn)
	show.call()
	m.focus_first()
	return m


# --- dive summary --------------------------------------------------------------------------------
static func dive_summary(main, data: Dictionary) -> Modal:
	var m := Modal.make("THE DIVE GIVES YOU BACK", 860.0, 0.82)
	m.closable = false
	m.add(UI.wrapped("Nothing down there was real enough to keep you." if data.get("died", false) else "You climbed out on your own feet.", 24, G.C_BONE, 800))
	m.add(UI.label("Depth reached: %d   (best %d)" % [int(data.get("depth", 1)), int(Save.meta.get("dive_best", 0))], 24))
	m.add(UI.label("Experience kept: %d" % int(data.get("xp", 0)), 24, Color(0.95, 0.8, 0.4)))
	m.add(UI.label("Embers banked: %d of %d" % [int(data.get("banked", 0)), int(data.get("embers", 0))], 24, G.C_EMBER_HOT))
	m.add(UI.button("Back to Lastlight", func():
		m.close()
		main.after_dive(), 26, 800))
	m.focus_first()
	return m
