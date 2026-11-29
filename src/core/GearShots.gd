class_name GearShots
extends RefCounted
## Stills of the separate armour (software-rendered runs; see AutoBot's scenes):
##   "gearlab"   every being on the lab stage: bare, then in each form of its set, turned round, and close
##   "gearplay"  in a dungeon: the set worn, a piece hanging loose, a piece breaking off, what is left
##   "geartown"  the Armourer's forge in Lastlight and its screen
## --at-only=knight,nightfox,unwritten picks the beings for "gearlab".


static func _turn(bot, stage: RigLab, tag: String, degrees: float) -> void:
	stage.holder.rotation.y = deg_to_rad(degrees)
	await bot._frames(3)
	await bot.shot(tag)


## The stage camera stands some metres back, so stills are framed with the lens.
## The whole body in view, with room for a crest above and the ground below:
static func _frame_body(stage: RigLab) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * 0.54 - 0.9, 0)
	stage.cam.zoom_target = 1.0
	stage.cam.snap()
	var c: Camera3D = stage.cam.cam
	var d := c.global_position.distance_to(stage.holder.global_position + Vector3(0, h * 0.54, 0))
	if d < 1.0:
		d = 5.7
	c.fov = clampf(rad_to_deg(2.0 * atan(h * 1.36 * 0.5 / d)), 4.0, 60.0)


## Close on a height of the body (0 = feet, 1 = top of the head); `lens` is the field of view in degrees.
static func _frame_close(stage: RigLab, at: float, lens: float) -> void:
	var h: float = stage.model.height
	stage.anchor.position = Vector3(0, h * at - 0.9, 0)
	stage.cam.zoom_target = 1.0
	stage.cam.cam.fov = lens
	stage.cam.snap()


## Even studio light: a grey room for the steel to reflect, and enough fill to read the dark sides.
static func _studio(stage: RigLab) -> void:
	var e: Environment = stage.env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.3, 0.31, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	e.ambient_light_color = Color(0.8, 0.82, 0.88)
	e.ambient_light_energy = 1.5
	e.fog_density = 0.0
	stage.sun.light_energy = 1.5
	var ring := stage.get_node_or_null("Ring") as MeshInstance3D
	if ring:
		ring.visible = false


static func lab(bot) -> void:
	var stage: RigLab = bot.main.level
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = Array(a.split("=")[1].split(","))
	stage.spin = false
	stage.effects_on = []
	_studio(stage)
	for b in G.BEING_ORDER:
		if not only.is_empty() and not only.has(b):
			continue
		var i: int = stage.ids.find(String(G.BEINGS[b]["model"]))
		if i == -1:
			bot.say("GEAR SHOT %s: its body is not in the lab -> FAILED" % b)
			continue
		stage.speed = 1.0
		stage.armour = 0
		stage.clip = "idle"
		stage.show_char(i)
		if stage.rig:
			stage.rig.set_effects([])
		await bot._wait(0.7)
		stage.speed = 0.0                      # hold the pose: every still of a being shows the same stance
		await bot._frames(3)
		_frame_body(stage)
		await _turn(bot, stage, "%s_0_bare" % b, 25.0)
		for form in [1, 2, 3]:
			stage.set_armour(form)
			await bot._frames(4)
			var views: Array = [["front", 0.0], ["quarter", 30.0], ["side", 90.0], ["back", 180.0]] if form == 1 else [["quarter", 30.0], ["back", 205.0]]
			for v in views:
				await _turn(bot, stage, "%s_%d_%s" % [b, form, v[0]], float(v[1]))
		# close: head and shoulders, then the legs, in the first form; then the same head in the other two
		stage.set_armour(1)
		await bot._frames(4)
		_frame_close(stage, 0.86, 6.6)
		await _turn(bot, stage, "%s_close_1_front" % b, 20.0)
		await _turn(bot, stage, "%s_close_1_back" % b, 200.0)
		await _turn(bot, stage, "%s_close_1_side" % b, 90.0)
		for form in [2, 3]:
			stage.set_armour(form)
			await bot._frames(4)
			await _turn(bot, stage, "%s_close_%d_front" % [b, form], 20.0)
		stage.set_armour(1)
		await bot._frames(4)
		_frame_close(stage, 0.24, 6.4)
		await _turn(bot, stage, "%s_close_legs" % b, 25.0)
		_frame_close(stage, 0.64, 7.5)
		await _turn(bot, stage, "%s_close_arm" % b, -60.0)
		# in motion: a swing and a run, to see that everything stays where it belongs
		_frame_body(stage)
		for pose in [["attack1", 0.45], ["attack1", 0.8], ["run", 0.25], ["heavy", 0.9]]:
			if not stage.model.has_clip(String(pose[0])):
				continue
			stage.speed = 1.0
			stage.model.play_from(String(pose[0]), float(pose[1]), 1.0, 0.0)
			stage.clip = String(pose[0])
			await bot._frames(2)
			stage.speed = 0.0
			await bot._frames(2)
			await _turn(bot, stage, "%s_move_%s_%02d" % [b, pose[0], int(float(pose[1]) * 100.0)], 35.0)
		bot.say("GEAR SHOT %s: stage stills taken (%d pieces drawn)" % [b, stage.worn.count_drawn() if stage.worn else 0])


## The user's own two characters on the lab stage ("gearguests"): standing, turned round, and at points in
## their clips, to see how the bones they were given carry them.
static func guests(bot) -> void:
	var stage: RigLab = bot.main.level
	var only: Array = []                                       # --at-only=user_codex,user_valkyrie picks some of them
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = Array(a.split("=")[1].split(","))
	stage.spin = false
	stage.effects_on = []
	_studio(stage)
	for id in ["user_samurai", "user_demon", "user_drixelax", "user_barkhulk", "user_imp", "user_mosscap", "user_mossbound", "user_abbot",
			"user_wraith", "user_myc_warden", "user_flame_warden", "user_slime_behemoth", "user_claude_knight", "user_gearblade", "user_valkyrie",
			"user_codex", "user_sillaex"]:
		if not only.is_empty() and not only.has(id):
			continue
		var i: int = stage.ids.find(id)
		if i == -1:
			bot.say("GEAR SHOT %s: it is not in the lab -> FAILED" % id)
			continue
		stage.speed = 1.0
		stage.armour = 0
		stage.clip = "idle"
		stage.show_char(i)
		var worn: Array = GearRig.wear(stage.model, id)            # as the game shows them: in the owner's own pieces
		if stage.rig:
			stage.rig.set_effects([])
		await bot._wait(0.7)
		stage.speed = 0.0
		await bot._frames(3)
		_frame_body(stage)
		for v in [["front", 0.0], ["quarter", 35.0], ["side", 90.0], ["back", 180.0]]:
			await _turn(bot, stage, "%s_idle_%s" % [id, v[0]], float(v[1]))
		_frame_close(stage, 0.8, 7.5)
		await _turn(bot, stage, "%s_close" % id, 20.0)
		_frame_body(stage)
		for pose in [["walk", 0.3], ["attack1", 0.5], ["run", 0.4], ["heavy", 0.5], ["slam", 0.55], ["death", 0.7]]:
			var clip := String(pose[0])
			if not stage.model.has_clip(clip):
				continue
			stage.speed = 1.0
			stage.model.play_from(clip, float(pose[1]) * stage.model.clip_length(clip), 1.0, 0.0)
			stage.clip = clip
			await bot._frames(2)
			stage.speed = 0.0
			await bot._frames(2)
			await _turn(bot, stage, "%s_%s" % [id, clip], 35.0)
		bot.say("GEAR SHOT %s: stage stills taken (%d clips, wearing %d parts)" % [id, stage.model.clips.size(), worn.size()])


static func play(bot) -> void:
	var hero: Hero = bot.main.hero
	bot.god = false
	FxShots._setup_stage(bot)
	await FxRules._clear(bot)
	var being := hero.being
	await FxShots._face(bot, FxShots._p(bot, Vector3(0, 0, 3)), FxShots._p(bot, Vector3(0, 0, -4)))
	await FxShots._snap(bot, "play_%s_1_worn" % being, 0.6)
	# a piece nearly spent hangs loose, and the HUD says so
	hero.gear_aim = "shoulders"
	hero.gear["shoulders"]["dur"][0] = 33.0
	hero.invulnerable = 0.0
	hero.take_damage(6.0, null)
	await FxShots._snap(bot, "play_%s_2_failing" % being, 0.5)
	# the cuirass (harness, ribs) gives way to a blow from in front: it comes off and flies
	var foe := FxShots._f(bot, "skeleton", Vector3(0, 0, 0.9))
	hero.gear_aim = "chest"
	hero.gear["chest"]["dur"][0] = 4.0
	hero.invulnerable = 0.0
	hero.take_damage(14.0, foe, hero.global_position - foe.global_position)
	await FxShots._snap(bot, "play_%s_3_break_a" % being, 0.12)
	await FxShots._snap(bot, "play_%s_3_break_b" % being, 0.22)
	await FxShots._snap(bot, "play_%s_3_break_c" % being, 0.5)
	foe.queue_free()
	# then the helm: two pieces gone
	hero.gear_aim = "head"
	hero.gear["head"]["dur"][0] = 4.0
	hero.invulnerable = 0.0
	hero.take_damage(14.0, null, Vector3(0, 0, 1))
	await FxShots._snap(bot, "play_%s_4_helm" % being, 0.25)
	await FxShots._snap(bot, "play_%s_5_left" % being, 2.4)
	hero.gear_aim = ""
	# seen from the front, as a foe sees it
	var cam: CameraRig = bot.main.level.cam
	cam.yaw += PI
	cam.snap_keep_view()
	await FxShots._snap(bot, "play_%s_6_front" % being, 0.3)
	cam.yaw -= PI
	cam.snap_keep_view()
	GearRules._new_set(bot)
	# the user's own Demon, met as a foe: standing, and with its arm up for the slam
	var demon := FxShots._f(bot, "demon_lava", Vector3(0.7, 0, -0.4))
	await FxShots._snap(bot, "play_%s_7_demon" % being, 0.7)
	demon.model.play_from("slam", 1.1, 1.0, 0.0)
	await FxShots._snap(bot, "play_%s_8_demon_slam" % being, 0.3)
	demon.queue_free()


static func town(bot) -> void:
	var lvl: Hub = bot.main.level
	var hero: Hero = bot.main.hero
	var f: Vector3 = lvl.forge_pos
	GearRules._new_set(bot)
	bot._goto(f + Vector3(4.6, 0, 1.6), f + Vector3(-1.0, 0, 0.2))
	await bot._wait(1.2)
	await bot.shot("town_forge")
	bot._goto(f + Vector3(2.6, 0, 3.4), f + Vector3(-1.6, 0, 1.2))
	await bot._wait(0.8)
	await bot.shot("town_forge_stand")
	# the Armourer herself, and her collection beside the forge (the user's own models)
	bot._goto(f + Vector3(1.9, 0, 2.2), f + Hub.ARMOURER_AT + Vector3(0, 0, -1.4))      # she stands beside the line of sight, not behind the hero
	await bot._wait(0.8)
	await bot.shot("town_armourer")
	var c: Vector3 = lvl.collection_pos
	bot._goto(c + Vector3(3.4, 0, 0.6), c + Vector3(0, 0, -0.2))
	await bot._wait(0.8)
	await bot.shot("town_collection")
	bot._goto(c + Vector3(2.4, 0, -1.6), c + Vector3(0, 0, -1.0))
	await bot._wait(0.6)
	await bot.shot("town_collection_blades")
	# the screen: one piece broken, one worn thin, one tempered and ready
	Save.bank["embers"] = 640
	hero.gear["head"]["dur"][0] = 0.0
	hero.gear["chest"]["dur"][0] = 52.0
	hero.gear["limbs"]["temper"] = Gear.TEMPER_NEED[0]
	hero.gear["shoulders"]["temper"] = 17
	hero.gear_changed()
	bot.main.open_armourer()
	await bot._wait(0.5)
	await bot.shot("town_forge_screen")
	for b in bot.main.modals[-1].find_children("*", "Button", true, false):
		if String((b as Button).text).begins_with("Reforge  ·") and not (b as Button).disabled:
			(b as Button).pressed.emit()
			break
	await bot._wait(0.4)
	await bot.shot("town_forge_screen_reforged")
	bot.main.close_all()
	await bot._wait(0.3)
	await bot.shot("town_forge_after")
	GearRules._new_set(bot)
	# Codex by the Memorial (the owner's own model), last so the earlier stills keep their numbers
	if lvl.codex != null and lvl.codex_it != null:
		var x: Vector3 = lvl.codex_it.global_position
		# from the east, looking west past him (he stands right of the hero, the Memorial behind; the street
		# lamp at (-8, -3) stays out of the way)
		bot._goto(x + Vector3(2.6, 0, 1.4), x + Vector3(-2.6, 0, 1.0))
		await bot._wait(0.8)
		await bot.shot("town_codex")
		# from the south with the hero out of the picture: Codex in front of the Memorial
		bot._goto(x + Vector3(-0.8, 0, 3.0), x + Vector3(0.2, 0, -1.0))
		await bot._wait(0.6)
		hero.visible = false
		await bot._frames(2)
		await bot.shot("town_codex_memorial")
		hero.visible = true
