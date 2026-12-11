class_name Gear
extends RefCounted
## Separate armour and the equipment rules behind it.
##
## Every playable being wears its own set of four pieces: head, shoulders, chest and limbs. Each
## piece is its own Meshy model worn on the rig (see GearRig), with its own durability. A blow
## lands on one of the four places; if a whole piece is worn there it takes a share of the blow
## on itself and wears down. At nothing it breaks apart and comes off, and what it gave is gone
## until it is repaired, or changed for another form you own.
##
## A piece has three forms. Kills made while it is worn and whole temper it; a tempered piece can
## be reforged into its next form at the Armourer's forge in Lastlight. Every form you have forged
## stays yours, with its own wear, so a broken second form can be changed for the first.
##
## The gear belongs to the being, not to the life: a new incarnation finds it as the last one
## left it. Everything here is plain rules on a small dictionary (kept in Save.meta["gear"]);
## nothing in this file draws or spends anything.

const Tune := preload("res://src/core/Tune.gd")          # the numbers of the rules (no class_name: by its path)

const SLOTS := ["head", "shoulders", "chest", "limbs"]
const FORMS := 3
## What a piece of each form can take before it breaks, and how the place it is worn changes that.
const DUR := [100.0, 140.0, 190.0]
const SLOT_DUR := {"head": 1.0, "shoulders": 1.0, "chest": 1.3, "limbs": 0.9}
## Where blows land, out of 100, in this order.
const STRUCK := [["chest", 40], ["shoulders", 25], ["limbs", 20], ["head", 15]]
## The share of a blow the struck piece takes on itself, and how its form improves that.
const SOAK := {"head": 0.30, "shoulders": 0.30, "chest": 0.35, "limbs": 0.25}
const FORM_SOAK := [1.0, 1.2, 1.4]
## Durability lost: for every point soaked, for every blow taken at all, and how much worse a heavy blow is.
const WEAR := 2.0
const WEAR_FLAT := 2.0
const HEAVY_WEAR := 1.5
## Below this share of its durability a piece hangs loose and the HUD warns.
const LOW := 0.3
## Temper: what a kill is worth, and how much a piece needs before it can be reforged (first -> second, second -> third).
const TEMPER_KILL := 1
const TEMPER_ELITE := 3
const TEMPER_BOSS := 10
const TEMPER_NEED := [30, 70]
## Banked embers: to reforge (first -> second, second -> third), and to mend one point of durability of each form.
const REFORGE_COST := [150, 400]
const REPAIR_RATE := [0.5, 0.8, 1.2]
const REPAIR_MIN := 5
## An Ember Well patches the worst worn piece by this share of its durability, once a visit.
const PATCH := 0.5

## The three sets. "gift" is a bonus key the hero already understands (see Hero.recompute);
## "amounts" is what each form gives. "whole" is what the set gives while all four are worn and unbroken.
const SETS := {
	"knight": {
		"set": "the Ashen Plate", "forms": ["Ashen", "Cinder", "Dawn"],
		"colors": [Color(0.78, 0.8, 0.84), Color(1.0, 0.5, 0.15), Color(1.0, 0.86, 0.5)],
		"whole": {"name": "Bulwark", "text": "every piece takes a tenth more of each blow", "soak": 0.10},
		"pieces": {
			"head": {"noun": "Helm", "asset": "arm_knight_head", "gift": "hp", "amounts": [12.0, 20.0, 30.0], "text": "+%d health"},
			"shoulders": {"noun": "Pauldrons", "asset": "arm_knight_shoulder", "gift": "stagger_pct", "amounts": [0.15, 0.25, 0.40],
				"text": "blows stagger %d%% longer"},
			"chest": {"noun": "Cuirass", "asset": "arm_knight_chest", "gift": "resist", "amounts": [0.04, 0.06, 0.09],
				"text": "%d%% less damage from everything"},
			"limbs": {"noun": "Greaves", "asset": "arm_knight_legs", "gift": "stamina", "amounts": [10.0, 16.0, 24.0], "text": "+%d stamina"},
		},
	},
	"nightfox": {
		"set": "the Moonsteel", "forms": ["Moonsteel", "Eclipse", "Starfall"],
		"colors": [Color(0.72, 0.7, 0.95), Color(0.85, 0.3, 1.0), Color(0.6, 0.85, 1.0)],
		"whole": {"name": "Moonstep", "text": "dodging costs a fifth less stamina", "dodge_cost_pct": -0.20},
		"pieces": {
			"head": {"noun": "Mask", "asset": "arm_fox_head", "gift": "crit", "amounts": [0.04, 0.06, 0.09], "text": "+%d%% critical chance"},
			"shoulders": {"noun": "Mantle", "asset": "arm_fox_shoulder", "gift": "speed_pct", "amounts": [0.03, 0.05, 0.08],
				"text": "%d%% faster on foot"},
			"chest": {"noun": "Harness", "asset": "arm_fox_chest", "gift": "stam_regen_pct", "amounts": [0.10, 0.16, 0.24],
				"text": "stamina returns %d%% faster"},
			"limbs": {"noun": "Claws", "asset": "arm_fox_arms", "gift": "dmg_pct", "amounts": [0.06, 0.09, 0.13], "text": "+%d%% damage"},
		},
	},
	"unwritten": {
		"set": "the Graftshell", "forms": ["Graftshell", "Bloomshell", "Written"],
		"colors": [Color(0.86, 0.9, 0.82), Color(0.3, 0.95, 0.7), Color(1.0, 0.8, 0.3)],
		"whole": {"name": "Closed Circuit", "text": "the Ember Art fills a quarter faster", "art_pct": 0.25},
		"pieces": {
			"head": {"noun": "Crown", "asset": "arm_nil_head", "gift": "ember_pct", "amounts": [0.08, 0.12, 0.18], "text": "+%d%% embers"},
			"shoulders": {"noun": "Spurs", "asset": "arm_nil_shoulder", "gift": "dot_pct", "amounts": [0.15, 0.25, 0.40],
				"text": "poison, burn and bleed you deal do %d%% more"},
			"chest": {"noun": "Ribs", "asset": "arm_nil_chest", "gift": "hp", "amounts": [10.0, 16.0, 24.0], "text": "+%d health"},
			"limbs": {"noun": "Greaves", "asset": "arm_nil_legs", "gift": "magnet", "amounts": [0.6, 1.0, 1.5],
				"text": "embers come to you from %.1f m further"},
		},
	},
}
const ROMAN := ["I", "II", "III"]


# --- the saved state --------------------------------------------------------------------------------
## A being's gear as it starts: the first form of every piece, whole and worn.
static func fresh() -> Dictionary:
	var st := {}
	for slot in SLOTS:
		st[slot] = {"worn": 1, "dur": [dur_max(slot, 1), -1.0, -1.0], "temper": 0}
	return st


## The gear of a being as the save holds it (made on first asking).
static func state(being: String) -> Dictionary:
	if not Save.meta.has("gear") or typeof(Save.meta["gear"]) != TYPE_DICTIONARY:
		Save.meta["gear"] = {}
	var book: Dictionary = Save.meta["gear"]
	if not book.has(being) or typeof(book[being]) != TYPE_DICTIONARY:
		book[being] = fresh()
	var st: Dictionary = book[being]
	for slot in SLOTS:                      # a save from before a slot existed, or a damaged one
		if not st.has(slot) or typeof(st[slot]) != TYPE_DICTIONARY or not (st[slot].get("dur") is Array) or (st[slot]["dur"] as Array).size() != FORMS:
			st[slot] = fresh()[slot]
	return st


static func has_set(being: String) -> bool:
	return SETS.has(being)


# --- reading it -------------------------------------------------------------------------------------
static func dur_max(slot: String, form: int) -> float:
	return DUR[clampi(form, 1, FORMS) - 1] * float(SLOT_DUR[slot])


## The form worn in a slot: 1..3, or 0 for nothing.
static func form(st: Dictionary, slot: String) -> int:
	return clampi(int(st[slot].get("worn", 0)), 0, FORMS)


static func owned(st: Dictionary, slot: String, f: int) -> bool:
	return f >= 1 and f <= FORMS and float(st[slot]["dur"][f - 1]) >= 0.0


## The highest form of a piece that has been forged.
static func best(st: Dictionary, slot: String) -> int:
	var b := 0
	for f in range(1, FORMS + 1):
		if owned(st, slot, f):
			b = f
	return b


## Durability left on a given form of a piece (0 when it is broken or was never forged).
static func dur_of(st: Dictionary, slot: String, f: int) -> float:
	return maxf(float(st[slot]["dur"][f - 1]), 0.0) if owned(st, slot, f) else 0.0


## Durability left on the piece that is worn.
static func dur(st: Dictionary, slot: String) -> float:
	var f := form(st, slot)
	return dur_of(st, slot, f) if f > 0 else 0.0


## 0..1: how much of the worn piece is left.
static func health(st: Dictionary, slot: String) -> float:
	var f := form(st, slot)
	return dur(st, slot) / dur_max(slot, f) if f > 0 else 0.0


## Worn and not broken.
static func intact(st: Dictionary, slot: String) -> bool:
	return dur(st, slot) > 0.0


static func broken(st: Dictionary, slot: String) -> bool:
	return form(st, slot) > 0 and dur(st, slot) <= 0.0


static func low(st: Dictionary, slot: String) -> bool:
	return intact(st, slot) and health(st, slot) < LOW


## All four pieces worn and unbroken.
static func whole(st: Dictionary) -> bool:
	for slot in SLOTS:
		if not intact(st, slot):
			return false
	return true


static func count_intact(st: Dictionary) -> int:
	var n := 0
	for slot in SLOTS:
		if intact(st, slot):
			n += 1
	return n


# --- names and words ----------------------------------------------------------------------------------
static func piece_name(being: String, slot: String, f: int) -> String:
	var s: Dictionary = SETS[being]
	return "%s %s" % [s["forms"][clampi(f, 1, FORMS) - 1], s["pieces"][slot]["noun"]]


static func worn_name(being: String, st: Dictionary, slot: String) -> String:
	var f := form(st, slot)
	return piece_name(being, slot, f) if f > 0 else "nothing"


## Is the piece spoken of as several things (pauldrons, greaves) or as one (a helm, a cuirass, a harness)?
static func many(being: String, slot: String) -> bool:
	return ["Pauldrons", "Greaves", "Claws", "Spurs", "Ribs"].has(String(SETS[being]["pieces"][slot]["noun"]))


## What the player is told when a piece gives way, and when it is close to it.
static func broke_text(being: String, slot: String, f: int) -> String:
	if many(being, slot):
		return "%s broke. What they gave is gone until they are mended." % piece_name(being, slot, f)
	return "%s broke. What it gave is gone until it is mended." % piece_name(being, slot, f)


## What the player is told of a set's first broken piece (Gear.SLOTS order) on coming into the town, as broke_text
## words it: "Ashen Pauldrons are broken: what they gave (blows stagger 15% longer) is gone until the Armourer mends
## them." "" when no piece worn is broken.
static func broken_note(being: String, st: Dictionary) -> String:
	if st.is_empty() or not SETS.has(being):
		return ""
	for slot in SLOTS:          # the first broken piece, in this order
		if broken(st, slot):
			var gave := gift_text(being, slot, form(st, slot))
			if many(being, slot):          # a pair: "they", "them"
				return "%s are broken: what they gave (%s) is gone until the Armourer mends them." % [
					worn_name(being, st, slot), gave]
			return "%s is broken: what it gave (%s) is gone until the Armourer mends it." % [worn_name(being, st, slot),
				gave]
	return ""


static func failing_text(being: String, st: Dictionary, slot: String) -> String:
	return "%s %s failing." % [worn_name(being, st, slot), "are" if many(being, slot) else "is"]


static func form_color(being: String, f: int) -> Color:
	return SETS[being]["colors"][clampi(f, 1, FORMS) - 1]


static func asset(being: String, slot: String) -> String:
	return String(SETS[being]["pieces"][slot]["asset"])


## What a form of a piece gives, in words ("+12 health").
static func gift_text(being: String, slot: String, f: int) -> String:
	var p: Dictionary = SETS[being]["pieces"][slot]
	var v: float = float(p["amounts"][clampi(f, 1, FORMS) - 1])
	var text := String(p["text"])
	if text.contains("%.1f"):
		return text % v
	return text % int(round(v * 100.0 if v < 1.0 else v))


# --- what it gives --------------------------------------------------------------------------------------
## The bonuses of every worn, unbroken piece, and of the whole set if all four are, as bonus keys.
static func gifts(being: String, st: Dictionary) -> Dictionary:
	var out := {}
	if not SETS.has(being):
		return out
	var s: Dictionary = SETS[being]
	for slot in SLOTS:
		if not intact(st, slot):
			continue
		var p: Dictionary = s["pieces"][slot]
		var key := String(p["gift"])
		out[key] = float(out.get(key, 0.0)) + float(p["amounts"][form(st, slot) - 1])
	if whole(st):
		for key in s["whole"]:
			if key != "name" and key != "text" and key != "soak":
				out[key] = float(out.get(key, 0.0)) + float(s["whole"][key])
	return out


## Adds the gifts to a hero's bonus dictionary (the one the constellation fills).
static func add_gifts(bonus: Dictionary, being: String, st: Dictionary) -> void:
	var g := gifts(being, st)
	for key in g:
		bonus[key] = float(bonus.get(key, 0.0)) + float(g[key])


## The share of a blow the worn piece in a slot takes on itself (0 if nothing whole is worn there).
static func soak_share(being: String, st: Dictionary, slot: String) -> float:
	if not intact(st, slot):
		return 0.0
	var share: float = float(SOAK[slot]) * float(FORM_SOAK[form(st, slot) - 1])
	if SETS.has(being) and whole(st):
		share += float(SETS[being]["whole"].get("soak", 0.0))
	return share


# --- taking a blow ----------------------------------------------------------------------------------------
## Which place a blow lands on, from a roll of 0..1.
static func struck_slot(roll: float) -> String:
	var at := clampf(roll, 0.0, 0.9999) * 100.0
	var sum := 0.0
	for row in STRUCK:
		sum += float(row[1])
		if at < sum:
			return String(row[0])
	return String(STRUCK[0][0])


## A blow of `dmg` lands (already past the hero's other defences). The struck piece, if one is worn and
## whole, takes its share and wears, by depth_k as much (Hero._gear_soak gives the floor's: deeper foes hit
## harder, so the wear of each blow is scaled back to last as many blows; see Tune.UPKEEP). Returns what happened:
## slot, soaked (damage the hero is spared), broke, went_low, wear.
static func take_blow(being: String, st: Dictionary, dmg: float, heavy: bool, roll: float, aim: String = "",
		depth_k: float = 1.0) -> Dictionary:
	var slot := aim if aim != "" else struck_slot(roll)
	var out := {"slot": slot, "soaked": 0.0, "broke": false, "went_low": false, "wear": 0.0}
	if dmg <= 0.0 or not intact(st, slot):
		return out
	var f := form(st, slot)
	var soaked := dmg * soak_share(being, st, slot)
	var wear := soaked * WEAR + WEAR_FLAT
	if heavy:
		wear *= HEAVY_WEAR
	wear *= depth_k
	var before := dur(st, slot)
	if wear >= before:
		soaked *= before / wear            # it gives what it has left, and no more
		wear = before
	var after := before - wear
	var top := dur_max(slot, f)
	st[slot]["dur"][f - 1] = after
	out["soaked"] = soaked
	out["wear"] = wear
	out["broke"] = after <= 0.0
	out["went_low"] = after > 0.0 and after / top < LOW and before / top >= LOW
	return out


# --- temper and the forge -----------------------------------------------------------------------------------
## Temper needed to reforge the best form of a piece into the next (0 when there is no next).
static func temper_need(st: Dictionary, slot: String) -> int:
	var b := best(st, slot)
	return int(TEMPER_NEED[b - 1]) if b >= 1 and b < FORMS else 0


static func temper(st: Dictionary, slot: String) -> int:
	return int(st[slot].get("temper", 0))


## A kill (worth n) tempers every piece that is worn and whole. Returns the slots that have just become ready.
static func add_temper(st: Dictionary, n: int) -> Array:
	var ready_now: Array = []
	for slot in SLOTS:
		var need := temper_need(st, slot)
		if need <= 0 or not intact(st, slot):
			continue
		var before := temper(st, slot)
		if before >= need:
			continue
		st[slot]["temper"] = mini(before + n, need)
		if before + n >= need:
			ready_now.append(slot)
	return ready_now


## Tempered enough to be reforged into its next form.
static func ready(st: Dictionary, slot: String) -> bool:
	var need := temper_need(st, slot)
	return need > 0 and temper(st, slot) >= need


static func reforge_cost(st: Dictionary, slot: String) -> int:
	var b := best(st, slot)
	return int(REFORGE_COST[b - 1]) if b >= 1 and b < FORMS else 0


## Forge the next form of a piece: it is made whole and put on; the old form is kept as it was.
static func reforge(st: Dictionary, slot: String) -> bool:
	if not ready(st, slot):
		return false
	var next := best(st, slot) + 1
	st[slot]["dur"][next - 1] = dur_max(slot, next)
	st[slot]["worn"] = next
	st[slot]["temper"] = 0
	return true


## Banked embers to make a form of a piece whole again (0 if it is whole or not owned).
static func repair_cost_of(st: Dictionary, slot: String, f: int) -> int:
	if not owned(st, slot, f):
		return 0
	var missing := dur_max(slot, f) - dur_of(st, slot, f)
	if missing <= 0.05:
		return 0
	return maxi(REPAIR_MIN, int(ceil(missing * float(REPAIR_RATE[f - 1]))))


static func repair_cost(st: Dictionary, slot: String) -> int:
	var f := form(st, slot)
	return repair_cost_of(st, slot, f) if f > 0 else 0


static func repair_all_cost(st: Dictionary) -> int:
	var sum := 0
	for slot in SLOTS:
		sum += repair_cost(st, slot)
	return sum


static func repair(st: Dictionary, slot: String) -> void:
	var f := form(st, slot)
	if f > 0:
		st[slot]["dur"][f - 1] = dur_max(slot, f)


static func repair_all(st: Dictionary) -> void:
	for slot in SLOTS:
		repair(st, slot)


## Wear another form you own (0 takes the piece off). Returns false if you do not own it.
static func change(st: Dictionary, slot: String, f: int) -> bool:
	if f != 0 and not owned(st, slot, f):
		return false
	st[slot]["worn"] = f
	return true


## The next form you own after the one worn, going round (for a "change" button). The same form if it is the only one.
static func next_owned(st: Dictionary, slot: String) -> int:
	var f := form(st, slot)
	for i in range(1, FORMS + 1):
		var cand := (f - 1 + i) % FORMS + 1
		if owned(st, slot, cand):
			return cand
	return f


## An Ember Well's patch: the worn piece in the worst state gets back half its durability
## (a broken one is put back together at half). Returns the slot patched, or "" if every piece is whole.
static func patch(st: Dictionary) -> String:
	var worst := ""
	var worst_k := 0.999
	for slot in SLOTS:
		if form(st, slot) == 0:
			continue
		var k := health(st, slot)
		if k < worst_k:
			worst_k = k
			worst = slot
	if worst == "":
		return ""
	var f := form(st, worst)
	var top := dur_max(worst, f)
	st[worst]["dur"][f - 1] = minf(top, dur(st, worst) + top * PATCH)
	return worst


## A being rising again (Save.begin_life): every broken piece it wears is put back together at Tune.UPKEEP's
## rise_patch of its durability. The gear is the being's, not the life's, so its rising mends a little of what the
## last life left broken. Returns how many pieces.
static func rise_patch(st: Dictionary) -> int:
	var n := 0
	for slot in SLOTS:
		if broken(st, slot):          # broken and worn: a piece taken off or whole is left as it is
			var f := form(st, slot)
			st[slot]["dur"][f - 1] = dur_max(slot, f) * float(Tune.UPKEEP["rise_patch"])
			n += 1
	return n


## Every number and name above as plain data (the scene "geardump" writes it to tools/armour_rules.json,
## and docs/ARMOUR.md is made from that file, so the document cannot drift from the rules).
static func rules() -> Dictionary:
	var sets := {}
	for being in SETS:
		var s: Dictionary = SETS[being]
		var pieces := {}
		for slot in SLOTS:
			var p: Dictionary = s["pieces"][slot]
			var names: Array = []
			var gives: Array = []
			var lasts: Array = []
			var takes: Array = []
			var mend: Array = []
			for f in range(1, FORMS + 1):
				names.append(piece_name(being, slot, f))
				gives.append(gift_text(being, slot, f))
				lasts.append(dur_max(slot, f))
				takes.append(float(SOAK[slot]) * float(FORM_SOAK[f - 1]))
				mend.append(maxi(REPAIR_MIN, int(ceil(dur_max(slot, f) * float(REPAIR_RATE[f - 1])))))
			pieces[slot] = {"noun": p["noun"], "asset": p["asset"], "gift": p["gift"], "names": names, "gives": gives,
				"durability": lasts, "soak": takes, "mend_from_broken": mend}
		var whole_gift: Dictionary = s["whole"]
		sets[being] = {"set": s["set"], "forms": s["forms"], "whole_name": whole_gift["name"], "whole_text": whole_gift["text"], "pieces": pieces}
	return {
		"slots": SLOTS, "forms": FORMS, "struck": STRUCK, "wear_per_point": WEAR, "wear_per_blow": WEAR_FLAT, "heavy_wear": HEAVY_WEAR,
		"low": LOW, "temper": {"kill": TEMPER_KILL, "elite": TEMPER_ELITE, "boss": TEMPER_BOSS, "need": TEMPER_NEED},
		"reforge_cost": REFORGE_COST, "repair_rate": REPAIR_RATE, "repair_min": REPAIR_MIN, "patch": PATCH, "sets": sets,
		"wear_depth": Tune.UPKEEP["wear_depth"], "rise_patch": Tune.UPKEEP["rise_patch"],
	}


## One line about a piece for the screens: "Cinder Helm II · 96 / 140 · +20 health".
static func line(being: String, st: Dictionary, slot: String) -> String:
	var f := form(st, slot)
	if f == 0:
		return "%s: nothing worn" % String(SETS[being]["pieces"][slot]["noun"])
	var state_text := "broken" if broken(st, slot) else "%d / %d" % [int(ceil(dur(st, slot))), int(dur_max(slot, f))]
	return "%s %s  ·  %s  ·  %s" % [piece_name(being, slot, f), ROMAN[f - 1], state_text, gift_text(being, slot, f)]
