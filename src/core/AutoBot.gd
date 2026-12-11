class_name AutoBot
extends Node
## Self-playing test driver (run with:  godot --path . -- --autotest [--at-time=120] [--at-shots=dir]
## [--at-being=nightfox] [--at-chaos]). It walks out of town, falls, draws the sword, fights
## through floors, dies, rises again and exercises the menus, printing a log as it goes.

var main
var t := 0.0
var limit := 90.0
var shots_dir := ""
var being := "knight"
var _log_t := 0.0
var _phase := "boot"
var _phase_t := 0.0
var _shot_t := 0.0
var _shot_n := 0
var _lives := 0
var _screens_done := false
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _goal := Vector3.ZERO
var _goal_t := 0.0
var _menu_step := 0
var _used: Dictionary = {}
var speed := 1.0
var scene := ""
var scene_floor := 0
var god := false
var fall_at := 0.0
var start_mode := 0
var _tame_done := false
var _fall_done := false
var _bloom_done := false
var _lunge_done := false
var _anim_checked := 0
var _play_t := 0.0
var _cam_checks := 0
var _cam_bad := 0
var _pose_checked := 0
var passive := false          # scene mode: the bot does not drive the hero
var perf_frames := 120        # --at-perf-frames: how many frames the load probe measures in each view


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Put the hero somewhere, looking toward a point, with the camera settled behind it.
func _goto(pos: Vector3, toward = null) -> void:
	main.hero.global_position = Vector3(pos.x, 0, pos.z)
	if toward != null:
		main.hero.face(G.flat(toward - pos), true)
	main.level.cam.snap()
	main.hud._banner_t = 0.0
	main.hud.show_help = 0.0
	if OS.get_cmdline_user_args().has("--at-debug"):
		var cam: CameraRig = main.level.cam
		say("   goto: hero %s facing %s | camera %s yaw %.2f pitch %.2f arm %.2f side %.2f" % [str(main.hero.global_position.snapped(Vector3.ONE * 0.01)),
			str(main.hero.facing.snapped(Vector3.ONE * 0.01)), str(cam.global_position.snapped(Vector3.ONE * 0.01)), cam.yaw, cam.pitch, cam.arm, cam.side])


## A spot near the south wall of a room, from which most of the room is in view looking north.
func _room_view(r: Dictionary) -> Vector3:
	var rect: Rect2i = r["rect"]
	var c: Vector3 = r["center"]
	var z: float = rect.end.y * 4.0 - 5.3
	# not on a pit and not inside a prop: try the middle first, then to either side, then nearer the wall
	for spot in [Vector3(c.x, 0.0, z), Vector3(c.x - 4.0, 0.0, z), Vector3(c.x + 4.0, 0.0, z), Vector3(c.x, 0.0, z + 2.7), Vector3(c.x - 4.0, 0.0, z + 2.7),
			Vector3(c.x + 4.0, 0.0, z + 2.7)]:
		if not main.level.is_pit(spot) and not main.level.is_blocked(spot):
			return spot
	return Vector3(c.x, 0.0, z)


## Samples where the hero is drawn on screen, after everything else has moved for the frame.
class Probe extends Node:
	var hero
	var cam
	var on := false
	var xs: Array = []
	var world: Array = []
	var arms: Array = []

	func _init() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		if on and is_instance_valid(hero) and is_instance_valid(cam):
			cam.look_idle = 0.0          # as if someone were holding the view: no drift round behind
			var p: Vector3 = hero.visual_position()
			xs.append(cam.cam.unproject_position(p + Vector3(0, 1.0, 0)).x)
			world.append(p)
			arms.append(cam.arm * cam.side)


## Motion test (run with --fixed-fps 144). The picture is drawn more often than physics steps;
## the hero must glide, not hop, both through the world and in front of the camera.
func _smooth_test() -> void:
	var hero = main.hero
	var cam: CameraRig = main.level.cam
	_goto(Vector3(10.0, 0, -2.0), Vector3(10.0, 0, 8.0))
	var probe := Probe.new()
	probe.hero = hero
	probe.cam = cam
	add_child(probe)
	Input.action_press("move_right")          # by the camera's right, which is west from here
	probe.on = true
	await _wait(0.62)                          # up to speed, camera settled into its place behind
	probe.xs.clear()
	probe.world.clear()
	probe.arms.clear()
	await _wait(1.15)
	probe.on = false
	Input.action_release("move_right")
	var xs: Array = probe.xs
	var w: Array = probe.world
	var probe_arms: Array = probe.arms
	probe.queue_free()
	if xs.size() < 20:
		say("smooth test: FAILED (only %d samples)" % xs.size())
		return
	var steps: Array = []
	for i in range(1, w.size()):
		steps.append(G.flat_dist(w[i], w[i - 1]))
	var mean := 0.0
	var biggest := 0.0
	var smallest := 1e9
	for s in steps:
		mean += float(s)
		biggest = maxf(biggest, float(s))
		smallest = minf(smallest, float(s))
	mean /= steps.size()
	# On screen: where the hero is drawn may drift (the camera eases round things in its way), but
	# it must not shake. Shake is the frame-to-frame change of the frame-to-frame change.
	var lo := 1e9
	var hi := -1e9
	var shake := 0.0
	for i in xs.size():
		lo = minf(lo, float(xs[i]))
		hi = maxf(hi, float(xs[i]))
		if i >= 2:
			shake = maxf(shake, absf(float(xs[i]) - 2.0 * float(xs[i - 1]) + float(xs[i - 2])))
	var arm_lo := 1e9
	var arm_hi := -1e9
	for a in probe_arms:
		arm_lo = minf(arm_lo, float(a))
		arm_hi = maxf(arm_hi, float(a))
	var travelled: float = G.flat_dist(w[0], w[w.size() - 1])
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ok: bool = travelled > 4.0 and biggest < mean * 1.3 and smallest > mean * 0.7 and shake < 0.75
	say("smooth test: %d frames at %d fps, hero ran %.2f m; per-frame step mean %.4f m, min %.4f, max %.4f; on screen (%dx%d) the hero drifted %.1f px and shook %.2f px (camera arm %.2f..%.2f) -> %s" % [
		xs.size(), int(round(1.0 / maxf(get_process_delta_time(), 0.0001) * Engine.time_scale)), travelled, mean, smallest, biggest, int(vp.x), int(vp.y), hi - lo, shake,
		arm_lo, arm_hi, "ok" if ok else "FAILED (judder)"])


## Scene mode: set up one situation, photograph it, quit. Used to check how the game looks.
func _run_scene() -> void:
	passive = true
	await _frames(6)
	match scene:
		"perf":
			# what each place asks of a graphics card, against a budget (see PerfProbe)
			limit = 1.0e9          # the probe ends itself; on a slow card the 90 s test limit would cut it short
			main.close_all()
			# as the heaviest being (PerfProbe.BEING), unless --at-being= names another
			main.life = Save.begin_life(PerfProbe.being_for(OS.get_cmdline_user_args()))
			await PerfProbe.run(self)
		"perfrules":
			# the load probe's own tests, without a renderer: the gate fails on placeholders, and the being it
			# measures as is the heaviest, it knows when a place did not come, and it judges the frame rate on the
			# views, not on the frames just after loading (see PerfProbe.rules)
			main.close_all()
			main.life = Save.begin_life(being)
			await PerfProbe.rules(self)
		"shadowrules":
			# what casts shadows at each graphics setting, in the town and on a floor (see ShadowRules)
			main.close_all()
			main.life = Save.begin_life(being)
			await ShadowRules.all(self)
		"playlog":
			# a short scripted life, then the play log is read back from disk (see PlayLogRules)
			await PlayLogRules.all(self)
		"saverules":
			# the saved world: written and read back, damaged, restored, and played on (see SaveRules)
			await SaveRules.all(self)
		"loadrules":
			# once a place is on screen, nothing that happens there reads a model from disk (see LoadRules)
			await LoadRules.all(self)
		"screens":
			# every screen in windows of three shapes: what can be read or pressed lies inside the window (see
			# src/core/ScreenRules.gd; it has no class_name, so it is loaded by its path)
			await load("res://src/core/ScreenRules.gd").all(self)
		"quit":
			# Quit chosen in the game's own menu while a floor is sounding (see tools/ci/exit_test.sh)
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
			say("quit from the menu")
			main.quit_game()
			return
		"quitclose":
			# the same moment, left the way a player mostly does: the window is closed
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
			# The close is asked as the window's close button asks it in Godot 4.7.2 (Window::_event_callback, on
			# WINDOW_EVENT_CLOSE_REQUEST): first the notification to the nodes, which Main answers with quit_game,
			# then the root window's signal close_requested, which is where the tree's own auto-accept listens
			# (SceneTree::_main_window_close). Without the signal the tree's auto-accept is never asked, and a game
			# that no longer turns it off would leave this scene the same way. With it, such a game ends at the end
			# of this very frame, before the silence has had its moment: so "window closed" is said only a frame
			# later, and a game that quit at once never says it (the runner then counts it as not finished).
			say("closing the window")
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().root.close_requested.emit()
			await get_tree().process_frame
			say("window closed, and the game still here a frame later: it leaves by its own way out")
			await get_tree().create_timer(3.0, true, false, true).timeout
			say("STILL RUNNING three seconds after the window was closed")
		"quitpaused":
			# the same moment, left the way a player gets to Quit: through the pause menu, which pauses the game
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
			main.push(Screens.pause(main))
			if not get_tree().paused:
				say("NOT PAUSED by the pause menu: this scene cannot test what it is for")
			else:
				say("quit from the menu, the game paused")
				main.quit_game()
				await get_tree().create_timer(3.0, true, false, true).timeout
				say("STILL RUNNING three seconds after Quit was chosen in the pause menu")
			main.close_all()        # unpaused, so that a way out held up by the pause can still end the game
		"quitbot":
			# the same moment, left the way every self-test ends: by the bot's own quit below
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
		"quitlong":
			# the same moment, but the bot quits right after a hitch: one frame made long on purpose, and in the
			# frame after it the silence before quitting must still last its moment, in real time and in frames
			# (see Sfx.hush). It is the bot's own way out that is measured, so that the engine's report at exit
			# is about this silence too.
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
			OS.delay_msec(400)
			await _frames(1)
			say("scene done")
			var began: int = Time.get_ticks_msec()
			var from_frame: int = Engine.get_process_frames()
			await _quit()          # the silence, then the game is asked to quit: it ends with this frame
			var took: int = Time.get_ticks_msec() - began
			var frames: int = Engine.get_process_frames() - from_frame
			say("EXIT TEST after_long_frame: in the frame after a frame of 400 ms the silence lasted %d ms and %d frames (%d ms and 2 frames asked for) -> %s" % [
				took, frames, int(Sfx.HUSH_S * 1000.0), "ok" if took >= int(Sfx.HUSH_S * 1000.0) and frames >= 2 else "FAILED"])
			return
		"hush":
			# the silence before quitting, by its own rules (see Sfx.hush)
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_floor(1)
			await _wait(4.0)
			await _hush_test()
		"title":
			await _frames(4)
			await shot("title")
			main.open_beings()
			await _frames(4)
			await shot("beings")
			main.close_all()
			main.open_settings()
			await _frames(4)
			await shot("settings")
		"hub":
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			await shot("hub_wake")                       # as you rise: looking out over the town
			_goto(Vector3(0.6, 0, -7.6), Vector3(0, 0, -14))
			await _frames(10)
			await shot("hub_cocoon")
			_goto(Vector3(8.6, 0, -3.4), Vector3(13.5, 0, -7))
			await _frames(10)
			await shot("hub_orrery")
			_goto(Vector3(-8.6, 0, -7.0), Vector3(-13, 0, -11.5))
			await _frames(10)
			await shot("hub_memorial")
			_goto(Vector3(0, 0, 13.0), Vector3(0, 0, 38))
			await _frames(10)
			await shot("hub_gate")
		"smooth":
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(30)
			await _smooth_test()
		"fxcensus":
			# every effect in the library, played once; nothing may be left behind
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			await FxTest.census(self)
		"fxrules":
			# the rules behind the effects: statuses, kegs, shots, deaths, elites, the Ember Art, the switches
			main.close_all()
			main.life = Save.begin_life(being)
			main.life["level"] = 3
			main.life["weapon"] = false
			await main.enter_floor(maxi(scene_floor, 1))
			await _frames(30)
			await FxRules.all(self)
		"gearrules":
			# separate armour: the rules, a hero taking blows, what is drawn, temper, the Dive, the next life
			main.close_all()
			main.life = Save.begin_life(being)
			main.life["level"] = 3
			main.life["weapon"] = false
			await main.enter_floor(maxi(scene_floor, 1))
			await _frames(30)
			await GearRules.all(self)
		"fightrules":
			# the hero's damage taken, in its order: multipliers, ward, armour, then the safety nets; the keg and
			# the dodge (src/core/FightRules.gd; no class_name, so it is loaded by its path). Each test begins its
			# own life on floor 1
			await load("res://src/core/FightRules.gd").all(self)
		"balancerules":
			# the balance numbers: each rule of src/core/Tune.gd is what the game uses (src/core/BalanceRules.gd; no
			# class_name, so it is loaded by its path). Each test begins its own life on floor 1
			await load("res://src/core/BalanceRules.gd").all(self)
		"knightrules":
			# the Knight's body: the owner's own knight in his own plate, with sword and shield (see KnightRules)
			main.close_all()
			main.life = Save.begin_life("knight")
			main.life["level"] = 3
			main.life["weapon"] = false
			await main.enter_floor(maxi(scene_floor, 1))
			await _frames(30)
			await KnightRules.all(self)
		"gearhub":
			# the Armourer's forge in Lastlight and its screen
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			await GearRules.hub(self)
		"gearlab":
			# every being on the lab stage in every form of its armour (software-rendered runs)
			await main.open_rig_lab(false)
			await _frames(10)
			main.close_all()
			await _frames(2)
			await GearShots.lab(self)
		"gearguests":
			# the user's own two characters on the lab stage (software-rendered runs)
			await main.open_rig_lab(false)
			await _frames(10)
			main.close_all()
			await _frames(2)
			await GearShots.guests(self)
		"gearplay":
			# the armour in the game itself: worn, failing, breaking off (software-rendered runs)
			main.close_all()
			main.life = Save.begin_life(being)
			main.life["level"] = 6
			main.life["weapon"] = false
			main.life["boons"] = {"hp": 4}
			await main.enter_floor(maxi(scene_floor, 2))
			await _frames(30)
			await GearShots.play(self)
		"geartown":
			# the forge in the town, and its screen (software-rendered runs)
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			await GearShots.town(self)
		"fxplay":
			# the effects pass photographed in the game itself (software-rendered runs)
			main.close_all()
			main.life = Save.begin_life(being)
			main.life["level"] = 6
			main.life["weapon"] = true
			main.life["boons"] = {"hp": 4}
			await main.enter_floor(maxi(scene_floor, 2))
			await _frames(30)
			await FxShots.run(self)
		"fxtown":
			# every weather over the town, photographed
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			var amb: Ambience = main.level.ambience
			amb.hold = true
			for wid in Ambience.ORDER:
				amb.set_weather(wid, true)
				_goto(Vector3(0, 0, 6.0), Vector3(0, 0, -14))
				await _wait(4.0 if wid != "rain" and wid != "storm" else 1.6)
				if wid == "storm":
					amb.thunder()
					await _frames(1)
				await shot("town_%s" % wid)
			main.hero.global_position = Vector3(3, 0, 2)
			for i in 20:
				main.hero._footfall(true)
				main.hero.global_position += Vector3(0, 0, 0.55)
			_goto(Vector3(3, 0, 14.5), Vector3(3, 0, 2))
			await _wait(0.4)
			await shot("town_prints")
		"fxweather":
			main.close_all()
			main.life = Save.begin_life(being)
			await main.enter_hub(false)
			await _frames(20)
			await FxRules.weather(self)
		"fxlab":
			await main.open_rig_lab(true)
			await _frames(10)
			await FxRules.lab(self)
		"fxlabshot":
			# the Effects Lab with an effect picked: its six facets on the panel
			await main.open_rig_lab(true)
			await _frames(10)
			var lab_panel: FxLabPanel = null
			for m in main.modals:
				if m is FxLabPanel:
					lab_panel = m
			if lab_panel != null:
				for pick_id in ["fire_explosion", "slash", "cam_radial", "amb_rain"]:
					lab_panel.pick(pick_id)
					await _wait(0.35)
					await shot("lab_%s" % pick_id)
				lab_panel.search("decals fire")
				await _wait(0.3)
				await shot("lab_search")
		"fxdump":
			# the whole effects library written out as data, for other tools and other engines
			var lib := FxLib.library()
			var path := "res://tools/effects_library.json"
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f == null:
				say("FX TEST dump: cannot write %s -> FAILED" % path)
			else:
				f.store_string(JSON.stringify(lib, " ") + "\n")
				f.close()
				var text := FileAccess.get_file_as_string(path)
				var back = JSON.parse_string(text)
				var whole: bool = back is Dictionary and (back["effects"] as Array).size() == FxLib.all().size()
				say("FX TEST dump: %d effects in %d groups and %d statuses written to %s (%d KB) -> %s" % [(lib["effects"] as Array).size(),
					(lib["groups"] as Array).size(), (lib["statuses"] as Array).size(), path, text.length() / 1024, "ok" if whole else "FAILED"])
		"geardump":
			# the armour rules written out as data: docs/ARMOUR.md is made from this file
			var gear_rules := Gear.rules()
			var gear_path := "res://tools/armour_rules.json"
			var gf := FileAccess.open(gear_path, FileAccess.WRITE)
			if gf == null:
				say("GEAR TEST dump: cannot write %s -> FAILED" % gear_path)
			else:
				gf.store_string(JSON.stringify(gear_rules, " ") + "\n")
				gf.close()
				var gear_back = JSON.parse_string(FileAccess.get_file_as_string(gear_path))
				var gear_whole: bool = gear_back is Dictionary and (gear_back["sets"] as Dictionary).size() == Gear.SETS.size()
				say("GEAR TEST dump: %d sets of %d pieces in %d forms written to %s -> %s" % [(gear_rules["sets"] as Dictionary).size(),
					Gear.SLOTS.size(), Gear.FORMS, gear_path, "ok" if gear_whole else "FAILED"])
		"fxshow":
			# effects played three at a time for the screenshot run (--at-fx=core | combat | states | magic | world | a,b,c)
			await main.open_rig_lab()
			await _frames(8)
			var which := "core"
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--at-fx="):
					which = a.split("=")[1]
			var list: Array = FxTest.SHOW[which] if FxTest.SHOW.has(which) else Array(which.split(","))
			if OS.get_cmdline_user_args().has("--at-close"):
				await FxTest.closeups(self, list)
			else:
				await FxTest.gallery(self, list)
		"fight":
			# a few seconds of the bot really fighting, locked on: how combat reads from this camera
			main.close_all()
			main.life = Save.begin_life(being)
			main.life["level"] = 3 + scene_floor * 2
			main.life["weapon"] = true
			main.life["boons"] = {"hp": 4}
			await main.enter_floor(scene_floor)
			await _frames(30)
			var arena: Dungeon = main.level
			for r in arena.rooms:
				if r["enemies"].size() > 1 and r["kind"] != "boss" and not _used.has("fight"):
					_used["fight"] = true
					_goto(_room_view(r), r["center"])
					god = true
					await _frames(10)
					main.toggle_lock()
					passive = false
					for i in 4:
						await _frames(14)
						await shot("f%d_fight%d" % [scene_floor, i + 1])
					passive = true
		"floor":
			main.close_all()
			main.life = Save.begin_life(being)
			if scene_floor > 0:
				main.life["level"] = 1 + scene_floor * 2
				main.life["weapon"] = true
			await main.enter_floor(scene_floor)
			var quick: bool = OS.get_cmdline_user_args().has("--at-quick")
			await _frames(14 if quick else 40)
			await shot("f%d_entry" % scene_floor)
			var d: Dungeon = main.level
			var n := 0
			for r in d.rooms:
				if r["enemies"].size() > 0 and r["kind"] != "boss" and n < (1 if quick else 2):
					n += 1
					_goto(_room_view(r), r["center"])
					main.hero.invulnerable = 99.0
					await _frames(30 if quick else 34)
					await shot("f%d_room%d_%s" % [scene_floor, n, String(r["kind"])])
					if not quick and n == 1:
						# the same room locked onto the nearest foe, and looking back the other way
						main.toggle_lock()
						await _frames(26)
						await shot("f%d_room%d_locked" % [scene_floor, n])
						if main.level.cam.locked():
							main.toggle_lock()
						_goto(r["center"] + Vector3(0, 0, -3.0), r["center"] + Vector3(0, 0, 8.0))
						await _frames(12)
						await shot("f%d_room%d_south" % [scene_floor, n])
			for r in d.rooms:
				if quick:
					break
				if r["kind"] == "well" or r["kind"] == "boss" or r["kind"] == "exit":
					_goto(_room_view(r), r["center"])
					main.hero.invulnerable = 99.0
					await _frames(36)
					await shot("f%d_%s" % [scene_floor, String(r["kind"])])
			if not quick:
				# a corridor, seen along its length
				for cy in d.H:
					for cx in d.W:
						if d.cell(cx, cy) == Dungeon.FLOOR and d.room_of[cy * d.W + cx] == -1 and d.cell(cx, cy + 1) == Dungeon.FLOOR \
								and d.cell(cx, cy + 2) == Dungeon.FLOOR and d.room_of[(cy + 2) * d.W + cx] == -1 and not _used.has("corridor"):
							_used["corridor"] = true
							_goto(Vector3(cx * 4.0 + 2.0, 0, cy * 4.0 + 6.5), Vector3(cx * 4.0 + 2.0, 0, cy * 4.0 + 16.0))
							await _frames(12)
							await shot("f%d_corridor" % scene_floor)
		"lab":
			await main.open_rig_lab()
			await _frames(14)
			await shot("lab_aura_trail")
			var lab: RigLab = main.level
			lab.effects_on = ["flame", "halo", "wisps", "circuit"]
			lab.focus = "full"
			lab.color_i = 2
			lab.show_char(lab.ids.find("ascended"))
			lab.play("spin")
			await _frames(18)
			await shot("lab_ascended")
			lab.effects_on = ["electric", "frost", "sparks", "dissolve"]
			lab.color_i = 5
			lab.show_char(lab.ids.find("nightfox"))
			lab.play("attack1")
			await _frames(18)
			await shot("lab_nightfox")
		"stars":
			main.close_all()
			main.life = Save.begin_life(being)
			Save.bank["embers"] = 5000
			for id in ["knight_1_4", "knight_1_5", "knight_1_3", "knight_2_4", "knight_1_6", "nightfox_1_4", "unwritten_1_5"]:
				Stars.buy(id)
			await main.enter_hub(false)
			main.open_stars()
			await _frames(8)
			await shot("stars")
			main.close_all()
			main.push(Screens.death(main, {"name": "Aldric III", "being": "knight", "level": 6, "kills": 48, "elite_kills": 3, "boss_kills": 1, "lords_slain": 0,
				"deeds": ["Drew Emberbrand", "Destroyed The Pit Warden"], "cause": "wounds", "killer": "Goblin Slinger", "where": "Gloomvein Mines", "embers_lost": 412,
				"embers_banked": 150, "playtime": 1260.0, "had_weapon": true}, "The Goblin Slinger that killed you is now Vorgath, Goblin Slinger the Ember-Fed, a Chaos Lord, and it carries your 412 embers through Gloomvein Mines."))
			await _frames(6)
			await shot("death")
	say("scene done")
	Save.write()
	_quit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-time="):
			limit = float(a.split("=")[1])
		elif a.begins_with("--at-shots="):
			shots_dir = a.split("=")[1]
		elif a.begins_with("--at-being="):
			being = a.split("=")[1]
		elif a == "--at-chaos":
			Save.settings["mode"] = G.Mode.CHAOS
		elif a.begins_with("--at-seed="):
			# seeds the bot's own choices; a world read from a save (--at-keep-save) keeps the seed it was made with,
			# so that a second launch plays on in the first one's world
			var s := int(a.split("=")[1])
			if Save.load_status == "none" or Save.load_status == "unreadable":
				Save.world["seed"] = s
			G.rng.seed = s
			seed(s)
		elif a.begins_with("--at-speed="):
			speed = float(a.split("=")[1])
		elif a.begins_with("--at-heat="):
			Save.settings["heat"] = int(a.split("=")[1])
		elif a.begins_with("--at-bank="):
			Save.bank["embers"] = int(a.split("=")[1])
		elif a == "--at-god":
			god = true
		elif a.begins_with("--at-fall="):
			fall_at = float(a.split("=")[1])
		elif a.begins_with("--at-quality="):
			Save.settings["quality"] = int(a.split("=")[1])
		elif a.begins_with("--at-bloom="):
			Save.settings["bloom"] = float(a.split("=")[1])
		elif a == "--at-nosmooth":
			Actor.smoothing = false
		elif a.begins_with("--at-perf-frames="):
			perf_frames = int(a.split("=")[1])
		elif a.begins_with("--at-scene="):
			scene = a.split("=")[1]
		elif a.begins_with("--at-floor="):
			scene_floor = int(a.split("=")[1])
	Save.settings["fullscreen"] = false
	start_mode = int(Save.settings.get("mode", 0))
	Sfx.tree_exiting.connect(_say_hushed)
	print("[AT] autotest start limit=", limit, " shots=", shots_dir, " being=", being, " seed=", Save.world["seed"], " speed=", speed)
	# where this run's play log is, so that a runner can keep it (tools/ci/balance_runs.sh)
	print("[AT] play log: ", ProjectSettings.globalize_path(PlayLog.path))


func say(msg: String) -> void:
	print("[AT] %6.1f %s" % [t, msg])


func shot(tag: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		_shot_n += 1
		var path := "%s/%02d_%s.png" % [shots_dir, _shot_n, tag]
		img.save_png(path)
		say("shot " + path)


func _process(delta: float) -> void:
	if speed != 1.0 and Engine.time_scale != speed:
		Engine.time_scale = speed
	t += delta
	_phase_t += delta
	_log_t += delta
	_shot_t += delta
	if t >= limit:
		var fx_ids: Array = FxLib.played.keys()
		fx_ids.sort()
		var fx_plays := 0
		var fx_bits: Array = []
		for fid in fx_ids:
			fx_plays += int(FxLib.played[fid])
			fx_bits.append("%s=%d" % [fid, int(FxLib.played[fid])])
		say("effects: %d plays of %d different effects (library %d); guards broken %d; asked for but unknown %d" % [fx_plays, fx_ids.size(), FxLib.all().size(),
			Enemy.guards_broken, FxLib.missing.size()])
		say("fxplayed: " + ",".join(fx_bits))
		# a model read from disk in the middle of play is a hitch: the play log names each one (see LoadRules)
		var hitches: Array = []
		for mr in PlayLogRules._of(PlayLogRules.read_log(), "model_read"):
			var where: String = ("floor %d" % int(mr["floor"])) if int(mr.get("floor", -1)) >= 0 else "the surface"
			hitches.append("%s on %s" % [String(mr.get("file", "?")).get_file(), where])
		say("LOAD TEST play: %d models read from disk in the middle of play%s -> %s" % [hitches.size(),
			"" if hitches.is_empty() else " (%s)" % ", ".join(hitches), "ok" if hitches.is_empty() else "FAILED"])
		say("done: lives=%d deaths=%d bank=%d stars=%d anim_checks=%d pose_checks=%d camera_checks=%d camera_bad=%d" % [_lives, int(Save.meta["deaths"]), int(Save.bank["embers"]),
			Save.data["stars"]["owned"].size(), _anim_checked, _pose_checked, _cam_checks, _cam_bad])
		if OS.get_cmdline_user_args().has("--at-keep-save"):
			say(_seed_kept())
		Save.write()
		_quit()
		return
	if scene != "":
		if _phase == "boot":
			_phase = "scene"
			_run_scene()
		return
	match _phase:
		"boot":
			if _phase_t > 0.6:
				shot("title")
				_go_phase("menus")
		"menus":
			_menus()
		"start":
			if _phase_t > 0.4:
				_lives += 1
				if scene_floor > 0:
					# jump straight to a deeper floor with a seasoned character (tests bosses and biomes)
					main.close_all()
					main.life = Save.begin_life(being)
					main.life["level"] = 6 + scene_floor * 3
					main.life["weapon"] = true
					main.life["boons"] = {"hp": 4, "dmg": 4, "flask": 3}
					main.enter_floor(scene_floor)
				else:
					var saved = Save.living_of(being) if OS.get_cmdline_user_args().has("--at-keep-save") else null
					if saved != null:
						# a second launch: the life the save holds is taken up where it was left
						say("continued a saved life: %s, level %d, floor %d" % [String(saved["name"]), int(saved["level"]), int(saved.get("floor", -1))])
						say(_launch_made())
						main.continue_life(saved)
					else:
						main.begin_life(being)
				_go_phase("play")
		"play":
			_play(delta)


## SAVE TEST launch_made (tools/ci/save_test.sh, second launch): this launch read a good save, so the copy of it
## kept at launch must be whole and written by this launch, not left by an earlier run.
func _launch_made() -> String:
	var copy: String = Save.save_path() + ".launch"
	var began: int = int(Time.get_unix_time_from_system() - Time.get_ticks_msec() / 1000.0)
	var whole: bool = Save._parse(copy) != null
	var made_now: bool = whole and FileAccess.get_modified_time(copy) >= began - 1
	return "SAVE TEST launch_made: %s %s -> %s" % [copy.get_file(),
		"is whole and was written at this launch" if made_now else ("is older than this launch" if whole else "is missing or not whole"),
		"ok" if made_now else "FAILED"]


## SAVE TEST seed_kept (tools/ci/save_test.sh, end of the second launch): the world played on is the one the save
## held, so its seed is still the seed in the copy of the save kept when this launch began.
func _seed_kept() -> String:
	var copy = Save._parse(Save.save_path() + ".launch")
	if copy == null or not copy.get("world", {}).has("seed"):
		return "SAVE TEST seed_kept: no whole copy of the save made at launch to compare with -> FAILED"
	var began: int = int(copy["world"]["seed"])
	var ends: int = int(Save.world["seed"])
	return "SAVE TEST seed_kept: the save read at launch holds world seed %d, the world ends with seed %d -> %s" % [began, ends,
		"ok" if began == ends else "FAILED"]


func _go_phase(p: String) -> void:
	_phase = p
	_phase_t = 0.0


func _menus() -> void:
	## Open and close each screen once so that every builder runs.
	if _phase_t < 0.35:
		return
	_phase_t = 0.0
	_menu_step += 1
	main.close_all()
	match _menu_step:
		1: main.open_beings()
		2: main.open_settings()
		3: main.open_memorial()
		4: main.open_stars(true)
		5: _press_all(main.push(Screens.board(main)), ["Switch mode", "Hotter", "Hotter", "Cooler", "Cooler", "Switch mode"])
		6: main.push(Screens.travel(main))
		7: _press_all(main.push(Screens.talk("Test", ["One.", "Two.", "Three."])), ["Go on", "Go on", "Leave"])
		8: _press_all(main.push(Screens.confirm("TEST", "Confirm dialog.", "Yes", func(): say("confirm callback ok"))), ["Yes"])
		9: main.push(Screens.pause(main))
		10:
			var sm: Modal = main.push(Screens.settings(main))
			_nudge_sliders(sm)
			_press_all(sm, ["Touch controls", "Touch controls", "Graphics", "Graphics", "Graphics"])
		11:
			Save.bank["embers"] = int(Save.bank["embers"]) + 300
			_press_all(main.push(Screens.stall(main)), ["Draught", "Whetstone"])
			Save.bank["embers"] = 0
			main.life = {}
		12: main.push(Screens.dive_summary(main, {"died": true, "depth": 3, "xp": 120, "embers": 200, "banked": 100}))
		13: main.push(Screens.memorial(main))
		14:
			# every effects switch there and back again, the filter once round, the grain slider
			var before: Dictionary = Save.settings.duplicate()
			var em: Modal = main.push(Screens.effects_settings(main))
			_nudge_sliders(em)
			_press_all(em, ["Screen effects", "Screen effects", "Flashes", "Flashes", "Screen shake", "Screen shake", "Controller rumble", "Controller rumble",
				"Blood", "Blood", "Damage numbers", "Damage numbers", "Screen filter", "Screen filter", "Screen filter", "Screen filter", "Screen filter"])
			var same := true
			for k in ["post", "flash", "shake", "rumble", "blood", "numbers", "filter"]:
				if Save.settings.get(k) != before.get(k):
					same = false
			Save.settings["grain"] = before.get("grain", 0.0)
			main.apply_settings()
			say("effects settings: %d switches pressed there and back, filter once round %d filters -> %s" % [6, PostFx.FILTERS.size(), "ok" if same else "FAILED (a switch did not come back)"])
		_:
			say("menus ok")
			Save.settings["mode"] = start_mode
			Save.bank["spent_total"] = 0
			Save.bank["spent_window"] = 0
			Save.meta["next_chaos"] = 0.0
			Save.meta["next_luck"] = 0.0
			Save.world["hub_tier"] = 0
			_go_phase("start")
	if _menu_step == 4:
		shot("stars")
	elif _menu_step == 1:
		shot("beings")


func _nudge_sliders(m: Modal) -> void:
	## Move every slider on a screen and put it back, so the callbacks behind them run.
	var n := 0
	var bloom_label: Label = null
	for l in m.find_children("*", "Label", true, false):
		if String(l.text).begins_with("Bloom"):
			bloom_label = l
	var moved := ""
	for s in m.find_children("*", "HSlider", true, false):
		var sl: HSlider = s
		var was := sl.value
		sl.value = sl.max_value if was < sl.max_value else sl.min_value
		if bloom_label and is_equal_approx(sl.max_value, 2.0):
			moved = bloom_label.text          # what the label says with the bloom slider at its end
		sl.value = was
		n += 1
	say("sliders moved: %d (volumes %.2f/%.2f/%.2f, bloom %.2f, label '%s' then '%s')" % [n, float(Save.settings["master"]),
		float(Save.settings["music"]), float(Save.settings["sfx"]), float(Save.settings.get("bloom", -1.0)), moved,
		bloom_label.text if bloom_label else "?"])


func _bloom_test(lvl) -> void:
	## The Bloom setting must reach the environment of the place being played, live.
	var e: Environment = lvl.env.environment
	var before := e.glow_intensity
	var keep: float = float(Save.settings.get("bloom", 1.0))
	Save.settings["bloom"] = 1.5
	main.apply_settings()
	var raised := e.glow_intensity
	Save.settings["bloom"] = keep
	main.apply_settings()
	var ok: bool = is_equal_approx(raised, lvl.glow_base * 1.5) and is_equal_approx(e.glow_intensity, before)
	say("bloom test: base %.2f, at 150%% %.2f, restored %.2f -> %s" % [lvl.glow_base, raised, e.glow_intensity, "ok" if ok else "FAILED"])


func _pad_event(device: int, button: JoyButton, pressed: bool) -> void:
	var b := InputEventJoypadButton.new()
	b.device = device
	b.button_index = button
	b.pressed = pressed
	Input.parse_input_event(b)


func _pad_axis(device: int, axis: JoyAxis, value: float) -> void:
	var m := InputEventJoypadMotion.new()
	m.device = device
	m.axis = axis
	m.axis_value = value
	Input.parse_input_event(m)


func _pad_test() -> void:
	## A controller that is not device 0 must drive the game too (the bindings are "any device"),
	## and the game must notice which controller is in use. Simulated: no hardware involved.
	var results: Array = []
	for device in [0, 3]:
		_pad_event(device, JOY_BUTTON_X, true)
		_pad_axis(device, JOY_AXIS_LEFT_X, 0.9)
		await get_tree().process_frame
		await get_tree().process_frame
		var ok: bool = Input.is_action_pressed("attack") and Input.get_action_strength("move_right") > 0.5 \
				and main.pad_active and main.pad_id == device
		results.append("device %d: attack=%s move_right=%.2f pad_id=%d %s" % [device, str(Input.is_action_pressed("attack")),
			Input.get_action_strength("move_right"), main.pad_id, "ok" if ok else "FAILED"])
		_pad_event(device, JOY_BUTTON_X, false)
		_pad_axis(device, JOY_AXIS_LEFT_X, 0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		if Input.is_action_pressed("attack") or Input.get_action_strength("move_right") > 0.1:
			results.append("device %d: release FAILED" % device)
	main.pad_active = false
	main.pad_id = 0
	say("pad test: " + " | ".join(results))


## The set pieces that need the hero to themselves, one after the other.
func _floor_tests(hero, lvl) -> void:
	await _camera_test(hero, lvl)
	if is_instance_valid(hero) and hero.alive and is_instance_valid(lvl) and main.level == lvl:
		await _lunge_test(hero, lvl)


func _still(hero, frames: int = 240) -> void:
	var n := 0
	while is_instance_valid(hero) and hero.alive and hero.state != Hero.St.IDLE and n < frames:
		await get_tree().physics_frame
		n += 1


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## How many sound players in the whole game are playing right now.
func _sounding() -> int:
	var n := 0
	for p in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if (p as AudioStreamPlayer).playing:
			n += 1
	for p in get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false):
		if (p as AudioStreamPlayer3D).playing:
			n += 1
	return n


## Sfx.hush by its own rules, on a floor that is sounding: everything falls silent, the mixer gets its moment
## of real time, and nothing asked for afterwards starts. (That the ways out of the game call it is what
## tools/ci/exit_test.sh looks at, in the engine's own words at exit.)
func _hush_test() -> void:
	var at: Vector3 = main.hero.global_position
	Sfx.play("hit")
	Sfx.play_at("slam", at)
	var before: int = _sounding()
	var began: int = Time.get_ticks_msec()
	await Sfx.hush()
	var took: int = Time.get_ticks_msec() - began
	var after: int = _sounding()
	say("EXIT TEST silence: %d players sounding before the hush (music, the cave, a blow, a slam), %d after -> %s" % [before, after,
		"ok" if before >= 4 and after == 0 else "FAILED"])
	# the silence is kept by the real clock, so all of what was asked for
	say("EXIT TEST moment: the mixer was given %d ms of real time to let go (%d asked for, all of it) -> %s" % [took,
		int(Sfx.HUSH_S * 1000.0), "ok" if took >= int(Sfx.HUSH_S * 1000.0) else "FAILED"])
	Sfx.play("swing")
	Sfx.play_at("hurt", at)
	Sfx.music("mus_town")
	Sfx.ambience("amb_wind")
	var brazier: AudioStreamPlayer3D = Sfx.loop_at("amb_fire")
	main.level.add_child(brazier)
	await _frames(3)
	var late: int = _sounding()
	say("EXIT TEST for_good: a swing, a cry, other music, other air and a brazier asked for after the hush: %d sounding -> %s" % [late,
		"ok" if late == 0 else "FAILED"])


## The run is over: the bot stops, every sound is silenced, and only then does the game quit (see Sfx.hush).
func _quit() -> void:
	set_process(false)
	set_physics_process(false)
	await Sfx.hush()
	get_tree().quit()


## Every way out silences every sound before the engine takes the game down. Whether it did is read at the
## moment Sfx leaves the tree, as the engine takes the game down and before its own report at exit (see
## tools/ci/exit_test.sh). Every self-played run and scene prints this line.
func _say_hushed() -> void:
	say("EXIT TEST hushed: Sfx left the tree %s -> %s" % ["hushed" if Sfx._hushed else "NOT hushed",
		"ok" if Sfx._hushed else "FAILED"])


## A foe the bot itself puts on a floor for one of its tests, awake. Reading its model is the test's doing
## and not the place's, so that read is not left for the play log to write down as a hitch in play.
func _own_foe(lvl: Level, kind: String, at: Vector3) -> Enemy:
	var before: int = Assets.reads.size()
	var e: Enemy = lvl.spawn_enemy(kind, at, {"awake": true})
	Assets.reads.resize(before)
	return e


## Wait this much game time (frames are not a fixed length of time in a self-played run).
func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


## The third-person camera: turning it, steering by it, keeping it out of the walls and the
## floor, locking on, and the mouse and right stick reaching it.
func _camera_test(hero, lvl) -> void:
	var d: Dungeon = lvl
	var cam: CameraRig = lvl.cam
	var was_passive := passive
	passive = true
	hero.invulnerable = 12.0
	await _still(hero)
	var back: Vector3 = hero.global_position
	var bad: Array = []
	# 1. turning: look() moves it by what was asked, and up / down stop at their limits
	cam.face_along(Vector3(0, 0, 1))
	cam.look(0.5, 0.2)
	if not (is_equal_approx(cam.yaw, -0.5) and is_equal_approx(cam.pitch, CameraRig.PITCH_REST + 0.2)):
		bad.append("look() gave yaw %.3f pitch %.3f" % [cam.yaw, cam.pitch])
	cam.look(0.0, 9.0)
	var top: float = cam.pitch
	cam.look(0.0, -9.0)
	if not (is_equal_approx(top, CameraRig.PITCH_MAX) and is_equal_approx(cam.pitch, CameraRig.PITCH_MIN)):
		bad.append("pitch limits %.3f / %.3f" % [top, cam.pitch])
	# 2. steering: up on the stick runs away from the camera, right runs to its right
	cam.face_along(Vector3(1, 0, 0))
	cam.look(0.0, 0.0)
	Input.action_press("move_up")
	await _ticks(3)
	var ahead: Vector3 = hero.move_input
	Input.action_release("move_up")
	Input.action_press("move_right")
	await _ticks(3)
	var right: Vector3 = hero.move_input
	Input.action_release("move_right")
	await _ticks(2)
	if ahead.distance_to(cam.forward_flat()) > 0.05 or right.distance_to(cam.right_flat()) > 0.05 or cam.forward_flat().distance_to(Vector3(1, 0, 0)) > 0.05:
		bad.append("steering: up gave %s, right gave %s with the camera looking %s" % [str(ahead.snapped(Vector3.ONE * 0.01)), str(right.snapped(Vector3.ONE * 0.01)),
			str(cam.forward_flat().snapped(Vector3.ONE * 0.01))])
	# 3. walls and floor: stand in the corners of a room and by its walls and look every way
	var rect: Rect2i = d.rooms[d.start_room]["rect"]
	var wx0: float = rect.position.x * 4.0
	var wx1: float = rect.end.x * 4.0
	var wz0: float = rect.position.y * 4.0
	var wz1: float = rect.end.y * 4.0
	var hug := 0.45          # as close as the hero's own body lets it stand: shoulder or back touching the wall
	var spots := [Vector3(wx0 + 0.9, 0, wz0 + 0.9), Vector3(wx1 - 0.9, 0, wz1 - 0.9), Vector3(wx0 + 0.9, 0, wz1 - 0.9), Vector3((wx0 + wx1) * 0.5, 0, wz1 - 0.7),
		Vector3(wx0 + hug, 0, (wz0 + wz1) * 0.5 + 1.0), Vector3(wx1 - hug, 0, (wz0 + wz1) * 0.5 - 1.0), Vector3((wx0 + wx1) * 0.5 + 1.0, 0, wz0 + hug),
		Vector3((wx0 + wx1) * 0.5 - 1.0, 0, wz1 - hug), Vector3(wx0 + hug, 0, wz0 + hug), Vector3(wx1 - hug, 0, wz1 - hug), Vector3(wx1 - hug, 0, wz0 + hug)]
	var looks := 0
	var worst := 99.0
	var nearest := 99.0
	for spot in spots:
		if d.cell(d.cell_of(spot).x, d.cell_of(spot).y) != Dungeon.FLOOR:
			continue
		hero.global_position = spot
		await _ticks(2)
		for yi in 16:
			for p in [CameraRig.PITCH_MIN, -0.2, CameraRig.PITCH_REST, 0.6, CameraRig.PITCH_MAX]:
				cam.yaw = wrapf(yi * TAU / 16.0, -PI, PI)
				cam.pitch = p
				cam.snap_keep_view()
				looks += 1
				var cp: Vector3 = cam.global_position
				worst = minf(worst, cp.y)
				nearest = minf(nearest, cp.distance_to(hero.global_position + Vector3(0, CameraRig.HEIGHT, 0)))
				for off in [Vector3.ZERO, Vector3(0.15, 0, 0), Vector3(-0.15, 0, 0), Vector3(0, 0, 0.15), Vector3(0, 0, -0.15)]:
					var c: Vector2i = d.cell_of(cp + off)
					if d.cell(c.x, c.y) == Dungeon.VOID:
						bad.append("camera in a wall at %s (yaw %.2f pitch %.2f)" % [str(cp.snapped(Vector3.ONE * 0.01)), cam.yaw, p])
						break
				if cp.y < CameraRig.GROUND - 0.03:
					bad.append("camera under the floor: y %.2f at pitch %.2f" % [cp.y, p])
	hero.global_position = back
	cam.snap()
	await _ticks(2)
	# 4. lock-on: takes a foe in view, the view and the swing go to it, and it lets go when it dies
	var spot2: Vector3 = hero.global_position
	for i in 24:
		# somewhere a few steps off with nothing solid in between
		var try_at: Vector3 = d.random_open_near(hero.global_position, 5.0)
		if G.flat_dist(try_at, hero.global_position) > 2.5 and cam.sees(try_at + Vector3(0, 1.0, 0)):
			spot2 = try_at
			break
	var foe: Enemy = _own_foe(d, "skeleton", spot2)
	foe.damage_taken_mult = 0.0          # it has to outlast the test
	await _ticks(3)
	cam.face_along(G.flat(foe.global_position - hero.global_position))
	hero.face(-G.flat(foe.global_position - hero.global_position), true)     # back turned: only the lock can square it up
	main.toggle_lock()
	var took: bool = cam.locked()
	var took_it: bool = cam.lock == foe
	if took and not took_it:
		cam.lock = foe                   # something else was nearer the middle of the view: use ours
	await _wait(0.8)
	var aimed := 9.0
	var swing := -2.0
	var squared := -2.0
	if cam.locked():
		var to: Vector3 = G.flat(cam.lock.global_position - hero.global_position).normalized()
		aimed = cam.forward_flat().angle_to(to)
		squared = hero.facing.dot(to)
		if OS.get_cmdline_user_args().has("--at-debug"):
			say("   lock debug: to=%s facing=%s aim=%s move=%s state=%d dist=%.2f human=%s" % [str(to.snapped(Vector3.ONE * 0.01)), str(hero.facing.snapped(Vector3.ONE * 0.01)),
				str(hero.aim_dir.snapped(Vector3.ONE * 0.01)), str(hero.move_input.snapped(Vector3.ONE * 0.01)), hero.state, G.flat_dist(cam.lock.global_position, hero.global_position), str(hero.human)])
		hero.stamina = hero.max_stamina
		hero.aim_assist = false
		await _ticks(2)
		if hero._try_attack(false):
			swing = hero.facing.dot(G.flat(cam.lock.global_position - hero.global_position).normalized())
		hero.aim_assist = true
		await _still(hero)
	var held = cam.lock
	foe.damage_taken_mult = 1.0
	if is_instance_valid(held) and held.alive:
		held.damage_taken_mult = 1.0
		held.invulnerable = 0.0
		held.take_damage(1e7, hero, Vector3.ZERO, {})
	await _frames(6)
	var moved_on: bool = cam.lock != held or not cam.locked()
	if cam.locked():
		main.toggle_lock()
	if is_instance_valid(foe) and foe.alive:
		foe.take_damage(1e7, hero, Vector3.ZERO, {})
	if not (took and aimed < 0.25 and squared > 0.9 and swing > 0.97 and moved_on and not cam.locked()):
		bad.append("lock-on: took=%s (the test foe=%s) view off by %.2f rad, stood facing %.2f, swing facing %.2f, let go=%s, still locked=%s" % [
			str(took), str(took_it), aimed, squared, swing, str(moved_on), str(cam.locked())])
	# 5. the mouse and the right stick turn it, and a menu takes the mouse back
	main.force_mouse_look = true
	await _frames(2)
	var on_in_play: bool = main.mouse_look
	cam.face_along(Vector3(0, 0, 1))
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(100, 40)
	mm.screen_relative = Vector2(100, 40)
	Input.parse_input_event(mm)
	await _frames(2)
	var k: float = CameraRig.MOUSE_RAD * float(Save.settings.get("look", 1.0))
	var by_mouse: bool = absf(cam.yaw - (-100.0 * k)) < 0.02 and absf(cam.pitch - (CameraRig.PITCH_REST + 40.0 * k)) < 0.02
	var seen_yaw: float = cam.yaw
	main.push(Screens.pause(main))
	await _frames(2)
	var off_in_menu: bool = not main.mouse_look
	Input.parse_input_event(mm)
	await _frames(2)
	var menu_still: bool = is_equal_approx(cam.yaw, seen_yaw)
	main.close_all()
	main.force_mouse_look = false
	await _frames(2)
	cam.face_along(Vector3(0, 0, 1))
	_pad_axis(2, JOY_AXIS_RIGHT_X, 1.0)
	await _wait(0.25)
	var by_stick: float = cam.yaw
	_pad_axis(2, JOY_AXIS_RIGHT_X, 0.0)
	await _frames(2)
	main.pad_active = false
	main.pad_id = 0
	if not (on_in_play and by_mouse and off_in_menu and menu_still and by_stick < -0.05):
		bad.append("input: mouse look on in play=%s, mouse turned it=%s, off in a menu=%s, still in the menu=%s, stick turned it to %.3f" % [
			str(on_in_play), str(by_mouse), str(off_in_menu), str(menu_still), by_stick])
	cam.snap()
	passive = was_passive
	if bad.is_empty():
		say("camera test: turning, steering, %d views from corners and walls (lowest %.2f m, closest %.2f m to the hero), lock-on (view off by %.2f rad, stood facing %.2f, swing facing %.2f), mouse and stick -> ok" % [
			looks, worst, nearest, aimed, squared, swing])
	else:
		say("camera test: FAILED: " + " | ".join(bad))


func _lunge_test(hero, lvl) -> void:
	## Swinging at the edge of a pit must not carry the hero in: a full three-hit chain aimed
	## straight at a pit from 1.3 m away has to leave the hero alive and on the floor.
	var d: Dungeon = lvl
	var found := false
	var pos := Vector3.ZERO
	var dir := Vector3.ZERO
	for cy in d.H:
		for cx in d.W:
			if found or d.cell(cx, cy) != Dungeon.PIT:
				continue
			for o in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if d.cell(cx + o.x, cy + o.y) == Dungeon.FLOOR:
					dir = Vector3(-o.x, 0.0, -o.y)          # from the floor cell toward the pit
					pos = Vector3(cx * 4.0 + 2.0, 0.0, cy * 4.0 + 2.0) - dir * 3.3
					found = true
					break
	if not found:
		say("lunge test: no pit on this floor")
		return
	var was_passive := passive
	passive = true
	var back: Vector3 = hero.global_position
	hero.global_position = pos
	hero.invulnerable = 6.0
	var swings := 0
	for i in 3:
		var wait := 0
		while hero.state != Hero.St.IDLE and wait < 240 and hero.alive:
			await get_tree().physics_frame
			wait += 1
		if not hero.alive or hero.state != Hero.St.IDLE:
			break
		hero.aim_assist = false         # swing exactly where told
		hero.aim_dir = dir
		hero.stamina = hero.max_stamina
		if hero._try_attack(false):
			swings += 1
		await get_tree().physics_frame
	var wait2 := 0
	while hero.state == Hero.St.ATTACK and wait2 < 240:
		await get_tree().physics_frame
		wait2 += 1
	var travelled: float = G.flat(hero.global_position - pos).dot(dir)
	var ok: bool = swings == 3 and hero.alive and hero.state != Hero.St.FALLING and not d.is_pit(hero.global_position)
	say("lunge test: %d swings at a pit from 1.3 m, moved %.2f m toward it -> %s" % [swings, travelled, "ok" if ok else "FAILED (fell in)"])
	if ok:
		# the heavy attack as well (for the Nightfox that is a seven-metre pounce), from 3 m back
		var pos2: Vector3 = pos - dir * 1.7
		hero.global_position = pos2
		hero.aim_assist = false
		hero.aim_dir = dir
		hero.stamina = hero.max_stamina
		var did: bool = hero._try_attack(true)
		var wait3 := 0
		await get_tree().physics_frame
		while hero.state == Hero.St.HEAVY and wait3 < 300:
			await get_tree().physics_frame
			wait3 += 1
		var ok2: bool = did and hero.alive and hero.state != Hero.St.FALLING and not d.is_pit(hero.global_position)
		say("lunge test: heavy attack at a pit from 3.0 m, moved %.2f m toward it -> %s" % [
			G.flat(hero.global_position - pos2).dot(dir), "ok" if ok2 else "FAILED (fell in)"])
		ok = ok2
	if ok and main.companion != null and is_instance_valid(main.companion) and main.companion.alive:
		var wait4 := 0
		while hero.busy() and wait4 < 240:
			await get_tree().physics_frame
			wait4 += 1
		hero.global_position = pos
		await _swap_test(hero, d, pos + dir * 3.3)
		ok = hero.alive and main.hero == hero
	if ok:
		hero.global_position = back
	hero.aim_assist = true
	passive = was_passive


func _swap_test(hero, d: Dungeon, pit: Vector3) -> void:
	## Chaos mode: a companion that ends up over a pit (a dodge, a blow) must be set back on the
	## floor, so that swapping to it can never drop the player. The hero stands beside the pit,
	## so the companion is close enough that it is not simply called to heel.
	var comp = main.companion
	comp.global_position = pit
	comp.invulnerable = 6.0
	for i in 4:
		await get_tree().physics_frame
	var off: bool = not d.is_pit(comp.global_position)
	main._swap()
	for i in 8:
		await get_tree().physics_frame
	var ok: bool = off and main.hero == comp and comp.alive and comp.state != Hero.St.FALLING
	say("swap test: companion left over a pit %.1f m away -> back on the floor=%s, swapped to it, alive=%s -> %s" % [
		G.flat_dist(pit, hero.global_position), str(off), str(comp.alive), "ok" if ok else "FAILED"])
	if ok:
		main._swap()
		for i in 2:
			await get_tree().physics_frame


func _press_all(m: Modal, labels: Array) -> void:
	## Press buttons by the start of their text, in order (exercises the callbacks behind a screen).
	for want in labels:
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			return
		var hit := false
		for b in m.find_children("*", "Button", true, false):
			if String(b.text).begins_with(want) and not b.disabled:
				b.pressed.emit()
				hit = true
				break
		if not hit:
			say("button not found: " + String(want))


func _extras(hero, lvl) -> void:
	## One-off situations the bot would otherwise rarely meet: taming, and a fall.
	if not (lvl is Dungeon) or main.state != "floor":
		return
	if not _bloom_done and _play_t > 12.0:
		_bloom_done = true
		_bloom_test(lvl)
		_pad_test()
	if not _lunge_done and _play_t > 15.0 and hero.alive and not hero.busy() and hero.state == Hero.St.IDLE:
		_lunge_done = true
		_floor_tests(hero, lvl)
	if not _tame_done and _play_t > 25.0 and hero.alive and not hero.busy() and not passive:
		_tame_done = true
		var crab: Enemy = _own_foe(lvl, "crab", lvl.random_open_near(hero.global_position, 2.5))
		crab.take_damage(crab.max_hp * 0.72, hero, Vector3.ZERO, {})
		say("tame test: crab cowed=%s" % str(crab.state == Enemy.St.COWED))
		for c in crab.get_children():
			if c is Interactable:
				c.use(hero)
		say("tame test: tamed=%s allies=%d" % [str(crab.tamed), lvl.allies.size()])
	if fall_at > 0.0 and not _fall_done and _play_t > fall_at and hero.alive and not hero.busy() and not passive:
		_fall_done = true
		say("fall test: stepping into a pit")
		hero.fall_into(hero.global_position)


## How far a model's skeleton is from its rest pose (the T-pose it was rigged in), as the largest
## turn of any arm or leg bone in radians. A model whose clips are playing is well away from it;
## one that is not being animated at all sits at 0.
func _pose_offset(m: CharModel) -> float:
	if m == null or m.skel == null:
		return -1.0
	var most := 0.0
	for hint in ["LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftUpLeg", "RightUpLeg", "Spine"]:
		var i := m.bone_index(hint)
		if i == -1:
			continue
		var now: Quaternion = m.skel.get_bone_pose_rotation(i)
		var rest: Quaternion = m.skel.get_bone_rest(i).basis.get_rotation_quaternion()
		most = maxf(most, now.angle_to(rest))
	return most


## Whether the status tick may check the poses now: not while a place is being built, nor in the two frames after
## (PlayLog._unwatched): there every model still stands in its rest pose, because AnimationPlayer.play poses it only
## at the next animation step (bug hunt M8).
func pose_check_due() -> bool:
	return not main._busy and PlayLog._unwatched <= 0


## Every rigged thing in this place that is standing in its rest pose (not animated). Empty when
## all is well.
func _pose_check(lvl) -> String:
	if lvl == null or not is_instance_valid(lvl):
		return ""
	var bad: Array = []
	for group in [lvl.heroes, lvl.enemies, lvl.allies]:
		for a in group:
			if not is_instance_valid(a) or a.model == null or a.model.skel == null or a.model.anim == null:
				continue
			_pose_checked += 1
			var off := _pose_offset(a.model)
			if off >= 0.0 and off < 0.02:
				bad.append("%s (clip '%s', playing=%s)" % [a.model.name, a.model.current, str(a.model.anim.is_playing())])
			# a posed skeleton moves nothing unless the meshes are bound to it
			for mi in a.model.meshes:
				if mi.skin != null and mi.get_skin_reference() == null:
					bad.append("%s: mesh '%s' is not bound to its skeleton (skeleton path '%s')" % [a.model.name, mi.name, str(mi.skeleton)])
					break
	return ", ".join(bad)


## Names of the models in this place whose clips lost their fix-up: a walk cycle that no longer
## loops, or a clip that still carries root motion. Empty when everything is right.
func _anim_check(lvl) -> String:
	if lvl == null or not is_instance_valid(lvl):
		return ""
	var seen: Dictionary = {}
	var bad: Array = []
	for group in [lvl.heroes, lvl.enemies, lvl.allies]:
		for a in group:
			if not is_instance_valid(a) or a.model == null or a.model.anim == null:
				continue
			var m: CharModel = a.model
			if seen.has(m.name):
				continue
			seen[m.name] = true
			var why := ""
			for logical in m.clips:
				var an: Animation = m.anim.get_animation(m.clips[logical])
				if an == null:
					continue
				if CharModel.LOOPING.has(logical) and an.loop_mode != Animation.LOOP_LINEAR:
					why = "%s does not loop" % logical
					break
				for t in an.get_track_count():
					if an.track_get_type(t) != Animation.TYPE_POSITION_3D:
						continue
					if not String(an.track_get_path(t)).to_lower().ends_with("hips"):
						continue
					var n := an.track_get_key_count(t)
					if n < 2:
						continue
					var first: Vector3 = an.track_get_key_value(t, 0)
					var last: Vector3 = an.track_get_key_value(t, n - 1)
					var mid: Vector3 = an.track_get_key_value(t, n / 2)
					var drift: float = maxf(Vector2(last.x - first.x, last.z - first.z).length(), Vector2(mid.x - first.x, mid.z - first.z).length())
					if drift > 0.001:
						why = "%s has root motion" % logical
						break
				if why != "":
					break
			if why != "":
				bad.append("%s (%s)" % [m.name, why])
	_anim_checked += seen.size()
	return ", ".join(bad)


## Every frame of play: the camera must be somewhere real, out of the walls and above the floor.
func _camera_watch(lvl) -> void:
	var cam: CameraRig = lvl.cam
	if cam.mode != "follow" or cam.target == null or not is_instance_valid(cam.target):
		return
	var p: Vector3 = cam.global_position
	_cam_checks += 1
	var why := ""
	if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z) and is_finite(cam.yaw) and is_finite(cam.pitch)):
		why = "not a number"
	elif p.y < CameraRig.GROUND - 0.2:
		why = "under the floor (y %.2f)" % p.y
	elif lvl is Dungeon:
		var c: Vector2i = lvl.cell_of(p)
		if lvl.cell(c.x, c.y) == Dungeon.VOID:
			why = "inside a wall"
	if why != "":
		_cam_bad += 1
		if _cam_bad <= 5:
			say("CAMERA CHECK FAILED: %s at %s, hero at %s, yaw %.2f pitch %.2f" % [why, str(p.snapped(Vector3.ONE * 0.01)),
				str(cam.target.global_position.snapped(Vector3.ONE * 0.01)), cam.yaw, cam.pitch])


func _play(delta: float) -> void:
	_play_t += delta
	if main.in_play() and main.level and is_instance_valid(main.level):
		_camera_watch(main.level)
		_extras(main.hero, main.level)
	if _log_t > 5.0:
		_log_t = 0.0
		var h = main.hero
		if h and is_instance_valid(h):
			var lvl = main.level
			var alive_n := 0
			if lvl and is_instance_valid(lvl):
				for e in lvl.enemies:
					if is_instance_valid(e) and e.alive:
						alive_n += 1
			# nodes and objects alive: on one floor they must level off, not climb for as long as the fight lasts
			say("state=%s place=%s pos=(%.0f,%.0f) hp=%d/%d lvl=%d embers=%d weapon=%s enemies=%d fps=%d nodes=%d objects=%d orphans=%d" % [main.state, main.place_name(),
				h.global_position.x, h.global_position.z, int(h.hp), int(h.max_hp), int(h.life.get("level", 1)), main.carried_embers(), str(h.has_weapon), alive_n,
				int(Engine.get_frames_per_second()), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
			# every actor's clips must still be fixed (looping, no root motion) after a change of place
			var bad := _anim_check(lvl)
			if bad != "":
				say("ANIM CHECK FAILED in %s: %s" % [main.place_name(), bad])
			# and every skeleton must actually be posed by its clip, not left standing in its T-pose
			var stiff := _pose_check(lvl) if pose_check_due() else ""
			if stiff != "":
				say("POSE CHECK FAILED in %s: %s" % [main.place_name(), stiff])
			if OS.get_cmdline_user_args().has("--at-debug"):
				say("   hero_state=%d goal=(%.0f,%.0f) modals=%d paused=%s busy=%s move=%s room=%s" % [h.state, _goal.x, _goal.z, main.modals.size(),
					str(get_tree().paused), str(main._busy), str(h.move_input), str(lvl.get("hero_room"))])
				var cols: Array = []
				for i in h.get_slide_collision_count():
					var c: KinematicCollision3D = h.get_slide_collision(i)
					cols.append("%s@%s n=%s" % [str(c.get_collider()), str(c.get_position().snapped(Vector3.ONE * 0.1)), str(c.get_normal().snapped(Vector3.ONE * 0.1))])
				say("   pos=%s vel=%s stagger=%.2f slow=%.2f/%.2f blocked=%s pit=%s stuck=%.1f cols=%s path=%s" % [str(h.global_position.snapped(Vector3.ONE * 0.01)), str(h.velocity.snapped(Vector3.ONE * 0.1)),
					h.stagger, h.slow_timer, h.slow_factor, str(lvl.is_blocked(h.global_position)), str(lvl.is_pit(h.global_position)), _stuck_t, str(cols),
					str(lvl.find_path(h.global_position, _goal).size())])
	if shots_dir != "" and _shot_t > 9.0 and main.in_play():
		_shot_t = 0.0
		shot(main.state)
	if main.state == "hub" and not main._busy and OS.get_cmdline_user_args().has("--at-dive") and main.modals.is_empty() and _phase_t > 1.0:
		say("starting a dive")
		_phase_t = 0.0
		main._begin_dive()
		return
	# deal with whatever screen is up (not while a set piece has the stage: it opens its own)
	if main.modals.size() > 0 and _phase_t > 0.8 and not passive:
		_phase_t = 0.0
		var top = main.modals[main.modals.size() - 1]
		if main.state == "dead":
			shot("death")
			say("death screen -> rise again")
			_lives += 1
			main.begin_life(being)
		elif top is RiseScreen:
			pass
		else:
			# press the first button once (banks at wells, advances talk), then close
			var buttons: Array = top.find_children("*", "Button", true, false)
			if buttons.size() > 0 and not top.has_meta("bot") and not buttons[0].disabled:
				top.set_meta("bot", true)
				buttons[0].pressed.emit()
			else:
				main.close_all()


func drive(hero, intent: Dictionary) -> void:
	_drive(hero, intent)
	# Like anyone with eyes, the bot does not walk or roll into a hole it can see.
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl) or passive:
		return
	var mv: Vector3 = intent.get("move", Vector3.ZERO)
	if hero._queued == "dodge":
		# a roll asked for a moment ago goes off when the hero is free, the way it is facing then
		var roll: Vector3 = mv.normalized() if mv.length() > 0.2 else hero.facing
		for i in range(1, 7):
			if lvl.is_pit(hero.global_position + roll * float(i)):
				hero._queued = ""
				break
	if mv.length() < 0.1:
		return
	var step: Vector3 = mv.normalized()
	if lvl.is_pit(hero.global_position + step * 0.6) or lvl.is_pit(hero.global_position + step * 1.3):
		intent["move"] = Vector3.ZERO
		intent["dodge"] = false
	elif intent.get("dodge", false):
		for i in range(1, 7):
			if lvl.is_pit(hero.global_position + step * float(i)):
				intent["dodge"] = false
				break


func _drive(hero, intent: Dictionary) -> void:
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl) or passive:
		return
	var it = hero.interact_target
	if it and is_instance_valid(it) and it.blocked_reason(hero) == "":
		var allow := true
		if lvl is Hub:
			allow = String(it.prompt).begins_with("Step off")
		elif _used.has(it.get_instance_id()) or String(it.prompt).begins_with("Leave the Dive"):
			allow = false
		elif lvl is Dungeon and it == lvl.exit_it:
			# clear the floor before leaving it
			for r in lvl.rooms:
				if not lvl.discovered.has("room_%d" % int(r["id"])):
					allow = false
		if allow:
			intent["interact"] = true
			intent["interact_held"] = true
			if it.hold <= 0.0:
				_used[it.get_instance_id()] = true
	var foe = null
	var best := 15.0
	for e in lvl.enemies:
		if not is_instance_valid(e) or not e.alive or not e.hostile or e.state == Enemy.St.SLEEP:
			continue
		var d := G.flat_dist(e.global_position, hero.global_position)
		if d < best:
			best = d
			foe = e
	if god:
		hero.hp = max(hero.hp, hero.max_hp * 0.6)
	if hero.hp < hero.max_hp * 0.4 and hero.flasks > 0:
		intent["flask"] = true
	if foe:
		var to: Vector3 = G.flat(foe.global_position - hero.global_position)
		intent["aim"] = to.normalized()
		if hero.art >= 100.0 and to.length() < 6.0:
			intent["art"] = true             # a full Ember Art is spent as soon as something is in reach
		if to.length() > 2.0 + foe.radius:
			intent["move"] = hero._steer(foe.global_position)
		else:
			if G.chance(0.12):
				intent["heavy"] = true
			else:
				intent["attack"] = G.chance(0.5)
		if foe.winding and to.length() < 4.5 and G.chance(0.06):
			intent["dodge"] = true
			intent["move"] = to.normalized().rotated(Vector3.UP, 1.4)
		return
	# nothing to fight: go somewhere
	_goal_t -= get_process_delta_time()
	if _goal_t <= 0.0 or G.flat_dist(_goal, hero.global_position) < 1.5:
		_goal_t = 6.0
		_goal = _pick_goal(hero, lvl)
	if G.flat_dist(hero.global_position, _last_pos) < 0.02:
		_stuck_t += get_process_delta_time()
	else:
		_stuck_t = 0.0
	_last_pos = hero.global_position
	var dir: Vector3 = hero._steer(_goal)
	if _stuck_t > 1.5:
		dir = dir.rotated(Vector3.UP, 1.2)
		if _stuck_t > 3.0:
			_stuck_t = 0.0
			_goal_t = 0.0
	intent["move"] = dir
	intent["aim"] = dir


func _pick_goal(hero, lvl) -> Vector3:
	if lvl is Hub:
		return Hub.HOLE + Vector3(0, 0, -6.4) if bool(Save.world.get("sinkhole_open", false)) else Hub.HOLE
	if lvl is Dungeon:
		var d: Dungeon = lvl
		for it in d.interactables:
			if is_instance_valid(it) and it.enabled and String(it.prompt).begins_with("Draw Emberbrand"):
				return it.global_position
		var best := -1
		var best_d := 1e9
		for r in d.rooms:
			if d.discovered.has("room_%d" % int(r["id"])):
				continue
			var dist := G.flat_dist(r["center"], hero.global_position)
			if dist < best_d:
				best_d = dist
				best = r["id"]
		if best >= 0:
			return d.rooms[best]["center"]
		if d.exit_it and is_instance_valid(d.exit_it):
			return d.exit_it.global_position
	return hero.global_position
