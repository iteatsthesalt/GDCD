#!/usr/bin/env python3
"""The six facets of a library effect (components, parameters, triggers, dependencies, cost, where it runs):
FxLib learns the three it could not yet say, the Effects Lab shows them, and the whole library can be written out."""
import sys

ROOT = "/home/claude/ashroot/"
FACETS = r'''## --- the facets of an effect -----------------------------------------------------------------------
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
		needs.append("%s %s" % [k if k != "systems" else "and", ", ".join(names)])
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


'''
EDITS = {
    "src/fx/FxLib.gd": [
        ("static func _tint(v, o: Dictionary, fallback: Color) -> Color:\n", FACETS + "static func _tint(v, o: Dictionary, fallback: Color) -> Color:\n"),
    ],
    "src/ui/FxLabPanel.gd": [
        ("\t_parts = UI.wrapped(\"\", 17, G.C_BONE, 430)\n\trv.add_child(_parts)\n",
         "\t_parts = UI.wrapped(\"\", 17, G.C_BONE, 430)\n\trv.add_child(_parts)\n"
         "\t_facets = UI.wrapped(\"\", 15, G.C_BONE, 430)\n\trv.add_child(_facets)\n"),
        ("\t\t_parts.text = \"\"\n\t\t_cost.text = \"\"\n", "\t\t_parts.text = \"\"\n\t\t_facets.text = \"\"\n\t\t_cost.text = \"\"\n"),
        ("\t_parts.text = FxLib.describe(picked)\n", "\t_parts.text = FxLib.describe(picked)\n\t_facets.text = FxLib.facet_lines(picked)\n"),
        ("var _parts: Label\n", "var _parts: Label\nvar _facets: Label\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:100]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
