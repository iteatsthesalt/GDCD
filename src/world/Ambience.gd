class_name Ambience
extends Node3D
## What hangs in the air of a place, and in the town the weather.
##
## The standing emitters (the "amb_" entries of the effect library) ride with the camera, so a few
## dozen particles fill the whole view however big the level is. Underground the air is fixed per
## biome and the roof drips; in Lastlight the weather moves on its own clock through ash, clear,
## fog, rain, a storm and snow, and takes the fog, the light, the ground and the sound with it.

const AIR := {
	"mine": ["amb_dust", "amb_glints"],
	"cata": ["amb_dust", "amb_fog", "amb_wisps"],
	"root": ["amb_spores", "amb_fireflies"],
	"town": [],
	"lab": ["amb_dust"],
}
const BEDS := {"mine": ["mine", "amb_cave", -11.0], "cata": ["cata", "amb_cata", -11.0], "root": ["root", "amb_root", -11.0],
	"town": ["hub", "amb_wind", -13.0], "lab": ["lab", "", -60.0]}
## weather -> what falls, how thick the fog is, how much sun is left, the bed, whether it is cold/wet
const WEATHER := {
	"clear": {"name": "A clear night", "air": ["amb_fireflies"], "fog": 0.7, "sun": 1.1, "bed": "amb_wind", "db": -16.0},
	"ash": {"name": "Ashfall", "air": ["amb_ash"], "fog": 1.0, "sun": 1.0, "bed": "amb_wind", "db": -13.0},
	"fog": {"name": "Fog", "air": ["amb_fog"], "fog": 2.6, "sun": 0.75, "bed": "amb_wind", "db": -18.0},
	"rain": {"name": "Rain", "air": ["amb_rain"], "fog": 1.5, "sun": 0.8, "bed": "amb_rain", "db": -9.0, "wet": true},
	"storm": {"name": "A storm", "air": ["amb_rain", "amb_fog"], "fog": 1.9, "sun": 0.62, "bed": "amb_rain", "db": -6.0, "wet": true, "thunder": true},
	"snow": {"name": "Snow", "air": ["amb_snow"], "fog": 1.3, "sun": 0.95, "bed": "amb_wind", "db": -15.0, "cold": true},
}
const ORDER := ["ash", "clear", "fog", "rain", "storm", "snow"]

var level: Level
var weather := ""                 # town only: one of WEATHER
var wet := 0.0                    # 0 dry .. 1 the ground is running with water
var counts: Dictionary = {}       # what happened, for the self-tests: drips, thunder, splashes, changes
var hold := false                 # tests: the weather only changes when told to
var _air: Dictionary = {}         # effect id -> emitter riding with the camera
var _fixed: Array = []            # emitters fastened to things in the world
var _drip_t := 3.0
var _thunder_t := 5.0
var _splash_t := 0.0
var _change_t := 75.0
var _fog_base := 0.0
var _vfog_base := 0.0
var _sun_base := 1.0
var _fill_base := 1.0
var _fog_k := 1.0
var _sun_k := 1.0
var _fog_goal := 1.0
var _sun_goal := 1.0
var _roofed := false
var _haunt_t := 14.0
var _gust_t := 6.0


func setup(lvl: Level) -> void:
	level = lvl
	name = "Ambience"
	var biome := lvl.biome
	_roofed = biome == "mine" or biome == "cata" or biome == "root"
	for id in AIR.get(biome, []):
		_want(id, true)
	if lvl.env and lvl.env.environment:
		_fog_base = lvl.env.environment.fog_density
		_vfog_base = lvl.env.environment.volumetric_fog_density
	if lvl.sun:
		_sun_base = lvl.sun.light_energy
	if lvl.fill:
		_fill_base = lvl.fill.light_energy
	var bed: Array = BEDS.get(biome, ["none", "", -60.0])
	Sfx.set_space(String(bed[0]), String(bed[1]), float(bed[2]))
	if biome == "town":
		# the night you arrive on is picked from the days survived, so it differs visit to visit
		var day: int = int(Save.world.get("deaths", 0)) + int(Save.world.get("floors_cleared", 0)) + int(Save.world.get("hub_tier", 0))
		set_weather(ORDER[posmod(day, ORDER.size())] if not Save.world.is_empty() else "ash", true)
		_change_t = G.rng.randf_range(70.0, 120.0)


## A standing emitter fastened to a thing in the world: chimney smoke, moths round a lamp, leaves
## under a tree, sparks over a pit.
func attach(node: Node3D, id: String, at: Vector3 = Vector3.ZERO, o: Dictionary = {}) -> CPUParticles3D:
	var e := FxLib.emitter(id, o)
	if e == null:
		return null
	node.add_child(e)
	e.position = at
	_fixed.append(e)
	return e


func _want(id: String, on: bool) -> void:
	if on and not _air.has(id):
		var e := FxLib.emitter(id)
		if e == null:
			return
		add_child(e)
		e.top_level = true
		_air[id] = e
		_ride(e, id)
	if _air.has(id):
		(_air[id] as CPUParticles3D).emitting = on


func _anchor() -> Vector3:
	if level and level.cam and is_instance_valid(level.cam) and level.cam.cam:
		var c := level.cam.cam.global_position
		var f := level.cam.forward_flat()
		return Vector3(c.x + f.x * 5.0, 0.0, c.z + f.z * 5.0)
	if G.player and is_instance_valid(G.player):
		return G.flat(G.player.global_position)
	return Vector3.ZERO


func _ride(e: CPUParticles3D, id: String) -> void:
	e.global_position = _anchor() + FxParts.vec(FxLib.all()[id]["parts"][0], "at", Vector3.ZERO)


## Town only. `instant` puts the new weather in place at once (arriving, tests, the Effects Lab).
func set_weather(id: String, instant: bool = false) -> void:
	if not WEATHER.has(id) or id == weather:
		return
	weather = id
	counts["changes"] = int(counts.get("changes", 0)) + 1
	var w: Dictionary = WEATHER[id]
	var wanted: Array = w["air"]
	for have in _air.keys():
		if not wanted.has(have):
			_want(have, false)
	for need in wanted:
		_want(need, true)
	_fog_goal = float(w["fog"])
	_sun_goal = float(w["sun"])
	if instant:
		_fog_k = _fog_goal
		_sun_k = _sun_goal
		wet = 1.0 if w.get("wet", false) else 0.0
		_apply_sky()
	level.cold = bool(w.get("cold", false))
	Sfx.ambience(String(w["bed"]), float(w["db"]), 0.4 if instant else 4.0)
	_thunder_t = G.rng.randf_range(2.5, 6.0)


func weather_name() -> String:
	return String(WEATHER[weather]["name"]) if WEATHER.has(weather) else ""


func next_weather() -> String:
	var i := ORDER.find(weather)
	return ORDER[(i + 1) % ORDER.size()]


func _apply_sky() -> void:
	if level.env and level.env.environment:
		level.env.environment.fog_density = _fog_base * _fog_k
		if level.env.environment.volumetric_fog_enabled:
			level.env.environment.volumetric_fog_density = _vfog_base * _fog_k
	if level.sun:
		level.sun.light_energy = _sun_base * _sun_k
	if level.fill:
		level.fill.light_energy = _fill_base * _sun_k


## A heavy blow nearby: the roof sheds grit (underground only).
func shaken(pos: Vector3, strength: float = 1.0) -> void:
	if not _roofed:
		return
	var n: int = int(clamp(round(strength * 2.0), 1, 4))
	for i in n:
		var p := level.random_open_near(pos, 5.0)
		FxLib.play(level, "dust_fall", p, {"quiet": i > 0})
	# and every brazier in reach catches the draught
	for f in level.flames:
		if G.flat_dist(f, pos) < 10.0:
			FxLib.play(level, "torch_flare", f, {"quiet": true})
			counts["flares"] = int(counts.get("flares", 0)) + 1
	counts["shaken"] = int(counts.get("shaken", 0)) + 1


func _process(delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	for id in _air:
		_ride(_air[id], id)
	var anchor := _anchor()
	if _roofed and level.biome != "root":
		_drip_t -= delta
		if _drip_t <= 0.0:
			_drip_t = G.rng.randf_range(2.2, 5.5)
			var p := level.random_open_near(anchor, 8.0)
			if not level.is_pit(p):
				FxLib.play(level, "drip", p, {"height": 4.2})
				counts["drips"] = int(counts.get("drips", 0)) + 1
	if level.biome == "cata":
		_haunt_t -= delta
		if _haunt_t <= 0.0:
			_haunt_t = G.rng.randf_range(18.0, 40.0)
			haunt(anchor)
	if weather == "":
		return
	var w: Dictionary = WEATHER[weather]
	# the wind comes in gusts across the square (harder in a storm)
	_gust_t -= delta
	if _gust_t <= 0.0 and weather != "fog":
		_gust_t = G.rng.randf_range(7.0, 16.0) * (0.45 if weather == "storm" else 1.0)
		var ga := G.rng.randf() * TAU
		FxLib.play(level, "gust", anchor + Vector3(cos(ga), 0, sin(ga)) * G.rng.randf_range(1.0, 5.0) + Vector3(0, 1.2, 0),
			{"dir": Vector3(1, 0, 0.35).normalized(), "quiet": weather != "storm"})
		counts["gusts"] = int(counts.get("gusts", 0)) + 1
	# the sky follows the weather over a few seconds
	if not is_equal_approx(_fog_k, _fog_goal) or not is_equal_approx(_sun_k, _sun_goal):
		_fog_k = move_toward(_fog_k, _fog_goal, delta * 0.35)
		_sun_k = move_toward(_sun_k, _sun_goal, delta * 0.12)
		_apply_sky()
	wet = move_toward(wet, 1.0 if w.get("wet", false) else 0.0, delta * (0.12 if w.get("wet", false) else 0.03))
	if w.get("wet", false):
		_splash_t -= delta
		if _splash_t <= 0.0:
			_splash_t = 0.11
			var a := G.rng.randf() * TAU
			var p2 := anchor + Vector3(cos(a), 0, sin(a)) * G.rng.randf_range(0.5, 7.0)
			if FxLib.play(level, "rain_splash", Vector3(p2.x, 0.02, p2.z), {"quiet": true}):
				counts["splashes"] = int(counts.get("splashes", 0)) + 1
	if w.get("thunder", false):
		_thunder_t -= delta
		if _thunder_t <= 0.0:
			_thunder_t = G.rng.randf_range(7.0, 15.0)
			thunder()
	if not hold:
		_change_t -= delta
		if _change_t <= 0.0:
			_change_t = G.rng.randf_range(70.0, 120.0)
			set_weather(next_weather())


## The catacombs: something you are not looking at shifts. Returns what moved (or null).
func haunt(near: Vector3):
	var pick = null
	for b in level.breakables:
		if not is_instance_valid(b) or b.broken or b.volatile:
			continue
		var d := G.flat_dist(b.global_position, near)
		if d < 3.0 or d > 18.0:
			continue
		var unseen: bool = level.cam == null or not level.cam.sees(b.global_position + Vector3(0, 0.5, 0))
		if pick == null or (unseen and G.chance(0.6)):
			pick = b
	if pick == null:
		return null
	FxLib.play(level, "poltergeist", pick.global_position + Vector3(0, 0.3, 0))
	pick.rattle()
	counts["haunts"] = int(counts.get("haunts", 0)) + 1
	return pick


## Lightning somewhere over the wall: the sky flickers, the thunder follows.
func thunder() -> void:
	counts["thunder"] = int(counts.get("thunder", 0)) + 1
	FxLib.play(level, "thunder_far", _anchor())
	if level.sun and not FxParts.soft_flashes:
		var base := _sun_base * _sun_k
		var t := create_tween()
		t.tween_property(level.sun, "light_energy", base * 4.5, 0.04)
		t.tween_property(level.sun, "light_energy", base, 0.12)
		t.tween_interval(0.08)
		t.tween_property(level.sun, "light_energy", base * 3.0, 0.03)
		t.tween_property(level.sun, "light_energy", base, 0.3)
