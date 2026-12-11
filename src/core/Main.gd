extends Node
## Game flow: title, lives, the town, the floors, the Dive, death and rising again.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

var level: Level
var hero: Hero
var companion: Hero
var life: Dictionary = {}
var hud: Hud
var post: PostFx                 # screen effects, drawn under the HUD
var ui: CanvasLayer
var modal_root: Control
var modals: Array = []
var touch: Touch
var bot: AutoBot
var state := "title"            # title | hub | floor | dive | dead | lab
var diving := false
var dive_depth := 0
var dive_embers := 0
var dive_xp := 0.0
var dive_visits: Array = []      # the floor_exit lines of the Dive's depths left so far, written when it ends
var pad_active := false
var pad_id := 0                  # device id of the controller last used
var mouse_look := false          # the mouse is turning the camera (and is hidden) right now
var force_mouse_look := false    # self-test only: act as if a real window and mouse were there
var loading_text := ""
var _busy := false
var _fade_tween: Tween
var sinkhole_s := 0.55           # how long a fall through the sinkhole is seen before the floor; 0 in self-test


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.main = self
	if G.autotest:
		sinkhole_s = 0.0          # a test that wants the fall seen sets it
	post = PostFx.new()
	add_child(post)
	ui = CanvasLayer.new()
	ui.layer = 10
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	hud = Hud.new()
	hud.main = self
	ui.add_child(hud)
	touch = Touch.new()
	ui.add_child(touch)
	modal_root = Control.new()
	UI.full(modal_root)
	modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.process_mode = Node.PROCESS_MODE_ALWAYS
	ui.add_child(modal_root)
	if G.autotest:
		bot = AutoBot.new()
		bot.main = self
		add_child(bot)
	apply_settings()
	show_title()
	# closing the window is a way out like the menu's Quit: the game leaves by quit_game, not at once
	get_tree().set_auto_accept_quit(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


# --- small services ------------------------------------------------------------------------------
func apply_settings() -> void:
	var want_full: bool = bool(Save.settings.get("fullscreen", true)) and not G.autotest
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if want_full else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(mode)
	if touch:
		touch.set_active(bool(Save.settings.get("touch", false)) or DisplayServer.is_touchscreen_available())
	Sfx.apply_volumes()
	if post:
		post.apply_settings()
	FxParts.detail = [0.55, 0.8, 1.0][clampi(int(Save.settings.get("quality", 2)), 0, 2)]
	if level and is_instance_valid(level):
		level.apply_bloom()


func in_play() -> bool:
	return (state == "hub" or state == "floor" or state == "dive") and hero != null and is_instance_valid(hero)


func ui_blocks_input() -> bool:
	return modals.size() > 0 or _busy


func carried_embers() -> int:
	if diving:
		return dive_embers
	return int(life.get("embers", 0))


func place_name() -> String:
	if level is Dungeon:
		var d: Dungeon = level
		if d.dive:
			return d.title
		return "%s · floor %s" % [d.title, G.roman(d.floor_index + 1)]
	if level is Hub:
		return "Lastlight"
	return ""


func key_hint(action: String) -> String:
	if touch and touch.active:
		return {"interact": "USE", "swap": "SWAP", "lock": "LOCK", "art": "ART"}.get(action, "")
	if pad_active:
		return {"interact": "(A)", "swap": "(RB)", "attack": "(X)", "heavy": "(Y)", "dodge": "(B)", "flask": "(LB)", "lock": "(R3)", "art": "(RT)"}.get(action, "")
	return {"interact": "[E]", "swap": "[Tab]", "attack": "[LMB]", "heavy": "[RMB]", "dodge": "[Space]", "flask": "[Q]", "lock": "[F]", "art": "[R]"}.get(action, "")


func controls_hint() -> String:
	if touch and touch.active:
		return "Left thumb moves · drag the right side to look · LOCK holds the view on a foe"
	if pad_active:
		return "Left stick move · Right stick look · X attack · Y heavy · B dodge · R3 lock on · LB flask · RT Ember Art · A use · RB swap · Back constellation"
	return "WASD move · Mouse look · LMB attack · RMB heavy · Space dodge · F / middle mouse lock on · Q flask · R Ember Art · E use · Tab swap · C constellation"


## The mouse turns the camera while you play, and is a pointer again in every menu.
func _mouse_should_look() -> bool:
	if not force_mouse_look and (G.autotest or DisplayServer.get_name() == "headless"):
		return false
	if touch and touch.active:
		return false
	return in_play() and not ui_blocks_input() and level != null and is_instance_valid(level)


func toast(text: String, color: Color = G.C_BONE, time: float = 3.5) -> void:
	hud.toast(text, color, time)
	if G.autotest:
		print("[AT] toast: ", text.replace("\n", " / "))


func banner(title: String, sub: String = "") -> void:
	hud.banner(title, sub)
	if G.autotest:
		print("[AT] banner: ", title, " | ", sub)


func last_life():
	var want: String = String(Save.meta.get("last_life", ""))
	var living: Array = Save.living()
	for l in living:
		if String(l["id"]) == want:
			return l
	return living[0] if living.size() > 0 else null


# --- modal stack ---------------------------------------------------------------------------------
func push(m: Modal) -> Modal:
	modal_root.add_child(m)
	modals.append(m)
	m.closed.connect(func(): _on_modal_closed(m))
	Sfx.play("ui_open", -12.0)
	_update_pause()
	return m


func _on_modal_closed(m: Modal) -> void:
	modals.erase(m)
	_update_pause()
	if modals.size() > 0:
		modals[modals.size() - 1].focus_first()


func close_all() -> void:
	for m in modals.duplicate():
		if is_instance_valid(m):
			m.queue_free()
	modals.clear()
	_update_pause()


func _update_pause() -> void:
	var p := false
	for m in modals:
		if is_instance_valid(m) and m.pauses:
			p = true
	get_tree().paused = p


func confirm(title: String, text: String, yes: String, cb: Callable) -> void:
	push(Screens.confirm(title, text, yes, cb))


func talk(speaker: String, lines: Array) -> void:
	push(Screens.talk(speaker, lines))


func open_beings() -> void:
	push(Screens.beings(self))


func open_settings() -> void:
	push(Screens.settings(self))


func open_memorial() -> void:
	push(Screens.memorial(self))


func open_board() -> void:
	push(Screens.board(self))


func open_travel() -> void:
	push(Screens.travel(self))


func open_stall() -> void:
	push(Screens.stall(self))


func open_well(h, dungeon) -> void:
	push(Screens.well(self, h, dungeon))


func open_armourer() -> void:
	push(ArmourScreen.open(self))


## A piece was mended, changed or reforged at the forge: the hero wearing that set shows it and counts it,
## and the stand by the forge shows it too.
func gear_changed(what: String = "", slot: String = "") -> void:
	for h in [hero, companion]:
		if h and is_instance_valid(h) and h.alive:
			h.gear_changed()
	if level is Hub:
		(level as Hub).forge_changed(what, slot)


func open_stars(read_only: bool = false) -> void:
	var s := StarsScreen.new()
	s.read_only = read_only or not (level is Hub)
	if life.size() > 0:
		var b: String = String(life.get("being", "knight"))
		s.selected = "%s_1_4" % b if not Stars.owned("%s_1_4" % b) else "core"
		var ang := deg_to_rad(-90.0 + Stars.BRANCHES.find(b) * 120.0)
		s.pan = -Vector2(cos(ang), sin(ang)) * 380.0
	push(s)


func stars_changed() -> void:
	if level is Hub:
		FxLib.play(level, "star_bought", (level as Hub).orrery_pos + Vector3(0, 2.6, 0), {"quiet": true})
	for h in [hero, companion]:
		if h and is_instance_valid(h) and h.alive:
			h.recompute()


func boons_changed() -> void:
	stars_changed()


func mode_changed() -> void:
	if Save.mode() == G.Mode.NORMAL:
		Save.meta["party_ended"] = []          # alone, the expedition of two is over: a later Chaos wakes a partner
	if level is Hub and hero and is_instance_valid(hero):
		if Save.mode() == G.Mode.CHAOS and (companion == null or not is_instance_valid(companion)):
			# Chaos switched on: this hero leads, unless it is of the party already led (switched off and on after a
			# swap): then that party wakes again as it was
			if not _in_party(hero.life):
				Save.meta["party_lead"] = String(hero.being)
			# the second hero's models are read here and now, at a menu: written down as that, not as a hitch in play
			var read_before: int = Assets.load_ms
			Assets.reads.clear()
			_spawn_companion(hero.global_position + Vector3(1.8, 0, 0.6))
			# and, while still at the menu, its whole armour, a broken piece included, so that nothing of it is first
			# read in play: after the heroes are swapped (Tab) the Armourer's forge opens on this hero and mends that
			# piece, and this read-ahead is what keeps the mend from reading a model in the middle of play
			read_later()
			if companion != null:          # none when the partner has ended on this expedition
				PlayLog.event("companion_wake", {"being": String(companion.being),
					"load_ms": Assets.load_ms - read_before, "files": _files_read()})
				toast("%s wakes beside you." % companion.display_name, G.C_TEAL)
		elif Save.mode() == G.Mode.NORMAL and companion and is_instance_valid(companion):
			level.heroes.erase(companion)
			companion.queue_free()
			companion = null
		hero.recompute()


func quit_game() -> void:
	Save.write()
	await Sfx.hush()
	get_tree().quit()


# --- transitions ---------------------------------------------------------------------------------
func _fade(to: float, time: float) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if G.autotest or time <= 0.0:
		hud.fade = to
		await get_tree().process_frame
		return
	if post:
		post.wipe_to(to, time)          # the dark closes in from the edges as the picture fades
	_fade_tween = create_tween()
	_fade_tween.tween_property(hud, "fade", to, time)
	await _fade_tween.finished


## The floor or Dive depth being left writes its floor_exit line (Dungeon.close_visit; a visit already closed by
## a death writes none). The town, the labs and no place at all have none.
func _close_visit(why: String) -> void:
	if level != null and is_instance_valid(level) and level is Dungeon:
		(level as Dungeon).close_visit(why)


func _clear_level() -> void:
	G.player = null
	hero = null
	companion = null
	hud.boss_ref = null
	if level and is_instance_valid(level):
		level.queue_free()
	level = null
	Engine.time_scale = 1.0
	if post:
		post.calm()          # the hero that held them is gone with the place
	Assets.clear_cache()


func show_title() -> void:
	close_all()
	_close_visit("title")
	settle_dive(0.0, 0)          # left from the Dive (if it was one): its embers were never banked
	_clear_level()
	state = "title"
	PlayLog.event("title_enter")          # not play: the time from here on is not the last place's
	diving = false
	hud.fade = 0.0
	Sfx.music("mus_title")
	push(Screens.title(self))
	save_notice()


## Still behind the loading screen, once a place is built and the party stands in it: read every model that
## can first be needed there later (Level.later_ids), so that none is read from disk in the middle of play; and
## every texture that can (Level.later_textures: in the town, what the forge's stand can show for each hero), for
## the same reason. Waking the second hero in the town comes here again, and reads its stand's textures as well.
func read_later() -> void:
	if level != null and is_instance_valid(level):
		Assets.preload_list(level.later_ids())
		for id in level.later_textures():
			Assets.texture(String(id))


## The models read from disk since the names were last taken, as file names; the names are taken.
func _files_read() -> Array:
	var out: Array = []
	for r in Assets.reads:
		out.append(String(r["file"]))
	Assets.reads.clear()
	return out


## Tell the player, once, when the saved world was missing or could not be read at launch, or was found only in
## the file a write that did not finish left behind, or only in the copy of the save kept the last time the game
## started and read it whole (see Save.load_status).
## True when there was something to tell.
func save_notice() -> bool:
	var status: String = Save.load_status
	if status != "restored" and status != "unreadable" and status != "stranded" and status != "from_launch":
		return false
	Save.load_status = "ok"
	# a damaged file was found if one was set aside or had to be left in place; otherwise the save was just missing
	var damaged: bool = Save.last_set_aside != "" or not Save.left_in_place.is_empty()
	var text := "The saved world could not be read. " if damaged else "The save file was missing. "
	if status == "stranded":
		text = "The game stopped in the middle of saving, before the new save was in its place. It had been written whole, so the world goes on from it."
	elif status == "restored":
		text += "The copy from just before it was restored, so at most the last moments of play are missing."
	elif status == "from_launch":
		text += "Neither could the copy from just before it be used, so the world goes on from the copy of the save kept the last time the game started and read it whole: it is as it was then."
	else:
		text += "Neither could the copy from just before it, so a new world has begun."
	if not Save.left_in_place.is_empty():
		var where := PackedStringArray()
		for held in Save.left_in_place:
			where.append(ProjectSettings.globalize_path(held))
		text += "\n\nWhat could not be read could not be moved aside either (another program may have it open), so it is still where it was:\n%s\nThe game will not save over it: it tries to move it aside before every save, and saves nothing until it can." % "\n".join(where)
	elif Save.last_set_aside != "":
		text += "\n\nNothing was thrown away. The damaged file was kept, with \"broken\" in its name, in the game's data folder:\n%s" % OS.get_user_data_dir()
	push(Screens.notice("THE SAVED WORLD", text))
	PlayLog.event("save_trouble", {"status": status, "kept": Save.last_set_aside.get_file()})
	return true


func to_title() -> void:
	if hero and is_instance_valid(hero) and hero.alive and not diving:
		hero.life["hp"] = hero.hp
		hero.life["flasks"] = hero.flasks
	Save.write()
	show_title()


## Who walks beside that being in Chaos. The party's lead (Save.meta["party_lead"]) stays its lead through a swap
## (Tab): beside any other being it is the lead. Without a lead (an old save), and beside the lead, the old pair:
## the Knight beside the Nightfox, the Nightfox beside anyone else.
func _partner_of(being: String) -> String:
	var lead: String = String(Save.meta.get("party_lead", ""))
	if lead != "" and being != lead:
		return lead
	return "knight" if being == "nightfox" else "nightfox"


## Whether that life is one of the Chaos party already led: the lead's own, or its partner's.
func _in_party(l: Dictionary) -> bool:
	var lead: String = String(Save.meta.get("party_lead", ""))
	var being: String = String(l["being"])
	return lead != "" and (being == lead or being == _partner_of(lead))


func _spawn_hero(l: Dictionary, pos: Vector3, is_human: bool) -> Hero:
	var h := Hero.new()
	level.add_child(h)
	h.global_position = Vector3(pos.x, 0.0, pos.z)
	h.setup(String(l["being"]), l, level)
	h.damaged.connect(PlayLog.hero_hit)
	h.human = is_human
	h.dive = diving
	if diving:
		h.wear_gear(true)       # the Dive is without consequence: its armour is a copy, and what it suffers is not kept
	level.heroes.append(h)
	return h


func _spawn_companion(pos: Vector3) -> void:
	var partner := _partner_of(String(life["being"]))
	# a partner that has ended stays ended until this expedition ends: it is not woken again at the next place
	if (Save.meta.get("party_ended", []) as Array).has(partner):
		return
	var pl = Save.living_of(partner)
	if pl == null:
		# it wakes with the Chaos and Luck of the life it walks beside (the lead's: a partner that is woken new is never
		# the lead, whose life is there or has ended); the next life's are left for the next life
		pl = Save.begin_life(partner, life)
		_tower_perk(pl)
	pl["floor"] = life.get("floor", -1)
	companion = _spawn_hero(pl, pos, false)
	companion.leader = hero


func _spawn_party(pos: Vector3) -> void:
	hero = _spawn_hero(life, pos, true)
	G.player = hero
	level.cam.target = hero
	level.cam.snap()
	companion = null
	if Save.mode() == G.Mode.CHAOS and not diving:
		_spawn_companion(pos + Vector3(1.8, 0, 0.8))


func _tower_perk(l: Dictionary) -> void:
	if int(Save.world.get("hub_tier", 0)) >= 3:
		if not l.has("boons"):
			l["boons"] = {}
		l["boons"]["flask"] = int(l["boons"].get("flask", 0)) + 1


func begin_life(being: String) -> void:
	## Rise from Ashes: a new level-one incarnation of the same being in the unchanged world.
	if _busy:
		return
	close_all()
	var first: bool = not bool(Save.meta.get("seen_intro", false))
	life = Save.begin_life(being)
	_tower_perk(life)
	Save.meta["last_life"] = life["id"]
	# a new expedition: this being leads the Chaos party, and nobody of it has ended yet
	Save.meta["party_lead"] = being
	Save.meta["party_ended"] = []
	Save.meta["seen_intro"] = true
	Save.mark()
	var lines: Array
	if first:
		lines = ["Beneath every world there is the same root.",
			"In each of those worlds, someone like you went down after it. In each of them, they died.",
			"The Root keeps what it kills. It has been keeping you for a very long time.",
			"Tonight it has enough of you to make one more."]
	else:
		var last: Dictionary = Save.data["memorial"][0] if Save.data["memorial"].size() > 0 else {}
		lines = ["%s has ended. That life is closed. Nothing brings it back." % String(last.get("name", "The last of you")),
			"But somewhere else another of you has just fallen, and the Root has gathered that one too.",
			"What it makes from them will be you again. New. Unpractised. Level one.",
			"The world below has not moved. It remembers what you did. So does whatever killed you."]
	var mercy: String = mercy_line()
	if mercy != "":
		lines.append(mercy)
	_clear_level()
	state = "rise"
	Sfx.music("mus_title")
	hud.fade = 0.0
	push(RiseScreen.make_rise(lines, func(): enter_hub(true)))


## Ashen Mercy in words, for the rise screen: what the row of deaths on one floor gives this life, and until when
## ("The ash remembers: +10% resist, +2 flasks until you pass Gloomvein Mines."); "" without a row (Tune.MERCY).
func mercy_line() -> String:
	var steps: int = Save.mercy_steps()
	if steps <= 0:
		return ""
	var row: Dictionary = Save.meta.get("mercy", {})
	var where: String = String(G.FLOORS[clampi(int(row.get("floor", 0)), 0, G.FLOORS.size() - 1)]["name"])
	if where.begins_with("The "):
		where = "the" + where.substr(3)          # "until you pass the Fall": in the middle of a sentence
	var flasks: int = int(Tune.MERCY["flasks"]) * steps
	return "The ash remembers: +%d%% resist, +%d flask%s until you pass %s." % [
		roundi(float(Tune.MERCY["resist"]) * steps * 100.0), flasks, "" if flasks == 1 else "s", where]


func continue_life(l: Dictionary) -> void:
	if _busy:
		return
	close_all()
	life = l
	Save.meta["last_life"] = life["id"]
	# a life of the party already led (Continue after a swap, or the partner that fought on) goes on with that party
	# and whoever of it has ended; any other life leads a party of its own
	if not _in_party(life):
		Save.meta["party_lead"] = String(life["being"])
		Save.meta["party_ended"] = []
	var f: int = int(life.get("floor", -1))
	if f < 0:
		enter_hub(false)
	else:
		enter_floor(f)


func enter_hub(rising: bool) -> void:
	if _busy:
		return
	_busy = true
	close_all()
	loading_text = "Lastlight"
	await _fade(1.0, 0.5)
	await get_tree().process_frame
	_close_visit("town")
	_clear_level()
	var began: int = Time.get_ticks_msec()
	var read_before: int = Assets.load_ms
	Assets.reads.clear()
	diving = false
	life["floor"] = -1
	var hub := Hub.new()
	level = hub
	add_child(hub)
	hub.setup_hub()
	_spawn_party(hub.spawn_point)
	read_later()
	hero.face(Vector3(0, 0, 1), true)
	state = "hub"
	PlayLog.event("town_enter", {"tier": hub.tier, "build_ms": Time.get_ticks_msec() - began,
		"load_ms": Assets.load_ms - read_before, "files": _files_read()})
	Sfx.music("mus_town")
	if rising:
		# climb out of the cocoon
		hero.global_position = Vector3(0, 0, -11.8)
		hero.set_state(Hero.St.CINEMATIC)
		hero.model.play_from("rise", 1.6, 1.25, 0.0)
		Fx.burst(level.fx, hero.center(), G.C_TEAL, 60, 4.0, 1.6, 0.2, 1.0)
		var h := hero
		var t := create_tween()
		t.tween_interval(0.2 if G.autotest else 3.4)
		t.tween_callback(func():
			if is_instance_valid(h) and h.state == Hero.St.CINEMATIC:
				h.set_state(Hero.St.IDLE))
	Save.mark()
	await get_tree().process_frame
	await _fade(0.0, 0.9)
	_busy = false
	banner("LASTLIGHT", "The town above the Root" if not rising else "%s wakes" % hero.display_name)
	hud.show_help = 14.0
	# a piece left broken is named on coming into the town, where the Armourer mends it: each hero's first broken
	# piece, the partner's too in Chaos (Gear.broken_note)
	for h in [hero, companion]:
		if h != null and is_instance_valid(h):
			var broke_note: String = Gear.broken_note(h.being, h.gear)
			if broke_note != "":
				hud.toast(broke_note, Color(1.0, 0.6, 0.4), 6.0)


func fall_to_floor(h, index: int) -> void:
	## Through the sinkhole.
	if _busy:
		return
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(h.model_pivot, "position:y", -22.0, 1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(h.model_pivot, "rotation:x", 2.6, 1.0)
	var from: int = level.get_instance_id() if level else 0          # by its id: a new place may reuse the memory
	if sinkhole_s > 0.0:
		await get_tree().create_timer(sinkhole_s).timeout
	# the pause menu can be opened while falling: after Leave to title (or any other way out) the fall goes nowhere
	if level == null or level.get_instance_id() != from:
		return
	enter_floor(index)


func enter_floor(index: int) -> void:
	if _busy:
		return
	_busy = true
	close_all()
	index = clampi(index, 0, G.FLOORS.size() - 1)
	loading_text = "%s" % G.FLOORS[index]["name"]
	await _fade(1.0, 0.5)
	await get_tree().process_frame
	_close_visit("exit")
	_clear_level()
	var began: int = Time.get_ticks_msec()
	var read_before: int = Assets.load_ms
	Assets.reads.clear()
	diving = false
	life["floor"] = index
	life["deepest"] = max(int(life.get("deepest", 0)), index + 1)
	Save.pass_floor(index)          # a floor deeper than a row of deaths ends Ashen Mercy, before the heroes are made
	var d := Dungeon.new()
	level = d
	add_child(d)
	d.setup_floor(index)
	_spawn_party(d.entry_point())
	read_later()
	hero.drop_in()
	if companion:
		companion.drop_in(20.0)
	state = "floor"
	PlayLog.event("floor_enter", {"floor": index, "name": String(d.title), "build_ms": Time.get_ticks_msec() - began,
		"load_ms": Assets.load_ms - read_before, "files": _files_read()})
	Sfx.music("mus_%s" % d.biome)
	Save.mark()
	await get_tree().process_frame
	await _fade(0.0, 0.8)
	_busy = false
	banner(String(d.title).to_upper(), "Floor %s" % G.roman(index + 1))
	# the Chaos Lords of this floor, named once on the way in, so that a player can choose to go round them
	var lords: Array = []
	for e in d.enemies:
		if is_instance_valid(e) and e.is_lord:
			lords.append(e.display_name)
	# a lord's name holds a comma of its own ("Urkarn, Goblin Scout the Kindled"), so the names are joined by "and"
	if not lords.is_empty():
		var verb: String = "wait" if lords.size() > 1 else "waits"
		toast("%s %s in %s." % [" and ".join(lords), verb, d.title], Color(1.0, 0.3, 0.3), 6.0)
	if index == 0 and int(Save.meta.get("deaths", 0)) == 0 and not bool(life.get("weapon", false)):
		toast("Something burns in the rubble ahead.", G.C_EMBER_HOT, 6.0)
		toast("Embers you carry are lost if you die. Only an Ember Well makes them safe.", G.C_BONE, 9.0)


func descend() -> void:
	if _busy:
		return
	Sfx.play("rootway", 0.0)
	if hero != null and is_instance_valid(hero) and level != null and is_instance_valid(level):
		FxLib.play(level, "portal", hero.global_position, {"color": Color(1.0, 0.8, 0.5), "quiet": true})
	if diving:
		dive_depth += 1
		_enter_dive_depth()
		return
	var d: Dungeon = level
	if d.floor_index >= G.FLOORS.size() - 1:
		_finish_cycle()
	else:
		for h in [hero, companion]:
			if h and is_instance_valid(h) and h.alive:
				h.life["hp"] = h.hp
				h.life["flasks"] = h.flasks
		enter_floor(d.floor_index + 1)


func travel_to(index: int) -> void:
	Sfx.play("rootway", 0.0)
	enter_floor(index)


func return_to_surface() -> void:
	Sfx.play("rootway", 0.0)
	for h in [hero, companion]:
		if h and is_instance_valid(h) and h.alive:
			h.life["hp"] = -1.0
			h.life["flasks"] = -1
	enter_hub(false)


func _finish_cycle() -> void:
	## The Root Throne is empty. The Root does not stay empty.
	Save.pass_floor(G.FLOORS.size())          # the last floor is passed: a row of deaths there ends (Ashen Mercy)
	Save.world["cycle"] = int(Save.world.get("cycle", 0)) + 1
	Save.add_deed(life, "Emptied the Root Throne (cycle %d)" % int(Save.world["cycle"]))
	Save.add_triumph(String(life["being"]), 5)
	Save.write()
	await enter_hub(false)
	banner("THE ROOT REGROWS", "Cycle %d. Everything below is back, and stronger." % (int(Save.world["cycle"]) + 1))


# --- the Dive ------------------------------------------------------------------------------------
func start_dive() -> void:
	confirm("THE DIVE", "A shaft that goes down without end and without consequence. If you fall there, this life does not end. Only experience and embers come back with you.",
		"Go down", func(): _begin_dive())


func _begin_dive() -> void:
	if hero != null and is_instance_valid(hero) and level != null and is_instance_valid(level):
		FxLib.play(level, "rift", hero.center())
	diving = true
	dive_depth = 1
	dive_embers = 0
	dive_xp = 0.0
	_enter_dive_depth()


func _enter_dive_depth() -> void:
	if _busy:
		return
	_busy = true
	close_all()
	loading_text = "The Dive · depth %d" % dive_depth
	await _fade(1.0, 0.5)
	await get_tree().process_frame
	_close_visit("exit")
	_clear_level()
	var began: int = Time.get_ticks_msec()
	var read_before: int = Assets.load_ms
	Assets.reads.clear()
	diving = true
	var d := Dungeon.new()
	level = d
	add_child(d)
	d.setup_dive(dive_depth, int(life.get("level", 1)))
	hero = _spawn_hero(life, d.entry_point(), true)
	read_later()
	hero.hp = hero.max_hp
	hero.flasks = hero.max_flasks
	G.player = hero
	level.cam.target = hero
	level.cam.snap()
	hero.drop_in()
	state = "dive"
	PlayLog.event("dive_enter", {"depth": dive_depth, "biome": String(d.biome), "build_ms": Time.get_ticks_msec() - began,
		"load_ms": Assets.load_ms - read_before, "files": _files_read()})
	Sfx.music("mus_%s" % d.biome)
	await get_tree().process_frame
	await _fade(0.0, 0.8)
	_busy = false
	banner("THE DIVE", "Depth %d" % dive_depth)


## The Dive is over: the floor_exit lines of its depths (Dungeon.close_visit keeps them in dive_visits) are written,
## in order, now that it is known what became of their embers. Each depth keeps its share of the embers it gave,
## at the Dive's rate, keep (rounded; the last depth's share is what rounding left of banked), and loses the rest.
## Leaving to the title from the Dive keeps nothing. A game quit in the Dive writes none of them.
func settle_dive(keep: float, banked: int) -> void:
	var left := banked
	for i in dive_visits.size():
		var line: Dictionary = dive_visits[i]
		var gained: int = int(line["embers_gained"])
		var kept: int = left if i == dive_visits.size() - 1 else mini(int(round(gained * keep)), left)
		line["embers_banked"] = kept
		line["embers_lost"] = gained - kept
		left -= kept
		PlayLog.event("floor_exit", line)
	dive_visits.clear()


## The Dive ends: on foot (why dive_end), or the hero died there (why death or fell, from the Dungeon). Its depth's
## visit is closed with what the Dive's embers came to.
func end_dive(died: bool, why: String = "dive_end") -> void:
	if not diving or state == "divesum":
		return
	state = "divesum"
	var keep := 1.0
	if died:
		keep = 0.75 if int(Save.world.get("hub_tier", 0)) >= 2 else 0.5
	var banked := int(round(dive_embers * keep))
	_close_visit(why)
	settle_dive(keep, banked)
	Save.bank["embers"] = int(Save.bank["embers"]) + banked
	Save.bank["deposited_total"] = int(Save.bank["deposited_total"]) + banked
	# experience comes back with you
	life["xp"] = float(life.get("xp", 0.0)) + dive_xp
	while float(life["xp"]) >= 55.0 * pow(float(life.get("level", 1)), 1.45):
		life["xp"] = float(life["xp"]) - 55.0 * pow(float(life.get("level", 1)), 1.45)
		life["level"] = int(life["level"]) + 1
	Save.meta["dive_best"] = max(int(Save.meta.get("dive_best", 0)), dive_depth)
	Save.meta["dive_runs"] = int(Save.meta.get("dive_runs", 0)) + 1
	Save.mark()
	Save.write()
	var data := {"died": died, "depth": dive_depth, "xp": int(dive_xp), "embers": dive_embers, "banked": banked}
	var delay := 0.1 if (G.autotest or not died) else 1.6
	await get_tree().create_timer(delay, true, false, true).timeout
	push(Screens.dive_summary(self, data))


func after_dive() -> void:
	diving = false
	life["hp"] = -1.0
	life["flasks"] = -1
	enter_hub(false)


# --- events from the world -----------------------------------------------------------------------
func on_boss_awake(e) -> void:
	hud.boss_ref = e
	Sfx.music("mus_boss", 0.8)
	Sfx.play("boss_intro", 0.0)
	banner(String(e.display_name).to_upper(), String(e.def.get("title", "")))


func on_boss_dead(e) -> void:
	hud.boss_ref = null
	if level is Dungeon:
		Sfx.music("mus_%s" % level.biome, 2.5)
	Sfx.play("levelup", 0.0, 0.7)
	banner("%s DESTROYED" % String(e.display_name).to_upper(), "The way down is open.")
	if G.time_fx:
		G.hold_slowmo(0.3, 1.4)          # held: the killing swing's hit-stop comes after and must not cut it short


func on_tamed(e) -> void:
	var names := ["Pinch", "Ember", "Cinder", "Brine", "Scuttle", "Opal", "Soot", "Pebble", "Kiln", "Marrow"]
	var n: String = names[G.rng.randi_range(0, names.size() - 1)]
	e.display_name = n
	Save.data["tamed"].append({"name": n, "iri": bool(e.iri)})
	if Save.data["tamed"].size() > 12:
		Save.data["tamed"].pop_front()
	if life.size() > 0 and not diving:
		Save.add_deed(life, "Tamed a dragon crab")
	Save.mark()
	toast("%s will follow you now, and wait in Lastlight after." % n, G.C_TEAL)


## A hero's life has ended (entry is its Memorial record). by, from the Dungeon: the killing foe's kind (type, ""
## when no foe killed), whether it was a Chaos Lord before the blow (lord) and whether the death named anything to
## blame (named; a fall names the fall), for the play log's death line.
func on_hero_death(h, entry: Dictionary, by: Dictionary = {}) -> void:
	PlayLog.event("death", {"killer": String(entry.get("killer", "")), "floor": PlayLog.current_floor(),
		"lived_s": int(entry.get("playtime", 0.0)), "who": String(entry.get("name", "")),
		"cause": String(entry.get("cause", "")), "had_weapon": bool(entry.get("had_weapon", false)),
		"killer_type": String(by.get("type", "")),
		"lord": bool(by.get("lord", false)), "named": bool(by.get("named", true))})
	var was_active: bool = h == hero
	var other: Hero = companion if was_active else hero
	if other and is_instance_valid(other) and other.alive:
		# Chaos: one ended, the other fights on
		toast("%s has ended. %s fights on." % [String(entry.get("name", "")), other.display_name], Color(1.0, 0.4, 0.4), 5.0)
		# and it stays ended until this expedition ends: no new life of that being is woken at the next place
		var ended: Array = (Save.meta.get("party_ended", []) as Array).duplicate()
		ended.append(String(h.being))
		Save.meta["party_ended"] = ended
		if was_active:
			hero = other
			hero.human = true
			hero.leader = null
			G.player = hero
			level.cam.target = hero
			life = hero.life
			Save.meta["last_life"] = life["id"]
		companion = null
		return
	state = "dead"
	hud.boss_ref = null
	Sfx.stop_music(1.5)
	if level and is_instance_valid(level) and is_instance_valid(h):
		level.cam.focus_on(h.global_position)
		level.cam.zoom_target = 0.7
	Engine.time_scale = 0.35 if not G.autotest else 1.0
	var delay := 0.2 if G.autotest else 2.6
	await get_tree().create_timer(delay, true, false, true).timeout
	Engine.time_scale = 1.0
	# a fall is seen to its end (out of sight, Hero ends it 1.5 s in) before the screen comes: the screen stops the
	# world, and a body stopped in mid-fall would hang there behind it
	while is_instance_valid(h) and h.state == Hero.St.FALLING and h.is_physics_processing():
		await get_tree().physics_frame
	if state != "dead":
		return
	push(Screens.death(self, entry, String(entry.get("fate", ""))))


# --- rig lab -------------------------------------------------------------------------------------
func open_rig_lab(effects: bool = false) -> void:
	if _busy:
		return
	_busy = true
	close_all()
	await _fade(1.0, 0.3)
	_clear_level()
	var lab := RigLab.new()
	level = lab
	add_child(lab)
	lab.setup_lab()
	state = "lab"
	PlayLog.event("lab_enter")          # not play either; written in the frame the lab was built in
	if effects:
		lab.set_fx_mode(true)
		var fx_panel := FxLabPanel.new()
		fx_panel.lab = lab
		push(fx_panel)
	else:
		var panel := RigLabPanel.new()
		panel.lab = lab
		push(panel)
	await _fade(0.0, 0.4)
	_busy = false


## In the lab: change between the Rig Lab's panel and the Effects Lab's.
func swap_lab_panel(to_effects: bool) -> void:
	if state != "lab" or not (level is RigLab):
		return
	close_all()
	var lab: RigLab = level
	lab.set_fx_mode(to_effects)
	if to_effects:
		var fx_panel := FxLabPanel.new()
		fx_panel.lab = lab
		push(fx_panel)
	else:
		var panel := RigLabPanel.new()
		panel.lab = lab
		push(panel)


# --- input ---------------------------------------------------------------------------------------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and abs(ev.axis_value) > 0.5):
		pad_active = true
		pad_id = ev.device          # the controller in use: its right stick aims
	elif ev is InputEventKey or ev is InputEventMouseButton:
		pad_active = false
	if ev.is_action_pressed("pause") or ev.is_action_pressed("ui_cancel"):
		if modals.size() > 0:
			var top: Modal = modals[modals.size() - 1]
			if top.closable:
				if top is RigLabPanel or top is FxLabPanel:
					to_title()
				else:
					top.close()
		elif in_play() and not _busy:
			push(Screens.pause(self))
		get_viewport().set_input_as_handled()
		return
	if modals.size() > 0 or _busy or not in_play():
		return
	if ev is InputEventMouseMotion:
		if mouse_look:
			var k: float = CameraRig.MOUSE_RAD * float(Save.settings.get("look", 1.0))
			var inv: float = -1.0 if bool(Save.settings.get("invert_y", false)) else 1.0
			level.cam.look(ev.screen_relative.x * k, ev.screen_relative.y * k * inv)
		return
	if ev.is_action_pressed("swap"):
		_swap()
	elif ev.is_action_pressed("lock"):
		toggle_lock()
	elif ev.is_action_pressed("ui_stars"):
		open_stars(true)


## Lock the view onto a foe, let go of it, or (with nothing to lock) swing round behind the hero.
func toggle_lock() -> void:
	if not in_play() or hero == null or not hero.alive:
		return
	var was: bool = level.cam.locked()
	var now: bool = level.cam.toggle_lock(level)
	if now != was:
		Sfx.play("ui_open", -9.0, 1.5 if now else 1.1)


func _swap() -> void:
	if companion == null or not is_instance_valid(companion) or not companion.alive or hero.busy():
		return
	var a := hero
	hero = companion
	companion = a
	hero.human = true
	hero.leader = null
	companion.human = false
	companion.leader = hero
	G.player = hero
	level.cam.target = hero
	life = hero.life
	Save.meta["last_life"] = life["id"]
	Sfx.play("ui_open", -6.0)
	Fx.ring(level.fx, hero.global_position, 2.5, hero.info["color"], 0.3)


## What the state of the game does to the sound and the picture: a hero near death hears the
## world as if through water, a fight opens the music up, a menu softens the game behind it.
func _mix() -> void:
	var low := 0.0
	var fight := 0.0
	if in_play() and hero != null and is_instance_valid(hero):
		if not hero.alive:
			low = 1.0
		elif hero.hp < hero.max_hp * 0.25:
			low = 0.4
		if level != null and is_instance_valid(level) and level.cam != null:
			fight = level.cam.crowd
		if hud.boss_ref != null and is_instance_valid(hud.boss_ref):
			fight = 1.0
	if state == "dead":
		low = 1.0
	var veiled: bool = modals.size() > 0 and in_play()
	Sfx.muffle = maxf(low, 0.55 if veiled and get_tree().paused else 0.0)
	Sfx.tension = fight
	if post:
		# hidden menus (a flag's picture taken from the pause menu) veil nothing
		post.hold("blur", 0.7 if veiled and get_tree().paused and modal_root.visible else 0.0)


func _process(_delta: float) -> void:
	_mix()
	mouse_look = _mouse_should_look()
	var want := Input.MOUSE_MODE_CAPTURED if mouse_look else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want
