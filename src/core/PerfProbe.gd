class_name PerfProbe
extends RefCounted
## The load probe: what each place asks of a graphics card, against a budget.
##
## Run it with a renderer:  --autotest --at-scene=perf [--at-quality=0|1|2] [--at-perf-frames=N] [--at-only=town,mines]
## (tools/ci/perf_shots.sh does that under a software renderer). It visits the town and the six floors.
## For each it prints one PERF line, the heaviest view it found there, and one PERF TEST line; a place that did
## not come up as asked (the old place still standing, another being's hero) is not measured and says FAILED.
## It measures as BEING, the heaviest being, unless --at-being= names another. Then "PERF TEST models": a model
## missing from the registry or from disk is drawn as a placeholder, or (a piece of armour) not at all; any
## placeholder and any model that could not be read fails the gate.
## Its own tests need no renderer: --autotest --at-scene=perfrules (see rules).
## Each place is entered the same way whatever came before (see _before_entry): the place before freed, the HUD's
## line of controls turned off, the frame count at the same value modulo the engine's occlusion cycle, its own seed. So
## its triangles and draws are the same alone and in a run of all seven (shown on 7 December for every floor;
## "tools/ci/perf_shots.sh repeat" checks it for one chosen place); its video memory is not, since caches outlive a place. The engine sizes its occlusion buffer by the
## machine's number of threads, so the triangles read depend on the measuring machine's processor too.
## The town is measured as it is once fully grown (TOWN_TIER): every house built, every street lamp lit and the
## lantern tower casting its shadow. A self-test starts from a new world, where the town is at its smallest.
##
##   view     triangles drawn for the picture in one frame
##   shadow   triangles drawn again for shadows in that frame
##   vmem     video memory in use, MiB; tex is the textures' share of it
##   fps      frames a second over the frames of the views (not those just after loading); judged on a real card
##            only, and with V-Sync off (perf_test.bat), or a screen's refresh rate caps it

const PLACES := ["town", "fall", "mines", "ossuary", "nave", "rootdeep", "throne"]   # the hub, then G.FLOORS 0 to 5
## Judged at High. tris and vmem_mb are caps, fps is a floor.
## tris is the heaviest reading of any place on 29 November 2026, rounded up to the next million. That was the
## grown town at 1280x720: 18,652,758 triangles a frame in one run and 17,983,901 in another (what moves at
## random there differed); the Mines read up to 17,781,682. It is there so that nothing added later makes a
## place heavier unnoticed. With the shadows as they were until that day the same town asked for 33.2 million;
## with lossless textures the town at its smallest took 3.7 GB of video memory, where the grown town now
## takes 1.3 GB.
const BUDGET := {"vmem_mb": 2048, "tris": 19_000_000, "fps": 50.0}
const TOWN_TIER := 3          # Save.world["hub_tier"] of the fully grown town
## The engine's occlusion culling shifts its test by one of nine offsets, picked by the frame count modulo 9, and
## draws what passed the test once for nine frames more (Godot 4.7.2; no interface gives the 9). So the same scene
## reads other triangles at another frame count: before each place the probe waits until the frame count is at
## ENTRY_PHASE modulo JITTER_CYCLE (see _before_entry).
const JITTER_CYCLE := 9
const ENTRY_PHASE := 6        # the seed is then set at 7 modulo 9, where a place visited first has always had it

const RULES := 6              # the probe's own tests: being, models, arrival, fps_views, phase, hint
static var failed := 0        # of the probe's own tests (rules)
static var ran := 0


## The being the probe measures as when --at-being= names none: the one drawn with the most triangles. Every
## shadow pass draws the hero again, so the gate must read the heaviest case. Measured on 6 December 2026: the
## Knight 79 thousand triangles, the Nightfox 840 thousand, the Unwritten 848 thousand ("PERF TEST being" in the
## scene perfrules counts them again). The self-test's own default, the Knight, is the lightest.
const BEING := "unwritten"


## The being the probe measures as: the one --at-being= names, or else BEING.
static func being_for(args: PackedStringArray) -> String:
	for a in args:
		if a.begins_with("--at-being="):
			return a.split("=")[1]
	return BEING


## Triangles in a list of mesh instances (the first level of detail: what is drawn close up).
static func _tris_of(meshes: Array) -> int:
	var n := 0
	for mi in meshes:
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh != null:
			for s in mesh.get_surface_count():
				n += mesh.surface_get_array_index_len(s) / 3
	return n


## Triangles of a being as drawn in play: the body's model, and every row of its set (GearRig.fits), a cut row as
## the part it keeps. -1 if the body or a piece is missing.
static func being_tris(being_id: String) -> int:
	var body: CharModel = Assets.character(String(G.BEINGS[being_id]["model"]))
	var missing: bool = body.placeholder
	var n := _tris_of(body.meshes)
	body.free()
	for row in GearRig.fits(being_id):
		var meshes: Array = []
		var inst: Node3D = GearRig.piece(being_id, String(row["asset"]), 1, meshes, row)
		if inst == null:
			missing = true
			continue
		n += _tris_of(meshes)
		inst.free()
	return -1 if missing else n


static func _ok(bot, test: String, good: bool, detail: String) -> void:
	ran += 1
	if not good:
		failed += 1
	bot.say("PERF TEST %s: %s -> %s" % [test, detail, "ok" if good else "FAILED"])


## The probe's own tests; they need no renderer (scene "perfrules").
static func rules(bot) -> void:
	failed = 0
	ran = 0
	rule_being(bot)
	rule_models(bot)
	await rule_arrival(bot)
	rule_fps_views(bot)
	rule_phase(bot)
	await rule_hint(bot)
	# a test that stops with an error prints no line: the summary says ok only when every one gave its own
	bot.say("PERF TEST rules: %d of %d run, %d failed -> %s" % [ran, RULES, failed, "ok" if failed == 0 and ran == RULES else "FAILED"])


## The probe measures as the being drawn with the most triangles: every shadow pass draws the hero again, so the
## gate must read the heaviest case, not the lightest.
static func rule_being(bot) -> void:
	var counts := PackedStringArray()
	var heaviest := ""
	var most := 0
	var missing := false
	for b in G.BEING_ORDER:
		var n := being_tris(String(b))
		missing = missing or n < 0
		counts.append("%s %d" % [b, n])
		if n > most:
			most = n
			heaviest = String(b)
	var starts := being_for(PackedStringArray())
	_ok(bot, "being", not missing and starts == heaviest, "as drawn in play: %s triangles; with no --at-being= the probe measures as %s, the heaviest is %s%s"
		% [", ".join(counts), starts, heaviest, " (a model is missing)" if missing else ""])


## Did any model come up missing? The gate's own line (see run) must say FAILED when one did and ok when none did.
## Each fault is the test's own doing, so its count is taken back once the verdict is read: the next fault must
## be judged alone.
static func rule_models(bot) -> void:
	var none_made: bool = models_ok()
	# a character not in the registry: a placeholder stands in for it
	var before: int = Assets.placeholders
	var cm: CharModel = Assets.character("perfrules_not_in_the_registry")
	cm.free()
	var made: int = Assets.placeholders - before
	var with_placeholder: bool = models_ok()
	Assets.placeholders = before
	# a model that cannot be read: what a piece of armour meets, and then nothing is drawn in its stead
	before = Assets.unread
	Assets.scene("res://perfrules/not_on_disk.glb")
	var lost: int = Assets.unread - before
	var with_unread: bool = models_ok()
	Assets.unread = before
	_ok(bot, "models", none_made and not with_placeholder and not with_unread,
		"before any fault the gate's models line says %s; after asking for a character not in the registry (%d placeholders made) it says %s; after asking for a model that cannot be read (%d counted) it says %s"
		% ["ok" if none_made else "FAILED", made, "ok" if with_placeholder else "FAILED", lost, "ok" if with_unread else "FAILED"])


## What _not_arrived says ("" when the place came as asked), against what it must say: "" or a part of the fault.
static func _expect(said: PackedStringArray, wrong: PackedStringArray, case: String, got: String, want: String) -> void:
	said.append("%s: %s" % [case, "arrived" if got == "" else "'%s'" % got])
	if (want == "" and got != "") or (want != "" and not got.contains(want)):
		wrong.append(case)


## The probe's check that each place came as asked: entered headless, as ShadowRules does, the grown town and
## then the first floor; each must pass, and a wrong question at each must name its fault.
static func rule_arrival(bot) -> void:
	var main = bot.main
	var b: String = String(main.life.get("being", ""))
	var other: String = "nightfox" if b != "nightfox" else "knight"
	var tier_before: int = int(Save.world.get("hub_tier", 0))
	var said := PackedStringArray()
	var wrong := PackedStringArray()
	var start = main.level              # untyped, as in run: by the time it is handed in it may be freed
	Save.world["hub_tier"] = TOWN_TIER
	await main.enter_hub(false)
	await bot._frames(6)
	var town = main.level
	_expect(said, wrong, "the town", _not_arrived(main, 0, b, start), "")
	_expect(said, wrong, "the town handed in as the place before", _not_arrived(main, 0, b, town), "still there")
	Save.world["hub_tier"] = tier_before
	main.life["level"] = 1
	main.life["weapon"] = true
	await main.enter_floor(0)
	await bot._frames(6)
	_expect(said, wrong, "the Fall", _not_arrived(main, 1, b, town), "")
	_expect(said, wrong, "the Fall asked for as the Mines", _not_arrived(main, 2, b, town), "not floor 1")
	_expect(said, wrong, "the Fall as the %s" % other, _not_arrived(main, 1, other, town), "the hero is")
	_ok(bot, "arrival", wrong.is_empty(), "; ".join(said) + ("" if wrong.is_empty() else " (wrong: " + ", ".join(wrong) + ")"))


## A measurement as _measure gives it, made up for the rules.
static func _reading(tris: int, fps: float, worst_ms: float) -> Dictionary:
	return {"view": tris, "shadow": 0, "draws": 0, "vmem_mb": 0.0, "tex_mb": 0.0, "fps": fps, "worst_ms": worst_ms}


## The frame rate is judged on the views, not on the frames just after loading, where one slow frame is common
## on any card: arrival at 30 fps and a view at 60 must be judged 60. The arrival still counts for the load: its
## triangles, when it has more, are what the place is judged by.
static func rule_fps_views(bot) -> void:
	var arrival := _reading(2_000_000, 30.0, 100.0)
	var view := _reading(1_000_000, 60.0, 17.0)
	var got: Dictionary = judged(arrival, [view])
	var fps: float = float(got["fps"])
	var tris: int = int(got["view"]) + int(got["shadow"])
	_ok(bot, "fps_views", is_equal_approx(fps, 60.0) and is_equal_approx(float(got["worst_ms"]), 17.0) and tris == 2_000_000,
		"arrival 30, view 60 -> judged %.0f (longest frame %.0f ms); triangles: arrival 2000000, view 1000000 -> judged %d" % [fps, float(got["worst_ms"]), tris])


## Frames to wait, from a frame count of [param drawn], until the count is at ENTRY_PHASE modulo JITTER_CYCLE:
## 0 to 8. The count is handed in: without a renderer Engine.get_frames_drawn() stays at 0.
static func frames_to_phase(drawn: int) -> int:
	return posmod(ENTRY_PHASE - drawn, JITTER_CYCLE)


## Every place is entered at the same frame count modulo the engine's cycle, whatever came before it: for each count
## from 0 to 26, the count plus the wait is at ENTRY_PHASE, and the wait is shorter than one cycle.
static func rule_phase(bot) -> void:
	var wrong := PackedStringArray()
	for n in 3 * JITTER_CYCLE:
		var w: int = frames_to_phase(n)
		if w < 0 or w >= JITTER_CYCLE or (n + w) % JITTER_CYCLE != ENTRY_PHASE:
			wrong.append("%d waits %d" % [n, w])
	_ok(bot, "phase", wrong.is_empty(), "frame counts 0 to %d, each with its wait, at %d modulo %d in 0 to %d frames%s" % [3 * JITTER_CYCLE - 1,
		ENTRY_PHASE, JITTER_CYCLE, JITTER_CYCLE - 1, "" if wrong.is_empty() else " (wrong: " + ", ".join(wrong) + ")"])


## Every floor is measured without the HUD's line of controls (two draws). It is on screen for the first seconds
## of play, and the bot turns it off at its first view: left alone, only a floor visited first would be measured
## with it (the town turns it on itself at every entry). Set as at the start of play, then what the probe does before a place, the Fall entered as the rule
## arrival enters it and the 20 frames the probe waits: the line must be off.
static func rule_hint(bot) -> void:
	var main = bot.main
	main.hud.show_help = 12.0
	await _before_entry(bot)
	main.life["level"] = 1
	main.life["weapon"] = true
	await main.enter_floor(0)
	await bot._frames(20)
	var left: float = float(main.hud.show_help)
	_ok(bot, "hint", left == 0.0, "the line of controls set to 12 s, then the probe's steps before a place, the Fall entered and 20 frames waited: %.2f s of it left (0 asked)" % left)


## The gate's verdict on the models: a missing model is drawn as a box or a capsule, which is cheap, and a piece of
## armour that cannot be read is not drawn at all, so such a run would read fewer triangles than the game asks for.
static func models_ok() -> bool:
	return Assets.placeholders == 0 and Assets.unread == 0


## What the renderer was asked for in the frame just drawn.
static func sample(vp: Viewport) -> Dictionary:
	return {
		"view": vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"shadow": vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"vmem_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
	}


## The heaviest frame among the next [param frames], with the frame rate over them.
static func _measure(bot, vp: Viewport, frames: int) -> Dictionary:
	var best := sample(vp)
	var worst_ms := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	for f in maxi(frames, 1):
		await bot.get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst_ms = maxf(worst_ms, (now - last) / 1000.0)
		last = now
		var s := sample(vp)
		var vmem := maxf(float(best["vmem_mb"]), float(s["vmem_mb"]))
		var tex := maxf(float(best["tex_mb"]), float(s["tex_mb"]))
		if int(s["view"]) + int(s["shadow"]) > int(best["view"]) + int(best["shadow"]):
			best = s
		best["vmem_mb"] = vmem
		best["tex_mb"] = tex
	best["fps"] = maxi(frames, 1) / maxf((last - t0) / 1000000.0, 0.000001)
	best["worst_ms"] = worst_ms
	return best


## Of two measurements, the one a card would find harder: most triangles, most memory, lowest frame rate.
static func _heavier(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = (b if int(b["view"]) + int(b["shadow"]) > int(a["view"]) + int(a["shadow"]) else a).duplicate()
	out["vmem_mb"] = maxf(float(a["vmem_mb"]), float(b["vmem_mb"]))
	out["tex_mb"] = maxf(float(a["tex_mb"]), float(b["tex_mb"]))
	out["fps"] = minf(float(a["fps"]), float(b["fps"]))
	out["worst_ms"] = maxf(float(a["worst_ms"]), float(b["worst_ms"]))
	return out


## What a place is judged by, from the measurement on arrival and those of its views. Triangles and memory: the
## heaviest of all of them. The frame rate and the longest frame: the views' only. The frames just after loading
## are where a card hitches once (a shader compiled, a texture sent): one 100 ms frame among those 20 reads
## 48 fps at 60 Hz, though the card holds 60 in play. A place with no view has no frames to judge: it reads
## 0 fps, and fails on a real card.
static func judged(arrival: Dictionary, views: Array) -> Dictionary:
	var out: Dictionary = arrival.duplicate()
	out["fps"] = 0.0 if views.is_empty() else float(views[0]["fps"])
	out["worst_ms"] = 0.0 if views.is_empty() else float(views[0]["worst_ms"])
	for v in views:
		out = _heavier(out, v)
	return out


## Where to stand in a place: each entry is [hero position, point to look at].
static func _views(bot, place_index: int) -> Array:
	var lvl = bot.main.level
	var out: Array = []
	if place_index == 0:
		var f: Vector3 = lvl.forge_pos
		out.append([f + Vector3(4.6, 0, 1.6), f + Vector3(-1.0, 0, 0.2)])                       # the forge
		out.append([f + Vector3(1.9, 0, 2.2), f + Hub.ARMOURER_AT + Vector3(0, 0, -1.4)])      # the Armourer and her collection
		out.append([Vector3(0, 0, 13.0), Vector3(0, 0, 38)])                                   # the gate, the longest view
	else:
		for r in lvl.rooms:
			if r["enemies"].size() > 0 and r["kind"] != "boss":
				out.append([bot._room_view(r), r["center"]])                               # the first room that holds foes
				break
	return out


static func run(bot) -> void:
	if DisplayServer.get_name() == "headless":
		bot.say("PERF TEST all: no renderer -> FAILED")
		return
	var main = bot.main
	var vp: Viewport = bot.get_viewport()
	var q: int = clampi(int(Save.settings.get("quality", 2)), 0, 2)
	var software: bool = RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU
	var frames: int = int(bot.perf_frames)
	var size: Vector2i = DisplayServer.window_get_size()       # the picture as drawn, not the 1920x1080 layout size
	var only := PackedStringArray()                             # --at-only=town,mines: just those places
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at-only="):
			only = a.split("=")[1].split(",", false)
	var being_id: String = String(main.life.get("being", ""))
	bot.say("PERF setup: %s, %dx%d, quality %d, %d frames a view, the town at tier %d, as the %s%s" % [RenderingServer.get_video_adapter_name(), size.x, size.y, q,
		frames, TOWN_TIER, being_id, ", software renderer: frame rate not judged" if software else ""])
	var tier_before: int = int(Save.world.get("hub_tier", 0))
	var over := 0
	var visited := PackedStringArray()
	# untyped on purpose: the probe frees this level before the next entry, and a freed node handed to a parameter
	# typed Node is a script error that ends the run (only compared against, never used)
	var before = main.level
	for i in PLACES.size():
		if not only.is_empty() and not only.has(String(PLACES[i])):
			continue
		visited.append(String(PLACES[i]))
		await _before_entry(bot)
		# Every place starts from its own seed, so its foes stand and move the same whether stills were saved
		# or not, and it is entered at the same frame count modulo 9 (see _before_entry), so its triangles and draws
		# are the same alone and after other places. Its video memory is not: the textures and meshes kept in
		# static caches stay from place to place, so a run of all seven reads the memory of the long session.
		var place_seed: int = int(Save.world.get("seed", 0)) * 131 + i
		seed(place_seed)
		G.rng.seed = place_seed
		Save.world["hub_tier"] = TOWN_TIER if i == 0 else tier_before
		if i == 0:
			await main.enter_hub(false)
		else:
			main.life["level"] = 1 + (i - 1) * 2
			main.life["weapon"] = true
			await main.enter_floor(i - 1)
		await bot._frames(20)
		# an error in an entry can leave no place, an unfinished one or another one (the place before was freed
		# above, and is still checked for): none of them may be measured under this name
		var missed := _not_arrived(main, i, being_id, before)
		before = main.level
		if missed != "":
			over += 1
			bot.say("PERF TEST %s: did not arrive (%s) -> FAILED" % [PLACES[i], missed])
			continue
		var arrival: Dictionary = await _measure(bot, vp, mini(frames, 20))
		var seen: Array = []
		var views: Array = _views(bot, i)
		for k in views.size():
			bot._goto(views[k][0], views[k][1])
			main.hero.invulnerable = 99.0
			await bot._frames(10)
			seen.append(await _measure(bot, vp, frames))
			await bot.shot("perf_%s_view%d" % [PLACES[i], k + 1])      # a still of each view, when --at-shots is given
		var best: Dictionary = judged(arrival, seen)
		var tris: int = int(best["view"]) + int(best["shadow"])
		var tris_ok: bool = tris <= int(BUDGET["tris"])
		var mem_ok: bool = float(best["vmem_mb"]) <= float(BUDGET["vmem_mb"])
		var fps_ok: bool = software or float(best["fps"]) >= float(BUDGET["fps"])
		if not (tris_ok and mem_ok and fps_ok):
			over += 1
		bot.say("PERF %s q=%d view=%d shadow=%d draws=%d vmem=%.0f tex=%.0f fps=%.1f worst_ms=%.0f" % [PLACES[i], q, int(best["view"]), int(best["shadow"]),
			int(best["draws"]), float(best["vmem_mb"]), float(best["tex_mb"]), float(best["fps"]), float(best["worst_ms"])])
		bot.say("PERF TEST %s: %d triangles (cap %d), %.0f MB (cap %d), %s -> %s" % [PLACES[i], tris, int(BUDGET["tris"]), float(best["vmem_mb"]),
			int(BUDGET["vmem_mb"]), "fps not judged" if software else "%.0f fps (floor %.0f)" % [float(best["fps"]), float(BUDGET["fps"])],
			"ok" if tris_ok and mem_ok and fps_ok else "FAILED"])
	Save.world["hub_tier"] = tier_before
	# a missing model is drawn as a box or a capsule, or not at all: a run on those reads less than the game asks for
	var models: bool = models_ok()
	bot.say("PERF TEST models: %d placeholders, %d models that could not be read -> %s" % [Assets.placeholders, Assets.unread,
		"ok" if models else "FAILED"])
	if visited.size() == PLACES.size():
		bot.say("PERF TEST all: %d places, %d over budget%s -> %s" % [PLACES.size(), over, "" if models else ", models missing",
			"ok" if over == 0 and models else "FAILED"])
	else:
		# a part of the places is not the gate: only "PERF TEST all" is
		bot.say("PERF TEST part: %d of %d places (%s), %d over budget%s -> %s" % [visited.size(), PLACES.size(), ", ".join(visited), over,
			"" if models else ", models missing", "ok" if over == 0 and models and not visited.is_empty() else "FAILED"])


## What the probe does before each place, up to the frame its seed is set in.
static func _before_entry(bot) -> void:
	var main = bot.main
	main.close_all()
	# The place before is cleared and freed before the seed is set. Left standing, it ran on through the first
	# frames of the entry and drew from G.rng (the grown town's rain, a splash every 0.11 s), and for one
	# frame more or less depending on what the probe did last: after a still it goes on after a frame's
	# _process, after a measurement before it.
	var old = main.level              # untyped: compared with is_instance_valid once it is freed
	main._clear_level()
	while is_instance_valid(old):
		await bot.get_tree().process_frame
	# The HUD's line of controls is turned off before every place: the bot turns it off at its first view, so left
	# alone it would be in the arrival frames of a floor visited first only (two draws more there). The town turns
	# it on again as it is entered, in every run alike.
	main.hud.show_help = 0.0
	# The engine's occlusion culling shifts its test by one of nine offsets, picked by the frame count modulo 9, and
	# draws what passed the test once for nine frames more. Entered at another frame count, the same scene showed a
	# room behind walls in other measured frames (7 December: the Mines read up to 307,764 triangles fewer after
	# other places than alone). So every place is entered at the same count modulo 9, whatever came before. The 9 is
	# Godot 4.7.2's and no interface gives it. The wait is counted, not a loop on the engine's counter: without a
	# renderer that counter stands at 0.
	for f in frames_to_phase(Engine.get_frames_drawn()):
		await bot.get_tree().process_frame
	# Then one frame more, with nothing standing: on a real card a frame can pass with no physics tick.
	await bot.get_tree().process_frame


## What is wrong with the place just entered ("" if nothing): it must be a new level, the town fully grown or the
## floor asked for, with the entry finished and the hero of the being asked for standing in it. `before` is the
## level before the entry, freed by now in run (the rule arrival also hands in one still standing): untyped,
## since a freed node cannot be passed as a Node.
static func _not_arrived(main, i: int, being_id: String, before) -> String:
	var lvl = main.level
	if lvl == null or not is_instance_valid(lvl):
		return "no place came"          # the probe clears the place before ahead of the entry (see run)
	if lvl == before:
		return "the place before is still there"
	if bool(main._busy):
		return "the entry did not finish"
	if i == 0 and not (lvl is Hub and (lvl as Hub).tier == TOWN_TIER):
		return "not the town at tier %d" % TOWN_TIER
	if i > 0 and not (lvl is Dungeon and (lvl as Dungeon).floor_index == i - 1):
		return "not floor %d" % (i - 1)
	var h = main.hero
	if h == null or not is_instance_valid(h) or not (h as Hero).is_inside_tree() or not (lvl as Level).heroes.has(h):
		return "no hero in it"
	if (h as Hero).being != being_id:
		return "the hero is %s, not %s" % [(h as Hero).being, being_id]
	return ""
