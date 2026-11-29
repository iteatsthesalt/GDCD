class_name FxTest
extends RefCounted
## Self-tests for the effects pass, run by the test bot (godot -- --autotest --at-scene=<name>).
## Each prints one line beginning "FX TEST" with what it measured and "ok" or "FAILED".


## Everything a library effect names must exist: its sounds, textures and models.
static func references() -> Dictionary:
	var out := {"sounds": {}, "textures": {}, "props": {}, "after": {}, "cats": {}}
	var cats := {}
	for c in FxLib.CATS:
		cats[c[0]] = true
	var defs := FxLib.all()
	for id in defs:
		if not cats.has(String(defs[id]["cat"])):
			out["cats"][String(defs[id]["cat"])] = id
		for part in defs[id]["parts"]:
			match String(part["t"]):
				"sound":
					if not Sfx.has_sound(String(part["id"])):
						out["sounds"][String(part["id"])] = id
				"puff", "mark":
					var tex := String(part.get("tex", "p_dot"))
					var names: Array = [tex]
					if tex.ends_with("?"):
						names = []
						for i in 8:
							names.append(tex.trim_suffix("?") + str(i))
					for n in names:
						if not ResourceLoader.exists(FxParts.TEX_DIR + n + ".png"):
							out["textures"][n] = id
				"spikes":
					if not Assets.has_prop(String(part["prop"])):
						out["props"][String(part["prop"])] = id
				"after":
					if not FxLib.has(String(part["id"])):
						out["after"][String(part["id"])] = id
	return out


const SHOW := {
	"core": ["hit_stone", "hit_flesh", "hit_metal", "ground_slam", "fire_explosion", "ice_spikes", "lightning_strike", "holy_beam", "mana_burst",
		"death_crumble", "st_freeze", "summon", "break_wood", "rock_spikes", "root_spikes", "water_burst", "void_portal", "level_up"],
	"combat": ["hit_bone", "hit_ghost", "hit_goo", "hit_plant", "hit_crit", "parry", "block", "shield_break", "slash", "slash_heavy", "slash_spin",
		"charge_up", "finisher", "proj_explode", "death_ash", "death_bones", "death_splat", "death_boss"],
	"states": ["st_burn", "st_poison", "st_bleed", "st_chill", "st_shatter", "st_shock", "st_wet", "st_stun", "st_root", "st_curse", "st_shield",
		"st_enrage", "st_cleanse", "dodge_perfect", "blink_in", "spawn_in", "revive", "weapon_awaken"],
	"magic": ["fire_hit", "fire_pillar", "fire_nova", "fire_tornado", "lava_cracks", "ice_ring", "ice_nova", "chain_zap", "spark_nova", "splash",
		"quake", "cyclone", "implosion", "shadow_flame", "soul_drain", "tendrils", "radiant_burst", "time_stop"],
	"world": ["break_pot", "break_mushroom", "keg_fuse", "chest_open", "crater", "well_pulse", "amb_spores", "amb_fireflies", "amb_ash", "amb_rain",
		"amb_snow", "amb_fog", "apparition", "possess", "necro_rise", "loot_beam", "star_bought", "triumph"],
}


## Plays effects three at a time in front of the camera and photographs each set twice
## (just after it starts, and half a second in). For looking at, not for passing or failing.
static func gallery(bot, ids: Array) -> void:
	var main = bot.main
	var lab: RigLab = main.level
	lab.set_fx_mode(true)
	main.modal_root.visible = false
	main.hud.visible = false
	await bot._frames(6)
	var per := 3
	var sets := int(ceil(float(ids.size()) / per))
	var cols := [Color(0.2, 0.95, 0.85), Color(1.0, 0.55, 0.15), Color(0.75, 0.4, 1.0)]
	for si in sets:
		for i in per:
			var k := si * per + i
			if k >= ids.size():
				break
			var x := (float(i) - 1.0) * 4.3
			var id := String(ids[k])
			var tag := Label3D.new()
			tag.text = id
			tag.font_size = 34
			tag.pixel_size = 0.008
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.no_depth_test = true
			tag.modulate = Color(1, 1, 0.8)
			lab.fx.add_child(tag)
			tag.global_position = Vector3(x, 4.3, 0)
			tag.create_tween().tween_callback(tag.queue_free).set_delay(1.3)
			lab.play_fx(id, x, cols[i], true)
		await bot._frames(2)
		await bot.shot("fx%02d_a" % si)
		await bot._frames(4)
		await bot.shot("fx%02d_b" % si)
		await bot._frames(16)
	bot.say("FX TEST gallery: %d effects shown" % ids.size())


## One effect at a time from play distance, photographed three times as it runs.
static func closeups(bot, ids: Array) -> void:
	var main = bot.main
	var lab: RigLab = main.level
	lab.set_fx_mode(true)
	lab.anchor.position = Vector3(0, 0.9, 0)
	lab.cam.offset = Vector3(0, 0.9, 5.2)
	lab.cam.cam.fov = 56.0
	lab.cam.snap()
	main.modal_root.visible = false
	main.hud.visible = false
	await bot._frames(6)
	var n := 0
	for id in ids:
		var tag := Label3D.new()
		tag.text = String(id)
		tag.font_size = 30
		tag.pixel_size = 0.005
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.modulate = Color(1, 1, 0.8)
		lab.fx.add_child(tag)
		tag.global_position = Vector3(-2.2, 2.6, 0)
		tag.create_tween().tween_callback(tag.queue_free).set_delay(0.5)
		# hits are played at chest height, as they are in a fight
		var high: bool = String(id).begins_with("hit_") or String(id).begins_with("st_") or String(id) in ["parry", "block", "proj_hit", "arcane_hit", "muzzle"]
		FxLib.play(lab, String(id), Vector3(0, 1.1 if high else 0.0, 0), {"dir": Vector3(0.6, 0.3, 0.7).normalized(), "to": Vector3(2.4, 1.2, 0),
			"color": Color(0.2, 0.95, 0.85), "quiet": true})
		await bot._frames(1)
		await bot.shot("c%02d_%s_1" % [n, id])
		await bot._frames(2)
		await bot.shot("c%02d_%s_2" % [n, id])
		await bot._frames(4)
		await bot.shot("c%02d_%s_3" % [n, id])
		await bot._frames(12)
		n += 1
	bot.say("FX TEST closeups: %d effects shown" % ids.size())


## Plays every effect in the library once and checks that nothing is left behind afterwards.
static func census(bot) -> void:
	var main = bot.main
	var lvl: Level = main.level
	var hero = main.hero
	var refs := references()
	var bad_refs := 0
	for k in refs:
		bad_refs += (refs[k] as Dictionary).size()
		for name in refs[k]:
			bot.say("FX TEST   missing %s '%s' (used by %s)" % [k, name, refs[k][name]])
	var before := lvl.fx.get_child_count()
	var puffs_before := FxParts.puffs_alive
	var ids := FxLib.ids()
	var failed: Array = []
	var spot: Vector3 = hero.global_position + hero.facing * 5.0
	var n := 0
	for id in ids:
		var ok := FxLib.play(lvl, id, spot, {"dir": hero.facing, "to": spot + Vector3(3, 1, 0), "color": Color(0.3, 0.9, 0.8)})
		if not ok:
			failed.append(id)
		n += 1
		if n % 4 == 0:
			await bot.get_tree().process_frame
	var peak := lvl.fx.get_child_count() - before
	# the longest-lived piece is a ground mark (40 s); wait them all out
	var waited := 0.0
	while waited < 60.0 and lvl.fx.get_child_count() > before:
		await bot.get_tree().create_timer(1.0, true, false, false).timeout
		waited += 1.0
	var left := lvl.fx.get_child_count() - before
	var puffs_left := FxParts.puffs_alive - puffs_before
	if left > 0:
		for c in lvl.fx.get_children():
			bot.say("FX TEST   left behind: %s (%s)" % [c.name, c.get_class()])
	var ok_all := failed.is_empty() and left == 0 and puffs_left == 0 and bad_refs == 0 and FxLib.missing.is_empty()
	bot.say("FX TEST census: %d effects in %d groups played, %d refused, peak %d pieces alive, %d left after %.0f s, emitters still counted %d, missing references %d, unknown ids asked for %d -> %s" % [
		ids.size(), FxLib.CATS.size(), failed.size(), peak, left, waited, puffs_left, bad_refs, FxLib.missing.size(), "ok" if ok_all else "FAILED"])
