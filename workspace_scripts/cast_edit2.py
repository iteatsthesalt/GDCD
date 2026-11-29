#!/usr/bin/env python3
"""Add the self-test for the owner's three further characters to core/GearRules.gd (run only when no Godot runs)."""
PATH = "/home/claude/ashroot/src/core/GearRules.gd"
src = open(PATH).read()

TEST = '''## Three more of the owner's own characters fight in the game: each is in the bestiary, comes with a pack
## somewhere, is the owner's model on the humanoid rig Meshy made for it, has every clip its moves call for,
## moves on those bones, can be hurt and can be ended.
static func cast(bot) -> void:
	var hero := _new_set(bot)
	var lines: Array = []
	var good := true
	for kind in ["drixelax", "barkhulk", "imp"]:
		await FxRules._clear(bot)
		var def: Dictionary = Enemy.TYPES.get(kind, {})
		var known := not def.is_empty() and Assets.has_char(String(def.get("model", ""))) \\
			and String(Assets.chars[String(def["model"])].get("by", "")) == "user"
		var pooled := false
		for biome in Dungeon.ENCOUNTERS:
			for pack in Dungeon.ENCOUNTERS[biome]:
				if (pack as Array).has(kind):
					pooled = true
		if not known:
			good = false
			lines.append("%s: not in the game" % kind)
			continue
		var e := FxRules._foe(bot, kind, Vector3(-3.5, 0, 0))
		await bot._frames(3)
		var clips_ok := true
		for c in ["idle", "walk", "hit", "death"]:
			if not e.model.has_clip(c):
				clips_ok = false
		for atk in e.def["attacks"]:
			if String(atk["anim"]) != "" and not e.model.has_clip(String(atk["anim"])):
				clips_ok = false
		var bones := e.model.skel.get_bone_count() if e.model.skel != null else 0
		var body_ok := not e.model.placeholder and bones >= 55 and _tris_of(e.model.meshes) >= 25000 \\
			and absf(e.model.height - float(def["h"])) < 0.05 and e.model.bone_index("LeftHandMiddle1") != -1
		var hand := e.model.bone_pos("RightHand") - e.global_position
		var first := String((e.def["attacks"][0] as Dictionary)["anim"])
		e.model.play_from(first, 0.9, 1.0, 0.0)
		await bot._wait(0.4)
		var moved := (e.model.bone_pos("RightHand") - e.global_position).distance_to(hand)
		e.model.play("idle")
		var hp0 := e.hp
		e.take_damage(10.0, hero)
		var hurt := hp0 - e.hp
		e.take_damage(99999.0, hero)
		await bot._ticks(3)
		var ended := not is_instance_valid(e) or not e.alive
		var ok := pooled and clips_ok and body_ok and moved > 0.06 * float(def["h"]) and hurt > 1.0 and ended
		good = good and ok
		lines.append("%s (%s): a pack brings it %s, the user's model on %d of Meshy's bones (%d triangles) %s, every clip it needs %s, its hand moves %.2f m in its first move, a blow of 10 takes %.1f, enough ends it %s"
			% [String(def["name"]), kind, pooled, bones, _tris_of(e.model.meshes) if is_instance_valid(e) else 0, body_ok, clips_ok, moved, hurt, ended])
	_ok(bot, "cast", good, " | ".join(lines))


'''
anchor = "static func all(bot) -> void:\n"
if src.count(anchor) != 1 or "static func cast(bot)" in src:
    raise SystemExit("GearRules.gd: anchor missing, or the test is already there")
src = src.replace(anchor, TEST + anchor)
old = '"demon": demon}'
if src.count(old) != 1:
    raise SystemExit("GearRules.gd: the list of tests was not found")
src = src.replace(old, '"demon": demon, "cast": cast}')
open(PATH, "w").write(src)
print("edited core/GearRules.gd: cast test added")
