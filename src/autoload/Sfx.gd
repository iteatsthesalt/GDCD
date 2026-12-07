extends Node
## Sound. Every sound is synthesised (tools/make_audio.py); nothing is sampled.
##
## * one-shots without a place (menus, your own rewards) go through a small pool: play()
## * one-shots in the world come from where they happen, panned and fading with distance from
##   the camera, duller when a wall stands between: play_at()
## * each place has a looping bed (wind, cave, catacomb, root) and a room sound (reverb): set_space()
## * the mix reacts: muffled when you are close to death, dead or in a menu; the music opens up
##   in a fight and settles when the room is quiet

const SOUNDS := ["step", "dodge", "swing", "swing_heavy", "throw", "hit", "hit_heavy", "hurt", "enemy_die", "slam",
	"roar", "ghost", "shoot", "cast", "burst", "spikes", "ember", "flask", "levelup", "buy", "tame", "chest", "deposit",
	"ui_move", "ui_click", "ui_back", "ui_open", "deny", "heartbeat", "death", "fall", "weapon", "collapse",
	"boss_intro", "lord", "rise", "rootway", "pit",
	# the effects pass
	"hit_flesh", "hit_bone", "hit_stone", "hit_metal", "hit_ghost", "hit_goo", "crit", "parry", "shield_hit", "shield_break",
	"shield_up", "land", "combo", "explosion", "crumble", "bone_rattle", "splat", "puff", "wood_break", "pot_break", "fuse",
	"ignite", "fire_whoosh", "ice_form", "ice_shatter", "zap", "thunder", "splash", "drip", "poison", "bleed", "roots", "stun",
	"debuff", "buff", "curse", "fear", "cleanse", "perfect", "teleport", "spawn", "revive", "whoosh", "gravity", "drain", "holy",
	"heal", "time_stop", "whisper", "triumph", "step_dirt", "step_soft", "step_wet"]
const LOOPS := ["amb_wind", "amb_rain", "amb_cave", "amb_cata", "amb_root", "amb_fire"]
const TRACKS := ["mus_title", "mus_town", "mus_mine", "mus_cata", "mus_root", "mus_boss"]
const HEAR_RANGE := 34.0
const HUSH_S := 0.2              # seconds of real time the mixer is given to let go of every sound (see hush)
## room sound per place: [room size, wet, damping]
const SPACES := {"hub": [0.3, 0.04, 0.6], "mine": [0.7, 0.17, 0.45], "cata": [0.86, 0.24, 0.35], "root": [0.5, 0.11, 0.8],
	"lab": [0.4, 0.08, 0.5], "none": [0.2, 0.0, 0.5]}
const STEPS := {"stone": "step", "dirt": "step_dirt", "soft": "step_soft", "wet": "step_wet"}

var muffle := 0.0                # 0 clear .. 1 as if under water (set every frame by Main)
var tension := 0.0               # 0 quiet .. 1 fighting (set every frame by Main)
var counts: Dictionary = {}      # sound -> times asked for (self-test)
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next3d := 0
var _last_played: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _active := 0
var _track := ""
var _fade: Tween
var _amb: Array[AudioStreamPlayer] = []
var _amb_active := 0
var _amb_track := ""
var _amb_fade: Tween
var _lp_sfx: AudioEffectLowPassFilter
var _lp_music: AudioEffectLowPassFilter
var _reverb: AudioEffectReverb
var _muffle_now := 0.0
var _tension_now := 0.0
var _hushed := false             # the game is on its way out: nothing sounds any more (see hush)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Sfx", "Ambience"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_reverb = AudioEffectReverb.new()
	_reverb.dry = 1.0
	_reverb.wet = 0.0
	_lp_sfx = AudioEffectLowPassFilter.new()
	_lp_sfx.cutoff_hz = 20500.0
	_lp_music = AudioEffectLowPassFilter.new()
	_lp_music.cutoff_hz = 20500.0
	var si := AudioServer.get_bus_index("Sfx")
	AudioServer.add_bus_effect(si, _reverb)
	AudioServer.add_bus_effect(si, _lp_sfx)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _lp_music)
	for s in SOUNDS + LOOPS:
		var p := "res://assets/audio/%s.wav" % s
		if ResourceLoader.exists(p):
			var st = load(p)
			if LOOPS.has(s) and st is AudioStreamWAV:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
				st.loop_end = int(st.get_length() * st.mix_rate)
			_streams[s] = st
	for i in 12:
		var a := AudioStreamPlayer.new()
		a.bus = "Sfx"
		add_child(a)
		_pool.append(a)
	for i in 22:
		var b := AudioStreamPlayer3D.new()
		b.bus = "Sfx"
		b.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		b.unit_size = 5.0
		b.max_db = 0.0
		b.max_distance = HEAR_RANGE
		b.panning_strength = 1.0
		b.attenuation_filter_cutoff_hz = 9000.0
		add_child(b)
		_pool3d.append(b)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.volume_db = -60.0
		add_child(m)
		_music.append(m)
	for i in 2:
		var am := AudioStreamPlayer.new()
		am.bus = "Ambience"
		am.volume_db = -60.0
		add_child(am)
		_amb.append(am)
	apply_volumes()


func apply_volumes() -> void:
	_set_bus("Master", float(Save.settings.get("master", 0.85)))
	_set_bus("Music", float(Save.settings.get("music", 0.55)))
	_set_bus("Sfx", float(Save.settings.get("sfx", 0.9)))
	_set_bus("Ambience", float(Save.settings.get("sfx", 0.9)) * 0.8)


func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(clamp(v, 0.001, 1.0)))


func has_sound(sound: String) -> bool:
	return _streams.has(sound)


func _fresh(sound: String) -> bool:
	if _hushed or not _streams.has(sound):
		return false
	counts[sound] = int(counts.get(sound, 0)) + 1
	# several things landing on the same frame should not stack into one loud bang
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -1000)) < 45:
		return false
	_last_played[sound] = now
	return true


func play(sound: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if not _fresh(sound):
		return
	var a := _pool[_next]
	_next = (_next + 1) % _pool.size()
	a.stream = _streams[sound]
	a.volume_db = db
	a.pitch_scale = clamp(pitch, 0.3, 3.0)
	a.play()


## A sound that happens somewhere: panned, quieter with distance, dulled by walls in between.
func play_at(sound: String, pos: Vector3, db: float = 0.0, pitch: float = 1.0) -> void:
	var ear = G.player
	if ear == null or not is_instance_valid(ear) or not ear.is_inside_tree():
		play(sound, db, pitch)
		return
	if G.flat_dist(ear.global_position, pos) >= HEAR_RANGE:
		return
	if not _fresh(sound):
		return
	var a := _pool3d[_next3d]
	_next3d = (_next3d + 1) % _pool3d.size()
	a.stream = _streams[sound]
	a.pitch_scale = clamp(pitch, 0.3, 3.0)
	var blocked := false
	if G.main != null and G.main.level != null and is_instance_valid(G.main.level) and G.flat_dist(ear.global_position, pos) > 3.0:
		blocked = not G.main.level.has_los(ear.global_position, pos)
	a.attenuation_filter_cutoff_hz = 1500.0 if blocked else 9000.0
	a.volume_db = db - (5.0 if blocked else 0.0)
	a.global_position = Vector3(pos.x, maxf(pos.y, 0.0) + 1.0, pos.z)
	a.play()


## A footfall on the kind of ground underfoot: "stone", "dirt", "soft" or "wet".
func step(pos: Vector3, surface: String = "stone", db: float = -15.0) -> void:
	play_at(String(STEPS.get(surface, "step")), pos, db, G.rng.randf_range(0.85, 1.15))


## A looping sound fixed to a thing in the world (a brazier's crackle). The caller owns the player.
func loop_at(sound: String, db: float = -8.0, reach: float = 13.0) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.bus = "Sfx"
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	a.unit_size = 2.5
	a.max_db = 0.0
	a.max_distance = reach
	a.volume_db = db
	if _streams.has(sound) and not _hushed:
		a.stream = _streams[sound]
		a.autoplay = true
	return a


## The room: its looping bed and how much it rings.
func set_space(space: String, bed: String = "", bed_db: float = -9.0) -> void:
	var s: Array = SPACES.get(space, SPACES["none"])
	_reverb.room_size = float(s[0])
	_reverb.wet = float(s[1])
	_reverb.damping = float(s[2])
	ambience(bed, bed_db)


func ambience(loop_id: String, db: float = -9.0, fade: float = 2.0) -> void:
	if loop_id == _amb_track or _hushed:
		return
	_amb_track = loop_id
	var old := _amb[_amb_active]
	_amb_active = 1 - _amb_active
	var cur := _amb[_amb_active]
	if _amb_fade and _amb_fade.is_valid():
		_amb_fade.kill()
	_amb_fade = create_tween()
	_amb_fade.set_parallel(true)
	_amb_fade.tween_property(old, "volume_db", -60.0, fade)
	if _streams.has(loop_id):
		cur.stream = _streams[loop_id]
		cur.volume_db = -60.0
		cur.play()
		_amb_fade.tween_property(cur, "volume_db", db, fade)
	_amb_fade.chain().tween_callback(old.stop)


func music(track: String, fade: float = 1.6) -> void:
	if track == _track or _hushed:
		return
	_track = track
	var path := ""
	for ext in ["ogg", "mp3", "wav"]:
		if ResourceLoader.exists("res://assets/audio/%s.%s" % [track, ext]):
			path = "res://assets/audio/%s.%s" % [track, ext]
			break
	var old := _music[_active]
	_active = 1 - _active
	var cur := _music[_active]
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.set_parallel(true)
	_fade.tween_property(old, "volume_db", -60.0, fade)
	if path != "":
		var st = load(path)
		if st is AudioStreamOggVorbis or st is AudioStreamMP3:
			st.loop = true
		elif st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_end = int(st.get_length() * st.mix_rate)
		cur.stream = st
		cur.volume_db = -60.0
		cur.play()
		_fade.tween_property(cur, "volume_db", -4.0, fade)
	_fade.chain().tween_callback(old.stop)


func stop_music(fade: float = 1.0) -> void:
	music("", fade)


## Silence every sound for good and give the mixer a moment to let go of them. Wait for it before quitting
## (`await Sfx.hush()`): a sound still being played when the engine takes the game down is what it lists at
## exit as leaked objects and resources still in use. Nothing new may start meanwhile (the game goes on
## running for that moment), and the moment is real time, not frames: the mixer runs on its own clock, and
## two frames without a window pass before it has turned round once. It is kept by the real clock and not by
## a timer: a timer is served each frame's time step, so one made after a long frame (a hitch) is spent at its
## first tick, and with --fixed-fps every step is the same whatever the clock says. It still counts at least
## two frames, and it ends while the game is paused too (the tree's frames go on).
func hush() -> void:
	_hushed = true
	if _fade and _fade.is_valid():
		_fade.kill()
	if _amb_fade and _amb_fade.is_valid():
		_amb_fade.kill()
	var root := get_tree().root
	for p in root.find_children("*", "AudioStreamPlayer", true, false):
		(p as AudioStreamPlayer).stop()
	for p in root.find_children("*", "AudioStreamPlayer3D", true, false):
		(p as AudioStreamPlayer3D).stop()
	var began := Time.get_ticks_msec()
	var frames := 0
	while frames < 2 or Time.get_ticks_msec() - began < int(HUSH_S * 1000.0):
		await get_tree().process_frame
		frames += 1


func _process(delta: float) -> void:
	# the mix follows the game on its own clock (slow motion must not slow the filter down)
	var dt := minf(delta / maxf(Engine.time_scale, 0.05), 0.1)
	_muffle_now = move_toward(_muffle_now, clampf(muffle, 0.0, 1.0), dt * 2.5)
	_tension_now = move_toward(_tension_now, clampf(tension, 0.0, 1.0), dt * (1.2 if tension > _tension_now else 0.35))
	var open := 20500.0
	var shut := 650.0
	_lp_sfx.cutoff_hz = open * pow(shut / open, _muffle_now)
	# music: a little veiled while nothing is happening, fully open in a fight
	var calm_cut := 4200.0 * pow(open / 4200.0, _tension_now)
	_lp_music.cutoff_hz = minf(calm_cut, open * pow(shut / open, _muffle_now * 0.85))
