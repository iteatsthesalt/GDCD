#!/usr/bin/env python3
"""The photo scene stages itself along the long side of the room, with the hero far enough from the wall behind
for the camera to sit at its full distance (the first room of that floor is 12 m deep: every still was taken
with the camera squeezed against the hero)."""
import re
import sys

PATH = "/home/claude/ashroot/src/core/FxShots.gd"
src = open(PATH, encoding="utf-8").read()
HELPERS = '''
static var _long_x := false       # the room the stills are taken in is longer east-west than north-south
static var _half := 8.0           # half its length along that side, in metres


## Offsets in this file are written as if the hero stood at +z looking toward -z. The room decides
## which way that really is: its long side, so that the camera has room behind the hero.
static func _setup_stage(bot) -> void:
	var d: Dungeon = bot.main.level
	var rect: Rect2i = d.rooms[d.start_room]["rect"]
	_long_x = rect.size.x > rect.size.y
	_half = maxf(rect.size.x, rect.size.y) * 2.0
	bot.say("   stage: room %d x %d m, staged along %s" % [rect.size.x * 4, rect.size.y * 4, "x" if _long_x else "z"])


static func _o(off: Vector3) -> Vector3:
	return Vector3(off.z, off.y, -off.x) if _long_x else off


static func _p(bot, off: Vector3) -> Vector3:
	var o := off
	o.z = minf(o.z, _half - 5.6)        # the camera sits 4 m behind: keep that much clear of the wall
	return FxRules._at(bot, _o(o))


static func _f(bot, type_id: String, off: Vector3, opts: Dictionary = {}, live: bool = false) -> Enemy:
	return FxRules._foe(bot, type_id, _o(off), opts, live)

'''
anchor = "\n\nstatic func _face(bot, at: Vector3, toward: Vector3) -> void:\n"
if src.count(anchor) != 1:
    sys.exit("anchor for the helpers matches %d times" % src.count(anchor))
n_at = src.count("FxRules._at(bot, ")
n_foe = src.count("FxRules._foe(bot, ")
body = src.replace("FxRules._at(bot, ", "_p(bot, ").replace("FxRules._foe(bot, ", "_f(bot, ")
n_face = body.count(".face(Vector3(0, 0, 1), true)")
body = body.replace(".face(Vector3(0, 0, 1), true)", ".face(_o(Vector3(0, 0, 1)), true)")
n_dir = body.count("_lock_dir = Vector3(0, 0, 1)")
body = body.replace("_lock_dir = Vector3(0, 0, 1)", "_lock_dir = _o(Vector3(0, 0, 1))")
shoot_old = "s._shoot(Vector3(0.05 * (n - 1.5), 0, 1), p, 0.0)"
if body.count(shoot_old) != 1:
    sys.exit("shoot line matches %d times" % body.count(shoot_old))
body = body.replace(shoot_old, "s._shoot(_o(Vector3(0.05 * (n - 1.5), 0, 1)), p, 0.0)")
anchor2 = body.index(anchor)
body = body[:anchor2] + "\n" + HELPERS.rstrip("\n") + body[anchor2:]
run_old = "\tbot.god = true\n\tawait FxRules._clear(bot)\n"
if body.count(run_old) != 1:
    sys.exit("run() anchor matches %d times" % body.count(run_old))
body = body.replace(run_old, "\tbot.god = true\n\t_setup_stage(bot)\n\tawait FxRules._clear(bot)\n")
left = re.findall(r"Vector3\(0, 0, 1\)", body.replace("_o(Vector3(0, 0, 1))", ""))
open(PATH, "w", encoding="utf-8").write(body)
print("positions %d, foes %d, facings %d, lock dirs %d; plain +z vectors left: %d" % (n_at, n_foe, n_face, n_dir, len(left)))
