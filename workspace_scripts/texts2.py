#!/usr/bin/env python3
"""texts2.py : the "where the game uses it" line of every effect whose line did not match the code, put right.
Each line below was checked against the call sites (fx_sites.py, fx_strict.py, attack_users.py, shot_traits.py)."""
import glob
import re
import sys

USE = {
    # melee
    "hit_flesh": "a blow lands on something that bleeds (goblins, cultists, bats, the Taken, the Red Hierophant)",
    "hit_stone": "a blow lands on a golem",
    "hit_metal": "a blow lands on plate (the Pit Warden and the two champions)",
    "hit_plant": "a blow lands on a spore pod, a Mycelial Beastfolk or the Ascended",
    "slash_spin": "a full-circle swing: the Nightfox's pounce landing",
    "block": "a blow soaked by a ward: yours from an Ember Well, or a Warded foe's",
    "ground_slam": "a golem's slam, and under any big area blow from a boss, a champion or a golem",
    "slam_small": "a slime's hop or a Beastfolk's pounce landing; any small area blow",
    "charge_up": "the wind-up of a big blow from a boss, a champion or anything large; your Ember Art coming ready",
    # ranged
    "proj_hit": "a Spore-ridden elite's shot landing (the plain burst a shot with no look of its own gets)",
    "ricochet": "a slinger's stone glancing off a wall",
    "proj_split": "each of a Crimsontaken's shards breaking in two",
    "proj_explode": "a Horned Skull's spit bursting where it lands",
    # damage
    "death_ash": "anything of flesh, or in plate, dying: the body burns away into embers",
    "death_crumble": "a golem breaking into rubble and gem shards (a Dragon Crab's shell goes the same way, and so does anything killed frozen)",
    "death_spores": "a spore pod or a Mycelial Beastfolk dying: the network takes it back",
    # fire
    "fire_hit": "a Horned Skull's spit, one of a ring of fire bolts, or a Burning elite's shot landing",
    "fire_pillar": "the Pit Warden's or the Ascended's leap coming down; what an Obsidian Golem calls down",
    "fire_nova": "a Burning elite dying; the Crimson Ascendant's and the Ascended's ring of fire bolts leaving their hands; the Cinderstorm going out",
    "fire_ground": "the flames standing on burning ground (what meteors, kegs, fire leaps and Burning elites leave behind)",
    "ember_burst": "the Emberbrand striking",
    # ice
    "ice_hit": "a ghost's chill landing; a Rimebound elite's shot striking",
    "ice_spikes": "something killed while frozen: it shatters, and ice stands where it stood",
    "ice_ring": "a Frost Golem's slam: a circle of ice bursting up round it",
    "icicle": "each icicle a Frost Golem calls down, as it hits the floor",
    "snow_puff": "running steps in the snow of Lastlight",
    # lightning
    "lightning_strike": "what a Topaz Golem calls down",
    "chain_zap": "lightning jumping from one body to the next (a Charged elite's bolts, shock among the drenched); the bolts that fall in a lightning field",
    "spark_nova": "a Charged elite letting go of what it has built up; a Topaz Golem's slam",
    "static_crackle": "the floor of a lightning field; a Charged elite's bolt landing",
    # water
    "splash": "whatever a Sapphire Golem drenches; the end of a roll on rain-wet ground or in a puddle",
    "water_burst": "a Sapphire Golem's slam, and what it calls down",
    "bubbles": "a pool of blood simmering (what the Hierophant's rain leaves)",
    # earth
    "quake": "a boss crossing into its next phase: the room shakes",
    "dust_fall": "grit off the roof after a heavy blow nearby, and as you drop into a floor",
    "crystal_burst": "an Amethyst Golem's slam and what it calls down; a Crimsontaken's shard striking",
    # wind
    "air_blast": "the Red Hierophant's repelling slam throwing you back",
    "cyclone": "the wake of a champion's or a boss's spin",
    "wind_blade": "the Gloom Champion's thrown glaive striking",
    # dark
    "shadow_flame": "a cultist's hex bolt, or one of the Hierophant's ring, landing",
    "dark_nova": "the Red Hierophant's ring of hex bolts leaving its hands",
    "void_portal": "the Red Hierophant stepping out of the world; its gravity well opening",
    "curse_mark": "under a Deathless foe while it lies waiting to rise",
    "corruption": "an Emerald Golem's slam; the floor of a rooting patch",
    "tendrils": "the Ascended's grasp coming up out of the floor to hold you",
    # light
    "holy_beam": "the Pit Warden's and the Ascended's judgment: a line of light from above",
    "bless": "the moment you are Blessed (leaving an Ember Well rested)",
    # arcane
    "rune_burst": "a Runed elite struck; the Ascended's orbs loosed; the floor of a sundering patch",
    "arcane_hit": "the Hierophant's bolts and the Ascended's orbs landing; where a turning beam burns; each foe as the Unmaking lets go",
    # state
    "st_regen": "Mending while it lasts (after a flask); the floor of healing ground",
    "st_cleanse": "afflictions washed off (a flask does this, and so does resting at a well)",
    # move
    "footprint": "left behind in the earth of Lastlight and on the floor of the Root; fades with time",
    "land": "feet planting as a roll ends",
    "blink_out": "the Nightfox vanishing into Gloamstep",
    "blink_in": "where the Red Hierophant steps back into the world",
    # change
    "revive": "Kindled Heart catching you at the edge of death",
    # break
    "break_wood": "a crate smashed; an ember keg's staves as it goes up",
    "break_mushroom": "a glowing mushroom cluster cut down; a spore pod's or an Emerald Golem's glob bursting where it lands",
    "keg_fuse": "an ember keg that has been struck: a moment to get clear; a Volatile foe's body before it goes off",
    # world
    "rain_splash": "rain hitting the ground near you; running steps on wet ground",
    "amb_spores": "the Root; and inside every spore cloud",
    "amb_fireflies": "the Root, and Lastlight on a clear night",
    # horror
    "apparition": "a called ghost showing itself; what comes out of a haunted urn; phantoms seen through spore-sickness",
    "possess": "the body you left behind standing up as you come near",
    "necro_rise": "a Deathless foe pulling itself back together; a bone pile standing up",
    # reward
    "pickup_item": "picking up a flask",
}
done = set()
for f in sorted(glob.glob("/home/claude/ashroot/src/fx/defs/*.gd")):
    src = open(f, encoding="utf-8").read()

    def fix(m):
        eid = m.group(1)
        if eid not in USE:
            return m.group(0)
        if '"' in USE[eid]:
            sys.exit("quote in the text for " + eid)
        done.add(eid)
        return '%s"%s"' % (m.group(2), USE[eid])
    new = re.sub(r'(?m)^(?=\td\["([a-z0-9_]+)"\] = FxK\.fx\()', lambda m: m.group(0), src)
    new = re.sub(r'd\["([a-z0-9_]+)"\] = (FxK\.fx\("[a-z]+",\s*"[^"]*",\s*)"[^"]*"',
                 lambda m: 'd["%s"] = %s"%s"' % (m.group(1), m.group(2), USE[m.group(1)]) if (m.group(1) in USE and not done.add(m.group(1))) else m.group(0), new)
    if new != src:
        open(f, "w", encoding="utf-8").write(new)
missed = sorted(set(USE) - done)
print("%d texts set%s" % (len(done), "; NOT FOUND: " + ", ".join(missed) if missed else ""))
