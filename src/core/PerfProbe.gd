class_name PerfProbe
extends RefCounted
## The load probe: what each place asks of a graphics card, against a budget.
##
## Run it with a renderer:  --autotest --at-scene=perf [--at-quality=0|1|2] [--at-perf-frames=N] [--at-only=town,mines]
## (tools/ci/perf_shots.sh does that under a software renderer). It visits the town and the six floors.
## For each it prints one PERF line, the heaviest view it found there, and one PERF TEST line.
## The town is measured as it is once fully grown (TOWN_TIER): every house built, every street lamp lit and the
## lantern tower casting its shadow. A self-test starts from a new world, where the town is at its smallest.
##
##   view     triangles drawn for the picture in one frame
##   shadow   triangles drawn again for shadows in that frame
##   vmem     video memory in use, MiB; tex is the textures' share of it
##   fps      frames a second over the measured frames; judged on a real card only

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
	bot.say("PERF setup: %s, %dx%d, quality %d, %d frames a view, the town at tier %d%s" % [RenderingServer.get_video_adapter_name(), size.x, size.y, q,
		frames, TOWN_TIER, ", software renderer: frame rate not judged" if software else ""])
	var tier_before: int = int(Save.world.get("hub_tier", 0))
	var over := 0
	var visited := PackedStringArray()
	for i in PLACES.size():
		if not only.is_empty() and not only.has(String(PLACES[i])):
			continue
		visited.append(String(PLACES[i]))
		main.close_all()
		# Every place starts from its own seed, so its foes stand and move the same whatever was measured
		# before it: a run of one place reads what the run of all seven reads there, and a change to one
		# place does not move the numbers of the next.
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
		var best: Dictionary = await _measure(bot, vp, mini(frames, 20))       # on arrival
		var views: Array = _views(bot, i)
		for k in views.size():
			bot._goto(views[k][0], views[k][1])
			main.hero.invulnerable = 99.0
			await bot._frames(10)
			best = _heavier(best, await _measure(bot, vp, frames))
			await bot.shot("perf_%s_view%d" % [PLACES[i], k + 1])      # a still of each view, when --at-shots is given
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
	if visited.size() == PLACES.size():
		bot.say("PERF TEST all: %d places, %d over budget -> %s" % [PLACES.size(), over, "ok" if over == 0 else "FAILED"])
	else:
		# a part of the places is not the gate: only "PERF TEST all" is
		bot.say("PERF TEST part: %d of %d places (%s), %d over budget -> %s" % [visited.size(), PLACES.size(), ", ".join(visited), over,
			"ok" if over == 0 and not visited.is_empty() else "FAILED"])
