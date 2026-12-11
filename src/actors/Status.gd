class_name Status
extends RefCounted
## What every status effect is: its name, what it does (see Actor.add_status and Actor.tick_status
## for the rules), how it looks on the body and which picture it has on the HUD.
##
##   kind   dot   hurts over time            cc    takes control away ("hard": resisted by the mighty,
##          slow  slows                            and followed by a spell of immunity)
##          mark  changes how damage lands   buff  helps
##   rig    one of the ten bone-driven RigFx effects worn while it lasts
##   tint   how strongly the body takes the status colour
##   icon   cell in assets/ui/status_icons.png (8 across)

const ICONS := "res://assets/ui/status_icons.png"
const ICON_PX := 48
const ICON_COLS := 8

const DEFS := {
	"burn": {"name": "Burning", "kind": "dot", "bad": true, "color": Color(1.0, 0.55, 0.15), "rig": "flame", "tint": 0.35, "flicker": 1.0, "fx": "st_burn", "icon": 0,
		"says": "fire damage over time; put out by water and cold"},
	"poison": {"name": "Poisoned", "kind": "dot", "bad": true, "color": Color(0.5, 1.0, 0.35), "rig": "dissolve", "tint": 0.3, "fx": "st_poison", "icon": 1,
		"says": "damage over time; healing is weaker"},
	"bleed": {"name": "Bleeding", "kind": "dot", "bad": true, "color": Color(0.85, 0.08, 0.08), "tint": 0.15, "fx": "st_bleed", "icon": 2, "stack": 5,
		"says": "damage over time, more while moving; stacks five times"},
	"chill": {"name": "Chilled", "kind": "slow", "bad": true, "color": Color(0.5, 0.85, 1.0), "rig": "frost", "tint": 0.25, "fx": "st_chill", "icon": 3, "stack": 3,
		"says": "slower with each stack; the third freezes"},
	"freeze": {"name": "Frozen", "kind": "cc", "hard": true, "bad": true, "color": Color(0.6, 0.9, 1.0), "rig": "frost", "tint": 0.85, "fx": "st_freeze", "icon": 4,
		"says": "cannot act; the next real blow shatters for half again as much"},
	"shock": {"name": "Shocked", "kind": "dot", "bad": true, "color": Color(1.0, 0.92, 0.5), "rig": "electric", "tint": 0.3, "flicker": 1.0, "fx": "st_shock", "icon": 5,
		"says": "jolts every second; leaps between the drenched"},
	"wet": {"name": "Drenched", "kind": "mark", "bad": true, "color": Color(0.35, 0.65, 1.0), "tint": 0.18, "fx": "st_wet", "icon": 6,
		"says": "cannot burn; shock hits harder and spreads; cold freezes at once"},
	"stun": {"name": "Stunned", "kind": "cc", "hard": true, "bad": true, "color": Color(1.0, 0.85, 0.45), "fx": "st_stun", "icon": 7,
		"says": "cannot act"},
	"root": {"name": "Rooted", "kind": "cc", "hard": true, "bad": true, "color": Color(0.75, 0.5, 1.0), "fx": "st_root", "icon": 8,
		"says": "cannot move, can still strike"},
	"slow": {"name": "Slowed", "kind": "slow", "bad": true, "color": Color(0.5, 0.8, 1.0), "tint": 0.12, "fx": "st_slow", "icon": 9,
		"says": "moves slower"},
	"haste": {"name": "Quickened", "kind": "buff", "bad": false, "color": Color(1.0, 0.85, 0.45), "tint": 0.12, "fx": "st_haste", "icon": 10,
		"says": "moves and strikes faster"},
	"weak": {"name": "Sundered", "kind": "mark", "bad": true, "color": Color(0.75, 0.4, 1.0), "tint": 0.2, "fx": "st_weak", "icon": 11,
		"says": "takes a quarter more damage"},
	"curse": {"name": "Cursed", "kind": "mark", "bad": true, "color": Color(0.6, 0.25, 0.9), "rig": "wisps", "tint": 0.3, "fx": "st_curse", "icon": 12,
		"says": "deals a quarter less; healing is halved"},
	"fear": {"name": "Terrified", "kind": "cc", "hard": true, "bad": true, "color": Color(0.8, 0.8, 1.0), "fx": "st_fear", "icon": 13,
		"says": "runs from what frightened it"},
	"silence": {"name": "Silenced", "kind": "mark", "bad": true, "color": Color(0.6, 0.6, 0.75), "fx": "st_silence", "icon": 14,
		"says": "cannot cast"},
	"shield": {"name": "Warded", "kind": "buff", "bad": false, "color": Color(0.4, 0.8, 1.0), "fx": "st_shield", "icon": 15,
		"says": "a shield takes the damage until it breaks"},
	"might": {"name": "Emboldened", "kind": "buff", "bad": false, "color": Color(1.0, 0.55, 0.15), "tint": 0.15, "fx": "st_might", "icon": 16,
		"says": "deals more damage"},
	"fury": {"name": "Fury", "kind": "buff", "bad": false, "color": Color(1.0, 0.3, 0.2), "tint": 0.15, "fx": "st_fury", "icon": 17,
		"says": "attacks faster"},
	"regen": {"name": "Mending", "kind": "buff", "bad": false, "color": Color(0.5, 1.0, 0.6), "tint": 0.12, "fx": "st_regen", "icon": 18,
		"says": "heals over time"},
	"enrage": {"name": "Enraged", "kind": "buff", "bad": false, "color": Color(1.0, 0.15, 0.1), "tint": 0.4, "flicker": 0.5, "fx": "st_enrage", "icon": 19,
		"says": "hits harder and moves faster, but is easier to hurt"},
	"invuln": {"name": "Untouchable", "kind": "buff", "bad": false, "color": Color(0.8, 0.9, 1.0), "tint": 0.3, "fx": "", "icon": 20,
		"says": "cannot be hurt"},
	"timestop": {"name": "Held in time", "kind": "cc", "hard": true, "bad": true, "color": Color(0.6, 0.8, 1.0), "tint": 0.6, "fx": "st_timestop", "icon": 21,
		"says": "stopped mid-motion"},
	"stealth": {"name": "Unseen", "kind": "buff", "bad": false, "color": Color(0.6, 0.7, 0.9), "fx": "", "icon": 22,
		"says": "foes lose track of you; the first blow from hiding hits harder"},
	"bless": {"name": "Blessed", "kind": "buff", "bad": false, "color": Color(1.0, 0.9, 0.55), "rig": "halo", "tint": 0.12, "fx": "bless", "icon": 23,
		"says": "takes a fifth less damage"},
	# the marks left on what cannot bleed or be poisoned (Tune.MARKS): they borrow Sundered's and Cursed's pictures in
	# a tint of their own
	"fracture": {"name": "Fractured", "kind": "mark", "bad": true, "color": Color(0.93, 0.89, 0.78), "tint": 0.2,
		"fx": "st_weak", "icon": 11, "says": "takes a tenth more damage"},
	"wither": {"name": "Withered", "kind": "mark", "bad": true, "color": Color(0.55, 0.65, 0.45), "tint": 0.25,
		"fx": "st_curse", "icon": 12, "says": "deals 15% less damage"},
}
const ORDER := ["freeze", "stun", "timestop", "root", "fear", "burn", "poison", "bleed", "shock", "chill", "wet",
	"slow", "weak", "fracture", "curse", "wither", "silence", "shield", "invuln", "might", "fury", "haste", "regen",
	"bless", "enrage", "stealth"]
const HELD := ["stun", "freeze", "timestop"]

static var _icons: Texture2D


static func icons() -> Texture2D:
	if _icons == null and ResourceLoader.exists(ICONS):
		_icons = load(ICONS)
	return _icons


static func icon_rect(id: String) -> Rect2:
	var i := int(DEFS[id]["icon"]) if DEFS.has(id) else 0
	return Rect2((i % ICON_COLS) * ICON_PX, int(i / float(ICON_COLS)) * ICON_PX, ICON_PX, ICON_PX)


## Put a named effect on a target with the game's usual numbers. `base` is the attacker's base
## damage; `k` scales the strength. This is what attacks, shots, ground fields and traps call.
static func inflict(t, effect: String, base: float, src = null, k: float = 1.0) -> bool:
	if t == null or not is_instance_valid(t) or not t.alive:
		return false
	match effect:
		"burn": return t.add_status("burn", 3.0, base * 0.22 * k, src)
		"poison": return t.add_status("poison", 4.0, base * 0.18 * k, src)
		"bleed": return t.add_status("bleed", 4.0, base * 0.09 * k, src)
		"slow": return t.apply_slow(0.55, 2.2)
		"chill": return t.add_status("chill", 4.0, 0.0, src)
		"freeze": return t.add_status("freeze", 2.2, 0.0, src)
		"shock": return t.add_status("shock", 3.2, base * 0.12 * k, src)
		"wet": return t.add_status("wet", 6.0, 0.0, src)
		"weak": return t.add_status("weak", 4.0, 0.0, src)
		"curse": return t.add_status("curse", 5.0, 0.0, src)
		"stun": return t.add_status("stun", 1.1, 0.0, src)
		"root": return t.add_status("root", 1.6, 0.0, src)
		"fear": return t.add_status("fear", 2.5, 0.0, src)
		"silence": return t.add_status("silence", 4.0, 0.0, src)
	return false
