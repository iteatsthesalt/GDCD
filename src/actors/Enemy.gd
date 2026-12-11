class_name Enemy
extends Actor
## Data-driven enemies, beasts and bosses. Every attack is telegraphed on the ground for exactly
## as long as its wind-up lasts; clip start / hit times were measured from the Meshy animation
## clips themselves (tools/anim_timing.py), so the blow lands when the weapon does.

enum St { SLEEP, CHASE, WINDUP, RECOVER, STAGGER, DEAD, COWED, CINEMATIC }

const RED := Color(1.0, 0.22, 0.18)
const FIRE := Color(1.0, 0.55, 0.15)
const VENOM := Color(0.5, 1.0, 0.35)
const HEX := Color(0.75, 0.4, 1.0)
const ICE := Color(0.5, 0.85, 1.0)
const BOLT := Color(1.0, 0.9, 0.35)

# --- attack library (clip times in seconds inside the Meshy clip) -------------------------------
const A_STAB := {"name": "stab", "anim": "attack2", "from": 0.12, "hits": [0.5], "end": 0.95, "speed": 0.9, "kind": "arc",
	"reach": 1.8, "angle": 100.0, "dmg": 1.0, "range": 1.7, "cd": 1.2, "lunge": 1.8}
const A_SLING := {"name": "sling", "anim": "throw", "from": 2.75, "hits": [3.48], "end": 4.2, "speed": 1.15, "kind": "proj",
	"dmg": 1.0, "range": 12.0, "min_range": 2.5, "cd": 2.4, "proj": {"speed": 13.0, "color": Color(0.85, 0.8, 0.7), "look": "stone", "bounces": 1}}
const A_CLEAVE := {"name": "cleave", "anim": "attack1", "from": 0.35, "hits": [1.07], "end": 1.6, "speed": 1.1, "kind": "arc",
	"reach": 2.3, "angle": 120.0, "dmg": 1.2, "range": 2.1, "cd": 1.9, "lunge": 1.2}
const A_JAB := {"name": "jab", "anim": "attack2", "from": 0.12, "hits": [0.5], "end": 1.0, "speed": 0.8, "kind": "arc",
	"reach": 2.0, "angle": 80.0, "dmg": 0.8, "range": 1.9, "cd": 1.3, "lunge": 1.0}
const A_BOWSHOT := {"name": "shot", "anim": "shoot", "from": 1.7, "hits": [2.67], "end": 3.3, "speed": 1.2, "kind": "proj",
	"dmg": 1.0, "range": 15.0, "min_range": 3.0, "cd": 2.8, "aim_line": true, "proj": {"speed": 20.0, "color": Color(0.95, 0.9, 0.8), "radius": 0.3, "look": "arrow"}}
const A_HEXBOLT := {"name": "hex", "anim": "cast1", "from": 0.1, "hits": [0.57], "end": 1.3, "speed": 0.75, "kind": "proj",
	"dmg": 1.0, "range": 13.0, "cd": 2.6, "color": HEX, "proj": {"speed": 8.5, "color": HEX, "homing": 1.7, "effect": "weak", "radius": 0.5, "look": "hex"}}
const A_CALL := {"name": "call", "anim": "summon", "from": 0.4, "hits": [1.22], "end": 1.75, "speed": 1.0, "kind": "summon",
	"range": 16.0, "cd": 9.0, "color": HEX, "no_los": true, "summon": {"type": "ghost", "count": 1, "max": 2}}
const A_CHILL := {"name": "chill", "anim": "", "len": 1.0, "from": 0.0, "hits": [0.6], "end": 1.0, "speed": 1.0, "kind": "circle",
	"radius": 1.9, "dmg": 1.0, "range": 1.5, "cd": 1.6, "effect": "chill", "color": ICE, "fx": "ice_hit"}
const A_HOP := {"name": "hop", "anim": "", "len": 0.95, "from": 0.0, "hits": [0.75], "end": 0.95, "speed": 1.0, "kind": "leap",
	"radius": 1.5, "dmg": 1.0, "range": 4.2, "cd": 1.0, "color": Color(0.3, 1.0, 0.9), "fx": "slam_small"}
const A_SWOOP := {"name": "swoop", "anim": "", "len": 1.0, "from": 0.0, "hits": [0.55], "end": 1.0, "speed": 1.0, "kind": "dash",
	"length": 7.0, "width": 1.2, "dash_time": 0.3, "dmg": 1.0, "range": 7.0, "min_range": 2.5, "cd": 2.4, "fx": "gust"}
const A_SPORELOB := {"name": "lob", "anim": "", "len": 1.2, "from": 0.0, "hits": [0.7], "end": 1.2, "speed": 1.0, "kind": "lob",
	"dmg": 0.8, "range": 12.0, "cd": 3.2, "color": VENOM, "no_los": true,
	"lob": {"air": 1.0, "radius": 2.2, "linger": 3.5, "dps": 5.0, "effect": "poison", "drop": "glob", "fx": "break_mushroom"}}
const A_FIRESPIT := {"name": "spit", "anim": "", "len": 0.9, "from": 0.0, "hits": [0.55], "end": 0.9, "speed": 1.0, "kind": "proj",
	"dmg": 1.0, "range": 12.0, "cd": 2.2, "color": FIRE, "proj": {"speed": 11.0, "color": FIRE, "effect": "burn", "look": "fire", "blast": 1.5}}
const A_TAKEN_SLASH := {"name": "slash", "anim": "attack2", "from": 0.1, "hits": [0.5], "end": 1.05, "speed": 0.85, "kind": "arc",
	"reach": 2.5, "angle": 120.0, "dmg": 1.0, "range": 2.2, "cd": 1.3, "lunge": 1.5}
const A_TAKEN_LUNGE := {"name": "lunge", "anim": "attack1", "from": 0.3, "hits": [1.07], "end": 1.6, "speed": 1.0, "kind": "dash",
	"length": 6.0, "width": 1.6, "dash_time": 0.26, "dmg": 1.5, "range": 6.5, "min_range": 3.0, "cd": 4.5}
const A_SHARD := {"name": "shard", "anim": "throw", "from": 2.75, "hits": [3.48], "end": 4.2, "speed": 1.2, "kind": "proj",
	"dmg": 0.9, "range": 10.0, "min_range": 4.0, "cd": 5.0, "color": Color(1.0, 0.2, 0.25),
	"proj": {"speed": 15.0, "color": Color(1.0, 0.2, 0.25), "effect": "burn", "count": 3, "spread": 22.0, "look": "shard", "split": 2}}
const A_SWIPE := {"name": "swipe", "anim": "attack2", "from": 0.1, "hits": [0.5], "end": 1.05, "speed": 0.8, "kind": "arc",
	"reach": 2.8, "angle": 140.0, "dmg": 1.0, "range": 2.4, "cd": 1.5, "lunge": 1.2, "effect": "poison", "color": VENOM}
const A_POUNCE := {"name": "pounce", "anim": "attack1", "from": 0.3, "hits": [1.07], "end": 1.6, "speed": 1.0, "kind": "leap",
	"radius": 2.4, "dmg": 1.4, "range": 7.5, "min_range": 3.5, "cd": 5.0, "effect": "poison", "color": VENOM, "fx": "slam_small"}
const A_GOLEM_PUNCH := {"name": "punch", "anim": "attack1", "from": 0.55, "hits": [1.5], "end": 1.83, "speed": 1.05, "kind": "arc",
	"reach": 3.2, "angle": 130.0, "dmg": 1.0, "kb": 9.0, "range": 2.9, "cd": 2.0, "lunge": 1.0}
const A_GOLEM_SLAM := {"name": "slam", "anim": "slam", "from": 0.7, "hits": [1.63], "end": 2.6, "speed": 1.0, "kind": "circle",
	"radius": 4.2, "dmg": 1.4, "kb": 10.0, "range": 3.6, "cd": 5.5, "element_zone": true, "sfx_hit": "slam", "fx": "ground_slam", "quake": 1.0}
const A_GOLEM_FISTS := {"name": "fists", "anim": "attack2", "from": 0.5, "hits": [1.35], "end": 2.2, "speed": 1.0, "kind": "line",
	"length": 5.5, "width": 2.2, "dmg": 1.2, "kb": 8.0, "range": 5.0, "min_range": 2.2, "cd": 4.0, "fx": "rock_spikes"}
const A_BOSS_SLASH := {"name": "slash", "anim": "attack1", "from": 0.35, "hits": [1.15], "end": 1.8, "speed": 1.1, "kind": "arc",
	"reach": 3.5, "angle": 150.0, "dmg": 1.0, "kb": 7.0, "range": 3.1, "cd": 1.6, "lunge": 1.6}
const A_BOSS_COMBO := {"name": "combo", "anim": "combo", "from": 0.25, "hits": [0.75, 1.52, 2.25], "end": 3.0, "speed": 1.15, "kind": "arc",
	"reach": 3.3, "angle": 125.0, "dmg": 0.8, "range": 3.4, "cd": 5.0, "lunge": 2.2}
const A_BOSS_SPIN := {"name": "spin", "anim": "spin", "from": 0.2, "hits": [0.7, 1.0, 1.3], "end": 2.0, "speed": 1.0, "kind": "circle",
	"radius": 3.7, "dmg": 0.7, "kb": 6.0, "range": 3.2, "cd": 6.0, "fx": "cyclone"}
const A_BOSS_JUDGMENT := {"name": "judgment", "anim": "sweep", "from": 0.3, "hits": [0.97], "end": 2.1, "speed": 0.85, "kind": "line",
	"length": 10.0, "width": 2.4, "dmg": 1.3, "kb": 8.0, "range": 10.0, "min_range": 3.5, "cd": 6.5, "sfx_hit": "slam", "fx": "holy_beam", "effect": "stun"}
const A_BOSS_LEAP := {"name": "leap", "anim": "slam", "from": 0.7, "hits": [1.63], "end": 2.6, "speed": 1.05, "kind": "leap",
	"radius": 4.2, "dmg": 1.5, "kb": 9.0, "range": 11.0, "min_range": 4.5, "cd": 8.0, "zone": {"life": 4.0, "dps": 8.0, "effect": "burn", "color": FIRE, "radius": 3.2}, "sfx_hit": "slam", "fx": "fire_pillar", "quake": 1.5}
const A_BOSS_NOVA := {"name": "nova", "anim": "cast", "from": 0.05, "hits": [0.6], "end": 1.6, "speed": 0.8, "kind": "nova",
	"dmg": 0.7, "range": 12.0, "cd": 7.0, "color": FIRE, "no_los": true, "fx": "fire_nova", "spiral": 0.7, "proj": {"speed": 8.0, "color": FIRE, "effect": "burn", "count": 12, "look": "fire"}}
const A_PRIEST_BOLTS := {"name": "bolts", "anim": "cast1", "from": 0.1, "hits": [0.57], "end": 1.3, "speed": 0.8, "kind": "proj",
	"dmg": 0.8, "range": 16.0, "cd": 2.2, "color": HEX, "proj": {"speed": 9.5, "color": Color(1.0, 0.25, 0.4), "homing": 1.3, "count": 3, "spread": 28.0, "radius": 0.5, "look": "arcane", "effect": "curse"}}
const A_PRIEST_NOVA := {"name": "nova", "anim": "cast2", "from": 0.13, "hits": [0.48], "end": 1.4, "speed": 0.6, "kind": "nova",
	"dmg": 0.7, "range": 9.0, "cd": 6.0, "color": Color(1.0, 0.25, 0.4), "no_los": true, "fx": "dark_nova", "proj": {"speed": 7.5, "color": Color(1.0, 0.25, 0.4), "count": 14, "look": "hex", "weave": 0.8}}
const A_PRIEST_RAIN := {"name": "rain", "anim": "summon", "from": 0.4, "hits": [1.22], "end": 1.75, "speed": 1.0, "kind": "lob",
	"dmg": 1.0, "range": 18.0, "cd": 7.5, "color": Color(1.0, 0.2, 0.3), "no_los": true,
	"lob": {"air": 1.1, "radius": 2.4, "linger": 3.0, "dps": 5.0, "effect": "bleed", "count": 5, "scatter": 5.0, "drop": "blood", "fx": "blood_rain"}}
const A_PRIEST_SLAM := {"name": "repel", "anim": "slam", "from": 0.9, "hits": [1.63], "end": 2.4, "speed": 1.2, "kind": "circle",
	"radius": 4.4, "dmg": 1.0, "kb": 14.0, "range": 3.4, "cd": 5.0, "color": HEX, "sfx_hit": "slam", "fx": "air_blast"}
const A_PRIEST_BLINK := {"name": "blink", "anim": "cast2", "from": 0.13, "hits": [0.48], "end": 0.9, "speed": 1.2, "kind": "blink",
	"range": 4.5, "cd": 6.0, "color": HEX, "no_los": true}
const A_PRIEST_CALL := {"name": "call", "anim": "summon", "from": 0.4, "hits": [1.22], "end": 1.75, "speed": 1.0, "kind": "summon",
	"range": 30.0, "cd": 16.0, "color": HEX, "no_los": true, "summon": {"type": "ghost", "count": 2, "max": 4}}
const A_ROOT_SPIKES := {"name": "roots", "anim": "cast", "from": 0.05, "hits": [0.6], "end": 1.6, "speed": 0.7, "kind": "lob",
	"dmg": 1.1, "range": 16.0, "cd": 6.0, "color": Color(0.3, 1.0, 0.85), "no_los": true, "phase_min": 1,
	"lob": {"air": 0.8, "radius": 2.0, "linger": 0.0, "dps": 0.0, "effect": "slow", "count": 6, "scatter": 6.0, "chase": true, "drop": "none", "fx": "root_spikes"}}
const A_ASC_CALL := {"name": "call", "anim": "taunt", "from": 0.8, "hits": [2.12], "end": 3.0, "speed": 1.3, "kind": "summon",
	"range": 30.0, "cd": 24.0, "color": Color(0.3, 1.0, 0.85), "no_los": true, "phase_min": 1, "summon": {"type": "gloomtaken", "count": 2, "max": 2}}
const A_CRAB_PINCH := {"name": "pinch", "anim": "", "len": 0.8, "from": 0.0, "hits": [0.45], "end": 0.8, "speed": 1.0, "kind": "arc",
	"reach": 1.8, "angle": 100.0, "dmg": 1.0, "range": 1.6, "cd": 1.3, "lunge": 0.8}
const A_CORPSE_SLASH := {"name": "slash", "anim": "attack1", "from": 0.45, "hits": [0.8], "end": 1.3, "speed": 0.8, "kind": "arc",
	"reach": 2.6, "angle": 120.0, "dmg": 1.0, "range": 2.3, "cd": 1.4, "lunge": 1.6}
const A_CORPSE_HEAVY := {"name": "heavy", "anim": "heavy", "from": 0.4, "hits": [1.15], "end": 1.6, "speed": 1.0, "kind": "arc",
	"reach": 3.2, "angle": 160.0, "dmg": 1.6, "kb": 8.0, "range": 2.8, "cd": 4.0, "lunge": 1.8, "effect": "bleed"}
## The Gloom Champion throws its blade; it cuts on the way out and again on the way back.
const A_GLAIVE := {"name": "glaive", "anim": "sweep", "from": 0.3, "hits": [0.97], "end": 2.1, "speed": 1.0, "kind": "proj",
	"dmg": 0.8, "range": 12.0, "min_range": 4.5, "cd": 7.5, "color": Color(0.2, 0.95, 0.85), "aim_line": true,
	"proj": {"speed": 13.0, "color": Color(0.2, 0.95, 0.85), "look": "blade", "back": true, "pierce": true, "life": 1.6, "radius": 0.7}}
## Every golem can call its element down on someone who keeps their distance (see ELEMENTS).
const A_GOLEM_CALL := {"name": "call", "anim": "roar", "from": 0.2, "hits": [1.0], "end": 1.9, "speed": 1.0, "kind": "lob",
	"dmg": 0.9, "range": 13.0, "min_range": 5.0, "cd": 8.5, "element_lob": true,
	"lob": {"air": 0.95, "radius": 1.9, "linger": 0.0, "dps": 4.0, "effect": "", "count": 3, "scatter": 3.5}}
const A_BOSS_METEORS := {"name": "meteors", "anim": "cast", "from": 0.05, "hits": [0.6], "end": 1.6, "speed": 0.75, "kind": "lob",
	"dmg": 1.2, "range": 18.0, "min_range": 4.0, "cd": 11.0, "color": FIRE, "no_los": true, "phase_min": 1,
	"lob": {"air": 1.35, "radius": 2.6, "linger": 3.0, "dps": 6.0, "effect": "burn", "count": 5, "scatter": 7.0, "drop": "meteor", "fx": "fire_explosion", "crater": true}}
const A_PRIEST_WELL := {"name": "well", "anim": "cast2", "from": 0.13, "hits": [0.48], "end": 1.4, "speed": 0.6, "kind": "lob",
	"dmg": 0.4, "range": 16.0, "cd": 14.0, "color": HEX, "no_los": true, "phase_min": 1,
	"lob": {"air": 0.9, "radius": 2.2, "linger": 4.5, "dps": 2.0, "effect": "pull", "count": 1, "zone_radius": 5.5, "drop": "none", "fx": "void_portal"}}
const A_ASC_GRASP := {"name": "grasp", "anim": "cast", "from": 0.05, "hits": [0.6], "end": 1.6, "speed": 0.9, "kind": "lob",
	"dmg": 0.5, "range": 14.0, "min_range": 4.0, "cd": 11.0, "color": Color(0.55, 0.3, 0.9), "no_los": true,
	"lob": {"air": 0.85, "radius": 2.0, "linger": 2.0, "dps": 0.0, "effect": "root", "count": 1, "drop": "none", "fx": "tendrils"}}
const A_ASC_ORBS := {"name": "orbs", "anim": "cast", "from": 0.05, "hits": [0.6], "end": 1.6, "speed": 0.8, "kind": "nova",
	"dmg": 0.6, "range": 12.0, "cd": 13.0, "color": Color(0.3, 1.0, 0.85), "no_los": true, "phase_min": 1, "fx": "rune_burst",
	"proj": {"speed": 9.0, "color": Color(0.3, 1.0, 0.85), "count": 5, "orbit": 2.8, "orbit_time": 3.2, "look": "arcane", "life": 2.6, "radius": 0.5}}
const A_ASC_BEAMS := {"name": "beams", "anim": "taunt", "from": 0.8, "hits": [2.12], "end": 3.0, "speed": 1.3, "kind": "beams",
	"dmg": 0.55, "range": 14.0, "cd": 18.0, "color": Color(0.3, 1.0, 0.85), "no_los": true, "phase_min": 2,
	"beams": {"count": 3, "length": 9.0, "time": 4.5, "turn": 0.85}}

## What a golem's element does: the status it leaves, what its slam throws up, what its call sends
## down and how that lands, and how long the ground keeps it.
const ELEMENTS := {
	"poison": {"slam": "corruption", "drop": "glob", "land": "break_mushroom", "linger": 3.0},
	"weak": {"slam": "crystal_burst", "drop": "rock", "land": "crystal_burst", "linger": 0.0},
	"wet": {"slam": "water_burst", "drop": "none", "land": "water_burst", "linger": 5.0},
	"burn": {"slam": "lava_cracks", "drop": "rock", "land": "fire_pillar", "linger": 2.5},
	"shock": {"slam": "spark_nova", "drop": "none", "land": "lightning_strike", "linger": 0.0},
	"chill": {"slam": "ice_ring", "drop": "icicle", "land": "icicle", "linger": 0.0},
}
## What each kind of thing is made of: how a blow on it looks and sounds, how it dies, and what
## cannot take hold of it (bone does not bleed, stone cannot be poisoned ...).
const MATS := {"goblin": "flesh", "slinger": "flesh", "skeleton": "bone", "archer": "bone", "cultist": "flesh", "ghost": "ghost",
	"slime": "goo", "slimelet": "goo", "bat": "flesh", "sporepod": "plant", "skull": "bone", "gloomtaken": "flesh", "crimsontaken": "flesh",
	"beastfolk": "plant", "crab": "chitin", "corpse": "flesh", "warden": "metal", "priest": "flesh", "ascended": "plant",
	"champion_gloom": "metal", "champion_crimson": "metal", "demon_lava": "stone",
	"drixelax": "flesh", "barkhulk": "plant", "imp": "flesh", "mosscap": "plant", "mossbound": "metal", "abbot": "plant",
	"wraith_archer": "ghost", "myc_warden": "plant", "flame_warden": "plant", "slime_behemoth": "goo", "claude_knight": "metal",
	"gearblade": "flesh", "valkyrie": "metal", "sillaex": "metal"}
const DEATHS := {"flesh": "death_ash", "bone": "death_bones", "stone": "death_crumble", "metal": "death_ash", "ghost": "death_ghost",
	"goo": "death_splat", "plant": "death_spores", "chitin": "death_crumble"}
const SHRUGS := {"bone": ["bleed", "poison"], "stone": ["bleed", "poison"],
	"ghost": ["bleed", "poison", "wet", "root", "fracture", "wither"], "goo": ["bleed"],
	"metal": ["bleed"], "plant": [], "flesh": [], "chitin": ["bleed"]}
const OWN_ELEMENT := {"burn": ["burn"], "chill": ["chill", "freeze"], "shock": ["shock"], "wet": ["wet"], "poison": ["poison"], "weak": ["weak"]}
const CASTS := ["proj", "nova", "summon", "lob", "blink", "beams"]      # what a silenced thing cannot do

# --- bestiary ------------------------------------------------------------------------------------
const TYPES := {
	"goblin": {"name": "Goblin Scout", "model": "goblin", "h": 1.15, "hp": 24.0, "dmg": 7.0, "speed": 5.6, "r": 0.38, "ai": "melee",
		"attacks": [A_STAB], "xp": 6.0, "embers": 3},
	"slinger": {"name": "Goblin Slinger", "model": "goblin", "h": 1.08, "hp": 18.0, "dmg": 8.0, "speed": 5.0, "r": 0.38, "ai": "ranged", "keep": 7.5,
		"attacks": [A_SLING], "xp": 7.0, "embers": 4, "tint": Color(0.75, 1.0, 0.8)},
	"skeleton": {"name": "Bone Pilgrim", "model": "skeleton", "h": 1.8, "hp": 44.0, "dmg": 10.0, "speed": 3.4, "r": 0.42, "ai": "melee",
		"attacks": [A_CLEAVE, A_JAB], "xp": 10.0, "embers": 5},
	"archer": {"name": "Bone Archer", "model": "skeleton", "h": 1.72, "hp": 30.0, "dmg": 11.0, "speed": 3.6, "r": 0.42, "ai": "ranged", "keep": 9.5,
		"attacks": [A_BOWSHOT], "xp": 11.0, "embers": 6},
	"cultist": {"name": "Gloam Cultist", "model": "cultist", "h": 1.9, "hp": 40.0, "dmg": 10.0, "speed": 3.2, "r": 0.45, "ai": "ranged", "keep": 8.0,
		"attacks": [A_HEXBOLT, A_CALL], "xp": 14.0, "embers": 8, "death_from": 5.7, "death_speed": 1.5},
	"ghost": {"name": "Called Ghost", "static": "enemy_ghost", "h": 1.9, "hp": 16.0, "dmg": 9.0, "speed": 2.6, "r": 0.5, "ai": "ghost", "fly": 0.25,
		"attacks": [A_CHILL], "xp": 5.0, "embers": 1, "ghostly": 0.7, "aura": ICE},
	"slime": {"name": "Vein Slime", "static": "enemy_slime", "h": 0.85, "hp": 32.0, "dmg": 8.0, "speed": 3.0, "r": 0.8, "ai": "hopper",
		"attacks": [A_HOP], "xp": 8.0, "embers": 4, "split": "slimelet"},
	"slimelet": {"name": "Slimelet", "static": "enemy_slime", "h": 0.45, "hp": 12.0, "dmg": 5.0, "speed": 3.8, "r": 0.45, "ai": "hopper",
		"attacks": [A_HOP], "xp": 3.0, "embers": 1},
	"bat": {"name": "Gloom Bat", "static": "enemy_bat", "h": 0.75, "hp": 12.0, "dmg": 6.0, "speed": 6.5, "r": 0.5, "ai": "swooper", "fly": 1.9,
		"attacks": [A_SWOOP], "xp": 5.0, "embers": 2, "on_hit": "bleed"},
	"sporepod": {"name": "Spore Pod", "static": "enemy_sporepod", "h": 1.6, "hp": 46.0, "dmg": 9.0, "speed": 0.0, "r": 0.8, "ai": "turret",
		"attacks": [A_SPORELOB], "xp": 9.0, "embers": 5, "poise": 1.0},
	"skull": {"name": "Horned Skull", "static": "enemy_skull", "h": 0.75, "hp": 22.0, "dmg": 10.0, "speed": 4.2, "r": 0.5, "ai": "floater", "fly": 1.5, "keep": 6.5,
		"attacks": [A_FIRESPIT], "xp": 9.0, "embers": 5, "aura": FIRE},
	"gloomtaken": {"name": "Gloomtaken", "model": "gloomtaken", "h": 1.9, "hp": 90.0, "dmg": 14.0, "speed": 4.3, "r": 0.48, "ai": "melee",
		"attacks": [A_TAKEN_SLASH, A_TAKEN_LUNGE], "xp": 24.0, "embers": 14, "aura": Color(0.2, 0.95, 0.85)},
	"crimsontaken": {"name": "Crimsontaken", "model": "crimsontaken", "h": 1.9, "hp": 100.0, "dmg": 16.0, "speed": 4.5, "r": 0.48, "ai": "melee",
		"attacks": [A_TAKEN_SLASH, A_TAKEN_LUNGE, A_SHARD], "xp": 28.0, "embers": 16, "aura": Color(0.95, 0.15, 0.2), "on_hit": "burn"},
	"beastfolk": {"name": "Mycelial Beastfolk", "model": "beastfolk", "h": 2.0, "hp": 125.0, "dmg": 15.0, "speed": 5.0, "r": 0.6, "ai": "melee",
		"attacks": [A_SWIPE, A_POUNCE], "xp": 30.0, "embers": 18, "aura": VENOM},
	"golem_emerald": {"name": "Emerald Golem", "model": "golem_emerald", "h": 2.6, "hp": 200.0, "dmg": 20.0, "speed": 2.5, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 45.0, "embers": 28, "element": "poison", "aura": Color(0.2, 1.0, 0.4)},
	"golem_amethyst": {"name": "Amethyst Golem", "model": "golem_amethyst", "h": 2.6, "hp": 200.0, "dmg": 20.0, "speed": 2.5, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 45.0, "embers": 28, "element": "weak", "aura": Color(0.7, 0.3, 1.0)},
	"golem_sapphire": {"name": "Sapphire Golem", "model": "golem_sapphire", "h": 2.6, "hp": 200.0, "dmg": 20.0, "speed": 2.5, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 45.0, "embers": 28, "element": "wet", "aura": Color(0.25, 0.45, 1.0)},
	"golem_obsidian": {"name": "Obsidian Golem", "model": "golem_obsidian", "h": 2.6, "hp": 230.0, "dmg": 22.0, "speed": 2.4, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 50.0, "embers": 32, "element": "burn", "aura": Color(1.0, 0.4, 0.15)},
	"golem_topaz": {"name": "Topaz Golem", "model": "golem_topaz", "h": 2.6, "hp": 190.0, "dmg": 22.0, "speed": 2.8, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 45.0, "embers": 28, "element": "shock", "aura": Color(1.0, 0.75, 0.2)},
	"golem_frost": {"name": "Frost Golem", "model": "golem_frost", "h": 2.6, "hp": 210.0, "dmg": 19.0, "speed": 2.4, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS, A_GOLEM_CALL], "xp": 45.0, "embers": 28, "element": "chill", "aura": ICE},
	# the user's own Demon Warrior, made with the Meshy Agent (its bones and clips come from the Obsidian Golem: tools/rig_fit.py)
	"demon_lava": {"name": "Lava-Scaled Demon", "model": "user_demon", "wears": "user_demon", "h": 2.3, "hp": 260.0, "dmg": 23.0, "speed": 2.9, "r": 0.8, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS], "xp": 55.0, "embers": 36, "element": "burn", "aura": Color(1.0, 0.35, 0.1), "on_hit": "burn", "big": true},
	# three more of the owner's own characters, each on the humanoid rig the owner had Meshy make for it;
	# each fights like a kind already here, whose clips tools/retarget.py carried onto its skeleton
	"drixelax": {"name": "Drixelax", "model": "user_drixelax", "h": 2.0, "hp": 115.0, "dmg": 17.0, "speed": 4.8, "r": 0.48, "ai": "melee",
		"attacks": [A_TAKEN_SLASH, A_TAKEN_LUNGE], "xp": 30.0, "embers": 17, "aura": Color(1.0, 0.3, 0.12), "on_hit": "burn"},
	"barkhulk": {"name": "Sporebark Hulk", "model": "user_barkhulk", "h": 2.7, "hp": 240.0, "dmg": 21.0, "speed": 2.3, "r": 0.9, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS], "xp": 50.0, "embers": 32, "element": "poison", "aura": Color(0.75, 0.95, 0.35), "big": true},
	"imp": {"name": "Cinder Imp", "model": "user_imp", "h": 1.1, "hp": 28.0, "dmg": 8.0, "speed": 5.9, "r": 0.38, "ai": "melee",
		"attacks": [A_STAB], "xp": 7.0, "embers": 4, "aura": Color(1.0, 0.4, 0.12), "on_hit": "burn"},
	# twelve more of the owner's characters, each on the humanoid rig made for it on the Meshy website,
	# each fighting like a kind already here whose clips tools/retarget.py carried onto its skeleton
	"mosscap": {"name": "Mosscap Goblin", "model": "user_mosscap", "h": 1.3, "hp": 30.0, "dmg": 8.0, "speed": 5.4, "r": 0.4, "ai": "melee",
		"attacks": [A_STAB], "xp": 8.0, "embers": 4, "aura": VENOM, "on_hit": "poison"},
	"mossbound": {"name": "Mossbound Knight", "model": "user_mossbound", "wears": "user_mossbound", "h": 2.0, "hp": 120.0, "dmg": 15.0, "speed": 3.6, "r": 0.48, "ai": "melee",
		"attacks": [A_CLEAVE, A_JAB], "xp": 28.0, "embers": 16, "aura": Color(0.55, 0.85, 0.35)},
	"abbot": {"name": "The Spore Abbot", "model": "user_abbot", "h": 2.0, "hp": 70.0, "dmg": 12.0, "speed": 2.8, "r": 0.55, "ai": "ranged", "keep": 8.0,
		"attacks": [A_HEXBOLT, A_CALL], "xp": 22.0, "embers": 12, "aura": VENOM, "death_from": 5.7, "death_speed": 1.5},
	"wraith_archer": {"name": "Ashen Wraith Archer", "model": "user_wraith", "h": 1.8, "hp": 34.0, "dmg": 12.0, "speed": 3.8, "r": 0.42, "ai": "ranged", "keep": 10.0,
		"attacks": [A_BOWSHOT], "xp": 13.0, "embers": 7, "aura": Color(0.75, 0.7, 0.65)},
	"myc_warden": {"name": "Mycelium Warden", "model": "user_myc_warden", "h": 1.95, "hp": 95.0, "dmg": 14.0, "speed": 4.6, "r": 0.48, "ai": "melee",
		"attacks": [A_TAKEN_SLASH, A_TAKEN_LUNGE], "xp": 25.0, "embers": 14, "aura": VENOM, "on_hit": "poison"},
	"flame_warden": {"name": "Mycelial Warden", "model": "user_flame_warden", "h": 2.0, "hp": 60.0, "dmg": 12.0, "speed": 3.0, "r": 0.5, "ai": "ranged", "keep": 8.0,
		"attacks": [A_HEXBOLT, A_CALL], "xp": 18.0, "embers": 10, "aura": FIRE, "on_hit": "burn", "death_from": 5.7, "death_speed": 1.5},
	"slime_behemoth": {"name": "Crimson Slime Behemoth", "model": "user_slime_behemoth", "h": 2.6, "hp": 230.0, "dmg": 21.0, "speed": 2.5, "r": 0.85, "ai": "melee", "poise": 1.0,
		"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS], "xp": 48.0, "embers": 30, "element": "poison", "aura": Color(0.95, 0.12, 0.2), "on_hit": "poison", "big": true},
	"claude_knight": {"name": "The Claude Knight", "model": "user_claude_knight", "wears": "user_claude_knight", "h": 2.1, "hp": 300.0, "dmg": 19.0, "speed": 4.0, "r": 0.6, "ai": "melee", "poise": 1.0,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN], "xp": 90.0, "embers": 60, "aura": Color(0.95, 0.55, 0.25), "big": true},
	"gearblade": {"name": "Crimson Gearblade", "model": "user_gearblade", "h": 1.85, "hp": 110.0, "dmg": 15.0, "speed": 5.2, "r": 0.45, "ai": "melee",
		"attacks": [A_CORPSE_SLASH, A_CORPSE_HEAVY], "xp": 30.0, "embers": 18, "aura": Color(1.0, 0.35, 0.2), "on_hit": "bleed"},
	"valkyrie": {"name": "Celestial Valkyrie", "model": "user_valkyrie", "h": 2.2, "hp": 280.0, "dmg": 18.0, "speed": 4.6, "r": 0.6, "ai": "melee", "poise": 1.0,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN, A_GLAIVE], "xp": 85.0, "embers": 56, "aura": Color(0.8, 0.75, 1.0), "big": true},
	"sillaex": {"name": "Sillaex", "model": "user_sillaex", "h": 1.9, "hp": 100.0, "dmg": 15.0, "speed": 5.0, "r": 0.45, "ai": "melee",
		"attacks": [A_CORPSE_SLASH, A_CORPSE_HEAVY], "xp": 28.0, "embers": 16, "aura": Color(0.8, 0.7, 1.0), "on_hit": "chill"},
	"champion_gloom": {"name": "The Gloom Champion", "model": "gloom_champion", "h": 2.25, "hp": 430.0, "dmg": 19.0, "speed": 4.6, "r": 0.6, "ai": "melee", "poise": 1.0,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN, A_GLAIVE], "xp": 120.0, "embers": 90, "champion": true, "aura": Color(0.2, 0.95, 0.85), "fx": ["aura", "circuit"]},
	"champion_crimson": {"name": "The Crimson Ascendant", "model": "crimson_ascendant", "h": 2.35, "hp": 500.0, "dmg": 22.0, "speed": 4.8, "r": 0.6, "ai": "melee", "poise": 1.0,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN, A_BOSS_NOVA], "xp": 140.0, "embers": 110, "champion": true, "aura": Color(0.95, 0.15, 0.2), "fx": ["aura", "wisps"], "on_hit": "burn"},
	"warden": {"name": "The Pit Warden", "model": "paladin", "h": 2.5, "hp": 640.0, "dmg": 22.0, "speed": 4.2, "r": 0.7, "ai": "melee", "poise": 1.0, "boss": true,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN, A_BOSS_JUDGMENT, A_BOSS_LEAP, A_BOSS_METEORS], "xp": 300.0, "embers": 220,
		"phases": [0.5], "aura": Color(0.8, 0.25, 0.9), "phase_fx": [["aura"], ["aura", "flame", "wisps"]], "phase_summon": {"type": "goblin", "count": 3},
		"title": "Keeper of the first fall"},
	"priest": {"name": "The Red Hierophant", "model": "priest", "h": 2.2, "hp": 520.0, "dmg": 20.0, "speed": 3.6, "r": 0.6, "ai": "ranged", "keep": 9.0, "poise": 1.0, "boss": true,
		"attacks": [A_PRIEST_BOLTS, A_PRIEST_NOVA, A_PRIEST_RAIN, A_PRIEST_SLAM, A_PRIEST_BLINK, A_PRIEST_CALL, A_PRIEST_WELL], "xp": 600.0, "embers": 420,
		"phases": [0.6, 0.3], "aura": Color(1.0, 0.25, 0.4), "phase_fx": [["aura", "circuit"], ["aura", "circuit", "wisps"], ["aura", "circuit", "wisps", "halo"]],
		"title": "Voice of the Crimson Rite", "death_from": 5.7, "death_speed": 1.3},
	"ascended": {"name": "The Ascended", "model": "ascended", "h": 2.7, "hp": 620.0, "dmg": 26.0, "speed": 5.0, "r": 0.75, "ai": "melee", "poise": 1.0, "boss": true,
		"attacks": [A_BOSS_SLASH, A_BOSS_COMBO, A_BOSS_SPIN, A_BOSS_JUDGMENT, A_BOSS_LEAP, A_ROOT_SPIKES, A_ASC_CALL, A_BOSS_NOVA, A_ASC_GRASP, A_ASC_ORBS, A_ASC_BEAMS], "xp": 1200.0, "embers": 900,
		"phases": [0.6, 0.25], "aura": Color(0.3, 1.0, 0.85), "phase_fx": [["aura", "halo"], ["aura", "halo", "wisps"], ["aura", "halo", "wisps", "electric"]],
		"title": "What the Root made of you"},
	"crab": {"name": "Dragon Crab", "static": "beast_crab", "h": 0.95, "hp": 70.0, "dmg": 8.0, "speed": 4.2, "r": 0.6, "ai": "neutral",
		"attacks": [A_CRAB_PINCH], "xp": 12.0, "embers": 0, "tameable": true},
	"corpse": {"name": "Reanimated Corpse", "model": "user_claude_hero", "h": 1.85, "hp": 110.0, "dmg": 13.0, "speed": 3.8, "r": 0.45, "ai": "melee",
		"attacks": [A_CORPSE_SLASH, A_CORPSE_HEAVY], "xp": 40.0, "embers": 0, "aura": Color(0.3, 1.0, 0.8), "ghostly": 0.8},
}

const AFFIXES := {
	"burning": {"label": "Burning", "fx": ["flame"], "color": FIRE, "on_hit": "burn", "shot": "fire"},
	"frozen": {"label": "Rimebound", "fx": ["frost"], "color": ICE, "on_hit": "chill", "shot": "ice"},
	"charged": {"label": "Charged", "fx": ["electric", "sparks"], "color": BOLT, "on_hit": ""},
	"spored": {"label": "Spore-ridden", "fx": ["dissolve"], "color": VENOM, "on_hit": "poison", "shot": "spore"},
	"runed": {"label": "Runed", "fx": ["circuit"], "color": HEX, "on_hit": "silence"},
	"vampiric": {"label": "Vampiric", "fx": ["wisps"], "color": Color(0.9, 0.1, 0.25), "on_hit": "bleed"},      # heals on what it deals
	"volatile": {"label": "Volatile", "fx": ["flame", "sparks"], "color": Color(1.0, 0.45, 0.1), "on_hit": ""}, # its corpse goes off
	"deathless": {"label": "Deathless", "fx": ["dissolve"], "color": Color(0.75, 0.95, 0.8), "on_hit": ""},     # stands back up once, unless burning
	"warded": {"label": "Warded", "fx": ["circuit"], "color": Color(0.4, 0.8, 1.0), "on_hit": ""},              # wears a shield that comes back
	"hasted": {"label": "Quickened", "fx": ["sparks"], "color": Color(1.0, 0.85, 0.45), "on_hit": ""},          # fast, and strikes more often
}
const GUARD_MEMORY := 6.0        # seconds a heavy blow is remembered toward breaking a guard
const AFFIX_ORDER := ["burning", "frozen", "charged", "spored", "runed", "vampiric", "volatile", "deathless", "warded", "hasted"]
const BAR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;
uniform float fill = 1.0;
uniform float shrink = 1.0;
uniform vec4 col : source_color = vec4(0.9, 0.15, 0.15, 1.0);
void vertex() {
	VERTEX.xy *= shrink;
	MODELVIEW_MATRIX =VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float inside = step(0.06, UV.x) * step(UV.x, 0.94) * step(0.18, UV.y) * step(UV.y, 0.82);
	float f = step((UV.x - 0.06) / 0.88, fill);
	ALBEDO = mix(vec3(0.02), mix(vec3(0.12, 0.1, 0.1), col.rgb, f), inside);
	ALPHA = 0.92;
}
"""

var type_id := ""
var def: Dictionary = {}
var state: int = St.SLEEP
var state_t := 0.0
var target: Actor
var base_dmg := 8.0
var xp := 5.0
var ember_drop := 2
var affix := ""
var is_boss := false
var is_champion := false
var is_lord := false
var lord: Dictionary = {}
var room := -1
var winding := false
var flying := false
var fx: RigFx
var poise := 0.0
var phase := 0
var phases: Array = []           # the health lines of its phase changes: its kind's, or the weaker Warden's (setup)
var bar_note := ""               # a line the boss bar shows under its title (the Warden that waits for the sword)
var held_embers := 0             # corpses and Chaos Lords carry stolen embers
var tameable := false
var tamed := false
var iri := false
var worn_pieces: Array = []                 # what GearRig.wear put on this one (the Demon: the owner's sword and shield)
var hostile := true
var leader: Actor
var summoner: Enemy
var minions: Array = []
var on_hit_effect := ""
var aura_color := RED
var asleep_idle := true
var _path := PackedVector3Array()
var _path_t := 0.0
var _atk: Dictionary = {}
var _hit_times: Array = []
var _hit_i := 0
var _atk_total := 0.0
var _cds: Dictionary = {}
var _gcd := 0.0
var _tele: Array = []
var _lock_dir := Vector3(0, 0, 1)
var _lock_pos := Vector3.ZERO
var _leap_from := Vector3.ZERO
var _token := false
var _orbit := 0.0
var _strafe := 1.0
var _strafe_t := 0.0
var _fly_h := 0.0
var _bob := 0.0
var _dash_left := 0.0
var _dash_hit: Array = []
var _wake_t := -1.0
var _bar: MeshInstance3D
var _bar_mat: ShaderMaterial
var _name_label: Label3D
var _static_body := false
var _calm_t := 0.0
var _pull := 0.0
var _affix_t := 0.0
var _cd_mult := 1.0
var _dead_t := 0.0
var _base_scale := 1.0
var _risen := false              # Deathless: it has already stood back up once
var _down_t := 0.0               # Deathless: seconds left on the floor before it rises
var _was_down := false
var _ward_t := 0.0               # Warded: seconds since the shield broke
var _last_dmg := 0.0             # the last blow taken (a small thing hit far too hard is blown away)
var _guard := 0                  # heavy blows and crits taken lately by something that does not flinch
var _guard_t := 0.0
var _guard_cd := 0.0             # a guard just broken cannot be broken again at once
var _dust_t := 0.0
static var guards_broken := 0
static var _bar_shader: Shader
static var deaths: Dictionary = {}    # death style -> how many died that way (self-tests)


# --- what a kind needs, read from the bestiary (see Level.later_ids) -------------------------------------
## The models a kind is drawn with: its body and the pieces it wears.
static func model_ids(kind: String) -> Array:
	var out: Array = []
	var d: Dictionary = TYPES.get(kind, {})
	if d.has("static"):
		out.append(String(d["static"]))
		if kind == "crab":
			out.append("beast_crab_iri")              # one crab in four is an Opal one (see setup)
	elif d.has("model"):
		out.append(String(d["model"]))
	if d.has("wears"):
		for row in GearRig.worn_rows(String(d["wears"])):
			if not out.has(String(row["asset"])):
				out.append(String(row["asset"]))
	return out


## The kinds a kind can bring into a fight after the floor is built: what its attacks call, what it calls
## when a phase turns, what it splits into, and whatever those can bring in their turn.
static func brings(kind: String) -> Array:
	var out: Array = []
	var todo: Array = [kind]
	while not todo.is_empty():
		var d: Dictionary = TYPES.get(String(todo.pop_back()), {})
		var next: Array = []
		for a in d.get("attacks", []):
			if (a as Dictionary).has("summon"):
				next.append(String(a["summon"]["type"]))
		if d.has("phase_summon"):
			next.append(String(d["phase_summon"]["type"]))
		if d.has("split"):
			next.append(String(d["split"]))
		for k in next:
			if not out.has(k):
				out.append(k)
				todo.append(k)
	return out


# --- construction --------------------------------------------------------------------------------
## A lord's name as it is shown: the name it was crowned with, after its affix's label when it was born of an elite
## ("Burning Urkarn, Goblin Scout the Kindled"), as an elite's name carries it. Read from the lord's record, so that
## a lord that is not standing here is named as it would be shown (Dungeon.feed_words).
static func lord_shown_name(l: Dictionary) -> String:
	var n: String = String(l.get("name", "Chaos Lord"))
	var a: String = String(l.get("affix", ""))
	return "%s %s" % [AFFIXES[a]["label"], n] if a != "" and AFFIXES.has(a) else n


## The foe that has just killed a life is crowned where it stands (Dungeon.on_hero_death, when the governor makes a
## new lord): it carries the lord's record and the dead life's embers, wears the lord's light, and its health grows
## by Tune.LORD's crown_hp, or crown_hp_elite for an elite, whose health is already the elite's ×2.2. Its full
## strength as a lord (Enemy.setup) comes when its floor is built again.
func crown(l: Dictionary) -> void:
	var elite: bool = affix != ""
	is_lord = true
	lord = l
	held_embers = int(l.get("embers", 0))
	display_name = lord_shown_name(l)
	if fx == null:
		fx = RigFx.new()
		fx.setup(model, Color(1.0, 0.15, 0.2), "full")
		add_child(fx)
	fx.color = Color(1.0, 0.15, 0.2)
	fx.set_effects(["halo", "electric", "aura"])
	max_hp *= float(Tune.LORD["crown_hp_elite"] if elite else Tune.LORD["crown_hp"])
	hp = max_hp


func setup(id: String, lvl: Level, opts: Dictionary = {}) -> void:
	type_id = id
	level = lvl
	def = TYPES[id]
	team = "enemy"
	display_name = def["name"]
	is_boss = def.get("boss", false)
	is_champion = def.get("champion", false)
	poise = float(def.get("poise", 0.0))
	tameable = def.get("tameable", false)
	hostile = def["ai"] != "neutral"
	on_hit_effect = String(def.get("on_hit", ""))
	aura_color = def.get("aura", RED)
	room = int(opts.get("room", -1))
	var lvl_n: int = int(opts.get("level", lvl.level_scale))
	var chaos := lvl.chaos()
	# how a foe grows with its floor's level, the Heat and the life's Chaos: the numbers are Tune.FOE_SCALE's
	var fs: Dictionary = Tune.FOE_SCALE
	var hp_mult := (1.0 + float(fs["hp_per_level"]) * (lvl_n - 1)) * (1.0 + float(fs["heat_hp"]) * Save.heat()) \
		* float(opts.get("hp_mult", 1.0))
	var dmg_mult := (1.0 + float(fs["dmg_per_level"]) * (lvl_n - 1)) * (1.0 + float(fs["chaos_dmg"]) * chaos) \
		* float(opts.get("dmg_mult", 1.0))
	# a well's champion with a row of Tune.CHAMPION has its own share of that health and damage
	var champ: Dictionary = Tune.CHAMPION.get(id, {})
	hp_mult *= float(champ.get("hp", 1.0))
	dmg_mult *= float(champ.get("dmg", 1.0))
	var scale_mult := float(opts.get("scale", 1.0))
	xp = float(def["xp"]) * (1.0 + float(fs["xp_per_level"]) * (lvl_n - 1))
	ember_drop = int(round(float(def["embers"]) * (1.0 + float(fs["embers_per_level"]) * (lvl_n - 1))
		* (1.0 + float(fs["heat_embers"]) * Save.heat())))
	# elites; a lord that comes back with the affix it killed with keeps what the affix does, and its strength stays
	# the lord's own (below): it takes none of the elite's multipliers
	affix = String(opts.get("affix", ""))
	if affix != "" and AFFIXES.has(affix):
		if not opts.has("lord"):
			hp_mult *= 2.2
			dmg_mult *= 1.25
			scale_mult *= 1.15
			xp *= 3.0
			ember_drop *= 3
		display_name = "%s %s" % [AFFIXES[affix]["label"], display_name]
		if AFFIXES[affix]["on_hit"] != "":
			on_hit_effect = AFFIXES[affix]["on_hit"]
		aura_color = AFFIXES[affix]["color"]
	# the thing that killed you, crowned and fed on your embers: its strength by what it holds is Tune.LORD's
	if opts.has("lord"):
		is_lord = true
		lord = opts["lord"]
		held_embers = int(lord.get("embers", 0))
		var lt: Dictionary = Tune.LORD
		var fed: float = clampf(held_embers / float(lt["fed_per"]), 0.0, float(lt["fed_cap"]))
		hp_mult *= float(lt["hp_base"]) + float(lt["hp_fed"]) * fed
		dmg_mult *= float(lt["dmg_base"]) + float(lt["dmg_fed"]) * fed
		scale_mult *= float(lt["scale"])
		xp *= float(lt["xp"])
		display_name = lord_shown_name(lord)
		aura_color = Color(1.0, 0.15, 0.2)
		poise = 1.0
	if opts.has("corpse"):
		var c: Dictionary = opts["corpse"]
		held_embers = int(c.get("embers", 0))
		display_name = "What was %s" % String(c.get("name", "someone"))
		# never stronger than a Chaos Lord fed to its cap: a rich life's body on an early floor is a fight for
		# the embers, not a wall that kills every new life on its way down
		var lc: Dictionary = Tune.LORD
		hp_mult *= minf(1.0 + held_embers / 200.0 + 0.12 * (int(c.get("level", 1)) - 1),
			float(lc["hp_base"]) + float(lc["hp_fed"]) * float(lc["fed_cap"]))
		dmg_mult *= minf(1.0 + held_embers / 500.0, float(lc["dmg_base"]) + float(lc["dmg_fed"]) * float(lc["fed_cap"]))
	max_hp = float(def["hp"]) * hp_mult
	phases = (def.get("phases", []) as Array).duplicate()
	# the Pit Warden waits for the Emberbrand: against a hero without it he is weaker, and his meteors come later
	if id == "warden" and not _hero_armed():
		max_hp *= float(Tune.SWORD["warden_hp"])
		phases = [float(Tune.SWORD["warden_phase"])]
		bar_note = "The Warden underestimates you."
	hp = max_hp
	base_dmg = float(def["dmg"]) * dmg_mult
	move_speed = float(def["speed"])
	_base_scale = scale_mult
	# body
	var h: float = float(def["h"]) * scale_mult
	build_body(float(def["r"]) * scale_mult, max(h, 0.6))
	var m: CharModel
	if def.has("static"):
		_static_body = true
		var sid: String = def["static"]
		if id == "crab" and (opts.get("iri", false) or (not opts.has("iri") and G.chance(0.25))):
			sid = "beast_crab_iri"
			iri = true
			display_name = "Opal Dragon Crab"
		m = Assets.creature(sid, h)
	else:
		var mid: String = String(opts.get("model", def["model"]))
		m = Assets.character(mid, h)
	set_model(m)
	if def.has("wears") and not m.placeholder:
		# one of the owner's own characters carrying the owner's own un-rigged pieces (the Demon: his sword and shield)
		worn_pieces = GearRig.wear(m, String(def["wears"]))
	if opts.has("corpse"):
		# what was a hero still wears the first form of that being's armour (and the Knight still holds his sword)
		var was := String((opts["corpse"] as Dictionary).get("being", ""))
		if Gear.has_set(was) and not m.placeholder:
			var worn := GearRig.new()
			add_child(worn)
			worn.setup(m, was, Gear.fresh())
	if def.has("fly"):
		flying = true
		_fly_h = float(def["fly"])
		model_pivot.position.y = _fly_h
	if def["ai"] == "ghost":
		collision_mask = 0
	if def.has("ghostly"):
		m.set_ghostly(float(def["ghostly"]))
	if def.has("aura") or affix != "" or is_lord:
		m.set_aura(aura_color, 0.25 if affix == "" and not is_lord else 0.5, 0.2)
	# Lumen Rig effects on the things that matter
	var fx_list: Array = []
	if affix != "":
		fx_list.append_array(AFFIXES[affix]["fx"])
	if def.has("fx"):
		fx_list.append_array(def["fx"])
	if def.has("phase_fx"):
		fx_list.append_array(def["phase_fx"][0])
	if is_lord:
		fx_list.append_array(["halo", "electric", "aura"])
	if opts.has("corpse"):
		fx_list.append_array(["dissolve"])
	if fx_list.size() > 0:
		fx = RigFx.new()
		fx.setup(m, aura_color, "full")
		fx.base_aura = 0.25
		add_child(fx)
		fx.set_effects(fx_list)
	_make_bar()
	if affix != "" or is_lord or is_champion or opts.has("corpse"):
		_make_label()
	_orbit = G.rng.randf() * TAU
	_strafe = 1.0 if G.chance(0.5) else -1.0
	_bob = G.rng.randf() * TAU
	for a in def["attacks"]:
		_cds[a["name"]] = G.rng.randf_range(0.0, float(a["cd"]) * 0.5)
	if affix == "warded":
		add_status("shield", 9999.0, max_hp * 0.3, self)
	elif affix == "hasted":
		add_status("haste", 9999.0, 0.0, self)
		_cd_mult = 0.7
	if opts.get("tamed", false):
		become_ally(opts.get("leader", null), true)
	# posed from the first frame: something spawned mid-fight (during a hit-stop, say) must never
	# be seen standing in its bind pose until its first tick comes round
	model.play("idle")
	if opts.get("awake", false):
		wake(0.0)


func _make_bar() -> void:
	if _bar_shader == null:
		_bar_shader = Shader.new()
		_bar_shader.code = BAR_SHADER
	_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	var w: float = clamp(radius * 2.6, 1.0, 2.6)
	q.size = Vector2(w, 0.15)
	_bar.mesh = q
	_bar_mat = ShaderMaterial.new()
	_bar_mat.shader = _bar_shader
	_bar_mat.render_priority = 4
	_bar.material_override = _bar_mat
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.position.y = body_height + _fly_h + 0.45
	_bar.visible = false
	smooth.add_child(_bar)


func _make_label() -> void:
	_name_label = Label3D.new()
	_name_label.text = display_name
	_name_label.font_size = 32
	_name_label.outline_size = 8
	_name_label.pixel_size = 0.0065
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.no_depth_test = true
	_name_label.modulate = aura_color.lightened(0.35)
	_name_label.position.y = body_height + _fly_h + 0.8
	smooth.add_child(_name_label)


## Whether a living hero holds the Emberbrand; while the floor is being built none has come in yet, and the life
## about to enter says.
func _hero_armed() -> bool:
	var heroes: Array = level.living_heroes()
	if heroes.is_empty():
		return G.main != null and bool(G.main.life.get("weapon", false))
	for h in heroes:
		if (h as Hero).has_weapon:
			return true
	return false


func set_state(s: int) -> void:
	state = s
	state_t = 0.0


func wake(delay: float = 0.0) -> void:
	if state != St.SLEEP or not alive:
		return
	if delay > 0.0:
		_wake_t = delay
		return
	_wake_t = -1.0
	# a Warden made weaker (with his floor, before the hero came in) wakes at his full strength if a living hero has
	# drawn the Emberbrand since: the first floor's hero draws it on the way to him
	if bar_note != "" and type_id == "warden" and _hero_armed():
		var part := hp / max_hp
		max_hp /= float(Tune.SWORD["warden_hp"])
		hp = max_hp * part
		phases = (def.get("phases", []) as Array).duplicate()
		bar_note = ""
	set_state(St.CHASE)
	_gcd = G.rng.randf_range(0.2, 0.8)
	if is_boss and G.main:
		G.main.on_boss_awake(self)
	elif is_lord:
		Sfx.play("lord", -2.0)
		Fx.text(level.fx, center() + Vector3(0, 1.4, 0), display_name, Color(1.0, 0.3, 0.3), 46, 1.8, 2.6)
		FxLib.play(level, "dread", center(), {"color": aura_color})
		# the thing that killed the last of you: for a moment your legs will not hold
		for h in level.in_radius(level.heroes, global_position, 9.0):
			h.add_status("fear", 2.5, 0.0, self)
	elif not _static_body and model.has_clip("roar") and G.chance(0.3):
		Sfx.play_at("roar", global_position, -10.0, 1.4 - radius * 0.6)
	if affix != "" and not is_lord:
		FxLib.play(level, "elite_spawn", global_position, {"color": aura_color})
	elif type_id == "corpse":
		FxLib.play(level, "possess", global_position, {"color": aura_color})


# --- what it is made of, and what that shrugs off --------------------------------------------------
func material() -> String:
	if type_id.begins_with("golem"):
		return "stone"
	return String(MATS.get(type_id, "flesh"))


func status_immune(id: String) -> bool:
	if (SHRUGS.get(material(), []) as Array).has(id):
		return true
	if def.has("element") and (OWN_ELEMENT.get(String(def["element"]), []) as Array).has(id):
		return true
	match affix:
		"burning":
			if id == "burn":
				return true
		"frozen":
			if id == "chill" or id == "freeze":
				return true
		"charged":
			if id == "shock":
				return true
		"spored":
			if id == "poison":
				return true
	if type_id == "skull" and id == "burn":
		return true
	if (id == "fear" or id == "root") and float(def["speed"]) <= 0.0:
		return true                  # nothing frightens or roots what never moves
	if id == "fear" and (is_boss or is_lord):
		return true
	return false


## What its blows are worth: a Withered foe (what the Unwritten's burst left on something that cannot be poisoned)
## deals less (Tune.MARKS).
func dmg_out_mult() -> float:
	var k := super()
	if statuses.has("wither"):
		k *= 1.0 - float(Tune.MARKS["wither_dealt"])
	return k


func cc_scale() -> float:
	if is_boss:
		return 0.3
	if is_lord or is_champion:
		return 0.45
	if poise >= 1.0:
		return 0.6
	return 1.0


func cc_rest() -> float:
	return 8.0 if is_boss else 4.0


func become_ally(new_leader, quiet: bool = false) -> void:
	tamed = true
	hostile = true
	team = "hero"
	leader = new_leader
	level.enemies.erase(self)
	if not level.allies.has(self):
		level.allies.append(self)
	if state == St.SLEEP or state == St.COWED:
		set_state(St.CHASE)
	hp = max_hp
	if fx == null:
		fx = RigFx.new()
		fx.setup(model, G.C_TEAL, "head")
		add_child(fx)
	fx.color = G.C_TEAL
	fx.set_effects(["halo"])
	model.set_aura(G.C_TEAL, 0.4, 0.2)
	if _bar_mat:
		_bar_mat.set_shader_parameter("col", Color(0.3, 0.9, 0.7))
	if not quiet:
		Sfx.play("tame", -2.0)
		FxLib.play(level, "tamed", global_position, {"color": G.C_TEAL})
		Fx.text(level.fx, center() + Vector3(0, 1.2, 0), "TAMED", G.C_TEAL, 50)


# --- frame ---------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if not is_instance_valid(level):
		return
	state_t += delta
	_animate_body(delta)
	if state == St.DEAD:
		_dead_t += delta
		knock = knock.move_toward(Vector3.ZERO, delta * 28.0)
		if _dead_t < 0.4:
			move_body(Vector3.ZERO, delta)
		return
	tick_status(delta)
	_gcd = max(0.0, _gcd - delta)
	_guard_tick(delta)
	for k in _cds:
		_cds[k] = max(0.0, float(_cds[k]) - delta)
	if _bar and _bar.visible:
		_bar_mat.set_shader_parameter("fill", clamp(hp / max_hp, 0.0, 1.0))
	if (_bar and _bar.visible) or _name_label:
		# Close to the camera a bar or a name is drawn smaller, so that it stays a label on the
		# thing and does not turn into a banner across the screen.
		var near: float = clampf(level.cam.global_position.distance_to(global_position) / 11.0, 0.3, 1.0)
		if _bar and _bar.visible:
			_bar_mat.set_shader_parameter("shrink", near)
		if _name_label and absf(_name_label.pixel_size - 0.0065 * near) > 0.0002:
			_name_label.pixel_size = 0.0065 * near
	if not flying and level.is_pit(global_position) and state != St.WINDUP:
		_fall()
		return
	if _down_t > 0.0:
		_downed(delta)
		return
	if is_held() and state != St.SLEEP and state != St.CINEMATIC:
		# stunned, frozen or stopped in time: whatever it was doing is over
		if state == St.WINDUP:
			_break_attack()
			set_state(St.CHASE)
		move_body(Vector3.ZERO, delta)
		return
	if statuses.has("fear") and (state == St.CHASE or state == St.WINDUP or state == St.RECOVER):
		if state != St.CHASE:
			_break_attack()
			set_state(St.CHASE)
		_flee(delta)
		return
	_affix_tick(delta)
	match state:
		St.SLEEP:
			_state_sleep(delta)
		St.CHASE:
			_state_chase(delta)
		St.WINDUP:
			_state_windup(delta)
		St.RECOVER:
			move_body(Vector3.ZERO, delta)
			if state_t >= 0.0 and state_t >= _atk_total:
				set_state(St.CHASE)
		St.STAGGER:
			move_body(Vector3.ZERO, delta)
			if stagger <= 0.0 and state_t > 0.2:
				set_state(St.CHASE)
		St.COWED:
			_state_cowed(delta)
		St.CINEMATIC:
			pass


func _break_attack() -> void:
	_clear_tele()
	winding = false
	_dash_left = 0.0
	model_pivot.position.y = _fly_h
	if _token:
		level.release_token(self)
		_token = false


## Terrified: it runs from whatever frightened it and strikes at nothing.
func _flee(delta: float) -> void:
	var src = statuses["fear"]["src"]
	var from: Vector3 = global_position + facing
	if src != null and is_instance_valid(src) and src is Node3D:
		from = (src as Node3D).global_position
	elif target != null and is_instance_valid(target):
		from = target.global_position
	var away: Vector3 = G.flat(global_position - from)
	away = away.normalized() if away.length() > 0.05 else -facing
	if level.is_blocked(global_position + away * 1.6) or level.is_pit(global_position + away * (radius + 1.2)):
		away = away.rotated(Vector3.UP, PI * 0.5 * _strafe)
		if level.is_blocked(global_position + away * 1.6) or level.is_pit(global_position + away * (radius + 1.2)):
			_strafe = -_strafe
			away = Vector3.ZERO
	if away == Vector3.ZERO:
		move_body(Vector3.ZERO, delta)
		return
	face(away, false, delta, 9.0)
	move_body(away * move_speed * 1.15 * speed_mult(), delta)
	_loco(move_speed * 1.15)


func _state_sleep(delta: float) -> void:
	move_body(Vector3.ZERO, delta)
	if _wake_t >= 0.0:
		_wake_t -= delta
		if _wake_t <= 0.0:
			wake(0.0)
		return
	if not hostile:
		_wander(delta)
		return
	# things that were not woken by their room still notice someone walking up to them
	var t = level.nearest(level.targets_for(team), global_position, 7.0 if not is_boss else 13.0)
	if t and (G.flat_dist(t.global_position, global_position) < 3.5 or level.has_los(global_position, t.global_position)):
		wake(0.0)


func _wander(delta: float) -> void:
	_calm_t -= delta
	if _calm_t <= 0.0:
		_calm_t = G.rng.randf_range(2.0, 5.0)
		_lock_pos = level.random_open_near(global_position, 4.0) if G.chance(0.6) else global_position
	if G.flat_dist(_lock_pos, global_position) > 0.6:
		var d := G.flat(_lock_pos - global_position).normalized()
		face(d, false, delta, 6.0)
		move_body(d * move_speed * 0.35, delta)
		_loco(move_speed * 0.35)
	else:
		move_body(Vector3.ZERO, delta)
		model.play("idle")


func _pick_target() -> Actor:
	# someone unseen is lost to it unless they are close enough to touch
	var here := global_position
	var list := level.targets_for(team).filter(func(t): return is_instance_valid(t) and (not t.has_status("stealth") or G.flat_dist(t.global_position, here) < 2.6))
	if tamed and leader and is_instance_valid(leader):
		# stay near the one who tamed you
		return level.nearest(list, leader.global_position, 12.0)
	return level.nearest(list, global_position, 60.0)


func _state_chase(delta: float) -> void:
	target = _pick_target()
	if target == null or not is_instance_valid(target):
		if tamed and leader and is_instance_valid(leader) and leader.alive:
			var d := G.flat_dist(leader.global_position, global_position)
			if d > 24.0:
				global_position = level.random_open_near(leader.global_position, 2.5)
			elif d > 3.5:
				_go(leader.global_position, move_speed, delta)
				return
		move_body(Vector3.ZERO, delta)
		model.play("idle")
		return
	var to: Vector3 = G.flat(target.global_position - global_position)
	var dist := to.length()
	var los: bool = flying or level.has_los(global_position, target.global_position)
	# choose an attack
	if _gcd <= 0.0 and stagger <= 0.0:
		var a := _choose_attack(dist, los)
		if a.size() > 0:
			_begin_attack(a)
			return
	# otherwise move the way this kind of thing moves
	match String(def["ai"]):
		"turret":
			face(to, false, delta, 4.0)
			move_body(Vector3.ZERO, delta)
		"ranged", "floater":
			_move_ranged(to, dist, los, delta)
		"swooper":
			_orbit += delta * 1.5 * _strafe
			var ring: Vector3 = target.global_position + Vector3(cos(_orbit), 0, sin(_orbit)) * 5.0
			_go(ring, move_speed, delta, true)
			face(to, false, delta, 8.0)
		"ghost":
			if dist > 1.2:
				face(to, false, delta, 5.0)
				move_body(to.normalized() * move_speed * speed_mult(), delta)
			else:
				move_body(Vector3.ZERO, delta)
		"hopper":
			face(to, false, delta, 5.0)
			if dist > 3.6:
				_go(target.global_position, move_speed * 0.6, delta)
			else:
				move_body(Vector3.ZERO, delta)
		_:
			_move_melee(to, dist, delta)


func _move_melee(to: Vector3, dist: float, delta: float) -> void:
	var stop: float = radius + target.radius + 1.0
	var committed: bool = is_boss or is_lord or is_champion or tamed or _token or level.take_token(self)
	_token = committed and not (is_boss or is_lord or is_champion or tamed)
	if committed:
		if dist > stop:
			_go(target.global_position, move_speed, delta)
		else:
			face(to, false, delta, 8.0)
			move_body(_separation() * 1.5, delta)
			model.play("idle")
	else:
		# no token: prowl at the edge of the fight instead of piling on
		_orbit += delta * 0.55 * _strafe
		var ring_r := 4.2 + radius
		var spot: Vector3 = target.global_position + Vector3(cos(_orbit), 0, sin(_orbit)) * ring_r
		if level.is_blocked(spot):
			_strafe = -_strafe
			_orbit += _strafe * 0.4
		if G.flat_dist(spot, global_position) > 0.8:
			_go(spot, move_speed * 0.75, delta, dist < 8.0)
		else:
			move_body(Vector3.ZERO, delta)
			model.play("idle")
		face(to, false, delta, 8.0)


func _move_ranged(to: Vector3, dist: float, los: bool, delta: float) -> void:
	var keep: float = float(def.get("keep", 8.0))
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = G.rng.randf_range(1.2, 3.0)
		_strafe = -_strafe if G.chance(0.5) else _strafe
	if not los or dist > keep + 2.5:
		_go(target.global_position, move_speed, delta)
		return
	var dir := Vector3.ZERO
	if dist < keep - 1.5:
		dir = -to.normalized()
		if level.is_blocked(global_position + dir * 1.6):
			dir = to.normalized().rotated(Vector3.UP, PI * 0.5 * _strafe)
	else:
		dir = to.normalized().rotated(Vector3.UP, PI * 0.5 * _strafe) * 0.45
		if level.is_blocked(global_position + dir.normalized() * 1.4):
			_strafe = -_strafe
			dir = Vector3.ZERO
	dir += _separation() * 0.6
	face(to, false, delta, 8.0)
	if dir.length() > 0.05:
		move_body(dir.limit_length(1.0) * move_speed * speed_mult(), delta)
		_loco(move_speed * dir.length())
	else:
		move_body(Vector3.ZERO, delta)
		model.play("idle")


func _go(goal: Vector3, speed: float, delta: float, direct: bool = false) -> void:
	var dir: Vector3
	var gd := G.flat_dist(goal, global_position)
	if direct or flying or (gd < 7.0 and level.has_los(global_position, goal)):
		dir = G.flat(goal - global_position).normalized()
	else:
		_path_t -= delta
		if _path_t <= 0.0 or _path.is_empty():
			_path = level.find_path(global_position, goal)
			_path_t = G.rng.randf_range(0.3, 0.55)
		while _path.size() > 1 and G.flat_dist(_path[0], global_position) < 0.75:
			_path.remove_at(0)
		dir = G.flat(_path[0] - global_position).normalized() if _path.size() > 0 else Vector3.ZERO
	dir = (dir + _separation() * 0.7).limit_length(1.0)
	if dir.length() < 0.05:
		move_body(Vector3.ZERO, delta)
		return
	if String(def["ai"]) != "swooper":
		face(dir, false, delta, 9.0)
	move_body(dir * speed * speed_mult(), delta)
	unstick_check(speed > 0.5 and not flying, delta)
	_loco(speed * speed_mult())


func _separation() -> Vector3:
	var push := Vector3.ZERO
	var list: Array = level.enemies if team == "enemy" else level.allies
	for e in list:
		if e == self or not is_instance_valid(e) or not e.alive or e.state == St.SLEEP:
			continue
		var d: Vector3 = G.flat(global_position - e.global_position)
		var want: float = radius + e.radius + 0.35
		var l := d.length()
		if l < want and l > 0.001:
			push += d / l * (1.0 - l / want)
	return push.limit_length(1.0)


func _loco(speed: float) -> void:
	if _static_body:
		return
	if speed > 5.2:
		# anything running fast kicks the ground up behind it
		_dust_t -= get_physics_process_delta_time()
		if _dust_t <= 0.0:
			_dust_t = 0.3
			FxLib.play(level, "sprint_dust", global_position - facing * 0.3, {"color": level.ground_at(global_position).get("dust", FxK.DUST), "quiet": true})
	if speed > 3.9 and model.has_clip("run"):
		model.play("run", clamp(speed / 5.4, 0.75, 1.5))
	else:
		model.play("walk", clamp(speed / 1.5, 0.9, 2.4))


# --- attacks -------------------------------------------------------------------------------------
func _choose_attack(dist: float, los: bool) -> Dictionary:
	var pool: Array = []
	var total := 0.0
	for a in def["attacks"]:
		if float(_cds.get(a["name"], 0.0)) > 0.0:
			continue
		if phase < int(a.get("phase_min", 0)):
			continue
		var reach_r: float = float(a["range"]) + radius * 0.6
		if dist > reach_r or dist < float(a.get("min_range", 0.0)):
			continue
		if not los and not a.get("no_los", false):
			continue
		var kind: String = a["kind"]
		if statuses.has("silence") and _is_cast(a):
			continue                 # silenced: nothing that has to be spoken
		if statuses.has("root") and (kind == "dash" or kind == "leap"):
			continue
		if kind == "summon":
			minions = minions.filter(func(m): return is_instance_valid(m) and m.alive)
			if minions.size() >= int(a["summon"]["max"]):
				continue
		if kind == "blink" and dist > float(a["range"]):
			continue
		if _needs_token(kind) and not (_token or level.take_token(self)):
			continue
		if _needs_token(kind):
			_token = true
		var w: float = float(a.get("weight", 1.0))
		pool.append([a, w])
		total += w
	if pool.is_empty():
		return {}
	var roll := G.rng.randf() * total
	for p in pool:
		roll -= float(p[1])
		if roll <= 0.0:
			return p[0]
	return pool[0][0]


## Is this attack a spell (silence stops it, a circle burns under whoever casts it)? A thrown stone
## or a loosed arrow is not.
func _is_cast(a: Dictionary) -> bool:
	var kind: String = a["kind"]
	if not CASTS.has(kind):
		return false
	if kind == "proj":
		var look := String((a["proj"] as Dictionary).get("look", "orb"))
		return look != "stone" and look != "arrow" and look != "shard" and look != "blade"
	if kind == "lob":
		return String((a["lob"] as Dictionary).get("drop", "")) != "glob"
	return true


func _needs_token(kind: String) -> bool:
	if is_boss or is_lord or is_champion or tamed or team != "enemy":
		return false
	return kind == "arc" or kind == "circle" or kind == "dash" or kind == "leap" or kind == "line"


func _begin_attack(a: Dictionary) -> void:
	_atk = a
	_hit_i = 0
	_hit_times.clear()
	var sp: float = float(a["speed"])
	if phase > 0 and is_boss:
		sp *= 1.0 + 0.12 * phase
	for h in a["hits"]:
		_hit_times.append((float(h) - float(a["from"])) / sp)
	_atk_total = (float(a["end"]) - float(a["from"])) / sp
	_cds[a["name"]] = float(a["cd"]) * _cd_mult * G.rng.randf_range(0.9, 1.25)
	_gcd = _atk_total + G.rng.randf_range(0.25, 0.7) * _cd_mult
	winding = true
	_dash_left = 0.0
	_dash_hit.clear()
	var to: Vector3 = G.flat(target.global_position - global_position)
	_lock_dir = to.normalized() if to.length() > 0.01 else facing
	face(_lock_dir, true)
	_lock_pos = target.global_position
	_leap_from = global_position
	if a["anim"] != "" and not _static_body:
		model.play_from(a["anim"], float(a["from"]), sp, 0.1)
	set_state(St.WINDUP)
	_telegraph(float(_hit_times[0]))
	if _is_cast(a):
		Sfx.play_at("cast", global_position, -9.0, 1.1)
		Fx.light_flash(level.fx, center() + Vector3(0, 0.6, 0), a.get("color", aura_color), 0.9, 4.0, float(_hit_times[0]))
		FxLib.play(level, "magic_circle", global_position, {"color": a.get("color", aura_color), "scale": clampf(radius * 1.7, 0.7, 1.8), "quiet": true})
	elif is_boss or is_champion or radius > 0.7:
		Sfx.play_at("swing_heavy", global_position, -6.0, 0.8)
		if float(a.get("dmg", 1.0)) >= 1.3:
			FxLib.play(level, "charge_up", center(), {"color": _tele_color(), "quiet": true})


func _tele_color() -> Color:
	if team == "hero":
		return Color(0.3, 0.9, 0.8)
	return _atk.get("color", RED)


func _telegraph(time: float) -> void:
	var c := _tele_color()
	var k: String = _atk["kind"]
	match k:
		"arc":
			_tele.append(Fx.telegraph(level.fx, global_position, "arc", time, c, float(_atk["reach"]) + radius * 0.5, float(_atk["angle"]), _lock_dir))
		"circle":
			_tele.append(Fx.telegraph(level.fx, global_position, "circle", time, c, float(_atk["radius"])))
		"line", "dash":
			_tele.append(Fx.telegraph(level.fx, global_position, "line", time, c, float(_atk["length"]), 0.0, _lock_dir, float(_atk["width"])))
		"leap":
			var maxr: float = float(_atk["range"])
			var off: Vector3 = G.flat(_lock_pos - global_position)
			if off.length() > maxr:
				_lock_pos = global_position + off.normalized() * maxr
			if level.is_blocked(_lock_pos) or level.is_pit(_lock_pos):
				_lock_pos = level.random_open_near(_lock_pos, 2.0)
			_tele.append(Fx.telegraph(level.fx, _lock_pos, "circle", time, c, float(_atk["radius"])))
		"proj":
			if _atk.get("aim_line", false):
				_tele.append(Fx.telegraph(level.fx, global_position, "line", time, Color(c.r, c.g, c.b, 0.7), float(_atk["range"]), 0.0, _lock_dir, 0.3))
		"nova", "summon", "blink", "beams":
			_tele.append(Fx.telegraph(level.fx, global_position, "circle", time, c, 1.6 + radius))


func _clear_tele() -> void:
	for t in _tele:
		if is_instance_valid(t):
			t.queue_free()
	_tele.clear()


func _state_windup(delta: float) -> void:
	var first: float = float(_hit_times[0])
	var vel := Vector3.ZERO
	var kind: String = _atk["kind"]
	# keep turning toward the target for the first part of the wind-up, then commit
	if target and is_instance_valid(target) and target.alive and _hit_i == 0 and state_t < first * 0.6:
		if kind != "leap" and kind != "dash" and kind != "line":
			var to: Vector3 = G.flat(target.global_position - global_position)
			if to.length() > 0.1:
				_lock_dir = _lock_dir.slerp(to.normalized(), clamp(delta * 5.0, 0.0, 1.0)).normalized()
				face(_lock_dir, false, delta, 10.0)
				for t in _tele:
					if is_instance_valid(t):
						t.rotation.y = atan2(_lock_dir.x, _lock_dir.z)
						t.global_position = Vector3(global_position.x, 0.06, global_position.z)
	if _atk.has("lunge") and state_t > first * 0.55 and state_t < first and _hit_i == 0:
		vel = _short_of_target(_lock_dir * float(_atk["lunge"]) / max(first * 0.45, 0.05), delta)
	if kind == "leap" and _hit_i == 0:
		# travel to the marked spot during the last part of the wind-up
		var k: float = clamp((state_t - first * 0.45) / max(first * 0.55, 0.01), 0.0, 1.0)
		if k > 0.0:
			var p := _leap_from.lerp(_lock_pos, k)
			global_position = Vector3(p.x, 0.0, p.z)
			model_pivot.position.y = _fly_h + sin(k * PI) * 1.6 * (1.0 if not _static_body else 0.8)
	if _dash_left > 0.0:
		_dash_left -= delta
		vel = _lock_dir * float(_atk["length"]) / float(_atk.get("dash_time", 0.3))
		for t in level.targets_for(team):
			if is_instance_valid(t) and t.alive and not _dash_hit.has(t) and G.flat_dist(t.global_position, global_position) < float(_atk["width"]) * 0.5 + t.radius:
				_dash_hit.append(t)
				_hurt(t, float(_atk["dmg"]))
	while _hit_i < _hit_times.size() and state_t >= float(_hit_times[_hit_i]):
		_strike()
		_hit_i += 1
		if _hit_i < _hit_times.size():
			# combos re-aim and warn again before each further hit
			if target and is_instance_valid(target) and target.alive and kind == "arc":
				var to2: Vector3 = G.flat(target.global_position - global_position)
				if to2.length() > 0.1:
					_lock_dir = to2.normalized()
					face(_lock_dir, true)
			_telegraph(float(_hit_times[_hit_i]) - state_t)
	if kind == "arc" and _hit_i > 0 and _hit_i < _hit_times.size() and _atk.has("lunge"):
		vel = _short_of_target(_lock_dir * float(_atk["lunge"]) * 0.9, delta)
	move_body(vel, delta)
	if _hit_i >= _hit_times.size() and _dash_left <= 0.0:
		winding = false
		if _token:
			level.release_token(self)
			_token = false
		if state_t >= _atk_total:
			model_pivot.position.y = _fly_h
			set_state(St.CHASE)


## A lunge carries the body at its target, not through it. Bodies do not collide, so a full lunge begun close by
## used to end behind the target and the blow, aimed the other way, missed: a Goblin Scout's stab from a step away
## never landed on someone standing still. The lunge now stops a little short of the target's front.
func _short_of_target(vel: Vector3, delta: float) -> Vector3:
	if vel.length_squared() < 0.0001 or target == null or not is_instance_valid(target) or not target.alive:
		return vel
	var ahead: float = G.flat(target.global_position - global_position).dot(_lock_dir)
	var stop: float = (radius + float(target.radius)) * 0.9
	if ahead <= stop:
		return Vector3.ZERO
	var step := vel.length() * delta
	if step > ahead - stop:
		return vel * ((ahead - stop) / step)
	return vel


func _hurt(t, mult: float) -> bool:
	var opts := {"kb": float(_atk.get("kb", 5.0)), "stagger": 0.0}
	var dealt: float = t.take_damage(base_dmg * mult * dmg_out_mult(), self, t.global_position - global_position, opts)
	if dealt <= 0.0:
		return false
	var eff: String = String(_atk.get("effect", on_hit_effect))
	if eff == "" and def.has("element") and _atk.get("element_zone", false):
		eff = def["element"]
	_apply_effect(t, eff)
	if eff == "wet" and is_instance_valid(t):
		FxLib.play(level, "splash", t.global_position, {"quiet": true, "scale": 0.8})      # whatever drenches you throws water
	if not (t is Hero) and is_instance_valid(t):
		# heroes answer for their own wounds (Hero.on_damaged); a beast or a foe struck here shows it
		var mat: String = t.material() if t.has_method("material") else "flesh"
		FxLib.play(level, "hit_" + mat, t.center(), {"dir": (G.flat(t.global_position - global_position).normalized() + Vector3(0, 0.3, 0)).normalized(), "quiet": true})
	if affix == "vampiric" and alive:
		heal(dealt * 0.6)
		FxLib.play(level, "soul_drain", t.center(), {"to": center(), "color": aura_color})
	return true


func _apply_effect(t, eff: String) -> void:
	Status.inflict(t, eff, base_dmg, self)


## What an attack that hits the ground throws up: its own effect, the slam under it if it is heavy,
## a golem's element, grit off the roof, and whatever stood in the way breaks.
func _area_fx(pos: Vector3, r: float, c: Color) -> void:
	var fx_id := String(_atk.get("fx", ""))
	var big := r >= 3.0
	var id := fx_id if fx_id != "" else ("ground_slam" if big else "slam_small")
	FxLib.play(level, id, pos, {"color": c, "scale": clampf(r / 3.4, 0.5, 1.5), "dir": _lock_dir})
	if id != "ground_slam" and big and (is_boss or is_champion or type_id.begins_with("golem") or bool(def.get("big", false))):
		FxLib.play(level, "ground_slam", pos, {"color": c, "scale": clampf(r / 4.2, 0.6, 1.3), "quiet": true})
	var burning := String(_atk.get("effect", on_hit_effect)) == "burn"
	if _atk.get("element_zone", false) and def.has("element"):
		var el: Dictionary = ELEMENTS.get(String(def["element"]), {})
		if el.has("slam"):
			FxLib.play(level, String(el["slam"]), pos, {"color": aura_color, "scale": clampf(r / 4.2, 0.6, 1.3)})
		burning = burning or String(def["element"]) == "burn"
	if _atk.has("zone") and String(_atk["zone"]["effect"]) == "burn":
		burning = true
	if _atk.has("quake") and level.ambience != null:
		level.ambience.shaken(pos, float(_atk["quake"]))
	level.hit_breakables(pos, r, base_dmg * float(_atk.get("dmg", 1.0)), self)
	if burning:
		level.ignite(pos, r, self)


func _strike() -> void:
	_clear_tele()
	var kind: String = _atk["kind"]
	var targets := level.targets_for(team)
	var mult: float = float(_atk.get("dmg", 1.0))
	var c := _tele_color()
	var fx_id := String(_atk.get("fx", ""))
	var any := false
	match kind:
		"arc":
			var reach: float = float(_atk["reach"]) + radius * 0.5
			for t in level.in_arc(targets, global_position, _lock_dir, reach, float(_atk["angle"])):
				any = _hurt(t, mult) or any
			Sfx.play_at("swing", global_position, -9.0, 1.2 - radius * 0.5)
			FxLib.play(level, "slash_enemy", global_position + Vector3(0, clampf(body_height * 0.55, 0.45, 1.7) + _fly_h, 0),
				{"dir": _lock_dir, "color": c, "scale": clampf(reach / 2.4, 0.6, 1.8), "reverse": _hit_i % 2 == 1, "quiet": true})
			level.hit_breakables(global_position, reach, base_dmg * mult, self, _lock_dir, float(_atk["angle"]))
		"circle":
			for t in level.in_radius(targets, global_position, float(_atk["radius"])):
				any = _hurt(t, mult) or any
			Fx.ring(level.fx, global_position, float(_atk["radius"]), c, 0.3)
			_area_fx(global_position, float(_atk["radius"]), c)
			_ground_zone(global_position)
		"line":
			var length: float = float(_atk["length"])
			var half: float = float(_atk["width"]) * 0.5
			for t in targets:
				if not is_instance_valid(t) or not t.alive:
					continue
				var rel: Vector3 = G.flat(t.global_position - global_position)
				var along := rel.dot(_lock_dir)
				var side := (rel - _lock_dir * along).length()
				if along > -0.5 and along < length + t.radius and side < half + t.radius:
					any = _hurt(t, mult) or any
			# the blow runs out along the line, one burst after another
			var steps: int = int(clamp(round(length / 2.2), 2, 5))
			var line_fx := fx_id if fx_id != "" else "slam_small"
			var lvl := level
			var from := global_position
			var along_dir := _lock_dir
			var dmg := base_dmg * mult
			var me_id := get_instance_id()     # not the object: it may be gone before the last burst
			for i in steps:
				var at := from + along_dir * (length * (i + 0.6) / steps)
				var tw := lvl.create_tween()
				tw.tween_interval(0.06 * i)
				tw.tween_callback(func():
					if is_instance_valid(lvl):
						FxLib.play(lvl, line_fx, at, {"color": c, "dir": along_dir, "scale": clampf(half / 1.2, 0.6, 1.4), "quiet": i > 0})
						lvl.hit_breakables(at, half + 0.6, dmg, instance_from_id(me_id)))
		"dash":
			_dash_left = float(_atk.get("dash_time", 0.3))
			Sfx.play_at("dodge", global_position, -6.0, 0.8)
			FxLib.play(level, "dash_burst", global_position, {"dir": -_lock_dir, "color": c, "quiet": true})
			if fx_id != "":
				FxLib.play(level, fx_id, center(), {"dir": _lock_dir, "color": c, "quiet": true})
			if not _static_body:
				FxParts.afterimage(level.fx, model, c, 0.3)
		"leap":
			model_pivot.position.y = _fly_h
			global_position = Vector3(_lock_pos.x, 0.0, _lock_pos.z)
			for t in level.in_radius(targets, global_position, float(_atk["radius"])):
				any = _hurt(t, mult) or any
			Fx.ring(level.fx, global_position, float(_atk["radius"]), c, 0.3)
			_area_fx(global_position, float(_atk["radius"]), c)
			_ground_zone(global_position)
		"proj":
			_fire(_atk["proj"], mult)
		"nova":
			var p: Dictionary = _atk["proj"]
			var n: int = int(p.get("count", 10))
			var spin := G.rng.randf() * TAU
			var over: float = float(_atk.get("spiral", 0.0))
			for i in n:
				var ang := spin + TAU * i / n
				var d := Vector3(cos(ang), 0, sin(ang))
				if over > 0.0:
					# let go one after another round the ring: a spiral you can read and step through
					var tw2 := create_tween()
					tw2.tween_interval(over * i / n)
					tw2.tween_callback(_shoot.bind(d, p, mult))
				else:
					_shoot(d, p, mult)
			if fx_id != "":
				FxLib.play(level, fx_id, global_position, {"color": c})
			else:
				Fx.ring(level.fx, global_position, 3.0, c, 0.3)
				Sfx.play_at("burst", global_position, -4.0)
		"lob":
			_lob(_atk["lob"], mult)
		"summon":
			_summon(_atk["summon"])
		"blink":
			_blink()
		"beams":
			_beams(_atk["beams"], mult)
	if _atk.has("sfx_hit"):
		Sfx.play_at(_atk["sfx_hit"], global_position, -2.0)
		level.cam.shake(0.3)
	if any and G.player and is_instance_valid(G.player):
		Sfx.play_at("hit", global_position, -8.0, 0.9)


func _ground_zone(pos: Vector3) -> void:
	if _atk.has("zone"):
		var z: Dictionary = _atk["zone"]
		level.add_zone(pos, float(z["radius"]), float(z["life"]), float(z["dps"]) * base_dmg / 20.0, z["effect"], z["color"], "hero" if team == "enemy" else "enemy", self)
	elif _atk.get("element_zone", false) and def.has("element"):
		level.add_zone(pos, float(_atk["radius"]) * 0.7, 3.5, base_dmg * 0.3, def["element"], aura_color, "hero" if team == "enemy" else "enemy", self)


func _muzzle() -> Vector3:
	if _static_body:
		return global_position + Vector3(0, _fly_h + body_height * 0.5, 0) + _lock_dir * radius
	return model.bone_pos("RightHand", 0.6) if model.skel else center()


func _fire(p: Dictionary, mult: float) -> void:
	var aim := _lock_dir
	if target and is_instance_valid(target) and target.alive:
		aim = G.flat(target.global_position - global_position).normalized()
	var n: int = int(p.get("count", 1))
	var spread: float = deg_to_rad(float(p.get("spread", 0.0)))
	for i in n:
		var off: float = 0.0 if n == 1 else lerpf(-spread * 0.5, spread * 0.5, float(i) / (n - 1))
		_shoot(aim.rotated(Vector3.UP, off), p, mult)
	Sfx.play_at("shoot" if not p.has("homing") else "cast", global_position, -7.0, 1.0)
	var m := _muzzle()
	FxLib.play(level, "muzzle", Vector3(m.x, 1.0, m.z) + aim * 0.4, {"dir": aim, "color": p.get("color", RED), "quiet": true})


func _shoot(dir: Vector3, p: Dictionary, mult: float) -> void:
	if not alive or not is_instance_valid(level):
		return                       # the rest of a spiral dies with whoever was casting it
	var pr := Projectile.new()
	pr.level = level
	pr.team = team
	pr.owner_actor = self
	pr.dir = G.flat(dir).normalized()
	pr.speed = float(p.get("speed", 12.0))
	pr.damage = base_dmg * mult * dmg_out_mult()
	pr.color = p.get("color", RED)
	pr.hit_radius = float(p.get("radius", 0.42))
	pr.homing = float(p.get("homing", 0.0))
	pr.effect = String(p.get("effect", on_hit_effect))
	pr.life = float(p.get("life", 3.5))
	pr.look = String(p.get("look", "orb"))
	# an elite's shots show what it carries (fire, shards of ice, spores) when that is what they will leave on you
	if affix != "" and AFFIXES[affix].has("shot") and not p.has("effect"):
		pr.look = String(AFFIXES[affix]["shot"])
		pr.color = AFFIXES[affix]["color"]
	pr.pierce = bool(p.get("pierce", false))
	pr.bounces = int(p.get("bounces", 0))
	pr.split = int(p.get("split", 0))
	pr.blast = float(p.get("blast", 0.0))
	pr.chain = int(p.get("chain", 0))
	pr.weave = float(p.get("weave", 0.0))
	pr.orbit = float(p.get("orbit", 0.0))
	pr.orbit_time = float(p.get("orbit_time", 0.0))
	pr.comes_back = bool(p.get("back", false))
	level.add_child(pr)
	if pr.orbit > 0.0:
		pr.global_position = Vector3(global_position.x, 1.0, global_position.z) + pr.dir * pr.orbit
	else:
		var m := _muzzle()
		pr.global_position = Vector3(m.x, 1.0, m.z) + pr.dir * 0.4


func _lob(l: Dictionary, mult: float) -> void:
	var ld := l
	var c := _tele_color()
	if _atk.get("element_lob", false) and def.has("element"):
		# a golem calls its own element down: what falls, how it lands and what it leaves follow from that
		var el: Dictionary = ELEMENTS.get(String(def["element"]), {})
		ld = l.duplicate()
		ld["effect"] = String(def["element"])
		ld["drop"] = String(el.get("drop", "none"))
		ld["fx"] = String(el.get("land", ""))
		ld["linger"] = float(el.get("linger", 0.0))
		c = aura_color
	var n: int = int(ld.get("count", 1))
	var scatter: float = float(ld.get("scatter", 0.0))
	for i in n:
		var spot := _lock_pos
		if target and is_instance_valid(target) and target.alive:
			spot = target.global_position
		if i > 0 or (scatter > 0.0 and not ld.get("chase", false)):
			var ang := G.rng.randf() * TAU
			spot += Vector3(cos(ang), 0, sin(ang)) * G.rng.randf_range(1.0, maxf(scatter, 1.1))
		var delay: float = float(ld["air"]) + (0.22 * i if ld.get("chase", false) else G.rng.randf_range(0.0, 0.35) * min(i, 1))
		_lob_one(spot, ld, mult, delay, c, i == 0)
	Sfx.play_at("throw", global_position, -6.0, 0.8)


func _lob_one(spot: Vector3, l: Dictionary, mult: float, delay: float, c: Color, first: bool = false) -> void:
	var r: float = float(l["radius"])
	Fx.telegraph(level.fx, spot, "circle", delay, c, r)
	var drop := String(l.get("drop", "glob"))
	if drop == "meteor":
		Sfx.play_at("fire_whoosh", spot, -9.0, 0.7)      # the rush of it coming down
	FxFall.drop(level, spot, delay, drop, c, _muzzle() if drop == "glob" else null)
	var dmg := base_dmg * mult * dmg_out_mult()
	var base := base_dmg
	var side := "hero" if team == "enemy" else "enemy"
	var eff := String(l.get("effect", ""))
	var fx_id := String(l.get("fx", ""))
	var lvl := level
	var me_id := get_instance_id()         # not the object: whoever threw it may be dead and gone when it lands
	var tw := lvl.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		if not is_instance_valid(lvl):
			return
		var src = instance_from_id(me_id)
		for t in lvl.in_radius(lvl.targets_for("enemy" if side == "hero" else "hero"), spot, r):
			var dealt: float = t.take_damage(dmg, src, t.global_position - spot, {"kb": 4.0})
			if dealt > 0.0:
				Status.inflict(t, eff, base, src)
		if fx_id != "":
			FxLib.play(lvl, fx_id, spot, {"color": c, "scale": clampf(r / 2.2, 0.6, 1.5)})
		else:
			Fx.burst(lvl.fx, spot + Vector3(0, 0.3, 0), c, 24, 6.0, 0.6, 0.22, -3.0, 80.0)
			Sfx.play_at("burst", spot, -5.0, 1.0)
		Fx.ring(lvl.fx, spot, r, c, 0.3)
		if l.get("crater", false):
			FxLib.play(lvl, "crater", spot, {"quiet": true})
			if first:
				FxLib.play(lvl, "fire_tornado", spot, {"quiet": true, "scale": 0.8})
			if lvl.ambience != null:
				lvl.ambience.shaken(spot, 0.6)
		lvl.hit_breakables(spot, r, dmg, src)
		if eff == "burn":
			lvl.ignite(spot, r, src)
		if float(l.get("linger", 0.0)) > 0.0 and eff != "":
			lvl.add_zone(spot, float(l.get("zone_radius", r)), float(l["linger"]), float(l.get("dps", 4.0)) * dmg / 9.0, eff, c, side, src))


func _summon(s: Dictionary) -> void:
	var n: int = int(s["count"])
	var c := _tele_color()
	FxLib.play(level, "summon", global_position, {"color": c})
	for i in n:
		var p := level.random_open_near(global_position, 3.5)
		var e := level.spawn_enemy(String(s["type"]), p, {"awake": true, "room": room})
		e.summoner = self
		e.xp *= 0.3
		e.ember_drop = 0
		minions.append(e)
		FxLib.play(level, "apparition" if String(s["type"]) == "ghost" else "spawn_in", p, {"color": c, "quiet": i > 0})
	Sfx.play_at("ghost", global_position, -4.0)


func _blink() -> void:
	var c := _tele_color()
	if fx:
		fx.burst_dissolve(level.fx, 5)
	FxLib.play(level, "void_portal" if is_boss else "blink_out", global_position, {"color": c, "scale": 0.7 if is_boss else 1.0})
	if not _static_body:
		FxParts.afterimage(level.fx, model, c, 0.5)
	var best := global_position
	var best_score := -1.0
	for i in 12:
		var p := level.random_open_near(target.global_position if target else global_position, 11.0)
		var d := G.flat_dist(p, target.global_position) if target else 5.0
		if d > 6.5 and d > best_score and level.has_los(p, target.global_position if target else p):
			best = p
			best_score = d
	global_position = best
	invulnerable = 0.35
	FxLib.play(level, "blink_in", best, {"color": c})
	Sfx.play_at("dodge", best, -4.0, 0.7)


## Beams of light turning round the caster: step through the gaps or get behind them.
func _beams(b: Dictionary, mult: float) -> void:
	var s := BeamSweep.new()
	level.add_child(s)
	s.setup(self, int(b["count"]), float(b["length"]), float(b["time"]), float(b["turn"]) * _strafe, base_dmg * mult, _tele_color())


# --- damage, death -------------------------------------------------------------------------------
func modify_incoming(amount: float, _source, _opts: Dictionary) -> float:
	var dmg := amount
	if affix == "runed":
		dmg *= 0.65
	if state == St.CINEMATIC:
		return 0.0
	return dmg


func on_damaged(amount: float, source, opts: Dictionary) -> void:
	if amount <= 0.0:
		return
	_last_dmg = amount
	# damage the heroes dealt, in the visit's tally: blows, arts and their damage over time alike, as the health it
	# took (a killing blow counts for what was left)
	if team == "enemy" and is_instance_valid(source) and source is Hero:
		(source as Hero).add_to_tally("dealt", amount + minf(hp, 0.0))
	if _bar:
		_bar.visible = true
	if state == St.SLEEP:
		wake(0.0)
	if not hostile and source is Hero:
		hostile = true
		set_state(St.CHASE)
	# a boss changes phase as its health crosses a line, by damage over time too, but never on the blow that kills it
	if is_boss and hp > 0.0:
		_check_phase()
	if opts.get("dot", false):
		return
	_calm_t = 6.0
	if affix == "runed":
		FxLib.play(level, "rune_burst", center(), {"color": aura_color, "quiet": true, "scale": 0.6})
	if tameable and not tamed and hp > 0.0 and hp < max_hp * 0.35 and state != St.COWED:
		_cower()
		return
	# Guard: what never flinches can still be broken. Three heavy blows or crits inside six seconds
	# (five on a boss) stagger it and leave it Sundered.
	if poise >= 1.0 and alive and state != St.COWED and _guard_cd <= 0.0 and (opts.get("heavy", false) or opts.get("crit", false)
			or float(opts.get("stagger", 0.0)) >= 0.5):
		_guard += 1
		_guard_t = GUARD_MEMORY
		if _guard >= guard_needs():
			_guard = 0
			_guard_cd = 8.0 if is_boss else 5.0
			guards_broken += 1
			_break_attack()
			stagger = 0.7 if is_boss else 1.2
			if not _static_body:
				model.play_from("hit", 0.25, 1.2, 0.05)
			set_state(St.STAGGER)
			add_status("weak", 5.0, 0.0, source)
			FxLib.play(level, "poise_break", center(), {"color": aura_color})
			Fx.text(level.fx, center() + Vector3(0, 0.35, 0), "GUARD BROKEN", Color(1.0, 0.9, 0.6), 38, 1.2, 1.4)
			return
	if stagger > 0.0 and poise < 1.0 and state != St.COWED:
		_break_attack()
		if not _static_body:
			model.play_from("hit", 0.25, 1.7, 0.05)
		set_state(St.STAGGER)


## How many heavy blows or crits, close together, break the guard of something that never flinches.
func guard_needs() -> int:
	return 5 if is_boss else 3


## The count is forgotten a few seconds after the last heavy blow, and a guard just broken rests.
func _guard_tick(delta: float) -> void:
	_guard_cd = maxf(0.0, _guard_cd - delta)
	if _guard_t > 0.0:
		_guard_t -= delta
		if _guard_t <= 0.0:
			_guard = 0


## Deathless: the first time it should die it only falls, and gets up again — unless it is burning.
func cheat_death(_source, _opts: Dictionary, _dealt: float) -> bool:
	if affix != "deathless" or _risen or statuses.has("burn") or state == St.DEAD:
		return false
	_risen = true
	hp = 1.0
	_down_t = 2.8
	invulnerable = 3.2
	_break_attack()
	drop_statuses()
	set_state(St.STAGGER)
	if not _static_body:
		model.play_from("death", float(def.get("death_from", 0.0)), float(def.get("death_speed", 1.2)), 0.08)
	if _bar:
		_bar.visible = false
	Sfx.play_at("enemy_die", global_position, -6.0, 0.8)
	Fx.text(level.fx, center() + Vector3(0, 1.0, 0), "it is not finished…", aura_color.lightened(0.2), 34, 1.2, 2.2)
	FxLib.play(level, "curse_mark", global_position, {"color": aura_color, "quiet": true})
	return true


func _downed(delta: float) -> void:
	_down_t -= delta
	state_t = 0.0
	move_body(Vector3.ZERO, delta)
	if _down_t <= 0.0:
		_down_t = 0.0
		hp = max_hp * 0.45
		FxLib.play(level, "necro_rise", global_position, {"color": aura_color})
		if not _static_body:
			model.play("idle")
		if _bar:
			_bar.visible = true
		_gcd = 0.9
		set_state(St.CHASE)


## Fire reached it. A Deathless thing lying on the floor does not get up from that.
func scorched(by) -> void:
	if _down_t > 0.0 and alive:
		_down_t = 0.0
		_was_down = true
		invulnerable = 0.0
		Fx.text(level.fx, center() + Vector3(0, 1.0, 0), "burned to nothing", FIRE, 34)
		take_damage(max_hp * 4.0, by, Vector3.ZERO, {"dot": true})


func _check_phase() -> void:
	var th: Array = phases
	while phase < th.size() and hp / max_hp <= float(th[phase]):
		phase += 1
		_cd_mult = max(0.55, 1.0 - 0.2 * phase)
		move_speed = float(def["speed"]) * (1.0 + 0.1 * phase)
		invulnerable = 1.6
		_clear_tele()
		winding = false
		Sfx.play("roar", -1.0, 0.7)
		Sfx.play("boss_intro", -6.0, 1.3)
		level.cam.shake(0.6)
		FxLib.play(level, "enrage", global_position, {"color": aura_color})
		FxLib.play(level, "quake", global_position, {"quiet": true})
		if level.ambience != null:
			level.ambience.shaken(global_position, 2.0)
		add_status("enrage", 12.0, 0.0, self)
		if type_id == "ascended":
			FxLib.play(level, "rift", center() + Vector3(0, 0.6, 0), {"quiet": true})
		Fx.text(level.fx, center() + Vector3(0, 2.0, 0), "ENRAGED" if phase == 1 else "UNBOUND", aura_color.lightened(0.3), 60, 2.0, 1.8)
		if fx and def.has("phase_fx") and phase < def["phase_fx"].size():
			fx.set_effects(def["phase_fx"][phase])
		if def.has("phase_summon"):
			var s: Dictionary = def["phase_summon"]
			for i in int(s["count"]):
				var p := level.random_open_near(global_position, 5.0)
				level.spawn_enemy(String(s["type"]), p, {"awake": true, "room": room, "affix": "burning" if i == 0 else ""})
				FxLib.play(level, "spawn_in", p, {"color": aura_color, "quiet": true})
		if model.has_clip("taunt"):
			model.play_from("taunt", 1.6, 1.6, 0.1)
			_atk_total = 1.3
			set_state(St.RECOVER)
			state_t = 0.0
		for p in level.in_radius(level.targets_for(team), global_position, 5.0):
			p.knock += G.flat(p.global_position - global_position).normalized() * 14.0


func _cower() -> void:
	_clear_tele()
	winding = false
	if _token:
		level.release_token(self)
		_token = false
	set_state(St.COWED)
	hostile = false
	Fx.text(level.fx, center() + Vector3(0, 1.0, 0), "it cowers…", G.C_TEAL, 36)
	var it := Interactable.new()
	it.name = "Tame"
	add_child(it)
	it.position = Vector3.ZERO
	it.setup("Tame the %s" % display_name, func(hero):
		become_ally(hero)
		if G.main:
			G.main.on_tamed(self)
		it.enabled = false
		level.remove_interactable(it)
		it.queue_free(), 1.1, 2.8)
	level.add_interactable(it)


func _state_cowed(delta: float) -> void:
	move_body(Vector3.ZERO, delta)
	# it shivers until someone decides what to do with it
	model_pivot.rotation.z = sin(state_t * 22.0) * 0.05
	if hp < max_hp * 0.35:
		hp = min(max_hp * 0.35, hp + delta * 2.0)


func _affix_tick(delta: float) -> void:
	if state == St.SLEEP:
		return
	match affix:
		"charged":
			_affix_t += delta
			if _affix_t > 5.0:
				_affix_t = 0.0
				var spin := G.rng.randf() * TAU
				for i in 6:
					var ang := spin + TAU * i / 6.0
					_shoot(Vector3(cos(ang), 0, sin(ang)), {"speed": 7.0, "color": BOLT, "radius": 0.35, "look": "bolt", "effect": "shock", "chain": 2}, 0.5)
				FxLib.play(level, "spark_nova", global_position, {"color": BOLT})
		"frozen":
			_affix_t += delta
			if _affix_t > 6.5 and state == St.CHASE and target != null and is_instance_valid(target) \
					and G.flat_dist(target.global_position, global_position) < 7.0:
				_affix_t = 0.0
				_cold_pulse()
		"warded":
			if not statuses.has("shield"):
				_ward_t += delta
				if _ward_t > 9.0:
					_ward_t = 0.0
					add_status("shield", 9999.0, max_hp * 0.2, self)
	# a fallen body drinks the embers of whoever comes near
	if type_id == "corpse" and G.player and is_instance_valid(G.player) and G.player.alive and G.player is Hero:
		var hero: Hero = G.player
		var d := G.flat_dist(hero.global_position, global_position)
		var carried: int = int(hero.life.get("embers", 0))
		if d < 7.5 and carried > 0 and not hero.dive:
			_pull += max(4.0, carried * 0.05) * delta
			if _pull >= 1.0:
				var take: int = min(int(_pull), carried)
				_pull -= take
				hero.life["embers"] = carried - take
				held_embers += take
				# into the pit's record as it is taken, or leaving the floor would lose what was drunk
				if has_meta("pit"):
					get_meta("pit")["embers"] = held_embers
					Save.mark()
				max_hp += take * 0.5
				hp += take * 0.5
				base_dmg += take * 0.02
				_affix_t += delta
				if _affix_t > 0.25:
					_affix_t = 0.0
					FxLib.play(level, "soul_drain", hero.center(), {"to": center(), "color": G.C_EMBER, "quiet": true})
					Sfx.play_at("ember", global_position, -14.0, 0.6)


## A Rimebound elite breathes out: a ring of cold where it stood when the warning began.
func _cold_pulse() -> void:
	var r := 3.6
	var at := global_position
	var lvl := level
	Fx.telegraph(lvl.fx, at, "circle", 0.9, ICE, r)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func():
		if not alive or not is_instance_valid(lvl):
			return
		FxLib.play(lvl, "ice_nova", at, {"color": ICE})
		for t in lvl.in_radius(lvl.targets_for(team), at, r):
			if t.take_damage(base_dmg * 0.4, self, t.global_position - at, {"kb": 2.0}) > 0.0:
				Status.inflict(t, "chill", base_dmg, self))


func _fall() -> void:
	alive = false
	hp = 0.0
	set_state(St.DEAD)
	_cleanup()
	Sfx.play_at("fall", global_position, -8.0, 1.3)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "global_position:y", -14.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(model_pivot, "rotation:x", 3.0, 0.9)
	t.chain().tween_callback(queue_free)
	level.on_enemy_death(self, G.player)
	died.emit(self, G.player)


func _cleanup() -> void:
	_clear_tele()
	winding = false
	if _token:
		level.release_token(self)
		_token = false
	if _bar:
		_bar.visible = false
	if _name_label:
		_name_label.visible = false


func on_death(killer, _opts: Dictionary) -> void:
	set_state(St.DEAD)
	_cleanup()
	_down_t = 0.0
	model_pivot.position.y = _fly_h
	var mat := material()
	var tint: Color = aura_color if def.has("aura") or affix != "" or is_lord else Color(0.9, 0.85, 0.8)
	var big: float = clampf(body_height / 1.8, 0.5, 1.6)
	# How it goes depends on what it was and what killed it: frozen things shatter, small things
	# hit far too hard are blown away, bone scatters, stone crumbles, slime bursts, ghosts fade,
	# flesh burns away to ash and what the Root grew goes back to spores.
	var style := String(DEATHS.get(mat, "death_ash"))
	if died_with.has("shatter") or died_with.has("freeze"):
		style = "shatter"
	elif not is_boss and not is_lord and affix == "" and radius < 0.7 and _last_dmg > max_hp * 0.9 and not _static_body:
		style = "vaporize"
	elif is_boss:
		style = "death_boss"
	deaths[style] = int(deaths.get(style, 0)) + 1
	var gone_at := 1.5                # when the body is taken away
	var lvl := level
	match style:
		"shatter":
			FxLib.play(level, "death_crumble", center(), {"color": ICE, "scale": big})
			FxLib.play(level, "ice_spikes", global_position, {"quiet": true, "scale": clampf(big, 0.6, 1.0)})
			model.visible = false
			gone_at = 0.3
		"vaporize":
			FxLib.play(level, "vaporize", center(), {"color": tint, "scale": big})
			FxLib.play(level, "hit_" + mat, center(), {"quiet": true})
			model.visible = false
			gone_at = 0.3
		"death_bones", "death_crumble":
			FxLib.play(level, style, center(), {"color": tint, "scale": big})
			model.visible = false
			gone_at = 0.3
		"death_splat":
			FxLib.play(level, style, global_position + Vector3(0, 0.2, 0), {"color": tint, "scale": clampf(radius / 0.8, 0.5, 1.4)})
			var sq := create_tween()
			sq.set_parallel(true)
			sq.tween_property(model_pivot, "scale", Vector3(1.5, 0.04, 1.5), 0.22).set_ease(Tween.EASE_IN)
			sq.tween_property(model_pivot, "position:y", 0.0, 0.2)
			gone_at = 0.3
		"death_ghost":
			FxLib.play(level, style, center(), {"color": tint, "scale": big})
			model.dissolve(0.55, ICE)
			gone_at = 0.6
		"death_spores":
			# the network takes its dead back: the body sinks, then lifts off as spores
			if _static_body:
				var t := create_tween()
				t.set_parallel(true)
				t.tween_property(model_pivot, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
				t.tween_property(model_pivot, "position:y", 0.0, 0.3)
				FxLib.play(level, style, center(), {"color": tint, "scale": big})
				gone_at = 0.5
			else:
				model.play_from("death", float(def.get("death_from", 0.0)), float(def.get("death_speed", 1.2)), 0.08)
				gone_at = 1.2
				var sp := create_tween()
				sp.tween_interval(gone_at - 0.5)
				sp.tween_callback(func():
					if is_instance_valid(lvl):
						FxLib.play(lvl, "death_spores", center(), {"color": tint, "scale": big})
						model.dissolve(0.5, tint))
		_:
			# flesh, metal and bosses: fall, then burn away from the edges in
			if _was_down:
				gone_at = 0.75
			elif _static_body:
				var t2 := create_tween()
				t2.set_parallel(true)
				t2.tween_property(model_pivot, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
				t2.tween_property(model_pivot, "position:y", 0.0, 0.3)
				gone_at = 0.9
			else:
				model.play_from("death", float(def.get("death_from", 0.0)), float(def.get("death_speed", 1.2)), 0.08)
				gone_at = 1.6 if not is_boss else 2.9
			if is_boss:
				FxLib.play(level, "death_boss", global_position, {"color": tint})
			var burn_t: float = 0.7 if not is_boss else 1.0
			var ash := create_tween()
			ash.tween_interval(maxf(gone_at - burn_t, 0.05))
			ash.tween_callback(func():
				if is_instance_valid(lvl):
					FxLib.play(lvl, "dissolve", center(), {"color": tint, "quiet": true})
					FxLib.play(lvl, "death_ash", global_position + Vector3(0, 0.4, 0), {"color": tint, "scale": big, "quiet": true})
					model.dissolve(burn_t, Color(1.0, 0.5, 0.1).lerp(tint, 0.5)))
	Sfx.play_at("enemy_die" if not is_boss else "death", global_position, -4.0, clamp(1.3 - radius * 0.5, 0.6, 1.4))
	if ember_drop > 0 or held_embers > 0:
		FxLib.play(level, "soul_rise", center(), {"color": G.C_EMBER, "quiet": true})
	if fx:
		fx.clear()
	if affix == "spored":
		level.add_zone(global_position, 2.6, 4.0, base_dmg * 0.35, "poison", VENOM, "hero", null)
	elif affix == "burning":
		level.add_zone(global_position, 2.4, 3.0, base_dmg * 0.4, "burn", FIRE, "hero", null)
		FxLib.play(level, "fire_nova", global_position, {"quiet": true, "scale": 0.7})
	elif affix == "volatile":
		_go_off()
	if def.has("split") and affix == "" and not is_lord:
		for i in 2:
			var e := level.spawn_enemy(String(def["split"]), level.random_open_near(global_position, 1.6), {"awake": true, "room": room})
			e.knock = Vector3(G.rng.randf_range(-1, 1), 0, G.rng.randf_range(-1, 1)).normalized() * 6.0
	for m in minions:
		if is_instance_valid(m) and m.alive and m.type_id == "ghost":
			m.take_damage(9999.0, null, Vector3.ZERO, {"dot": true})
	if is_boss:
		# where it fell the ground mends whoever stands on it for a few seconds
		var mend: float = 14.0
		if G.player != null and is_instance_valid(G.player):
			mend = maxf(14.0, G.player.max_hp * 0.07)
		level.add_zone(global_position, 3.2, 8.0, mend, "heal", Color(1.0, 0.9, 0.55), "hero", null)
		# what followed it loses heart
		for o in level.enemies:
			if o != self and is_instance_valid(o) and o.alive and o.room == room:
				o.add_status("fear", 4.0, 0.0, killer)
	level.on_enemy_death(self, killer)
	var done := create_tween()
	done.tween_interval(gone_at + 0.1)
	done.tween_callback(queue_free)


## Volatile: the corpse swells for a moment, then goes off. It does not care whose side you are on.
func _go_off() -> void:
	var at := global_position
	var r := 3.4
	var dmg := base_dmg * 1.6
	var lvl := level
	# no hand behind it once it is dead (so its embers go to no one), but the blow names it: "the corpse of ..."
	var blast := {"kb": 9.0, "cause": "volatile", "by": spoken_of(self)}
	Fx.telegraph(lvl.fx, at, "circle", 1.1, Color(1.0, 0.45, 0.1), r)
	FxLib.play(lvl, "keg_fuse", at + Vector3(0, 0.5, 0), {"quiet": false})
	var tw := lvl.create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		if not is_instance_valid(lvl):
			return
		FxLib.play(lvl, "death_explode", at)
		for h in lvl.in_radius(lvl.targets_for("enemy"), at, r):
			if h.take_damage(dmg, null, h.global_position - at, blast) > 0.0:
				Status.inflict(h, "burn", dmg * 0.6, null)
		for o in lvl.in_radius(lvl.targets_for("hero"), at, r):
			o.take_damage(dmg * 0.5, null, o.global_position - at, {"kb": 7.0})
		lvl.hit_breakables(at, r, dmg, null)
		lvl.ignite(at, r, null)
		if lvl.ambience != null:
			lvl.ambience.shaken(at, 1.0))


func move_body(vel: Vector3, delta: float) -> void:
	# Nothing comes to rest inside a hero. From over the hero's shoulder a foe standing on the same
	# spot hides the hero and the fight with it, so between its attacks it is eased out to arm's
	# length (the attacks themselves are left alone: a lunge still goes through, a hop still lands).
	if not flying and (state == St.CHASE or state == St.RECOVER or state == St.STAGGER):
		for h in level.heroes:
			if not is_instance_valid(h) or not h.alive:
				continue
			var away: Vector3 = G.flat(global_position - h.global_position)
			var need: float = radius + h.radius
			var d := away.length()
			if d < need:
				var out: Vector3 = away / d if d > 0.01 else -h.facing
				vel += out * (need - d) * 6.0
	if is_rooted() and state != St.DEAD:
		vel = Vector3.ZERO           # held by roots (or frozen, or stunned): a blow can still shove it
	# nothing walks into a pit on purpose; being knocked in is another matter
	if not flying and state != St.DEAD and vel.length() > 0.01 and knock.length() < 1.0:
		if level.is_pit(global_position + vel.normalized() * (radius + 0.7)):
			vel = Vector3.ZERO
	super.move_body(vel, delta)


# --- procedural motion for creatures without a skeleton ------------------------------------------
func _animate_body(delta: float) -> void:
	if not _static_body or state == St.DEAD:
		return
	_bob += delta
	var p := model_pivot
	match type_id:
		"slime", "slimelet":
			var k := 0.0
			if state == St.WINDUP:
				var first: float = float(_hit_times[0]) if _hit_times.size() > 0 else 0.7
				k = -0.35 * sin(clamp(state_t / max(first * 0.45, 0.01), 0.0, 1.0) * PI * 0.5) if state_t < first * 0.45 else 0.3
			else:
				k = sin(_bob * 3.0) * 0.08
			p.scale = Vector3(1.0 - k * 0.6, 1.0 + k, 1.0 - k * 0.6)
		"bat":
			p.position.y = _fly_h + sin(_bob * 5.0) * 0.18
			p.rotation.z = sin(_bob * 18.0) * 0.28
			p.scale = Vector3(1.0 + sin(_bob * 18.0) * 0.12, 1.0, 1.0)
			p.rotation.x = 0.5 if _dash_left > 0.0 else 0.15
		"ghost":
			p.position.y = _fly_h + sin(_bob * 1.6) * 0.15
			p.rotation.z = sin(_bob * 1.1) * 0.08
			p.scale = Vector3.ONE * (1.0 + (0.18 * sin(state_t * 10.0) if state == St.WINDUP else 0.0))
		"skull":
			if state != St.WINDUP or String(_atk.get("kind", "")) != "leap":
				p.position.y = _fly_h + sin(_bob * 2.2) * 0.14
			p.rotation.x = -0.25 if state == St.WINDUP else sin(_bob * 1.3) * 0.08
		"sporepod":
			var sw := 1.0 + sin(_bob * 1.8) * 0.03
			if state == St.WINDUP and _hit_times.size() > 0:
				sw = 1.0 + 0.22 * clamp(state_t / float(_hit_times[0]), 0.0, 1.0)
			p.scale = Vector3(sw, 2.0 - sw, sw)
		"crab":
			var moving := velocity.length() > 0.3
			if state != St.COWED:
				p.rotation.z = sin(_bob * 12.0) * (0.09 if moving else 0.02)
			p.position.y = abs(sin(_bob * 12.0)) * (0.06 if moving else 0.0)
			if state == St.WINDUP and _hit_times.size() > 0:
				p.rotation.x = -0.3 * sin(clamp(state_t / float(_hit_times[0]), 0.0, 1.0) * PI)
			else:
				p.rotation.x = 0.0
