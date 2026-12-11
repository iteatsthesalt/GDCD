extends Node
## The shared constellation: 277 static nodes. One branch per being, bridges between
## neighbouring branches. Currency alone never unlocks it: nodes also need triumphs and
## time actually lived by that being, and bridges need progress on both sides.

const BRANCHES := ["knight", "nightfox", "unwritten"]
const BRANCH_COLORS := [Color(1.0, 0.6, 0.25), Color(0.7, 0.45, 1.0), Color(0.25, 0.95, 0.8)]
const TIERS := 8
const PER_TIER := 10

var nodes: Dictionary = {}
var order: Array = []

const STAT_LABEL := {
	"hp": "Max health", "hp_pct": "Max health", "dmg_pct": "Damage", "stamina": "Stamina", "speed_pct": "Move speed",
	"crit": "Critical chance", "crit_dmg": "Critical damage", "resist": "Damage resistance", "ember_pct": "Ember gain",
	"luck": "Luck", "flask": "Flask charges", "flask_heal_pct": "Flask healing", "lifesteal": "Health on kill",
	"magnet": "Pickup reach", "stagger_pct": "Stagger power", "xp_pct": "Experience", "stam_regen_pct": "Stamina regen",
	"dodge_cost_pct": "Dodge cost", "dot_pct": "Burn and poison damage",
}
const PCT_KEYS := ["hp_pct", "dmg_pct", "speed_pct", "crit", "crit_dmg", "resist", "ember_pct", "flask_heal_pct",
	"stagger_pct", "xp_pct", "stam_regen_pct", "dodge_cost_pct", "dot_pct"]

# per-branch minor stat rotation (index j within a tier)
const MINOR := {
	"knight": ["hp", "dmg_pct", "resist", "hp", "stagger_pct", "stamina", "dmg_pct", "flask_heal_pct", "hp", "resist"],
	"nightfox": ["speed_pct", "crit", "stamina", "dmg_pct", "stam_regen_pct", "crit_dmg", "speed_pct", "dodge_cost_pct", "crit", "dmg_pct"],
	"unwritten": ["ember_pct", "luck", "hp", "dot_pct", "magnet", "ember_pct", "lifesteal", "xp_pct", "luck", "dmg_pct"],
}
const MINOR_VALUE := {
	"hp": 5.0, "dmg_pct": 0.015, "resist": 0.008, "stagger_pct": 0.03, "stamina": 4.0, "flask_heal_pct": 0.03,
	"speed_pct": 0.008, "crit": 0.008, "stam_regen_pct": 0.03, "crit_dmg": 0.04, "dodge_cost_pct": -0.02,
	"ember_pct": 0.02, "luck": 0.04, "dot_pct": 0.05, "magnet": 0.15, "lifesteal": 2.0, "xp_pct": 0.02,
}
const KEYSTONES := {
	"knight": [
		["Bulwark", "bulwark", "Take 20% less damage while you are mid-swing.", 4],
		["Deep Flask", "deep_flask", "+2 flask charges.", 4],
		["Kindled Heart", "kindled_heart", "Once per life, a killing blow leaves you at 1 health instead.", 8],
		["Giant's Arm", "giants_arm", "+25% damage. Heavy attacks always stagger.", 8],
	],
	"nightfox": [
		["Afterimage", "afterimage", "Dodging through an enemy slashes it.", 4],
		["Second Wind", "second_wind", "Each kill restores 14 stamina.", 4],
		["Killing Tempo", "tempo", "Each hit in a row adds 4% damage, up to 40%. Resets when you are hit.", 8],
		["Nine Lives", "nine_lives", "12% chance to shrug off a hit entirely.", 8],
	],
	"unwritten": [
		["Hoarder's Thread", "hoarder", "+25% ember gain.", 4],
		["Spore Bloom", "spore_bloom", "Things you kill burst into poisonous spores.", 4],
		["Rootbound", "rootbound", "Heal 3% of max health on every kill.", 8],
		["Chaos Bloom", "chaos_bloom", "Every life begins with +0.5 Chaos and +0.5 Luck.", 8],
	],
}
const NOTABLE_NAMES := {
	"knight": ["Tempered", "Oathbound", "Ironblood", "Standfast", "Hammerfall", "Vigil", "Rampart", "Forgeborn"],
	"nightfox": ["Quickstep", "Moonfang", "Lowlight", "Slipshadow", "Razorwind", "Stalker", "Fleetfoot", "Duskclaw"],
	"unwritten": ["Threadsense", "Gleaner", "Mycelial", "Sporewise", "Emberkin", "Rootwhisper", "Fruiting", "Unbound"],
}
const BRIDGE_NAMES := [["Beast-Knight", "beast_knight", "+10% damage and +10% move speed."],
	["Spore-Fang", "spore_fang", "Critical hits poison."],
	["Ash-Warden", "ash_warden", "+15% max health and +15% ember gain."]]


func _ready() -> void:
	_build()


func _cost(tier: int, kind: String) -> int:
	var base := int(round(30.0 * pow(tier, 1.5) / 5.0)) * 5
	if kind == "notable":
		base = int(base * 1.8 / 5.0) * 5
	elif kind == "keystone":
		base *= 4
	return base


func _build() -> void:
	nodes.clear()
	order.clear()
	_add({"id": "core", "branch": "core", "tier": 0, "j": 0, "kind": "core", "pos": Vector2.ZERO, "links": [],
		"name": "The First Ember", "desc": "Where every return begins.", "effects": {}, "flag": "", "cost": 0})
	for b in BRANCHES.size():
		var being: String = BRANCHES[b]
		var theta0 := deg_to_rad(-90.0 + b * 120.0)
		var key_i := 0
		for t in range(1, TIERS + 1):
			var r := 130.0 + t * 92.0
			for j in PER_TIER:
				var ang := theta0 + deg_to_rad((j - 4.5) / PER_TIER * 72.0)
				var id := "%s_%d_%d" % [being, t, j]
				var kind := "minor"
				var effects := {}
				var nm := ""
				var desc := ""
				var flag := ""
				if (t == 4 or t == 8) and (j == 4 or j == 5):
					kind = "keystone"
					var ks: Array = KEYSTONES[being][key_i]
					key_i += 1
					nm = ks[0]
					flag = ks[1]
					desc = ks[2]
					if flag == "giants_arm":
						effects["dmg_pct"] = 0.25
					elif flag == "deep_flask":
						effects["flask"] = 2
					elif flag == "hoarder":
						effects["ember_pct"] = 0.25
				elif j == 2 or j == 7:
					kind = "notable"
					var s1: String = MINOR[being][j]
					var s2: String = MINOR[being][(j + 3) % PER_TIER]
					effects[s1] = MINOR_VALUE[s1] * (2.0 + t * 0.35)
					effects[s2] = effects.get(s2, 0.0) + MINOR_VALUE[s2] * (1.5 + t * 0.25)
					nm = "%s %s" % [NOTABLE_NAMES[being][t - 1], "I" if j == 2 else "II"]
				else:
					var s: String = MINOR[being][j]
					effects[s] = MINOR_VALUE[s] * (1.0 + (t - 1) * 0.22)
					nm = STAT_LABEL[s]
				var links: Array = []
				if t == 1:
					if j == 4 or j == 5:
						links.append("core")
				else:
					links.append("%s_%d_%d" % [being, t - 1, j])
				if j > 0:
					links.append("%s_%d_%d" % [being, t, j - 1])
				_add({"id": id, "branch": being, "tier": t, "j": j, "kind": kind, "pos": Vector2(cos(ang), sin(ang)) * r,
					"links": links, "name": nm, "desc": desc, "effects": effects, "flag": flag, "cost": _cost(t, kind)})
	# bridges: 3 rows x 4 nodes between each pair of neighbouring branches (36 nodes)
	for b in BRANCHES.size():
		var left: String = BRANCHES[b]
		var right: String = BRANCHES[(b + 1) % BRANCHES.size()]
		var mid := deg_to_rad(-90.0 + b * 120.0 + 60.0)
		var rows := [3, 5, 7]
		for ri in rows.size():
			var t: int = rows[ri]
			var r := 130.0 + t * 92.0
			for j in 4:
				var ang := mid + deg_to_rad((j - 1.5) / 4.0 * 34.0)
				var id := "bridge%d_%d_%d" % [b, t, j]
				var kind := "minor"
				var effects := {}
				var nm := "Crossing"
				var desc := ""
				var flag := ""
				if t == 7 and j == 1:
					kind = "keystone"
					nm = BRIDGE_NAMES[b][0]
					flag = BRIDGE_NAMES[b][1]
					desc = BRIDGE_NAMES[b][2]
					if flag == "beast_knight":
						effects = {"dmg_pct": 0.10, "speed_pct": 0.10}
					elif flag == "ash_warden":
						effects = {"hp_pct": 0.15, "ember_pct": 0.15}
				else:
					var sl: String = MINOR[left][(j * 3 + ri) % PER_TIER]
					var sr: String = MINOR[right][(j * 3 + ri + 5) % PER_TIER]
					effects[sl] = MINOR_VALUE[sl] * (1.2 + t * 0.2)
					effects[sr] = effects.get(sr, 0.0) + MINOR_VALUE[sr] * (1.2 + t * 0.2)
					nm = "Crossing: %s / %s" % [STAT_LABEL[sl], STAT_LABEL[sr]]
				var links: Array = []
				if j == 0:
					links.append("%s_%d_%d" % [left, t, PER_TIER - 1])
				else:
					links.append("bridge%d_%d_%d" % [b, t, j - 1])
				if j == 3:
					links.append("%s_%d_%d" % [right, t, 0])
				if ri > 0:
					links.append("bridge%d_%d_%d" % [b, rows[ri - 1], j])
				_add({"id": id, "branch": "bridge%d" % b, "tier": t, "j": j, "kind": kind, "pos": Vector2(cos(ang), sin(ang)) * r,
					"links": links, "name": nm, "desc": desc, "effects": effects, "flag": flag, "cost": int(_cost(t, kind) * 1.25),
					"sides": [left, right]})
	# make links two-way
	for id in order:
		for other in nodes[id]["links"]:
			if nodes.has(other) and not nodes[other]["links"].has(id):
				nodes[other]["links"].append(id)


func _add(n: Dictionary) -> void:
	nodes[n["id"]] = n
	order.append(n["id"])


func count() -> int:
	return order.size()


func owned(id: String) -> bool:
	return Save.data["stars"]["owned"].has(id)


func owned_in(branch: String) -> int:
	var n := 0
	for id in Save.data["stars"]["owned"]:
		if nodes.has(id) and nodes[id]["branch"] == branch:
			n += 1
	return n


func gate_for(tier: int) -> Dictionary:
	if tier >= 7:
		return {"triumphs": 6, "minutes": 45}
	if tier >= 5:
		return {"triumphs": 3, "minutes": 15}
	if tier >= 3:
		return {"triumphs": 1, "minutes": 0}
	return {"triumphs": 0, "minutes": 0}


## Returns "" when the node can be bought now, otherwise the reason it cannot.
func blocked_reason(id: String) -> String:
	var n: Dictionary = nodes[id]
	if owned(id):
		return "Already kindled."
	var adjacent := false
	for l in n["links"]:
		if owned(l):
			adjacent = true
			break
	if not adjacent:
		return "Not connected to a kindled star."
	var gate := gate_for(n["tier"])
	var sides: Array = n.get("sides", [n["branch"]])
	for being in sides:
		var tri: int = int(Save.meta["triumphs"].get(being, 0))
		var mins: float = float(Save.meta["playtime"].get(being, 0.0)) / 60.0
		var title: String = G.BEINGS[being]["title"]
		if tri < gate["triumphs"]:
			return "%s needs %d triumphs (has %d)." % [title, gate["triumphs"], tri]
		if mins < gate["minutes"]:
			return "%s needs %d minutes lived (has %d)." % [title, gate["minutes"], int(mins)]
		if sides.size() > 1 and owned_in(being) < 8:
			return "Bridges need 8 stars kindled on the %s branch (has %d)." % [title, owned_in(being)]
	if int(Save.bank["embers"]) < int(n["cost"]):
		return "Needs %d banked embers." % n["cost"]
	return ""


func buy(id: String) -> bool:
	if blocked_reason(id) != "":
		return false
	if not Save.spend(int(nodes[id]["cost"]), "stars"):
		return false
	Save.data["stars"]["owned"].append(id)
	Save.mark()
	Save.write()
	return true


## Sum of every kindled star as it applies to one being. Own branch counts fully, the
## other branches at half strength; keystone powers only for the beings they belong to.
func bonuses(being: String) -> Dictionary:
	var out := {"flags": {}}
	for id in Save.data["stars"]["owned"]:
		if not nodes.has(id):
			continue
		var n: Dictionary = nodes[id]
		var sides: Array = n.get("sides", [n["branch"]])
		var mine: bool = sides.has(being)
		var w := 1.0 if mine else 0.5
		for k in n["effects"]:
			out[k] = float(out.get(k, 0.0)) + float(n["effects"][k]) * w
		if n["flag"] != "" and mine:
			out["flags"][n["flag"]] = true
	return out


func describe(id: String) -> String:
	var n: Dictionary = nodes[id]
	var lines: Array = []
	if n["desc"] != "":
		lines.append(n["desc"])
	for k in n["effects"]:
		var v: float = n["effects"][k]
		if k == "flask" and n["flag"] == "deep_flask":
			continue
		if n["flag"] != "" and n["desc"] != "":
			continue
		if PCT_KEYS.has(k):
			lines.append("%s%s%% %s" % ["+" if v >= 0 else "", snapped(v * 100.0, 0.1), STAT_LABEL.get(k, k)])
		else:
			lines.append("+%s %s" % [snapped(v, 0.1), STAT_LABEL.get(k, k)])
	return "\n".join(lines)
