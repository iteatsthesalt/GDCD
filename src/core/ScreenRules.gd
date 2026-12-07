extends RefCounted
## Self-tests for windows of other shapes. The screens are laid out for 1920 x 1080 and stretched ("canvas_items",
## aspect "expand"), so a 4:3 window gives them a canvas of 1920 x 1440, 16:9 one of 1920 x 1080 and 21:9 one of
## 2520 x 1080. For each screen at each shape one "SCREEN TEST <screen>_<shape>: ... -> ok" line (or FAILED):
## every visible control that carries text or can be pressed lies wholly inside the window, and no two controls
## that can be pressed overlap. The HUD is drawn, not built of controls: there every string it drew is held to
## the same window, and the prompt, the toast and the boss's name the scene set up must be among them. Not seen:
## strings a screen draws itself other than the HUD (the Orrery's map: its count and branch names; the map also
## takes its presses itself, on its stars), scroll bars (the Memorial's), and RichTextLabels (none in these
## screens). AutoBot's scene "screens" runs these; tools/ci/screens_test.sh is the runner. This script has
## no class_name (the project's class cache is shared with another working tree): it is loaded by its path.

## The three windows, by the shape's name: what a player's monitor may give the game.
const SHAPES := [["4x3", Vector2i(960, 720)], ["16x9", Vector2i(1280, 720)], ["21x9", Vector2i(1680, 720)]]
## The size the screens are laid out for (project.godot, display/window/size).
const BASE := Vector2(1920, 1080)
## Less than a pixel out or over is the layout's rounding, not a defect.
const SLACK := 0.5

static var failed := 0
static var ran := 0


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("SCREEN TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## The canvas a window of this many pixels gives the screens: the base size, made wider or taller to the
## window's shape (aspect "expand").
static func canvas_for(px: Vector2i) -> Vector2:
	var k: float = float(px.x) / float(px.y)
	if k > BASE.x / BASE.y:
		return Vector2(round(BASE.y * k), BASE.y)
	return Vector2(BASE.x, round(BASE.x / k))


## The window takes a shape, as it would on a player's monitor. Without a window (--headless) the engine keeps
## no size of its own, so the root window's size is set here, and the canvas behind it follows.
static func _shape(bot, px: Vector2i) -> void:
	bot.get_tree().root.size = px
	await bot._frames(4)


## What a screen shows that can be read or pressed: [name, the part of it on screen, can be pressed] for each
## visible Label with text, each button and each slider under root. A control inside one that clips (a
## ScrollContainer) counts only for its part inside that view, and not at all when it is scrolled away.
static func _controls(root: Control) -> Array:
	var out: Array = []
	var found: Array = root.find_children("*", "Control", true, false)
	found.push_front(root)
	for c in found:
		var ctl: Control = c
		if not ctl.is_visible_in_tree():
			continue
		var reads: bool = ctl is Label and (ctl as Label).text.strip_edges() != ""
		var presses: bool = ctl is BaseButton or ctl is Slider
		if not reads and not presses:
			continue
		var r: Rect2 = ctl.get_global_rect()
		var p: Node = ctl.get_parent()
		while p != null and p != root.get_parent():
			if p is Control and (p as Control).clip_contents:
				r = r.intersection((p as Control).get_global_rect())
			p = p.get_parent()
		if not r.has_area():
			continue
		var words: String = (ctl as Label).text if ctl is Label else ((ctl as Button).text if ctl is Button else "")
		out.append(["%s \"%s\"" % [ctl.get_class(), words.left(48)], r, presses])
	return out


## The strings the HUD drew in its last frame, as [name, rect, false] (see Hud.texts).
static func _hud_texts(hud) -> Array:
	var out: Array = []
	var xf: Transform2D = hud.get_global_transform()
	for t in hud.texts:
		out.append(["text \"%s\"" % String(t[0]).left(48), xf * (t[1] as Rect2), false])
	return out


## How far a rect sticks out of the window, and on which side ("" when it is inside).
static func _out(r: Rect2, win: Rect2) -> Array:
	var sides := [["left", win.position.x - r.position.x], ["right", r.end.x - win.end.x], ["top", win.position.y - r.position.y],
		["bottom", r.end.y - win.end.y]]
	var worst: Array = ["", 0.0]
	for s in sides:
		if float(s[1]) > float(worst[1]):
			worst = s
	return worst


## The rules for one screen at one shape: one SCREEN TEST line. `must` holds words that must be among what was
## judged (the HUD's prompt, toast and boss's name: what the scene set up to be on screen).
static func judge(bot, test: String, items: Array, px: Vector2i, must: Array = []) -> void:
	var vp: Rect2 = bot.get_viewport().get_visible_rect()
	var want: Vector2 = canvas_for(px)
	var where := "%dx%d canvas in a %dx%d window" % [int(vp.size.x), int(vp.size.y), px.x, px.y]
	if not vp.size.is_equal_approx(want):
		_ok(bot, test, false, "%s: the window did not take its shape (a %dx%d canvas was wanted)" % [where, int(want.x), int(want.y)])
		return
	if items.is_empty():
		_ok(bot, test, false, "%s: nothing that can be read or pressed is shown" % where)
		return
	for words in must:
		var found := false
		for it in items:
			if String(it[0]).contains(String(words)):
				found = true
		if not found:
			_ok(bot, test, false, "%s: \"%s\" is not among the %d strings judged" % [where, words, items.size()])
			return
	var texts := 0
	var presses: Array = []
	for it in items:
		var o: Array = _out(it[1], vp)
		if float(o[1]) > SLACK:
			_ok(bot, test, false, "%s: %s sticks out of the window by %d px at the %s" % [where, it[0], int(ceil(float(o[1]))), o[0]])
			return
		if it[2]:
			presses.append(it)
		else:
			texts += 1
	for i in presses.size():
		for j in range(i + 1, presses.size()):
			var both: Rect2 = (presses[i][1] as Rect2).intersection(presses[j][1])
			if both.size.x > SLACK and both.size.y > SLACK:
				_ok(bot, test, false, "%s: %s and %s overlap by %d x %d px" % [where, presses[i][0], presses[j][0], int(ceil(both.size.x)),
					int(ceil(both.size.y))])
				return
	_ok(bot, test, true, "%s: %d texts and %d things to press, all inside the window, none of those to press over another" % [where, texts,
		presses.size()])


## One screen at every shape: the rules, then (with --at-shots) its picture.
static func each_shape(bot, screen: String, root, must: Array = []) -> void:
	for s in SHAPES:
		var px: Vector2i = s[1]
		await _shape(bot, px)
		var items: Array = _hud_texts(root) if root is Hud else _controls(root)
		judge(bot, "%s_%s" % [screen, s[0]], items, px, must)
		await bot.shot("%s_%s" % [screen, s[0]])


## The top screen Main shows.
static func _top(main) -> Modal:
	return main.modals[main.modals.size() - 1] if main.modals.size() > 0 else null


## A modal screen opened by `open`, judged at every shape, then closed.
static func modal(bot, screen: String, open: Callable) -> void:
	var main = bot.main
	main.close_all()
	open.call()
	await bot._frames(4)
	var top := _top(main)
	if top == null:
		for s in SHAPES:
			_ok(bot, "%s_%s" % [screen, s[0]], false, "the screen did not open")
		return
	await each_shape(bot, screen, top)
	main.close_all()
	await bot._frames(2)


## Lives that have ended, for the Memorial to list (more than its view holds, so that it scrolls).
static func _ended(n: int) -> void:
	for i in n:
		var being: String = G.BEING_ORDER[i % G.BEING_ORDER.size()]
		Save.data["memorial"].push_front({"name": "Aldric %s" % G.roman(i + 1), "being": being, "level": 3 + i, "kills": 20 + i * 7,
			"elite_kills": i, "boss_kills": i % 2, "lords_slain": 0, "cause": "fell" if i % 3 == 2 else "wounds", "killer": "Goblin Slinger",
			"where": "Gloomvein Mines", "embers_lost": 100 + i * 40, "embers_banked": 50 * i, "playtime": 600.0 + i * 300.0,
			"deeds": ["Drew Emberbrand", "Destroyed The Pit Warden", "Kindled the well of Gloomvein Mines"], "mode": 0})


## The death screen as a life ends (the fate is the longest the game writes: a killer made a Chaos Lord).
static func _death(main) -> void:
	main.push(Screens.death(main, {"name": "Aldric III", "being": "knight", "level": 6, "kills": 48, "elite_kills": 3, "boss_kills": 1,
		"lords_slain": 0, "deeds": ["Drew Emberbrand", "Destroyed The Pit Warden", "Kindled the well of Gloomvein Mines"], "cause": "wounds",
		"killer": "Goblin Slinger", "where": "Gloomvein Mines", "embers_lost": 412, "embers_banked": 150, "playtime": 1260.0, "had_weapon": true},
		"The Goblin Slinger that killed you is now Vorgath, Goblin Slinger the Ember-Fed, a Chaos Lord, and it carries your 412 embers through Gloomvein Mines."))


static func all(bot) -> void:
	failed = 0
	ran = 0
	var main = bot.main
	main.close_all()
	main.life = Save.begin_life(bot.being)
	_ended(8)
	await main.enter_hub(false)
	await bot._frames(20)
	# the menus, over the town
	await modal(bot, "pause", func(): main.push(Screens.pause(main)))
	await modal(bot, "settings", func(): main.open_settings())
	await modal(bot, "beings", func(): main.open_beings())
	await modal(bot, "memorial", func(): main.open_memorial())
	await modal(bot, "stars", func(): main.open_stars(true))
	await modal(bot, "forge", func(): main.open_armourer())
	await modal(bot, "death", func(): _death(main))
	# the HUD over the town: by the forge, so that its prompt shows, with word of something just done
	var hud = main.hud
	hud.record_texts = true
	var hub: Hub = main.level
	bot._goto(hub.forge_pos + Vector3(0, 0, 1.8), hub.forge_pos)
	main.toast("Marrow Tonic bought. +20 max health this life.", G.C_EMBER_HOT, 60.0)
	await bot._frames(6)
	await each_shape(bot, "hud_town", hud, ["The Armourer's Forge", "Marrow Tonic bought"])
	# the HUD on a floor, in a fight: a foe locked on and a boss's bar shown
	main.life["level"] = 3
	main.life["weapon"] = true
	await main.enter_floor(0)          # The Fall: the first floor with a boss, the Pit Warden
	await bot._frames(30)
	var d: Dungeon = main.level
	var boss = null
	for e in d.enemies:
		if is_instance_valid(e) and e.is_boss:
			boss = e
	for r in d.rooms:
		if r["enemies"].size() > 0 and r["kind"] != "boss" and not d.cam.locked():
			bot._goto(bot._room_view(r), r["center"])
			main.hero.invulnerable = 999.0
			await bot._frames(10)
			main.toggle_lock()
			await bot._frames(4)
	hud.boss_ref = boss
	hud._toasts.clear()          # the town's toast may still be up: one toast, as in the town, not two
	main.toast("Marrow Tonic bought. +20 max health this life.", G.C_EMBER_HOT, 60.0)
	await bot._frames(4)
	if boss == null or not d.cam.locked():
		for s in SHAPES:
			_ok(bot, "hud_fight_%s" % s[0], false, "the fight could not be set up (a boss on the floor: %s, a foe locked on: %s)" % [boss != null,
				d.cam.locked()])
	else:
		bot.say("hud_fight: locked on %s, the bar of %s shown" % [d.cam.lock.display_name, boss.display_name])
		await each_shape(bot, "hud_fight", hud, [String(boss.display_name), "Marrow Tonic bought"])
	hud.record_texts = false
	_ok(bot, "all", failed == 0, "%d run, %d failed" % [ran, failed])
