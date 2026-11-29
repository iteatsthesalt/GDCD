class_name FxMagic
extends RefCounted
## Library effects for the elements and for sorcery: fire, ice, lightning, water, earth, wind,
## dark, light and arcane.


static func defs() -> Dictionary:
	var d := {}
	var white := Color(1, 1, 1)
	var scorch := Color(1, 1, 1)

	# ---- fire ------------------------------------------------------------------------------------
	d["fire_hit"] = FxK.fx("fire", "Fireball strikes", "a Horned Skull's spit, one of a ring of fire bolts, or a Burning elite's shot landing", [
		FxK.fireball(FxK.FIRE, 6, 0.8, 0.4, 2.0), FxK.sparks(FxK.HOT, 10, 6.0, 0.35), FxK.smoke(FxK.SMOKE, 3, 0.7, 1.0, 1.0, 0.8),
		FxK.w(FxK.mark("d_scorch", 1.4, scorch, 16.0), {"chance": 0.6}), FxK.flash(FxK.FIRE, 3.0, 6.0, 0.2), FxK.sound("fire_whoosh", -6.0, 0.1, 1.3)])
	d["fire_explosion"] = FxK.fx("fire", "Explosion", "an ember keg going up, a meteor landing, a spore cloud catching fire", [
		FxK.fireball(FxK.HOT, 12, 1.7, 0.55, 4.0), FxK.w(FxK.fireball(FxK.FIRE, 8, 1.2, 0.7, 2.0), {"delay": 0.06}), FxK.sparks(FxK.HOT, 30, 12.0, 0.6),
		FxK.smoke(FxK.SMOKE, 9, 1.8, 1.8, 2.0, 1.0), FxK.shock(5.0, 0.4, 0.08), FxK.ring(FxK.FIRE, 4.6, 0.3), FxK.debris("rock", FxK.STONE, 8, 7.0, 8.0, 0.2),
		FxK.mark("d_scorch", 4.4, scorch, 30.0), FxK.flash(FxK.FIRE, 8.0, 14.0, 0.35), FxK.pflash(FxK.HOT, 0.3, 0.2), FxK.post("chroma", 0.8, 0.35),
		FxK.post("barrel", 0.2, 0.3), FxK.shake(0.7), FxK.rumble(0.8, 1.0, 0.35), FxK.sound("explosion", 0.0, 0.06)])
	d["fire_pillar"] = FxK.fx("fire", "Pillar of fire", "the Pit Warden's or the Ascended's leap coming down; what an Obsidian Golem calls down", [
		FxK.pillar(FxK.FIRE, 0.9, 6.5, 0.9, 3.4), FxK.flames(FxK.FIRE, 14, 0.7, 0.6, 4.0, 0.6), FxK.rise(FxK.HOT, 20, 0.09, 1.2, 4.0, 0.6),
		FxK.mark("d_scorch", 2.4, scorch, 20.0), FxK.flash(FxK.FIRE, 4.0, 9.0, 0.5), FxK.sound("fire_whoosh", -3.0, 0.08)])
	d["fire_nova"] = FxK.fx("fire", "Ring of fire", "a Burning elite dying; the Crimson Ascendant's and the Ascended's ring of fire bolts leaving their hands; the Cinderstorm going out", [
		FxK.ring(FxK.FIRE, 3.4, 0.35), FxK.shell(FxK.FIRE, 3.2, 0.35, 0.4), FxK.w(FxK.flames(FxK.FIRE, 18, 0.5, 0.5, 1.5, 0.3), {"shape": "ring", "radius": 2.2, "inner": 1.6}),
		FxK.flash(FxK.FIRE, 3.0, 8.0, 0.3), FxK.sound("fire_whoosh", -5.0, 0.1, 1.15)])
	d["fire_ground"] = FxK.fx("fire", "Burning ground", "the flames standing on burning ground (what meteors, kegs, fire leaps and Burning elites leave behind)", [
		FxK.w(FxK.flames(FxK.FIRE, 16, 0.6, 0.6, 2.0, 0.3), {"shape": "ring", "radius": 1.4, "inner": 0.2}), FxK.mark("d_scorch", 3.0, scorch, 24.0),
		FxK.flash(FxK.FIRE, 2.0, 6.0, 0.3)])
	d["cinderstorm"] = FxK.fx("fire", "Cinderstorm", "the Knight's Ember Art: a ring of fire turning round him (played again every half second so that it follows)", [
		FxK.w(FxK.swirl(FxK.FIRE, 46, 3.0, 0.5, 0.7, 1.8, 0.62, "p_flame"), {"inner": 2.5, "pull": 0.0, "swirl": 16.0, "mode": "fire", "energy": 0.95}),
		FxK.w(FxK.swirl(FxK.HOT, 16, 3.1, 0.5, 0.8, 2.4, 0.07), {"inner": 2.6, "pull": 0.0, "swirl": 20.0}),
		FxK.flash(FxK.FIRE, 1.3, 7.0, 0.6), FxK.sound("fire_whoosh", -9.0, 0.08, 1.1)])
	d["fire_tornado"] = FxK.fx("fire", "Fire whirl", "a standing whirl of fire where the first of the Pit Warden's meteors lands", [
		FxK.swirl(FxK.FIRE, 40, 1.6, 2.2, 0.9, 5.0, 0.3, "p_flame"), FxK.swirl(FxK.HOT, 24, 1.0, 2.2, 0.8, 6.0, 0.1), FxK.pillar(FxK.FIRE, 1.1, 5.5, 2.4, 2.2),
		FxK.flash(FxK.FIRE, 3.0, 9.0, 2.2), FxK.sound("fire_whoosh", -2.0, 0.05, 0.8)])
	d["meteor_trail"] = FxK.fx("fire", "Meteor in the air", "what a falling meteor sheds on the way down", [
		FxK.fireball(FxK.FIRE, 3, 0.7, 0.4, 0.6), FxK.smoke(FxK.SMOKE, 2, 0.8, 0.9, 0.4, 0.5), FxK.sparks(FxK.HOT, 3, 3.0, 0.3)])
	d["lava_cracks"] = FxK.fx("fire", "Molten cracks", "an Obsidian Golem's slam leaving the floor glowing", [
		FxK.mark("d_roots", 4.2, Color(1.0, 0.35, 0.05), 6.0, 2.6), FxK.mark("d_cracks", 3.6, scorch, 22.0), FxK.rise(FxK.HOT, 14, 0.08, 1.2, 2.0, 1.2),
		FxK.flash(FxK.FIRE, 2.0, 7.0, 0.5)])
	d["ember_burst"] = FxK.fx("fire", "Burst of embers", "the Emberbrand striking", [
		FxK.sparks(FxK.HOT, 12, 7.0, 0.4), FxK.motes(FxK.FIRE, 10, 4.0, 0.12, 0.5, 1.0), FxK.flash(FxK.FIRE, 1.6, 4.0, 0.15)])

	# ---- ice -------------------------------------------------------------------------------------
	d["ice_hit"] = FxK.fx("ice", "Frost strikes", "a ghost's chill landing; a Rimebound elite's shot striking", [
		FxK.shards(FxK.ICE, 10, 6.0, 0.22), FxK.flakes(FxK.FROST, 10, 0.12, 0.9, 2.5), FxK.w(FxK.smoke(Color(0.8, 0.92, 1.0, 0.3), 3, 0.6, 0.7, 0.8, 0.2), {}),
		FxK.w(FxK.mark("d_frost", 1.5, FxK.ICE, 5.0, 1.0), {"chance": 0.6}), FxK.flash(FxK.ICE, 2.0, 5.0, 0.2), FxK.sound("ice_form", -7.0, 0.12, 1.3)])
	d["ice_spikes"] = FxK.fx("ice", "Ice spikes", "something killed while frozen: it shatters, and ice stands where it stood", [
		FxK.spikes("fx_ice_spikes", 1.9, 1, 0.0, 1.0), FxK.shards(FxK.ICE, 8, 5.0, 0.2), FxK.mark("d_frost", 2.6, FxK.ICE, 7.0, 1.2),
		FxK.w(FxK.smoke(Color(0.8, 0.92, 1.0, 0.3), 4, 0.8, 0.9, 1.2, 0.3), {}), FxK.flash(FxK.ICE, 2.5, 6.0, 0.3), FxK.sound("ice_form", -3.0, 0.1)])
	d["ice_ring"] = FxK.fx("ice", "Ring of spikes", "a Frost Golem's slam: a circle of ice bursting up round it", [
		FxK.spikes("fx_ice_spikes", 1.7, 6, 2.6, 1.1), FxK.ring(FxK.ICE, 3.6, 0.35), FxK.flakes(FxK.FROST, 24, 0.14, 1.2, 3.5),
		FxK.mark("d_frost", 5.0, FxK.ICE, 8.0, 1.2), FxK.flash(FxK.ICE, 3.5, 9.0, 0.35), FxK.shake(0.3), FxK.sound("ice_form", -1.0, 0.06, 0.85)])
	d["ice_nova"] = FxK.fx("ice", "Frost nova", "a Rimebound elite's pulse of cold", [
		FxK.ring(FxK.ICE, 3.6, 0.35), FxK.shell(FxK.ICE, 3.4, 0.35, 0.4), FxK.w(FxK.flakes(FxK.FROST, 26, 0.14, 1.0, 5.0), {"spread": 90.0}),
		FxK.mark("d_frost", 4.4, FxK.ICE, 6.0, 1.0), FxK.flash(FxK.ICE, 3.0, 8.0, 0.3), FxK.sound("ice_form", -4.0, 0.08, 1.1)])
	d["icicle"] = FxK.fx("ice", "Icicle falls", "each icicle a Frost Golem calls down, as it hits the floor", [
		FxK.w(FxK.streaks(FxK.FROST, 3, 16.0, 0.9, 0.18), {"dir": Vector3.DOWN, "aim": false, "at": Vector3(0, 3.0, 0)}),
		FxK.w(FxK.shards(FxK.ICE, 8, 5.0, 0.2), {"delay": 0.16}), FxK.w(FxK.mark("d_frost", 1.2, FxK.ICE, 4.0, 0.9), {"delay": 0.16, "chance": 0.5}),
		FxK.w(FxK.sound("ice_shatter", -9.0, 0.15, 1.4), {"delay": 0.16})])
	d["snow_puff"] = FxK.fx("ice", "Puff of snow", "running steps in the snow of Lastlight", [
		FxK.w(FxK.smoke(Color(0.92, 0.95, 1.0, 0.45), 4, 0.5, 0.6, 1.2, 0.1), {}), FxK.flakes(FxK.FROST, 6, 0.1, 0.8, 1.5)])

	# ---- lightning -------------------------------------------------------------------------------
	d["lightning_strike"] = FxK.fx("lightning", "Lightning strike", "what a Topaz Golem calls down", [
		FxK.bolt(FxK.BOLT, 0.22, 0.26, 3, 0.16), FxK.w(FxK.bolt(white, 0.1, 0.14, 1, 0.12), {}), FxK.ring(FxK.BOLT, 2.6, 0.25), FxK.sparks(FxK.BOLT, 22, 10.0, 0.5),
		FxK.mark("d_scorch", 2.2, scorch, 18.0), FxK.flash(FxK.BOLT, 7.0, 14.0, 0.25), FxK.pflash(Color(1.0, 1.0, 0.9), 0.3, 0.14), FxK.post("chroma", 0.6, 0.25),
		FxK.shake(0.4), FxK.rumble(0.5, 0.8, 0.2), FxK.sound("thunder", -1.0, 0.08)])
	d["chain_zap"] = FxK.fx("lightning", "Arc between two", "lightning jumping from one body to the next (a Charged elite's bolts, shock among the drenched); the bolts that fall in a lightning field", [
		FxK.w(FxK.bolt(FxK.BOLT, 0.12, 0.2, 1, 0.14), {"at": Vector3(0, 1.0, 0)}), FxK.w(FxK.sparks(FxK.BOLT, 8, 6.0, 0.3), {"end": true}),
		FxK.w(FxK.flash(FxK.BOLT, 2.5, 5.0, 0.15), {"end": true}), FxK.sound("zap", -5.0, 0.15)])
	d["spark_nova"] = FxK.fx("lightning", "Discharge", "a Charged elite letting go of what it has built up; a Topaz Golem's slam", [
		FxK.shell(FxK.BOLT, 2.6, 0.25, 0.3), FxK.ring(FxK.BOLT, 2.8, 0.25), FxK.sparks(FxK.BOLT, 24, 9.0, 0.45), FxK.w(FxK.bolt(FxK.BOLT, 0.08, 0.18, 1, 0.3), {"local_arc": 2.4}),
		FxK.w(FxK.bolt(FxK.BOLT, 0.08, 0.18, 1, 0.3), {"local_arc": 2.4}), FxK.flash(FxK.BOLT, 3.5, 8.0, 0.2), FxK.sound("zap", -3.0, 0.1, 0.8)])
	d["static_crackle"] = FxK.fx("lightning", "Static", "the floor of a lightning field; a Charged elite's bolt landing", [
		FxK.w(FxK.bolt(FxK.BOLT, 0.05, 0.12, 0, 0.35), {"local_arc": 1.0}), FxK.sparks(FxK.BOLT, 3, 3.0, 0.2)])
	d["overcharge"] = FxK.fx("lightning", "Overcharge", "a jolt of shock leaping to two or more others at once", [
		FxK.ring(FxK.BOLT, 5.0, 0.3), FxK.shell(white, 3.0, 0.2, 0.4), FxK.sparks(FxK.BOLT, 30, 12.0, 0.5), FxK.flash(FxK.BOLT, 5.0, 12.0, 0.2),
		FxK.pflash(Color(1.0, 1.0, 0.9), 0.2, 0.12), FxK.shake(0.3), FxK.sound("thunder", -6.0, 0.1, 1.4)])

	# ---- water -----------------------------------------------------------------------------------
	d["splash"] = FxK.fx("water", "Splash", "whatever a Sapphire Golem drenches; the end of a roll on rain-wet ground or in a puddle", [
		FxK.w(FxK.drops(Color(0.6, 0.8, 1.0, 0.85), 16, 5.5, 0.08), {"aim": false}), FxK.w(FxK.smoke(Color(0.7, 0.85, 1.0, 0.25), 3, 0.6, 0.5, 1.0, 0.3), {}),
		FxK.mark("d_ripple", 1.8, FxK.WATER, 1.0, 1.0), FxK.sound("splash", -6.0, 0.12)])
	d["steam"] = FxK.fx("water", "Steam", "water meeting fire on a body: a burning thing drenched, or fire put to something drenched", [
		FxK.w(FxK.smoke(Color(0.93, 0.96, 1.0, 0.72), 11, 0.85, 1.1, 1.4, 1.4), {}), FxK.w(FxK.rise(Color(0.9, 0.95, 1.0, 0.8), 6, 0.05, 0.7, 1.6, 0.3), {})])
	d["water_burst"] = FxK.fx("water", "Geyser", "a Sapphire Golem's slam, and what it calls down", [
		FxK.pillar(FxK.WATER, 0.8, 4.5, 0.6, 2.0), FxK.w(FxK.drops(Color(0.6, 0.8, 1.0, 0.85), 30, 8.0, 0.1), {"aim": false, "spread": 35.0}),
		FxK.ring(FxK.WATER, 3.4, 0.35), FxK.mark("d_puddle", 4.0, Color(0.05, 0.08, 0.12, 0.55), 14.0), FxK.mark("d_ripple", 3.0, FxK.WATER, 1.4, 1.0),
		FxK.shake(0.25), FxK.sound("splash", -1.0, 0.08, 0.75)])
	d["ripple"] = FxK.fx("water", "Ripple", "a slow step on rain-wet ground or in a puddle", [
		FxK.mark("d_ripple", 0.9, Color(0.7, 0.85, 1.0), 1.1, 0.7)])
	d["drip"] = FxK.fx("water", "Drip", "water falling from a cave roof", [
		FxK.w(FxK.streaks(Color(0.7, 0.85, 1.0), 1, 9.0, 0.3, 0.3), {"dir": Vector3.DOWN, "aim": false, "at": Vector3(0, 2.8, 0), "radius": 0.01}),
		FxK.w(FxK.mark("d_ripple", 0.7, Color(0.7, 0.85, 1.0), 1.0, 0.7), {"delay": 0.3}), FxK.w(FxK.sound("drip", -10.0, 0.25), {"delay": 0.3})])
	d["bubbles"] = FxK.fx("water", "Bubbles", "a pool of blood simmering (what the Hierophant's rain leaves)", [
		FxK.bubbles("$", 10, 0.14, 1.1)])
	d["heal_water"] = FxK.fx("water", "Healing draught", "drinking a flask", [
		FxK.rise(Color(1.0, 0.82, 0.4), 18, 0.1, 1.0, 1.8, 0.5), FxK.sparkles(Color(1.0, 0.9, 0.6), 8, 0.16, 0.7, 0.6), FxK.ring(Color(1.0, 0.8, 0.35), 1.6, 0.3),
		FxK.flash(Color(1.0, 0.8, 0.4), 1.6, 4.0, 0.3)])

	# ---- earth -----------------------------------------------------------------------------------
	d["rock_spikes"] = FxK.fx("earth", "Stone spikes", "a golem's fists driving rock up out of the floor", [
		FxK.spikes("fx_rock_spikes", 1.8, 1, 0.0, 0.9), FxK.debris("rock", FxK.STONE, 6, 4.0, 5.0, 0.18), FxK.dust(8, 0.7, 5.0, 0.3),
		FxK.mark("d_cracks", 2.4, Color(1, 1, 1), 16.0), FxK.shake(0.2), FxK.sound("crumble", -6.0, 0.1, 1.25)])
	d["root_spikes"] = FxK.fx("earth", "Root spikes", "the Ascended's roots bursting up under you", [
		FxK.spikes("fx_root_spikes", 2.1, 1, 0.0, 0.8), FxK.leaves(Color(0.6, 0.5, 0.7), 6, 0.14, 3.0), FxK.dust(6, 0.6, 4.0, 0.3, Color(0.35, 0.3, 0.38, 0.4)),
		FxK.mark("d_roots", 2.6, Color(0.7, 0.45, 1.0), 3.0, 1.4), FxK.flash(FxK.HEX, 1.6, 5.0, 0.3), FxK.sound("roots", -3.0, 0.1)])
	d["quake"] = FxK.fx("earth", "Tremor", "a boss crossing into its next phase: the room shakes", [
		FxK.dust(18, 1.2, 10.0, 1.0), FxK.w(FxK.smoke(FxK.DUST, 8, 0.6, 1.2, 0.3, -1.5), {"shape": "box", "box": Vector3(5, 0.2, 5), "at": Vector3(0, 4.0, 0)}),
		FxK.mark("d_cracks", 5.0, Color(1, 1, 1), 30.0), FxK.shake(0.6), FxK.w(FxK.shake(0.4), {"delay": 0.3}), FxK.w(FxK.shake(0.3), {"delay": 0.6}),
		FxK.rumble(0.8, 1.0, 0.8), FxK.sound("collapse", -4.0, 0.05)])
	d["dust_fall"] = FxK.fx("earth", "Grit from the roof", "grit off the roof after a heavy blow nearby, and as you drop into a floor", [
		FxK.w(FxK.smoke(FxK.DUST, 5, 0.4, 1.4, 0.3, -2.2), {"shape": "box", "box": Vector3(1.5, 0.1, 1.5), "at": Vector3(0, 3.8, 0)}),
		FxK.w(FxK.chips(FxK.STONE, 4, 1.0, 0.07), {"at": Vector3(0, 3.8, 0), "aim": false, "spread": 180.0})])
	d["crystal_burst"] = FxK.fx("earth", "Crystal shatters", "an Amethyst Golem's slam and what it calls down; a Crimsontaken's shard striking", [
		FxK.shards("$", 16, 7.0, 0.26), FxK.w(FxK.debris("shard", "$", 8, 5.0, 6.0, 0.24), {"glow": 1.4}), FxK.sparkles("$hot", 10, 0.18, 0.7, 0.6),
		FxK.flash("$", 3.0, 7.0, 0.25), FxK.sound("ice_shatter", -4.0, 0.1, 1.2)])

	# ---- wind ------------------------------------------------------------------------------------
	d["gust"] = FxK.fx("wind", "Gust", "wind across the town, a bat's swoop", [
		FxK.streaks(Color(0.85, 0.9, 0.9, 0.5), 12, 12.0, 0.8, 0.35), FxK.w(FxK.smoke(FxK.DUST, 3, 0.6, 0.6, 3.0, 0.1), {"aim": true, "spread": 15.0})])
	d["air_blast"] = FxK.fx("wind", "Blast of air", "the Red Hierophant's repelling slam throwing you back", [
		FxK.shock(5.0, 0.35, 0.07), FxK.ring(Color(0.9, 0.95, 1.0), 5.0, 0.3), FxK.dust(14, 0.9, 11.0, 0.5),
		# motes driven outward from the middle: the opposite of an implosion
		FxK.w(FxK.motes(Color(0.9, 0.95, 1.0), 22, 2.0, 0.09, 0.6, 0.0), {"shape": "ring", "radius": 0.8, "inner": 0.3, "pull": -26.0, "spread": 180.0}),
		FxK.shake(0.35), FxK.sound("whoosh", -3.0, 0.08)])
	d["cyclone"] = FxK.fx("wind", "Whirlwind", "the wake of a champion's or a boss's spin", [
		FxK.swirl(Color(0.85, 0.9, 0.9), 30, 1.8, 1.2, 0.7, 2.5, 0.12), FxK.w(FxK.swirl(FxK.DUST, 14, 1.4, 1.2, 0.8, 1.5, 0.5, "p_smoke2"), {"mode": "mix"}),
		FxK.sound("whoosh", -6.0, 0.1, 0.8)])
	d["implosion"] = FxK.fx("wind", "Implosion", "air rushing in as the Hierophant's well opens", [
		FxK.implode("$", 30, 3.2, 0.45, 0.14), FxK.w(FxK.shell("$", 0.3, 0.4, 3.0), {}), FxK.w(FxK.shock(0.6, 0.4, 0.08), {}), FxK.sound("gravity", -4.0, 0.08)])
	d["wind_blade"] = FxK.fx("wind", "Blade of wind", "the Gloom Champion's thrown glaive striking", [
		FxK.slash(Color(0.85, 0.95, 0.95), 2.6, 100.0, 0.2), FxK.w(FxK.streaks(Color(0.85, 0.95, 0.95), 8, 10.0, 0.6, 0.25), {})])

	# ---- dark ------------------------------------------------------------------------------------
	d["shadow_flame"] = FxK.fx("dark", "Shadow flame", "a cultist's hex bolt, or one of the Hierophant's ring, landing", [
		FxK.flames(FxK.HEX, 10, 0.5, 0.5, 2.0, 0.3), FxK.w(FxK.smoke(Color(0.12, 0.04, 0.2, 0.55), 4, 0.7, 0.9, 1.0, 0.6), {}), FxK.ring(FxK.HEX, 1.2, 0.2),
		FxK.flash(FxK.HEX, 2.0, 5.0, 0.2), FxK.sound("curse", -8.0, 0.1, 1.3)])
	d["dark_nova"] = FxK.fx("dark", "Dark nova", "the Red Hierophant's ring of hex bolts leaving its hands", [
		FxK.shell("$", 3.0, 0.3, 0.3), FxK.ring("$", 3.2, 0.3), FxK.w(FxK.smoke(Color(0.1, 0.03, 0.15, 0.5), 6, 1.0, 0.8, 2.5, 0.3), {}),
		FxK.flash("$", 3.0, 8.0, 0.25), FxK.sound("burst", -3.0, 0.08)])
	d["void_portal"] = FxK.fx("dark", "Void opens", "the Red Hierophant stepping out of the world; its gravity well opening", [
		FxK.mark("d_circle_summon", 3.4, FxK.HEX, 2.2, 2.4, 1.2), FxK.swirl(FxK.HEX, 30, 1.6, 1.6, 0.8, 0.6, 0.14), FxK.w(FxK.shell(FxK.DARK, 1.2, 1.4, 0.9), {}),
		FxK.w(FxK.smoke(Color(0.1, 0.03, 0.15, 0.5), 5, 1.0, 1.4, 0.6, 0.2), {}), FxK.sound("gravity", -5.0, 0.08, 1.2)])
	d["soul_drain"] = FxK.fx("dark", "Life drawn out", "a Vampiric foe's blow, the reanimated corpse drinking your embers", [
		FxK.beam(Color(0.9, 0.1, 0.2), 0.3, 0.45), FxK.w(FxK.motes(Color(1.0, 0.3, 0.35), 8, 2.0, 0.1, 0.5, 0.0), {}), FxK.sound("drain", -6.0, 0.1)])
	d["curse_mark"] = FxK.fx("dark", "Mark of the rite", "under a Deathless foe while it lies waiting to rise", [
		FxK.mark("d_circle_summon", 3.0, "$", 2.4, 2.2, 0.7), FxK.runes("$", 6, 0.26, 1.2, 1.1)])
	d["corruption"] = FxK.fx("dark", "Corruption spreads", "an Emerald Golem's slam; the floor of a rooting patch", [
		FxK.mark("d_roots", 4.5, "$", 5.0, 1.5), FxK.spores("$", 12, 0.2, 1.6, 1.2)])
	d["blood_rain"] = FxK.fx("dark", "Blood rain lands", "one drop of the Hierophant's rain hitting the floor", [
		FxK.w(FxK.streaks(Color(0.9, 0.1, 0.15), 4, 18.0, 1.0, 0.2), {"dir": Vector3.DOWN, "aim": false, "at": Vector3(0, 3.6, 0)}),
		FxK.w(FxK.drops(FxK.BLOOD, 14, 5.0, 0.09), {"delay": 0.18, "aim": false}), FxK.w(FxK.ring(Color(0.9, 0.1, 0.15), 1.8, 0.25), {"delay": 0.18}),
		FxK.w(FxK.mark("d_blood", 2.2, Color(1, 1, 1), 16.0), {"delay": 0.18, "blood": true})])
	d["tendrils"] = FxK.fx("dark", "Shadow tendrils", "the Ascended's grasp coming up out of the floor to hold you (the patch stays a moment and holds whoever steps in)", [
		FxK.spikes("fx_root_spikes", 1.3, 3, 0.9, 1.2), FxK.mark("d_roots", 3.0, FxK.DARK, 3.0, 1.6), FxK.wisps(FxK.DARK, 6, 0.5, 1.0)])

	# ---- light -----------------------------------------------------------------------------------
	d["holy_beam"] = FxK.fx("light", "Beam from above", "the Pit Warden's and the Ascended's judgment: a line of light from above", [
		FxK.pillar(FxK.HOLY, 0.8, 12.0, 0.8, 3.6), FxK.mark("d_circle_holy", 3.2, FxK.HOLY, 1.8, 2.6, 0.4), FxK.sparkles(FxK.HOLY, 14, 0.2, 0.8, 0.9),
		FxK.ring(FxK.HOLY, 2.8, 0.3), FxK.flash(FxK.HOLY, 5.0, 11.0, 0.5), FxK.pflash(FxK.HOLY, 0.18, 0.25), FxK.sound("holy", -3.0, 0.05)])
	d["heal_light"] = FxK.fx("light", "Healing light", "resting at an Ember Well; standing where a boss fell", [
		FxK.pillar(Color(0.6, 1.0, 0.7), 0.4, 3.2, 0.7, 1.1), FxK.rise(Color(0.6, 1.0, 0.7), 14, 0.1, 1.0, 2.0, 0.5), FxK.ring(Color(0.6, 1.0, 0.7), 1.4, 0.3),
		FxK.sound("heal", -5.0, 0.05)])
	d["bless"] = FxK.fx("light", "Blessing", "the moment you are Blessed (leaving an Ember Well rested)", [
		FxK.sparkles(FxK.HOLY, 14, 0.2, 0.9, 0.7), FxK.w(FxK.ring(FxK.HOLY, 1.6, 0.35), {}), FxK.mark("d_circle_holy", 2.2, FxK.HOLY, 1.4, 1.8, 0.5),
		FxK.sound("buff", -6.0, 0.03, 1.15)])
	d["level_up"] = FxK.fx("light", "Level up", "gaining a level", [
		FxK.pillar(FxK.HOT, 0.7, 8.0, 1.1, 2.2), FxK.ring(FxK.HOT, 4.0, 0.5), FxK.w(FxK.ring(FxK.FIRE, 6.0, 0.7), {"delay": 0.15}),
		FxK.rise(FxK.HOT, 40, 0.11, 1.4, 4.0, 0.6), FxK.sparkles(FxK.HOT, 16, 0.22, 1.0, 0.9), FxK.mark("d_circle_holy", 3.6, FxK.HOT, 2.2, 2.2, 0.5),
		FxK.flash(FxK.HOT, 4.0, 10.0, 0.6), FxK.pflash(FxK.HOT, 0.15, 0.3), FxK.rumble(0.3, 0.5, 0.3)])
	d["radiant_burst"] = FxK.fx("light", "Radiant burst", "the Unwritten's Unmaking letting go", [
		FxK.shell(white, 4.0, 0.35, 0.3), FxK.ring(FxK.HOLY, 4.4, 0.35), FxK.sparkles(white, 20, 0.22, 0.7, 1.4), FxK.flash(white, 6.0, 12.0, 0.3),
		FxK.pflash(white, 0.3, 0.2), FxK.sound("holy", -2.0, 0.05, 1.2)])

	# ---- arcane ----------------------------------------------------------------------------------
	d["magic_circle"] = FxK.fx("arcane", "Casting circle", "under a caster for as long as the spell takes", [
		FxK.mark("d_circle_arcane", 3.0, "$", 1.6, 2.4, 1.0), FxK.runes("$", 5, 0.24, 1.2, 1.0)])
	d["rune_burst"] = FxK.fx("arcane", "Runes scatter", "a Runed elite struck; the Ascended's orbs loosed; the floor of a sundering patch", [
		FxK.w(FxK.runes("$", 8, 0.3, 0.9, 0.5), {"speed": [1.5, 3.5], "spread": 180.0}), FxK.ring("$", 1.4, 0.2)])
	d["arcane_hit"] = FxK.fx("arcane", "Arcane bolt strikes", "the Hierophant's bolts and the Ascended's orbs landing; where a turning beam burns; each foe as the Unmaking lets go", [
		FxK.motes("$", 12, 5.0, 0.14, 0.35, 0.0), FxK.ring("$", 1.1, 0.2), FxK.w(FxK.runes("$hot", 2, 0.22, 0.6, 0.3), {}), FxK.flash("$", 2.0, 5.0, 0.18)])
	d["mana_burst"] = FxK.fx("arcane", "Burst of power", "the Unwritten's heavy attack", [
		FxK.shell("$", 4.4, 0.35, 0.3), FxK.ring("$", 4.4, 0.4), FxK.motes("$", 48, 7.0, 0.2, 0.7, -1.0), FxK.mark("d_circle_arcane", 5.0, "$", 1.4, 2.0, 1.5),
		FxK.flash("$", 4.0, 10.0, 0.3), FxK.shock(4.4, 0.35, 0.05), FxK.sound("burst", -4.0, 0.05)])
	d["summon"] = FxK.fx("arcane", "Summoning", "a cultist or a boss calling something up", [
		FxK.mark("d_circle_summon", 2.8, "$", 1.8, 2.4, 0.9), FxK.pillar("$", 0.55, 4.0, 0.7, 2.2), FxK.w(FxK.smoke(Color(0.1, 0.05, 0.14, 0.5), 5, 0.9, 1.0, 1.0, 0.5), {}),
		FxK.rise("$hot", 12, 0.1, 0.9, 2.0, 0.5), FxK.flash("$", 2.0, 6.0, 0.3)])
	d["time_stop"] = FxK.fx("arcane", "Time stops", "the Unwritten's Unmaking taking hold", [
		FxK.shock(14.0, 0.9, 0.07), FxK.ring(Color(0.6, 0.8, 1.0), 14.0, 0.9), FxK.mark("d_circle_arcane", 9.0, Color(0.6, 0.8, 1.0), 3.2, 1.8, 0.15),
		FxK.pflash(Color(0.7, 0.85, 1.0), 0.25, 0.3), FxK.post("barrel", -0.25, 0.6), FxK.post("chroma", 0.8, 0.6), FxK.sound("time_stop", -1.0, 0.0)])
	d["time_resume"] = FxK.fx("arcane", "Time resumes", "the held moment letting go", [
		FxK.ring(Color(0.6, 0.8, 1.0), 10.0, 0.5), FxK.post("barrel", 0.2, 0.4), FxK.post("glitch", 0.5, 0.25), FxK.sound("time_stop", -5.0, 0.0, 1.6)])
	d["rift"] = FxK.fx("arcane", "Tear in the air", "the Dive opening under you; the air round the Ascended each time it is unbound", [
		FxK.w(FxK.bolt(FxK.HEX, 0.1, 0.4, 2, 0.3), {"local_arc": 2.2}), FxK.w(FxK.bolt(FxK.TEAL, 0.08, 0.4, 1, 0.3), {"local_arc": 2.2}),
		FxK.shell(FxK.HEX, 1.6, 0.4, 0.4), FxK.post("glitch", 0.7, 0.35), FxK.post("chroma", 0.6, 0.35), FxK.sound("teleport", -4.0, 0.1, 0.7)])
	d["portal"] = FxK.fx("arcane", "Way opens", "the rootway down waking as you step in", [
		FxK.swirl("$", 36, 1.4, 1.6, 0.9, 3.0, 0.13), FxK.pillar("$", 0.9, 6.0, 1.4, 2.2), FxK.mark("d_circle_arcane", 3.4, "$", 2.0, 2.2, 1.4),
		FxK.flash("$", 3.0, 8.0, 1.0)])
	return d
