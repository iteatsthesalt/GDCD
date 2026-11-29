class_name FxCombat
extends RefCounted
## Library effects for fighting: blows by what they land on, sword arcs, slams, shots, the ways
## things die, what a status looks like when it takes hold, and how bodies move.


static func defs() -> Dictionary:
	var d := {}
	var white := Color(1, 1, 1)
	var pale := Color(1.0, 0.95, 0.8)

	# ---- melee: what a blow looks like depends on what it lands on -------------------------------
	d["hit_flesh"] = FxK.fx("melee", "Hit: flesh", "a blow lands on something that bleeds (goblins, cultists, bats, the Taken, the Red Hierophant)", [
		FxK.pop(Color(1.0, 0.75, 0.7), 0.6), FxK.w(FxK.smoke(Color(0.45, 0.02, 0.03, 0.5), 3, 0.45, 0.4, 1.2, -0.4), {"blood": true}),
		FxK.w(FxK.drops(Color(0.8, 0.05, 0.05, 1.0), 12, 5.5, 0.12), {"blood": true}),
		FxK.w(FxK.motes(Color(1.0, 0.22, 0.18), 6, 4.5, 0.14, 0.25), {"blood": true}),
		FxK.w(FxK.motes(pale, 8, 4.0, 0.16, 0.25), {"noblood": true}),
		FxK.w(FxK.mark("d_blood", 0.9, Color(1, 1, 1), 16.0), {"blood": true, "chance": 0.45}),
		FxK.sound("hit_flesh", -5.0, 0.12)])
	d["hit_bone"] = FxK.fx("melee", "Hit: bone", "a blow lands on a skeleton or a skull, or a piece of the Unwritten's graftshell takes a blow for it", [
		FxK.pop(pale, 0.7), FxK.chips(FxK.BONE, 8, 5.0, 0.11), FxK.w(FxK.smoke(Color(0.8, 0.76, 0.66, 0.4), 3, 0.4, 0.45, 1.0, 0.2), {}),
		FxK.motes(pale, 5, 3.5, 0.08, 0.2), FxK.sound("hit_bone", -5.0, 0.12)])
	d["hit_stone"] = FxK.fx("melee", "Hit: stone", "a blow lands on a golem", [
		FxK.pop(FxK.HOT, 0.8), FxK.sparks(FxK.HOT, 12, 7.5, 0.4), FxK.chips("$dim", 6, 5.0, 0.12), FxK.w(FxK.smoke(FxK.DUST, 3, 0.4, 0.5, 1.0, 0.2), {}),
		FxK.flash(FxK.HOT, 1.4, 3.0, 0.1), FxK.sound("hit_stone", -5.0, 0.1)])
	d["hit_metal"] = FxK.fx("melee", "Hit: armour", "a blow lands on plate: the Pit Warden, the two champions, or a piece of the Knight's or the Nightfox's armour taking a blow for its wearer", [
		FxK.pop(white, 0.9), FxK.sparks(FxK.HOT, 18, 9.0, 0.5), FxK.sparks(white, 6, 5.0, 0.25), FxK.flash(FxK.HOT, 2.2, 3.5, 0.1),
		FxK.sound("hit_metal", -5.0, 0.1)])
	d["hit_ghost"] = FxK.fx("melee", "Hit: spirit", "a blow passes through a ghost", [
		FxK.pop(FxK.ICE, 0.8, 0.16), FxK.wisps(FxK.ICE, 5, 0.5, 0.7), FxK.motes(FxK.FROST, 8, 3.0, 0.12, 0.45, 0.5), FxK.sound("hit_ghost", -6.0, 0.12)])
	d["hit_goo"] = FxK.fx("melee", "Hit: slime", "a blow sinks into a slime", [
		FxK.pop(Color(0.5, 1.0, 0.6), 0.6), FxK.drops(Color(0.35, 0.85, 0.5, 0.9), 12, 5.0, 0.1), FxK.bubbles(Color(0.5, 1.0, 0.6), 4, 0.12, 0.6),
		FxK.w(FxK.mark("d_blood", 0.8, Color(0.3, 0.9, 0.45), 10.0), {"chance": 0.5}), FxK.sound("hit_goo", -5.0, 0.12)])
	d["hit_plant"] = FxK.fx("melee", "Hit: fungus", "a blow lands on a spore pod, a Mycelial Beastfolk or the Ascended", [
		FxK.pop("$", 0.6), FxK.spores("$", 10, 0.2, 0.9, 0.3), FxK.leaves(Color(0.5, 0.6, 0.45), 5, 0.12, 3.0), FxK.sound("hit_goo", -7.0, 0.12, 1.25)])
	d["hit_chitin"] = FxK.fx("melee", "Hit: shell", "a blow lands on a Dragon Crab", [
		FxK.pop(pale, 0.7), FxK.chips(Color(0.5, 0.3, 0.25), 6, 4.5, 0.1), FxK.sparks(pale, 6, 5.0, 0.3), FxK.sound("hit_bone", -5.0, 0.1, 0.8)])
	d["hit_crit"] = FxK.fx("melee", "Critical hit", "added to any blow that crits", [
		{"t": "puff", "tex": "p_flare", "n": 1, "life": 0.22, "speed": [0.0, 0.0], "size": [1.6, 1.8], "color": FxK.HOT, "grav": 0.0, "curve": "puff", "energy": 3.5},
		FxK.sparks(FxK.HOT, 14, 10.0, 0.55), FxK.flash(FxK.HOT, 3.0, 5.0, 0.14), FxK.post("chroma", 0.7, 0.22), FxK.shake(0.22),
		FxK.rumble(0.2, 0.5, 0.12), FxK.sound("crit", -4.0, 0.06)])
	d["hit_heavy"] = FxK.fx("melee", "Heavy blow", "added to a heavy attack that connects", [
		FxK.ring("$hot", 1.6, 0.22), FxK.dust(5, 0.5, 6.0, 0.3), FxK.w(FxK.debris("rock", FxK.STONE, 4, 3.0, 4.0, 0.14), {}), FxK.shake(0.18),
		FxK.rumble(0.3, 0.6, 0.15)])
	d["slash"] = FxK.fx("melee", "Sword arc", "every swing of a blade (the hero's colour, or ember gold with the Emberbrand)", [
		FxK.slash("$", 2.5, 125.0, 0.16)])
	d["slash_heavy"] = FxK.fx("melee", "Heavy arc", "a heavy swing", [
		FxK.slash("$", 3.2, 175.0, 0.22), FxK.w(FxK.slash("$hot", 2.6, 150.0, 0.2), {"delay": 0.04})])
	d["slash_spin"] = FxK.fx("melee", "Spinning arc", "a full-circle swing: the Nightfox's pounce landing", [
		FxK.slash("$", 3.0, 359.0, 0.3), FxK.ring("$", 3.0, 0.3)])
	d["slash_enemy"] = FxK.fx("melee", "Enemy swing", "an enemy's arc attack as it lands", [
		FxK.slash("$", 2.2, 110.0, 0.16)])
	d["parry"] = FxK.fx("melee", "Blades clash", "your swing meets an enemy in the middle of its own wind-up", [
		FxK.sparks(white, 20, 10.0, 0.5), FxK.sparks(FxK.HOT, 10, 6.0, 0.35), FxK.flash(white, 3.0, 4.5, 0.1), FxK.ring(white, 1.0, 0.15),
		FxK.shake(0.15), FxK.sound("parry", -4.0, 0.08)])
	d["block"] = FxK.fx("melee", "Ward struck", "a blow soaked by a ward: yours from an Ember Well, or a Warded foe's", [
		FxK.shell("$", 1.25, 0.25, 1.05, 1.0), FxK.sparks("$hot", 8, 5.0, 0.3), FxK.sound("shield_hit", -5.0, 0.1)])
	d["shield_break"] = FxK.fx("melee", "Ward broken", "a barrier or shield gives way", [
		FxK.shell("$", 2.4, 0.35, 1.0, 1.0), FxK.shards("$hot", 16, 7.0, 0.26), FxK.flash("$", 3.0, 6.0, 0.2), FxK.ring("$", 2.6, 0.3),
		FxK.shake(0.2), FxK.sound("shield_break", -3.0, 0.06)])
	d["poise_break"] = FxK.fx("melee", "Guard broken", "three heavy blows or crits in a few seconds on something that never flinches: it staggers and is Sundered", [
		FxK.ring(white, 2.0, 0.25), FxK.sparks(white, 12, 8.0, 0.45), FxK.stars(FxK.HOT, 5, 0.5), FxK.sound("parry", -6.0, 0.05, 0.75)])
	d["ground_slam"] = FxK.fx("melee", "Ground slam", "a golem's slam, and under any big area blow from a boss, a champion or a golem", [
		FxK.shock(4.0, 0.4, 0.06), FxK.ring("$", 3.6, 0.35), FxK.dust(14, 0.9, 9.0, 0.5), FxK.debris("rock", FxK.STONE, 10, 6.0, 7.0, 0.28),
		FxK.mark("d_cracks", 3.4, Color(1, 1, 1), 18.0), FxK.flash("$", 2.5, 7.0, 0.2), FxK.shake(0.5), FxK.rumble(0.6, 0.9, 0.3),
		FxK.sound("slam", -2.0, 0.08)])
	d["slam_small"] = FxK.fx("melee", "Small slam", "a slime's hop or a Beastfolk's pounce landing; any small area blow", [
		FxK.ring("$", 2.0, 0.28), FxK.dust(8, 0.6, 6.0, 0.3), FxK.w(FxK.mark("d_cracks", 1.6, Color(1, 1, 1), 12.0), {"chance": 0.5}),
		FxK.shake(0.2), FxK.sound("land", -6.0, 0.1)])
	d["charge_up"] = FxK.fx("melee", "Gathering strength", "the wind-up of a big blow from a boss, a champion or anything large; your Ember Art coming ready", [
		FxK.implode("$", 16, 1.6, 0.45, 0.12), FxK.w(FxK.implode("$hot", 10, 1.0, 0.35, 0.09), {"delay": 0.15})])
	d["combo_burst"] = FxK.fx("melee", "Combo mark", "every tenth hit of an unbroken run", [
		FxK.ring("$", 1.8, 0.3), FxK.sparkles("$hot", 10, 0.2, 0.6, 0.6), FxK.sound("combo", -8.0, 0.0)])
	d["finisher"] = FxK.fx("melee", "Killing blow", "a heavy attack or a crit that kills", [
		{"t": "puff", "tex": "p_flare", "n": 1, "life": 0.3, "speed": [0.0, 0.0], "size": [2.4, 2.6], "color": "$hot", "grav": 0.0, "curve": "puff", "energy": 3.5},
		FxK.ring("$", 2.6, 0.3), FxK.post("chroma", 0.6, 0.3), FxK.slow(0.35, 0.16), FxK.rumble(0.4, 0.8, 0.2)])

	# ---- ranged ----------------------------------------------------------------------------------
	d["muzzle"] = FxK.fx("ranged", "Shot loosed", "an enemy looses a stone, arrow or bolt", [
		FxK.w(FxK.motes("$", 6, 4.0, 0.12, 0.2, 0.0), {"aim": true, "spread": 30.0}), FxK.flash("$", 1.2, 3.0, 0.1)])
	d["proj_hit"] = FxK.fx("ranged", "Shot lands", "a Spore-ridden elite's shot landing (the plain burst a shot with no look of its own gets)", [
		FxK.pop("$hot", 0.8), FxK.motes("$", 10, 4.0, 0.14, 0.3), FxK.ring("$", 0.8, 0.18), FxK.flash("$", 1.4, 3.0, 0.12)])
	d["arrow_hit"] = FxK.fx("ranged", "Arrow strikes", "a Bone Archer's arrow hitting something", [
		FxK.chips(FxK.WOOD, 5, 3.5, 0.1, "p_splinter"), FxK.w(FxK.smoke(FxK.DUST, 2, 0.3, 0.4, 0.8, 0.2), {}), FxK.sound("hit_bone", -9.0, 0.1, 1.4)])
	d["stone_hit"] = FxK.fx("ranged", "Sling stone strikes", "a slinger's stone hitting something", [
		FxK.chips(FxK.STONE, 5, 4.0, 0.1), FxK.sparks(pale, 4, 4.0, 0.25), FxK.sound("hit_stone", -9.0, 0.1, 1.3)])
	d["ricochet"] = FxK.fx("ranged", "Glancing shot", "a slinger's stone glancing off a wall", [
		FxK.sparks(FxK.HOT, 8, 7.0, 0.4), FxK.flash(FxK.HOT, 1.0, 2.5, 0.08), FxK.sound("hit_metal", -10.0, 0.1, 1.5)])
	d["proj_split"] = FxK.fx("ranged", "Shot splits", "each of a Crimsontaken's shards breaking in two", [
		FxK.ring("$", 1.0, 0.2), FxK.motes("$hot", 8, 3.0, 0.12, 0.3)])
	d["proj_explode"] = FxK.fx("ranged", "Shot bursts", "a Horned Skull's spit bursting where it lands", [
		FxK.fireball("$", 6, 0.8, 0.4, 2.0), FxK.ring("$", 2.2, 0.25), FxK.sparks("$hot", 12, 7.0, 0.4), FxK.flash("$", 3.0, 6.0, 0.2),
		FxK.shock(2.2, 0.3, 0.04), FxK.shake(0.25), FxK.sound("explosion", -6.0, 0.1, 1.3)])

	# ---- damage and death ------------------------------------------------------------------------
	d["death_ash"] = FxK.fx("damage", "Death: turned to ash", "anything of flesh, or in plate, dying: the body burns away into embers", [
		FxK.rise(FxK.EMBER, 22, 0.09, 1.3, 1.6, 0.6), FxK.w(FxK.rise(Color(0.3, 0.28, 0.27), 16, 0.1, 1.5, 1.0, 0.6, "p_ash"), {"mode": "mix"}),
		FxK.smoke(FxK.SMOKE, 4, 0.8, 1.2, 0.8, 0.7), FxK.flash(FxK.FIRE, 1.6, 4.0, 0.3)])
	d["death_bones"] = FxK.fx("damage", "Death: bones scatter", "a skeleton falling apart", [
		FxK.debris("bone", FxK.BONE, 9, 4.0, 5.0, 0.3), FxK.w(FxK.smoke(Color(0.8, 0.76, 0.66, 0.4), 4, 0.6, 0.8, 1.0, 0.3), {}),
		FxK.sound("bone_rattle", -5.0, 0.1)])
	d["death_crumble"] = FxK.fx("damage", "Death: crumbles", "a golem breaking into rubble and gem shards (a Dragon Crab's shell goes the same way, and so does anything killed frozen)", [
		FxK.debris("rock", FxK.STONE, 14, 5.0, 6.0, 0.38), FxK.w(FxK.debris("shard", "$", 8, 6.0, 7.0, 0.3), {"glow": 1.2}),
		FxK.dust(12, 1.1, 7.0, 0.5), FxK.shards("$hot", 10, 6.0, 0.22), FxK.flash("$", 2.0, 6.0, 0.3), FxK.shake(0.3),
		FxK.sound("crumble", -3.0, 0.08)])
	d["death_ghost"] = FxK.fx("damage", "Death: fades", "a ghost coming apart", [
		FxK.wisps(FxK.ICE, 10, 0.7, 1.2), FxK.shell(FxK.ICE, 1.6, 0.5, 0.6), FxK.motes(FxK.FROST, 12, 2.0, 0.12, 0.8, 1.0),
		FxK.sound("ghost", -8.0, 0.1, 1.4)])
	d["death_splat"] = FxK.fx("damage", "Death: bursts", "a slime popping", [
		FxK.drops(Color(0.35, 0.85, 0.5, 0.9), 22, 6.5, 0.12), FxK.bubbles(Color(0.5, 1.0, 0.6), 8, 0.14, 0.8),
		FxK.mark("d_blood", 1.8, Color(0.3, 0.9, 0.45), 14.0), FxK.sound("splat", -4.0, 0.1)])
	d["death_spores"] = FxK.fx("damage", "Death: goes to spores", "a spore pod or a Mycelial Beastfolk dying: the network takes it back", [
		FxK.spores("$", 24, 0.24, 1.8, 0.7), FxK.leaves(Color(0.5, 0.6, 0.45), 8, 0.14, 3.5), FxK.w(FxK.smoke(Color(0.4, 0.6, 0.45, 0.3), 4, 0.9, 1.4, 0.8, 0.4), {}),
		FxK.sound("puff", -5.0, 0.1)])
	d["death_boss"] = FxK.fx("damage", "A boss falls", "the last blow on the Pit Warden, the Red Hierophant or the Ascended", [
		FxK.pillar("$", 1.6, 14.0, 1.6, 2.4), FxK.shock(9.0, 0.7, 0.08), FxK.ring("$", 8.0, 0.6), FxK.w(FxK.ring("$hot", 10.0, 0.8), {"delay": 0.25}),
		FxK.rise("$hot", 40, 0.14, 2.0, 3.0, 1.4), FxK.debris("rock", FxK.STONE, 16, 7.0, 9.0, 0.3), FxK.flash("$", 6.0, 16.0, 0.8),
		FxK.pflash(Color(1, 1, 1), 0.35, 0.5), FxK.post("chroma", 1.0, 0.8), FxK.post("radial", 0.8, 0.6), FxK.shake(0.8), FxK.rumble(0.8, 1.0, 0.6)])
	d["death_explode"] = FxK.fx("damage", "Corpse bursts", "a Volatile foe going off after it dies", [
		FxK.fireball(FxK.FIRE, 10, 1.3, 0.5, 3.0), FxK.sparks(FxK.HOT, 20, 9.0, 0.5), FxK.smoke(FxK.SMOKE, 6, 1.2, 1.4, 1.5, 0.8),
		FxK.ring(FxK.FIRE, 3.2, 0.3), FxK.shock(3.4, 0.35, 0.06), FxK.mark("d_scorch", 3.0, Color(1, 1, 1), 20.0), FxK.flash(FxK.FIRE, 5.0, 9.0, 0.3),
		FxK.shake(0.45), FxK.rumble(0.6, 0.8, 0.25), FxK.sound("explosion", -2.0, 0.08)])
	d["bleed_drip"] = FxK.fx("damage", "Bleeding", "each tick of a bleed", [
		FxK.w(FxK.drops(FxK.BLOOD, 3, 1.5, 0.06), {"blood": true, "spread": 40.0}),
		FxK.w(FxK.mark("d_blood", 0.45, Color(1, 1, 1), 10.0), {"blood": true, "chance": 0.6})])
	d["soul_rise"] = FxK.fx("damage", "Embers rise", "what a kill leaves in the air before it flies to you", [
		FxK.rise("$", 8, 0.12, 0.9, 1.2, 0.3), FxK.wisps("$hot", 2, 0.4, 0.8)])
	d["vaporize"] = FxK.fx("damage", "Blown away", "something small killed by far more damage than it had health", [
		FxK.motes("$hot", 26, 9.0, 0.14, 0.4, -2.0), FxK.ring("$", 2.2, 0.2), FxK.flash("$", 3.0, 5.0, 0.15)])

	# ---- character states: the moment a status takes hold (while it lasts, the body wears it) -------
	d["st_burn"] = FxK.fx("state", "Set alight", "burn takes hold", [
		FxK.flames(FxK.FIRE, 8, 0.45, 0.45, 2.0, 0.35), FxK.sparks(FxK.HOT, 6, 4.0, 0.25), FxK.flash(FxK.FIRE, 1.6, 4.0, 0.2), FxK.sound("ignite", -8.0, 0.1)])
	d["st_poison"] = FxK.fx("state", "Poisoned", "poison takes hold", [
		FxK.bubbles(FxK.VENOM, 8, 0.13, 0.9), FxK.w(FxK.smoke(Color(0.3, 0.7, 0.25, 0.3), 3, 0.6, 0.9, 0.6, 0.4), {}), FxK.sound("poison", -9.0, 0.1)])
	d["st_bleed"] = FxK.fx("state", "Opened up", "bleed takes hold", [
		FxK.w(FxK.drops(FxK.BLOOD, 8, 4.0, 0.07), {"blood": true}), FxK.w(FxK.motes(Color(1.0, 0.5, 0.5), 5, 3.0, 0.1, 0.25), {"noblood": true}),
		FxK.sound("bleed", -8.0, 0.1)])
	d["st_chill"] = FxK.fx("state", "Chilled", "a stack of chill lands", [
		FxK.flakes(FxK.FROST, 8, 0.12, 0.8, 1.5), FxK.w(FxK.smoke(Color(0.8, 0.92, 1.0, 0.25), 2, 0.5, 0.6, 0.5, 0.1), {})])
	d["st_freeze"] = FxK.fx("state", "Frozen solid", "chill builds into a freeze", [
		FxK.shell(FxK.ICE, 1.3, 0.3, 0.9), FxK.flakes(FxK.FROST, 16, 0.14, 1.0, 2.5), FxK.shards(FxK.ICE, 6, 3.0, 0.18),
		FxK.mark("d_frost", 2.0, FxK.ICE, 6.0, 1.2), FxK.flash(FxK.ICE, 2.0, 5.0, 0.25), FxK.sound("ice_form", -4.0, 0.08)])
	d["st_shatter"] = FxK.fx("state", "Shattered", "a hard blow on something frozen", [
		FxK.shards(FxK.ICE, 22, 8.0, 0.3), FxK.w(FxK.debris("shard", FxK.ICE, 10, 6.0, 6.0, 0.26), {"glow": 0.8}), FxK.flakes(FxK.FROST, 14, 0.14, 0.9, 3.0),
		FxK.ring(FxK.ICE, 2.8, 0.25), FxK.flash(FxK.FROST, 3.5, 6.0, 0.2), FxK.shake(0.3), FxK.sound("ice_shatter", -2.0, 0.08)])
	d["st_shock"] = FxK.fx("state", "Shocked", "shock takes hold, and each time it jolts", [
		FxK.w(FxK.bolt(FxK.BOLT, 0.07, 0.16, 1, 0.3), {"local_arc": 1.2}), FxK.sparks(FxK.BOLT, 8, 5.0, 0.3), FxK.flash(FxK.BOLT, 1.8, 4.0, 0.1),
		FxK.sound("zap", -8.0, 0.15)])
	d["st_wet"] = FxK.fx("state", "Drenched", "wet takes hold", [
		FxK.drops(FxK.WATER, 12, 3.5, 0.07), FxK.w(FxK.mark("d_ripple", 1.4, FxK.WATER, 1.2, 0.8), {}), FxK.sound("splash", -9.0, 0.1, 1.2)])
	d["st_stun"] = FxK.fx("state", "Stunned", "a stun lands", [
		FxK.w(FxK.stars(FxK.HOT, 6, 0.45), {"at": Vector3(0, 1.1, 0)}), FxK.ring(FxK.HOT, 1.2, 0.2), FxK.sound("stun", -6.0, 0.05)])
	d["st_root"] = FxK.fx("state", "Rooted", "roots take hold of the feet", [
		FxK.mark("d_roots", 2.2, Color(0.75, 0.55, 1.0), 2.4, 1.6), FxK.w(FxK.smoke(FxK.DUST, 4, 0.5, 0.6, 0.8, 0.2), {}),
		FxK.leaves(Color(0.6, 0.5, 0.7), 4, 0.12, 2.0), FxK.sound("roots", -6.0, 0.1)])
	d["st_slow"] = FxK.fx("state", "Slowed", "a slow lands", [
		FxK.w(FxK.motes("$", 8, 1.0, 0.1, 0.8, -1.5), {"shape": "sphere", "radius": 0.5}), FxK.sound("debuff", -10.0, 0.1, 0.8)])
	d["st_haste"] = FxK.fx("state", "Quickened", "haste takes hold", [
		FxK.w(FxK.streaks(FxK.HOT, 10, 6.0, 0.5, 0.35), {"dir": Vector3.UP, "aim": false}), FxK.ring(FxK.HOT, 1.4, 0.25), FxK.sound("buff", -8.0, 0.05, 1.3)])
	d["st_weak"] = FxK.fx("state", "Sundered", "armour is broken: more damage taken", [
		FxK.shards(FxK.HEX, 8, 4.0, 0.2), FxK.ring(FxK.HEX, 1.3, 0.22), FxK.sound("debuff", -8.0, 0.1)])
	d["st_curse"] = FxK.fx("state", "Cursed", "a curse takes hold", [
		FxK.wisps(FxK.DARK, 6, 0.5, 1.0), FxK.runes(FxK.HEX, 4, 0.24, 1.0, 0.6), FxK.mark("d_circle_summon", 1.8, FxK.HEX, 1.6, 1.4, 0.6),
		FxK.sound("curse", -6.0, 0.08)])
	d["st_fear"] = FxK.fx("state", "Terror", "something turns and runs", [
		FxK.w(FxK.text("!", Color(1.0, 0.9, 0.4), 60), {}), FxK.w(FxK.motes(Color(0.8, 0.8, 1.0), 6, 2.5, 0.1, 0.4, 1.0), {}), FxK.sound("fear", -8.0, 0.1)])
	d["st_silence"] = FxK.fx("state", "Silenced", "a caster loses its voice", [
		FxK.ring(FxK.HEX, 1.2, 0.3), FxK.w(FxK.runes(Color(0.6, 0.6, 0.7), 3, 0.24, 0.6, 0.5), {"grav": -2.0}), FxK.sound("debuff", -8.0, 0.05, 1.3)])
	d["st_shield"] = FxK.fx("state", "Warded", "a shield goes up", [
		FxK.shell("$", 1.25, 0.45, 0.3, 1.0), FxK.sparkles("$hot", 8, 0.16, 0.6, 0.8), FxK.sound("shield_up", -6.0, 0.05)])
	d["st_might"] = FxK.fx("state", "Emboldened", "a damage boon takes hold", [
		FxK.rise(FxK.FIRE, 12, 0.1, 0.8, 2.5, 0.5), FxK.ring(FxK.FIRE, 1.5, 0.25), FxK.sound("buff", -7.0, 0.05)])
	d["st_fury"] = FxK.fx("state", "Fury", "an attack-speed boon takes hold", [
		FxK.w(FxK.streaks(Color(1.0, 0.3, 0.2), 10, 7.0, 0.5, 0.3), {"dir": Vector3.UP, "aim": false}), FxK.ring(Color(1.0, 0.3, 0.2), 1.5, 0.25),
		FxK.sound("buff", -7.0, 0.05, 0.85)])
	d["st_regen"] = FxK.fx("state", "Mending", "Mending while it lasts (after a flask); the floor of healing ground", [
		FxK.rise(Color(0.5, 1.0, 0.6), 8, 0.1, 0.9, 1.4, 0.45), FxK.sparkles(Color(0.7, 1.0, 0.75), 4, 0.14, 0.6, 0.5)])
	d["st_enrage"] = FxK.fx("state", "Enraged", "something goes berserk", [
		FxK.shell(Color(1.0, 0.15, 0.1), 1.8, 0.35, 0.6), FxK.rise(Color(1.0, 0.2, 0.1), 14, 0.12, 0.7, 3.0, 0.6), FxK.ring(Color(1.0, 0.2, 0.1), 2.4, 0.3),
		FxK.sound("roar", -8.0, 0.1, 1.2)])
	d["st_cleanse"] = FxK.fx("state", "Cleansed", "afflictions washed off (a flask does this, and so does resting at a well)", [
		FxK.shell(Color(1, 1, 1), 1.5, 0.35, 0.5), FxK.sparkles(Color(1, 1, 1), 12, 0.18, 0.7, 0.7), FxK.ring(Color(1, 1, 1), 1.8, 0.3),
		FxK.sound("cleanse", -6.0, 0.05)])
	d["st_resist"] = FxK.fx("state", "Shrugged off", "a status that cannot take hold (bosses and control effects)", [
		FxK.ring(Color(0.8, 0.8, 0.85), 1.0, 0.18), FxK.w(FxK.text("resists", Color(0.8, 0.8, 0.85), 30), {})])
	d["st_invuln"] = FxK.fx("state", "Untouchable", "a blow passes through someone who cannot be hurt right now", [
		FxK.ring(Color(0.8, 0.9, 1.0), 0.9, 0.15), FxK.motes(Color(0.8, 0.9, 1.0), 5, 2.0, 0.08, 0.2, 0.0)])
	d["st_timestop"] = FxK.fx("state", "Held in time", "something stopped mid-motion", [
		FxK.shell(Color(0.6, 0.8, 1.0), 1.4, 0.4, 1.2), FxK.w(FxK.runes(Color(0.7, 0.85, 1.0), 4, 0.22, 0.9, 0.7), {"grav": 0.0})])

	# ---- movement --------------------------------------------------------------------------------
	d["step_dust"] = FxK.fx("move", "Footfall", "every running step, in the colour of the ground underfoot", [
		{"t": "puff", "tex": "p_smoke2", "mode": "mix", "n": 2, "life": 0.5, "speed": [0.2, 0.6], "size": [0.18, 0.32], "color": "$", "grav": 0.3, "curve": "grow",
			"spin": 40.0, "at": Vector3(0, 0.08, 0)}])
	d["footprint"] = FxK.fx("move", "Footprint", "left behind in the earth of Lastlight and on the floor of the Root; fades with time", [
		{"t": "mark", "tex": "d_print", "size": 0.3, "color": "$", "life": 14.0, "aim": true, "long": 1.25, "deep": 0.3}])
	d["sprint_dust"] = FxK.fx("move", "Kicked-up dust", "anything running fast, and your own feet while Quickened", [
		FxK.dust(3, 0.4, 2.0, 0.15)])
	d["dodge"] = FxK.fx("move", "Dodge", "the start of every roll", [
		FxK.dust(6, 0.5, 4.0, 0.25), FxK.w(FxK.streaks(Color(0.85, 0.9, 1.0), 6, 7.0, 0.5, 0.2), {}), FxK.post("lines", 0.5, 0.35), FxK.post("radial", 0.25, 0.25)])
	d["dodge_perfect"] = FxK.fx("move", "Perfect dodge", "rolling through a blow at the last instant", [
		FxK.ring(Color(0.7, 0.9, 1.0), 2.4, 0.3), FxK.sparkles(Color(0.8, 0.95, 1.0), 10, 0.2, 0.5, 0.8), FxK.slow(0.3, 0.28), FxK.post("chroma", 0.6, 0.4),
		FxK.post("radial", 0.5, 0.35), FxK.pflash(Color(0.7, 0.85, 1.0), 0.14, 0.25), FxK.sound("perfect", -4.0, 0.0)])
	d["land"] = FxK.fx("move", "Landing", "feet planting as a roll ends", [
		FxK.dust(8, 0.6, 5.0, 0.3), FxK.sound("land", -8.0, 0.1)])
	d["land_heavy"] = FxK.fx("move", "Hard landing", "the fall into a floor", [
		FxK.shock(4.5, 0.45, 0.06), FxK.ring(Color(0.8, 0.75, 0.7), 5.0, 0.45), FxK.dust(18, 1.0, 9.0, 0.5), FxK.debris("rock", FxK.STONE, 8, 5.0, 6.0, 0.22),
		FxK.mark("d_cracks", 4.0, Color(1, 1, 1), 30.0), FxK.shake(0.7), FxK.rumble(0.7, 1.0, 0.35), FxK.sound("slam", -2.0, 0.05)])
	d["dash_burst"] = FxK.fx("move", "Lunge", "an enemy's dash taking off", [
		FxK.dust(6, 0.5, 4.0, 0.25), FxK.w(FxK.streaks("$", 8, 9.0, 0.6, 0.22), {})])
	d["blink_out"] = FxK.fx("move", "Blink away", "the Nightfox vanishing into Gloamstep", [
		FxK.implode("$", 20, 1.4, 0.3, 0.12), FxK.shell("$", 0.2, 0.3, 1.3), FxK.flash("$", 2.5, 5.0, 0.2), FxK.sound("teleport", -5.0, 0.08)])
	d["blink_in"] = FxK.fx("move", "Blink in", "where the Red Hierophant steps back into the world", [
		FxK.shell("$", 1.6, 0.3, 0.2), FxK.ring("$", 2.2, 0.3), FxK.motes("$hot", 16, 5.0, 0.12, 0.4, 0.0), FxK.flash("$", 2.5, 5.0, 0.2),
		FxK.sound("teleport", -6.0, 0.08, 1.25)])

	# ---- transformation ---------------------------------------------------------------------------
	d["spawn_in"] = FxK.fx("change", "Takes shape", "something summoned or newly risen pulling itself together", [
		FxK.implode("$", 26, 1.8, 0.5, 0.12), FxK.mark("d_circle_summon", 2.6, "$", 1.6, 2.0, 0.8), FxK.w(FxK.pillar("$", 0.6, 3.5, 0.6, 2.4), {"delay": 0.3}),
		FxK.w(FxK.ring("$", 1.8, 0.3), {"delay": 0.45}), FxK.sound("spawn", -6.0, 0.1)])
	d["elite_spawn"] = FxK.fx("change", "An elite wakes", "an elite foe noticing you", [
		FxK.ring("$", 2.4, 0.4), FxK.rise("$hot", 14, 0.12, 0.9, 2.2, 0.6), FxK.flash("$", 2.0, 6.0, 0.3)])
	d["enrage"] = FxK.fx("change", "Phase change", "a boss crossing a health threshold", [
		FxK.shock(9.0, 0.7, 0.08), FxK.ring("$", 9.0, 0.7), FxK.w(FxK.ring("$hot", 6.0, 0.5), {"delay": 0.15}), FxK.motes("$", 60, 9.0, 0.2, 1.0, 0.0),
		FxK.shell("$", 5.0, 0.6, 0.5), FxK.flash("$", 5.0, 14.0, 0.6), FxK.post("chroma", 0.9, 0.6), FxK.post("barrel", 0.25, 0.5), FxK.shake(0.6),
		FxK.rumble(0.7, 1.0, 0.5)])
	d["revive"] = FxK.fx("change", "Rises again", "Kindled Heart catching you at the edge of death", [
		FxK.pillar("$", 0.9, 7.0, 1.0, 3.2), FxK.shell("$", 2.6, 0.5, 0.3), FxK.rise("$hot", 30, 0.12, 1.4, 3.0, 0.7), FxK.ring("$", 5.0, 0.6),
		FxK.mark("d_circle_holy", 3.4, "$", 2.5, 2.2, 0.5), FxK.flash("$", 4.0, 9.0, 0.6), FxK.sound("revive", -2.0, 0.0)])
	d["dissolve"] = FxK.fx("change", "Comes apart", "the moment a body's surface starts to burn away", [
		FxK.rise("$", 18, 0.09, 1.2, 1.5, 0.6), FxK.w(FxK.rise(Color(0.25, 0.24, 0.24), 10, 0.1, 1.4, 0.9, 0.6, "p_ash"), {"mode": "mix"})])
	d["tamed"] = FxK.fx("change", "Tamed", "a beast accepting you", [
		FxK.rise(FxK.TEAL, 16, 0.12, 1.2, 1.6, 0.6), FxK.sparkles(FxK.TEAL, 10, 0.18, 0.8, 0.7), FxK.ring(FxK.TEAL, 2.4, 0.4)])
	d["weapon_awaken"] = FxK.fx("change", "The Emberbrand wakes", "drawing the sword from where it lay", [
		FxK.pillar(FxK.FIRE, 0.8, 9.0, 1.3, 3.4), FxK.ring(FxK.FIRE, 6.0, 0.7), FxK.w(FxK.ring(FxK.HOT, 9.0, 0.9), {"delay": 0.2}),
		FxK.rise(FxK.HOT, 50, 0.12, 1.6, 4.0, 0.8), FxK.sparks(FxK.HOT, 30, 9.0, 0.5), FxK.mark("d_scorch", 4.0, Color(1, 1, 1), 30.0),
		FxK.flash(FxK.FIRE, 6.0, 14.0, 0.8), FxK.pflash(FxK.HOT, 0.3, 0.4), FxK.post("chroma", 0.7, 0.6), FxK.shake(0.5), FxK.rumble(0.6, 0.9, 0.5)])

	# ---- armour: every playable being wears separate pieces that wear down, break off, and are mended and reforged ----
	d["gear_crack"] = FxK.fx("break", "Armour failing", "a hero's armour piece falling under a third of its durability: from here on it hangs loose", [
		FxK.sparks("$hot", 10, 6.0, 0.35), FxK.chips("$dim", 5, 3.5, 0.1), FxK.sound("hit_metal", -7.0, 0.1, 0.8)])
	d["gear_break"] = FxK.fx("break", "Armour breaks", "a hero's armour piece worn down to nothing: the piece itself comes off the body and flies, and this bursts round it", [
		FxK.pop(white, 1.0), FxK.sparks("$hot", 22, 9.0, 0.5), FxK.shards("$", 12, 6.5, 0.2), FxK.ring("$", 2.2, 0.3),
		FxK.flash("$", 2.6, 5.0, 0.15), FxK.shake(0.3), FxK.rumble(0.5, 0.8, 0.22), FxK.sound("shield_break", -3.0, 0.06, 0.8),
		FxK.sound("hit_metal", -4.0, 0.08, 0.7)])
	d["gear_mend"] = FxK.fx("reward", "Armour mended", "a piece made whole at the Armourer's forge in Lastlight, or patched at an Ember Well", [
		FxK.sparks(FxK.HOT, 12, 5.0, 0.3), FxK.rise("$", 10, 0.09, 0.9, 1.4, 0.4), FxK.ring("$", 1.2, 0.3), FxK.flash(FxK.HOT, 1.6, 3.5, 0.15)])
	d["gear_reforge"] = FxK.fx("change", "Armour reforged", "a tempered piece made into its next form at the Armourer's forge", [
		FxK.pillar("$", 0.5, 5.0, 0.9, 2.4), FxK.ring("$", 3.0, 0.5), FxK.sparks(FxK.HOT, 28, 9.0, 0.5), FxK.sparkles("$hot", 16, 0.2, 1.0, 0.9),
		FxK.flash("$", 3.5, 8.0, 0.5), FxK.shake(0.25), FxK.rumble(0.4, 0.6, 0.3)])
	return d
