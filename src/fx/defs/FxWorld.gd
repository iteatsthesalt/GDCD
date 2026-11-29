class_name FxWorld
extends RefCounted
## Library effects for the world itself: things that break, weather and air, the uncanny, what the
## camera and the screen do, and rewards.
##
## The "amb_" entries are the standing emitters the Ambience node keeps round the camera (dust,
## spores, ash, rain ...). Played from the Effects Lab they run for a few seconds as a preview.


static func amb(tex: String, c, n: int, life: float, box: Vector3, extra: Dictionary = {}) -> Dictionary:
	var p := {"t": "puff", "tex": tex, "n": n, "life": life, "dur": 6.0, "speed": [0.05, 0.3], "size": [0.012, 0.03], "color": c, "grav": 0.0, "shape": "box",
		"box": box, "curve": "puff", "energy": 1.4, "damp": [0.0, 0.0], "spread": 180.0, "explode": 0.0}
	for k in extra:
		p[k] = extra[k]
	return p


static func defs() -> Dictionary:
	var d := {}
	var white := Color(1, 1, 1)

	# ---- destruction -----------------------------------------------------------------------------
	d["break_wood"] = FxK.fx("break", "Wood splinters", "a crate smashed; an ember keg's staves as it goes up", [
		FxK.debris("splinter", FxK.WOOD, 14, 5.0, 6.0, 0.9), FxK.chips(FxK.WOOD, 10, 5.0, 0.14, "p_splinter"), FxK.dust(8, 0.7, 5.0, 0.3),
		FxK.sound("wood_break", -3.0, 0.1)])
	d["break_pot"] = FxK.fx("break", "Urn shatters", "a burial urn smashed", [
		FxK.debris("shard", FxK.CLAY, 14, 5.0, 6.0, 0.5), FxK.chips(FxK.CLAY, 8, 5.0, 0.12), FxK.w(FxK.smoke(Color(0.75, 0.7, 0.62, 0.45), 6, 0.8, 1.0, 1.2, 0.4), {}),
		FxK.w(FxK.wisps(FxK.ICE, 2, 0.4, 1.0), {"chance": 0.4, "delay": 0.2}), FxK.sound("pot_break", -3.0, 0.1)])
	d["break_mushroom"] = FxK.fx("break", "Fungus bursts", "a glowing mushroom cluster cut down; a spore pod's or an Emerald Golem's glob bursting where it lands", [
		FxK.spores("$", 26, 0.24, 1.8, 0.6), FxK.leaves("$dim", 8, 0.16, 3.5), FxK.flash("$", 1.8, 5.0, 0.3), FxK.sound("puff", -4.0, 0.1)])
	d["break_bones"] = FxK.fx("break", "Bones scatter", "a pile of bones kicked apart", [
		FxK.debris("bone", FxK.BONE, 10, 4.0, 4.5, 0.4), FxK.w(FxK.smoke(Color(0.8, 0.76, 0.66, 0.4), 4, 0.6, 0.8, 1.0, 0.3), {}), FxK.sound("bone_rattle", -5.0, 0.1)])
	d["break_rubble"] = FxK.fx("break", "Stone breaks", "rubble and stalagmites giving way (they take a few blows, or one explosion)", [
		FxK.debris("rock", FxK.STONE, 12, 5.0, 6.0, 0.34), FxK.dust(10, 0.9, 6.0, 0.4), FxK.sparks(FxK.HOT, 6, 5.0, 0.3), FxK.sound("crumble", -4.0, 0.1)])
	d["keg_fuse"] = FxK.fx("break", "Fuse burning", "an ember keg that has been struck: a moment to get clear; a Volatile foe's body before it goes off", [
		{"t": "puff", "tex": "p_spark", "stretch": true, "n": 14, "life": 0.3, "dur": 0.85, "speed": [2.0, 5.0], "size": [0.15, 0.3], "color": FxK.HOT, "grav": -6.0,
			"spread": 50.0, "energy": 3.4, "at": Vector3(0, 1.05, 0)},
		FxK.w(FxK.smoke(FxK.SMOKE, 3, 0.4, 0.8, 0.6, 0.9), {"at": Vector3(0, 1.1, 0)}), FxK.flash(FxK.FIRE, 1.5, 4.0, 0.85), FxK.sound("fuse", -4.0, 0.05)])
	d["chest_open"] = FxK.fx("break", "Chest opens", "a chest giving up what it holds", [
		FxK.pillar("$", 0.5, 4.0, 0.9, 2.0), FxK.sparkles("$hot", 16, 0.2, 0.9, 0.6), FxK.rise("$", 18, 0.1, 1.0, 2.5, 0.4), FxK.flash("$", 2.5, 6.0, 0.5)])

	# ---- world and weather: one-shots ------------------------------------------------------------
	d["thunder_far"] = FxK.fx("world", "Distant lightning", "a storm over Lastlight: the sky flickers, the thunder follows", [
		FxK.pflash(Color(0.8, 0.85, 1.0), 0.22, 0.16), FxK.w(FxK.pflash(Color(0.8, 0.85, 1.0), 0.12, 0.2), {"delay": 0.18}),
		FxK.w(FxK.sound("thunder", -8.0, 0.1, 0.8), {"delay": 0.9})])
	d["rain_splash"] = FxK.fx("world", "Raindrop lands", "rain hitting the ground near you; running steps on wet ground", [
		FxK.mark("d_ripple", 0.5, Color(0.7, 0.8, 0.9), 0.6, 0.5), FxK.w(FxK.drops(Color(0.7, 0.8, 0.9, 0.7), 2, 1.6, 0.04), {"aim": false})])
	d["crater"] = FxK.fx("world", "Crater", "where each of the Pit Warden's meteors comes down", [
		FxK.mark("d_cracks", 4.5, white, 40.0), FxK.mark("d_scorch", 3.0, white, 40.0), FxK.debris("rock", FxK.STONE, 10, 5.0, 6.0, 0.3), FxK.dust(14, 1.0, 8.0, 0.5)])
	d["leaf_rustle"] = FxK.fx("world", "Leaves shaken loose", "brushing past the trees of Lastlight", [
		FxK.leaves(Color(0.45, 0.4, 0.3), 6, 0.16, 2.0)])
	d["well_pulse"] = FxK.fx("world", "Ember Well stirs", "embers banked at a well", [
		FxK.swirl(FxK.FIRE, 30, 1.2, 1.0, 0.9, 3.5, 0.12), FxK.ring(FxK.FIRE, 3.0, 0.5), FxK.rise(FxK.HOT, 16, 0.1, 1.2, 3.0, 0.5), FxK.flash(FxK.FIRE, 3.0, 8.0, 0.6)])
	d["torch_flare"] = FxK.fx("world", "Flame flares", "every brazier near a heavy blow", [
		FxK.flames(FxK.FIRE, 8, 0.6, 0.5, 3.0, 0.2), FxK.sparks(FxK.HOT, 8, 4.0, 0.25), FxK.flash(FxK.FIRE, 2.0, 6.0, 0.3)])
	d["breath"] = FxK.fx("world", "Breath in the cold", "your breath when it snows", [
		{"t": "puff", "tex": "p_smoke1", "mode": "mix", "n": 2, "life": 0.9, "speed": [0.3, 0.6], "size": [0.12, 0.22], "color": Color(0.9, 0.93, 1.0, 0.22), "grav": 0.2,
			"curve": "grow", "aim": true, "spread": 12.0}])

	# ---- world and weather: what hangs in the air (kept round the camera by the Ambience node) ----
	d["amb_dust"] = FxK.fx("world", "Air: dust motes", "the mines and the catacombs", [
		amb("p_dot", Color(0.8, 0.8, 0.9, 0.5), 46, 7.0, Vector3(11, 2.2, 11), {"at": Vector3(0, 2.0, 0)})])
	d["amb_glints"] = FxK.fx("world", "Air: mineral glints", "the mines: veins catching the lantern", [
		amb("p_sparkle", Color(0.3, 0.9, 0.85), 10, 1.6, Vector3(11, 2.0, 11), {"at": Vector3(0, 1.6, 0), "size": [0.06, 0.14], "energy": 2.4})])
	d["amb_spores"] = FxK.fx("world", "Air: drifting spores", "the Root; and inside every spore cloud", [
		amb("p_spore", Color(0.75, 0.5, 1.0), 40, 8.0, Vector3(11, 2.2, 11), {"at": Vector3(0, 1.8, 0), "size": [0.08, 0.18], "grav": 0.12, "energy": 1.6})])
	d["amb_fireflies"] = FxK.fx("world", "Air: glowing motes", "the Root, and Lastlight on a clear night", [
		amb("p_glow", Color(0.6, 1.0, 0.6), 14, 4.5, Vector3(10, 1.4, 10), {"at": Vector3(0, 1.4, 0), "size": [0.1, 0.18], "speed": [0.2, 0.7], "energy": 2.6, "swirl": 0.8})])
	d["amb_embers"] = FxK.fx("world", "Air: rising embers", "over every Ember Well and across the town square", [
		amb("p_dot", FxK.EMBER, 26, 4.0, Vector3(9, 0.3, 9), {"at": Vector3(0, 0.3, 0), "grav": 0.8, "speed": [0.2, 0.8], "size": [0.03, 0.06], "energy": 2.6, "spread": 30.0})])
	d["amb_ash"] = FxK.fx("world", "Weather: ashfall", "ashfall over Lastlight", [
		amb("p_ash", Color(0.55, 0.53, 0.52, 0.8), 70, 8.0, Vector3(13, 0.4, 13), {"at": Vector3(0, 7.5, 0), "mode": "mix", "grav": -0.5, "speed": [0.3, 0.9], "dir": Vector3.DOWN,
			"spread": 30.0, "size": [0.04, 0.08], "spin": 90.0, "curve": "flat"})])
	d["amb_snow"] = FxK.fx("world", "Weather: snow", "snow over Lastlight", [
		amb("p_flake", Color(0.95, 0.97, 1.0), 110, 7.0, Vector3(13, 0.4, 13), {"at": Vector3(0, 7.5, 0), "grav": -0.7, "speed": [0.4, 1.0], "dir": Vector3.DOWN,
			"spread": 30.0, "size": [0.05, 0.1], "spin": 60.0, "curve": "flat", "energy": 1.2})])
	d["amb_rain"] = FxK.fx("world", "Weather: rain", "Lastlight under rain or a storm", [
		amb("p_drop", Color(0.7, 0.8, 0.95, 0.55), 260, 0.75, Vector3(11, 0.3, 11), {"at": Vector3(0, 9.0, 0), "stretch": true, "grav": -8.0, "speed": [13.0, 16.0],
			"dir": Vector3(0.12, -1.0, 0.05), "spread": 3.0, "size": [0.5, 0.8], "curve": "flat", "energy": 1.0})])
	d["amb_fog"] = FxK.fx("world", "Weather: ground fog", "the catacombs, and Lastlight on a foggy night", [
		amb("p_smoke1", Color(0.7, 0.72, 0.78, 0.09), 16, 9.0, Vector3(13, 0.3, 13), {"at": Vector3(0, 0.7, 0), "mode": "mix", "size": [3.0, 5.0], "speed": [0.1, 0.4], "spin": 8.0,
			"curve": "puff"})])
	d["amb_wisps"] = FxK.fx("world", "Air: lost wisps", "the catacombs: something pale at the edge of the light", [
		amb("p_wisp", Color(0.6, 0.85, 1.0, 0.5), 3, 5.0, Vector3(13, 0.8, 13), {"at": Vector3(0, 1.2, 0), "size": [0.5, 0.9], "grav": 0.3, "energy": 0.4})])
	d["amb_leaves"] = FxK.fx("world", "Air: falling leaves", "under the trees of Lastlight", [
		amb("p_leaf", Color(0.45, 0.38, 0.28), 6, 6.0, Vector3(3, 0.3, 3), {"at": Vector3(0, 5.0, 0), "mode": "lit", "grav": -0.9, "speed": [0.2, 0.6], "size": [0.1, 0.16], "spin": 160.0,
			"curve": "flat"})])
	d["amb_moths"] = FxK.fx("world", "Air: moths", "round the lamps of Lastlight", [
		amb("p_dot", Color(1.0, 0.9, 0.7), 5, 2.6, Vector3(0.5, 0.4, 0.5), {"size": [0.03, 0.05], "speed": [0.6, 1.4], "swirl": 5.0, "pull": 3.0, "energy": 2.0})])
	d["amb_chimney"] = FxK.fx("world", "Air: chimney smoke", "the houses of Lastlight", [
		amb("p_smoke1", Color(0.2, 0.19, 0.2, 0.3), 8, 5.0, Vector3(0.2, 0.1, 0.2), {"mode": "mix", "grav": 0.7, "speed": [0.4, 0.9], "dir": Vector3(0.25, 1.0, 0.0), "spread": 10.0,
			"size": [0.8, 2.2], "spin": 20.0, "curve": "grow"})])
	d["amb_updraft"] = FxK.fx("world", "Air: breath of the pit", "ash and sparks lifting out of every hole in the floor", [
		amb("p_dot", "$", 14, 3.0, Vector3(1.6, 0.2, 1.6), {"grav": 1.4, "speed": [0.4, 1.2], "spread": 20.0, "size": [0.04, 0.09], "energy": 2.2})])

	# ---- supernatural -----------------------------------------------------------------------------
	d["apparition"] = FxK.fx("horror", "Apparition", "a called ghost showing itself; what comes out of a haunted urn; phantoms seen through spore-sickness", [
		FxK.shell(FxK.ICE, 1.4, 0.8, 0.6), FxK.wisps(FxK.ICE, 8, 0.6, 1.4), FxK.sound("whisper", -6.0, 0.15)])
	d["possess"] = FxK.fx("horror", "Something enters the body", "the body you left behind standing up as you come near", [
		FxK.implode(FxK.TEAL, 30, 2.6, 0.6, 0.14), FxK.w(FxK.wisps(FxK.TEAL, 8, 0.6, 0.9), {"delay": 0.4}), FxK.w(FxK.flash(FxK.TEAL, 3.0, 7.0, 0.4), {"delay": 0.5}),
		FxK.w(FxK.ring(FxK.TEAL, 2.4, 0.3), {"delay": 0.55}), FxK.sound("whisper", -3.0, 0.1, 0.7)])
	d["necro_rise"] = FxK.fx("horror", "Bones knit", "a Deathless foe pulling itself back together; a bone pile standing up", [
		FxK.implode(FxK.BONE, 24, 1.8, 0.5, 0.12), FxK.mark("d_circle_summon", 2.6, FxK.TEAL, 1.6, 2.0, -0.8), FxK.w(FxK.pillar(FxK.TEAL, 0.5, 3.0, 0.6, 2.0), {"delay": 0.35}),
		FxK.sound("bone_rattle", -4.0, 0.1, 0.7)])
	d["spirit_flame"] = FxK.fx("horror", "Spirit flame", "the cold flame over a memorial leaping as you read it", [
		FxK.flames(FxK.TEAL, 10, 0.45, 0.7, 1.4, 0.2), FxK.wisps(FxK.TEAL, 3, 0.4, 1.0)])
	d["dread"] = FxK.fx("horror", "Dread", "a Chaos Lord noticing you", [
		FxK.post("warp", 0.9, 1.4), FxK.post("desat", 0.6, 1.4), FxK.post("barrel", -0.2, 1.0), FxK.sound("heartbeat", 0.0, 0.0, 0.8), FxK.sound("whisper", -4.0, 0.1, 0.6)])
	d["poltergeist"] = FxK.fx("horror", "Something moves it", "in the catacombs, now and then, an urn or a crate you are not looking at shifts", [
		FxK.w(FxK.smoke(FxK.DUST, 3, 0.4, 0.7, 0.8, 0.3), {}), FxK.wisps(FxK.ICE, 2, 0.4, 0.8), FxK.sound("bone_rattle", -12.0, 0.2, 1.3)])
	d["delirium"] = FxK.fx("horror", "Spore-sickness", "too long in spore clouds: the air swims, and things appear that are not there", [
		FxK.post("warp", 0.8, 2.0), FxK.post("chroma", 0.5, 2.0), FxK.spores(FxK.VENOM, 8, 0.2, 1.4, 0.6)])

	# ---- camera and screen -------------------------------------------------------------------------
	d["cam_hurt"] = FxK.fx("screen", "Hurt", "the red rim on the side a blow came from", [{"t": "post", "what": "hurt", "k": 0.8, "time": 0.7}])
	d["cam_chroma"] = FxK.fx("screen", "Colour fringe", "crits, explosions, phase changes", [FxK.post("chroma", 1.0, 0.5)])
	d["cam_radial"] = FxK.fx("screen", "Zoom blur", "dodges, a boss falling", [FxK.post("radial", 0.9, 0.5)])
	d["cam_barrel"] = FxK.fx("screen", "Lens bulge", "explosions close by, a boss enraging, time stopping and starting", [FxK.post("barrel", 0.35, 0.5)])
	d["cam_warp"] = FxK.fx("screen", "Wavering", "spore-sickness, dread", [FxK.post("warp", 1.0, 1.6)])
	d["cam_glitch"] = FxK.fx("screen", "Tearing", "your death, rifts, time starting again", [FxK.post("glitch", 1.0, 0.6)])
	d["cam_desat"] = FxK.fx("screen", "Colour drains", "low health, death, stopped time", [FxK.post("desat", 1.0, 1.2)])
	d["cam_lines"] = FxK.fx("screen", "Speed lines", "dodging, haste", [FxK.post("lines", 1.0, 0.8)])
	d["cam_blur"] = FxK.fx("screen", "Soft focus", "behind menus", [FxK.post("blur", 1.0, 1.0)])
	d["cam_flash"] = FxK.fx("screen", "Flash", "lightning, level-ups (a gentle lift of brightness when flashing is reduced)", [FxK.pflash(white, 0.5, 0.25)])
	d["cam_shake"] = FxK.fx("screen", "Shake", "anything heavy", [FxK.shake(0.6)])
	d["cam_hitstop"] = FxK.fx("screen", "Hit-stop", "the instant one of your blows connects (longer for a heavy one)", [FxK.stop(0.09)])
	d["cam_slowmo"] = FxK.fx("screen", "Slow motion", "perfect dodges, a heavy blow or a crit that kills, a boss falling, your own death", [FxK.slow(0.3, 0.6)])
	d["cam_death"] = FxK.fx("screen", "Death", "the moment the hero falls", [
		FxK.post("glitch", 0.8, 0.5), FxK.post("chroma", 1.0, 0.9), FxK.post("desat", 1.0, 2.5), FxK.post("barrel", -0.2, 0.8), FxK.rumble(0.9, 1.0, 0.5)])

	# ---- rewards -----------------------------------------------------------------------------------
	d["pickup_ember"] = FxK.fx("reward", "Ember taken", "picking embers up", [FxK.motes(FxK.FIRE, 5, 2.0, 0.1, 0.3, 1.0)])
	d["pickup_item"] = FxK.fx("reward", "Item taken", "picking up a flask", [
		FxK.sparkles("$", 10, 0.18, 0.6, 0.5), FxK.ring("$", 1.2, 0.25)])
	d["loot_beam"] = FxK.fx("reward", "Something worth having", "a pillar of light over a dropped flask", [
		FxK.pillar("$", 0.22, 7.0, 2.4, 2.0), FxK.sparkles("$hot", 6, 0.16, 1.2, 0.4)])
	d["xp_motes"] = FxK.fx("reward", "Experience", "what a kill gives you", [FxK.rise(FxK.TEAL, 6, 0.08, 0.7, 1.6, 0.3)])
	d["star_bought"] = FxK.fx("reward", "A star is lit", "a star kindled at the Orrery (it rises as you step back from it)", [
		FxK.sparkles(FxK.HOT, 24, 0.24, 1.0, 1.2), FxK.ring(FxK.HOT, 3.0, 0.5), FxK.rise(FxK.HOT, 20, 0.1, 1.2, 2.5, 0.8), FxK.flash(FxK.HOT, 3.0, 8.0, 0.5)])
	d["triumph"] = FxK.fx("reward", "Triumph", "an elite, a champion or a lord brought down", [
		FxK.ring(FxK.HOT, 2.6, 0.45), FxK.sparkles(FxK.HOT, 14, 0.18, 0.9, 1.0), FxK.w(FxK.runes(FxK.HOT, 5, 0.26, 1.0, 0.9), {}), FxK.sound("triumph", -4.0, 0.0)])
	return d
