class_name FxLib
extends RefCounted
## The effects library. Every effect in the game has a name here and is written down as a list of
## parts (particles, light, ground mark, debris, shockwave, camera shake, screen effect, sound,
## controller rumble ...), so one name plays all of them together:
##
##     FxLib.play(level, "fire_explosion", pos)
##     FxLib.play(level, "hit_stone", pos, {"dir": away, "color": c, "scale": 1.5})
##
## The definitions live in src/fx/defs/. The Effects Lab (title screen) lists and plays them all.

const CATS := [["melee", "Melee combat"], ["ranged", "Ranged combat"], ["damage", "Damage and death"], ["fire", "Fire"], ["ice", "Ice"],
	["lightning", "Lightning"], ["water", "Water"], ["earth", "Earth"], ["wind", "Wind"], ["dark", "Dark"], ["light", "Light"],
	["arcane", "Arcane"], ["state", "Character states"], ["move", "Movement"], ["change", "Transformation"], ["break", "Destruction"],
	["world", "World and weather"], ["horror", "Supernatural"], ["screen", "Camera and screen"], ["reward", "Rewards"]]
const FAR := 55.0                # beyond this from the camera only the sound of an effect is played
const FEEL := 24.0               # shake, rumble and screen effects fade out over this distance from the hero

static var played: Dictionary = {}      # id -> times played (self-test, Effects Lab)
static var missing: Dictionary = {}     # ids asked for that do not exist
static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		for part in [FxCombat.defs(), FxMagic.defs(), FxWorld.defs()]:
			for id in part:
				_all[id] = part[id]
	return _all


static func has(id: String) -> bool:
	return all().has(id)


static func ids(cat: String = "") -> Array:
	var out: Array = []
	var defs := all()
	for id in defs:
		if cat == "" or String(defs[id]["cat"]) == cat:
			out.append(id)
	return out


## Rough weight of an effect: particles count one each, lights, marks and meshes a fixed price.
static func cost(id: String) -> int:
	if not has(id):
		return 0
	var total := 0
	for part in all()[id]["parts"]:
		match String(part["t"]):
			"puff": total += int(part.get("n", 12)) * (2 if float(part.get("dur", 0.0)) > 0.0 else 1)
			"debris": total += int(part.get("n", 8)) * 2
			"flash": total += 15
			"shock": total += 12
			"shell": total += 8
			"pillar": total += 10
			"mark": total += 6
			"bolt": total += 20
			"beam": total += 10
			"spikes": total += int(part.get("n", 1)) * 40
			"slash": total += 6
			"after": total += cost(String(part["id"]))
	return total


## The parts of an effect in words (for the Effects Lab and the reference document).
static func describe(id: String) -> String:
	if not has(id):
		return ""
	var bits: Array = []
	for part in all()[id]["parts"]:
		match String(part["t"]):
			"puff":
				var n := String(part.get("tex", "p_dot")).trim_prefix("p_").trim_suffix("?")
				bits.append("%d %s%s" % [int(part.get("n", 12)), n, " (%.1fs)" % float(part["dur"]) if part.has("dur") else ""])
			"debris": bits.append("%d %s chunks" % [int(part.get("n", 8)), String(part.get("kind", "rock"))])
			"flash": bits.append("light")
			"ring": bits.append("ring %.1fm" % float(part.get("r", 1.0)))
			"shock": bits.append("air shock %.1fm" % float(part.get("r", 1.0)))
			"shell": bits.append("shell %.1fm" % float(part.get("r", 1.0)))
			"pillar": bits.append("pillar %.0fm" % float(part.get("h", 1.0)))
			"mark": bits.append("%s%s" % ["glowing " if float(part.get("glow", 0.0)) > 0.0 else "", String(part.get("tex", "")).trim_prefix("d_").replace("_", " ")])
			"spikes": bits.append("%d %s" % [int(part.get("n", 1)), String(part.get("prop", "")).trim_prefix("fx_").replace("_", " ")])
			"bolt": bits.append("bolt")
			"beam": bits.append("beam")
			"slash": bits.append("arc %d°" % int(part.get("arc", 120)))
			"text": bits.append("text")
			"shake": bits.append("shake %.2f" % float(part.get("k", 0.0)))
			"stop": bits.append("hit-stop")
			"slow": bits.append("slow motion")
			"post": bits.append("screen %s" % String(part.get("what", "")))
			"sound": bits.append("sound %s" % String(part.get("id", "")))
			"rumble": bits.append("rumble")
			"after": bits.append("then %s" % String(part.get("id", "")))
	return ", ".join(bits)


## --- the facets of an effect -----------------------------------------------------------------------
## An effect in this library is described six ways: what it is made of (describe), what it listens
## to when played (params), where the game plays it (its "use" text), what it needs (deps), what it
## costs (cost) and where it will draw (renderers). The Effects Lab shows all six.

const SPATIAL := ["puff", "flash", "ring", "shock", "shell", "pillar", "mark", "debris", "spikes", "bolt", "beam", "slash"]
const PARAM_ORDER := ["color", "scale", "dir", "to", "height", "tilt", "reverse", "screen_dir", "quiet"]
const PARAM_HELP := {
	"color": "tints the parts drawn in the caller's colour",
	"scale": "sizes everything it puts in the world",
	"dir": "the way it faces or flies",
	"to": "where its far end lands",
	"height": "how high off the ground the arc is drawn",
	"tilt": "leans the arc",
	"reverse": "swings the arc the other way",
	"screen_dir": "which side of the screen the hurt rim favours",
	"quiet": "leaves out its sound, shake, hit-stop, slow motion, screen effects and rumble",
}
const PARAM_WORDS := {"color": "colour", "scale": "size", "dir": "direction", "to": "target point", "height": "height", "tilt": "tilt",
	"reverse": "reverse", "screen_dir": "screen side", "quiet": "quiet"}
const DEP_ORDER := ["sprites", "marks", "sounds", "models", "effects", "systems"]
const ENGINE := "Godot 4.7 (Forward+)"


## The options an effect listens to when it is played, in a fixed order (PARAM_HELP says what each does).
static func params(id: String) -> Array:
	var got := {}
	_params_into(id, got, 0)
	var out: Array = []
	for k in PARAM_ORDER:
		if got.has(k):
			out.append(k)
	return out


static func _params_into(id: String, got: Dictionary, depth: int) -> void:
	if not has(id) or depth > 4:
		return
	for part in all()[id]["parts"]:
		var t := String(part["t"])
		if part.get("color", null) is String or part.get("color2", null) is String:
			got["color"] = true
		if SPATIAL.has(t):
			got["scale"] = true
		if part.get("end", false):
			got["to"] = true
		match t:
			"puff", "mark":
				if part.get("aim", false):
					got["dir"] = true
			"debris":
				got["dir"] = true
			"bolt":
				if not part.has("local_arc"):
					got["to"] = true
			"beam":
				got["to"] = true
				got["dir"] = true
			"slash":
				for k in ["dir", "height", "tilt", "reverse"]:
					got[k] = true
			"shake", "stop", "slow", "sound", "rumble":
				got["quiet"] = true
			"post":
				got["quiet"] = true
				if String(part.get("what", "")) == "hurt":
					got["screen_dir"] = true
			"after":
				_params_into(String(part["id"]), got, depth + 1)


## What an effect needs in order to exist: particle sprites, ground-mark textures, sounds, models,
## the effects it chains to, and which of the game's systems it leans on.
static func deps(id: String) -> Dictionary:
	var d := {}
	for k in DEP_ORDER:
		d[k] = []
	if not has(id):
		return d
	for part in all()[id]["parts"]:
		match String(part["t"]):
			"puff":
				var tex := String(part.get("tex", "p_dot"))
				_need(d, "sprites", tex.trim_suffix("?") + "0-7" if tex.ends_with("?") else tex)
			"mark":
				_need(d, "marks", String(part.get("tex", "")))
				_need(d, "systems", "decals")
			"sound": _need(d, "sounds", String(part.get("id", "")))
			"spikes": _need(d, "models", String(part.get("prop", "")))
			"after": _need(d, "effects", String(part.get("id", "")))
			"debris": _need(d, "systems", "debris chunks")
			"flash": _need(d, "systems", "a light")
			"shock": _need(d, "systems", "screen distortion")
			"ring", "shell", "pillar", "bolt", "beam", "slash": _need(d, "systems", "meshes built in code")
			"text": _need(d, "systems", "floating text")
			"shake": _need(d, "systems", "the camera rig")
			"stop", "slow": _need(d, "systems", "the game clock")
			"post": _need(d, "systems", "the screen-effect layer")
			"rumble": _need(d, "systems", "a gamepad")
	return d


static func _need(d: Dictionary, k: String, v: String) -> void:
	if v != "" and not (d[k] as Array).has(v):
		(d[k] as Array).append(v)


## Does it (or anything it chains to) leave a mark on the ground? Marks are decals.
static func has_mark(id: String, depth: int = 0) -> bool:
	if not has(id) or depth > 4:
		return false
	for part in all()[id]["parts"]:
		if String(part["t"]) == "mark":
			return true
		if String(part["t"]) == "after" and has_mark(String(part["id"]), depth + 1):
			return true
	return false


## Where it will draw. The game is built for and was only ever run on Forward+; what is said of the
## other two renderers comes from what each of them supports, not from running them.
static func renderers(id: String) -> Dictionary:
	var marks := has_mark(id)
	return {
		"forward_plus": "all of it (the renderer the game runs on)",
		"mobile": "all of it on paper; not run",
		"compatibility": ("without its ground mark (that renderer has no decals); not run" if marks else "all of it on paper; not run"),
	}


## The three facets the Lab had no words for yet, as three short lines.
static func facet_lines(id: String) -> String:
	if not has(id):
		return ""
	var takes: Array = []
	for k in params(id):
		takes.append(String(PARAM_WORDS[k]))
	var d := deps(id)
	var needs: Array = []
	for k in DEP_ORDER:
		var list: Array = d[k]
		if list.is_empty():
			continue
		var names: Array = []
		for v in list:
			names.append(String(v).trim_prefix("p_").trim_prefix("d_").trim_prefix("fx_").replace("_", " ") if k != "effects" and k != "sounds" else String(v))
		needs.append("%s %s" % [k if k != "systems" else ("and" if not needs.is_empty() else "only"), ", ".join(names)])
	return "Takes: %s\nNeeds: %s\nDraws in: Forward+%s" % [", ".join(takes) if not takes.is_empty() else "nothing (it always plays the same)",
		"; ".join(needs) if not needs.is_empty() else "nothing outside itself",
		" · Mobile (not run) · Compatibility loses the ground mark (not run)" if has_mark(id) else " · Mobile and Compatibility on paper (not run)"]


## A value from an effect definition as plain data (colours as hex, vectors as lists).
static func plain(v):
	if v is Color:
		return "#" + (v as Color).to_html(true)
	if v is Vector3:
		return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]
	if v is Vector2:
		return [snappedf(v.x, 0.001), snappedf(v.y, 0.001)]
	if v is float:
		return snappedf(v, 0.0001)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(plain(x))
		return out
	if v is Dictionary:
		var o := {}
		for k in v:
			o[String(k)] = plain(v[k])
		return o
	return v


## The whole library as plain data: every effect with its six facets, and every status.
static func library() -> Dictionary:
	var groups: Array = []
	for c in CATS:
		groups.append({"id": String(c[0]), "name": String(c[1]), "effects": ids(String(c[0])).size()})
	var effects: Array = []
	for c in CATS:
		for id in ids(String(c[0])):
			var e: Dictionary = all()[id]
			var help := {}
			for k in params(id):
				help[k] = String(PARAM_HELP[k])
			effects.append({"id": id, "group": String(e["cat"]), "name": String(e["name"]), "trigger": String(e["use"]),
				"components": plain(e["parts"]), "components_in_words": describe(id), "parameters": help, "dependencies": deps(id),
				"cost": cost(id), "renderers": renderers(id), "engine": ENGINE})
	var statuses: Array = []
	for sid in Status.DEFS:
		var s: Dictionary = Status.DEFS[sid]
		statuses.append({"id": String(sid), "name": String(s["name"]), "kind": String(s["kind"]), "harmful": bool(s.get("bad", false)),
			"hard_control": bool(s.get("hard", false)), "stacks": int(s.get("stack", 1)), "colour": plain(s["color"]), "effect": String(s.get("fx", "")),
			"rig_effect": String(s.get("rig", "")), "does": String(s.get("says", ""))})
	return {"about": "ASHROOT effects library. Each effect: components, parameters, trigger, dependencies, cost, renderers. Written by the game itself (see README).",
		"engine": ENGINE, "part_types": SPATIAL + ["text", "shake", "stop", "slow", "post", "sound", "rumble", "after"],
		"parameter_help": PARAM_HELP, "groups": groups, "effects": effects, "statuses": statuses}


static func _tint(v, o: Dictionary, fallback: Color) -> Color:
	if v is Color:
		return v
	if v is String:
		var base: Color = o["color"] if o.has("color") and o["color"] is Color else fallback
		match String(v):
			"$hot": return base.lightened(0.45)
			"$dim": return base.darkened(0.45)
		return base
	return fallback


## Plays a library effect. `where` is the Level (or any node to put the pieces under).
## Options: dir (Vector3), to (Vector3), color (Color for "$" parts), scale (float), height (float),
## reverse (bool, sword arcs), quiet (bool: no sound, shake or screen effects).
static func play(where: Node, id: String, pos: Vector3, o: Dictionary = {}) -> bool:
	var defs := all()
	if not defs.has(id):
		missing[id] = true
		return false
	if where == null or not is_instance_valid(where):
		return false
	var lvl: Level = where as Level
	var parent: Node = lvl.fx if lvl != null else where
	if parent == null or not parent.is_inside_tree():
		return false
	played[id] = int(played.get(id, 0)) + 1
	var cam := parent.get_viewport().get_camera_3d()
	var far := cam != null and cam.global_position.distance_to(pos) > FAR
	for part in defs[id]["parts"]:
		var d := float(part.get("delay", 0.0))
		if d > 0.0:
			var tw := parent.create_tween()
			tw.tween_interval(d)
			tw.tween_callback(func(): FxLib._run(where, part, pos, o, far))
		else:
			_run(where, part, pos, o, far)
	return true


static func _feel(pos: Vector3) -> float:
	if G.player == null or not is_instance_valid(G.player):
		return 1.0
	return clampf(1.0 - G.player.global_position.distance_to(pos) / FEEL, 0.0, 1.0)


static func _run(where: Node, part: Dictionary, pos: Vector3, o: Dictionary, far: bool) -> void:
	if where == null or not is_instance_valid(where):
		return
	var lvl: Level = where as Level
	var parent: Node = lvl.fx if lvl != null else where
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	# gore can be turned off: "blood" parts are dropped, "noblood" parts stand in for them
	var gore: bool = bool(Save.settings.get("blood", true))
	if (part.get("blood", false) and not gore) or (part.get("noblood", false) and gore):
		return
	if part.has("chance") and String(part["t"]) != "mark" and randf() > float(part["chance"]):
		return
	var sc := float(o.get("scale", 1.0))
	var at: Vector3 = pos
	if part.get("end", false) and o.has("to"):
		at = o["to"]
	if part.has("at"):
		at += (part["at"] as Vector3) * sc
	var c := _tint(part.get("color", null), o, Color(1, 1, 1))
	var quiet: bool = o.get("quiet", false)
	match String(part["t"]):
		"puff":
			if far:
				return
			var s: Dictionary = part.duplicate()
			s["color"] = c
			if part.has("color2"):
				s["color2"] = _tint(part["color2"], o, c)
			s.erase("at")
			if part.get("aim", false) and o.has("dir"):
				s["dir"] = o["dir"]
			if String(s.get("tex", "")).ends_with("?"):
				s["tex"] = String(s["tex"]).trim_suffix("?") + str(randi() % 8)
			if sc != 1.0:
				for k in ["speed", "size"]:
					if s.has(k) and s[k] is Array:
						s[k] = [float(s[k][0]) * sc, float(s[k][1]) * sc]
				for k in ["radius", "inner", "pull", "swirl"]:
					if s.has(k):
						s[k] = float(s[k]) * sc
				s["n"] = float(s.get("n", 12)) * clampf(sc, 0.6, 2.5)
			FxParts.puff(parent, at, s)
		"flash":
			if not far:
				FxParts.flash(parent, at + Vector3(0, 0.5, 0), c, float(part.get("e", 4.0)), float(part.get("r", 6.0)) * sc, float(part.get("time", 0.25)))
		"ring":
			if not far:
				Fx.ring(parent, at, float(part.get("r", 2.0)) * sc, c, float(part.get("time", 0.35)))
		"shock":
			if not far and PostFx.enabled():
				FxParts.shock(parent, at, float(part.get("r", 3.0)) * sc, float(part.get("time", 0.4)), float(part.get("k", 0.05)))
		"shell":
			if not far:
				FxParts.shell(parent, at, float(part.get("r0", 0.2)) * sc, float(part.get("r", 2.0)) * sc, c, float(part.get("time", 0.4)),
					float(part.get("cells", 0.0)), float(part.get("energy", 2.5)))
		"pillar":
			if not far:
				FxParts.pillar(parent, at, float(part.get("r", 0.6)) * sc, float(part.get("h", 5.0)) * sc, c, float(part.get("time", 0.8)), float(part.get("energy", 3.0)))
		"mark":
			if far or (part.has("chance") and randf() > float(part["chance"])):
				return
			if part.get("blood", false) and not bool(Save.settings.get("blood", true)):
				return
			if lvl != null and lvl.is_pit(at):
				return
			# a mark that is "aimed" lies along the way given (a footprint points where the foot went)
			var turn := -1.0
			if part.get("aim", false) and o.has("dir"):
				turn = atan2((o["dir"] as Vector3).x, (o["dir"] as Vector3).z) + PI
			var decal := FxParts.mark(parent, at, String(part["tex"]), float(part.get("size", 1.0)) * sc, c, float(part.get("life", 12.0)),
				float(part.get("glow", 0.0)), turn, float(part.get("spin", 0.0)))
			if decal != null and part.has("long"):
				decal.size.z *= float(part["long"])
			if decal != null and part.has("deep"):
				decal.size.y = float(part["deep"])     # a thin mark stays off the feet that made it
		"debris":
			if far:
				return
			var ds: Dictionary = part.duplicate()
			ds["color"] = c
			if o.has("dir"):
				ds["dir"] = (o["dir"] as Vector3) * 3.0
			if sc != 1.0:
				ds["n"] = float(ds.get("n", 8)) * clampf(sc, 0.6, 2.0)
			var db := FxDebris.new()
			db.setup(at, ds)
			parent.add_child(db)
		"spikes":
			if far:
				return
			var count := int(part.get("n", 1))
			var spread := float(part.get("spread", 0.0)) * sc
			for i in count:
				var off := Vector3.ZERO
				if spread > 0.0 and count > 1:
					var ang := TAU * i / count + randf() * 0.6
					off = Vector3(cos(ang), 0, sin(ang)) * spread * randf_range(0.5, 1.0)
				FxParts.spikes(parent, at + off, String(part["prop"]), float(part.get("h", 1.8)) * sc * randf_range(0.85, 1.15), float(part.get("stay", 0.9)))
		"bolt":
			if far:
				return
			var bolt := FxBolt.new()
			bolt.color = c
			bolt.width = float(part.get("width", 0.14)) * maxf(sc, 0.5)
			bolt.life = float(part.get("life", 0.22))
			bolt.forks = int(part.get("forks", 2))
			bolt.jag = float(part.get("jag", 0.2))
			if part.has("local_arc"):
				# a short arc somewhere on or near the body
				var reach := float(part["local_arc"]) * sc
				bolt.a = at + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 1.6), randf_range(-0.3, 0.3)) * minf(reach, 1.0)
				bolt.b = at + Vector3(randf_range(-1, 1), randf_range(0.0, 1.2), randf_range(-1, 1)).normalized() * reach * randf_range(0.5, 1.0) + Vector3(0, 0.6, 0)
			elif o.has("to"):
				bolt.a = at
				bolt.b = (o["to"] as Vector3) + ((part["at"] as Vector3) if part.has("at") else Vector3.ZERO)
			else:
				bolt.a = at + Vector3(randf_range(-1.5, 1.5), 9.0, randf_range(-1.5, 1.5))
				bolt.b = at
			parent.add_child(bolt)
		"beam":
			if far:
				return
			var beam := FxBeam.new()
			beam.color = c
			beam.width = float(part.get("width", 0.35)) * sc
			beam.life = float(part.get("life", 0.5))
			beam.a = at
			if o.has("to"):
				beam.b = o["to"]
			else:
				var bd: Vector3 = o.get("dir", Vector3(0, 0, 1))
				beam.b = at + bd * 8.0
			parent.add_child(beam)
		"slash":
			if far:
				return
			var fwd: Vector3 = G.flat(o.get("dir", Vector3(0, 0, 1)))
			if fwd.length_squared() < 0.0001:
				fwd = Vector3(0, 0, 1)
			fwd = fwd.normalized()
			var up := Vector3.UP.rotated(fwd, float(part.get("tilt", 0.0)) + float(o.get("tilt", 0.0)))
			var right := up.cross(fwd).normalized()
			var xf := Transform3D(Basis(right, up, fwd), at + Vector3(0, float(o.get("height", 1.1)), 0))
			FxParts.slash(parent, xf, float(part.get("r", 2.4)) * sc, float(part.get("arc", 120.0)), c, float(part.get("time", 0.18)), o.get("reverse", false))
		"text":
			if not far:
				Fx.text(parent, at, String(part["msg"]), c, int(part.get("size", 44)))
		"shake":
			if not quiet and lvl != null and lvl.cam != null:
				var k := float(part.get("k", 0.3)) * _feel(pos)
				if k > 0.02:
					lvl.cam.shake(k)
		"stop":
			if not quiet and _feel(pos) > 0.3:
				G.hitstop(float(part.get("time", 0.06)))
		"slow":
			if not quiet and _feel(pos) > 0.3:
				G.slowmo(float(part.get("scale", 0.3)), float(part.get("time", 0.5)))
		"post":
			if quiet or G.main == null or G.main.get("post") == null:
				return
			var fk := _feel(pos)
			if fk <= 0.05:
				return
			var what := String(part.get("what", "chroma"))
			if what == "flash":
				G.main.post.flash(c, float(part.get("k", 0.4)) * fk, float(part.get("time", 0.18)))
			elif what == "hurt":
				G.main.post.hurt(float(part.get("k", 0.6)) * fk, o.get("screen_dir", Vector2.ZERO), float(part.get("time", 0.7)))
			else:
				G.main.post.pulse(what, float(part.get("k", 0.5)) * fk, float(part.get("time", 0.3)))
		"sound":
			if not quiet:
				var v := float(part.get("var", 0.0))
				Sfx.play_at(String(part["id"]), at, float(part.get("db", -4.0)), float(part.get("pitch", 1.0)) * randf_range(1.0 - v, 1.0 + v))
		"rumble":
			if quiet or not bool(Save.settings.get("rumble", true)) or G.main == null or not G.main.pad_active:
				return
			var rk := _feel(pos)
			if rk > 0.1:
				Input.start_joy_vibration(G.main.pad_id, float(part.get("weak", 0.3)) * rk, float(part.get("strong", 0.3)) * rk, float(part.get("time", 0.2)))
		"after":
			play(where, String(part["id"]), pos, o)


## A lasting emitter built from the first particle part of an effect (weather, auras): the caller owns it.
static func emitter(id: String, o: Dictionary = {}) -> CPUParticles3D:
	if not has(id):
		missing[id] = true
		return null
	for part in all()[id]["parts"]:
		if String(part["t"]) != "puff":
			continue
		var s: Dictionary = part.duplicate()
		s["color"] = _tint(part.get("color", null), o, Color(1, 1, 1))
		if part.has("color2"):
			s["color2"] = _tint(part["color2"], o, s["color"])
		if o.has("color") and o["color"] is Color:
			s["color"] = o["color"]              # a standing emitter may be recoloured outright
			s.erase("color2")
		if String(s.get("tex", "")).ends_with("?"):
			s["tex"] = String(s["tex"]).trim_suffix("?") + str(randi() % 8)
		for k in o:
			if k != "color":
				s[k] = o[k]
		return FxParts.emitter(s)
	return null
