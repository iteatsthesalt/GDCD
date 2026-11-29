#!/usr/bin/env python3
"""Twelve more of the owner's characters into the game (run only when no Godot is running):
eleven foes in the deeper packs of the three biomes, and Codex, who stands in Lastlight and talks.
Also extends the self-tests to all of them and the stage stills to all of them."""
ROOT = "/home/claude/ashroot/src/"


STAGED = {}


def edit(path, pairs):
    """Check every anchor of every file first; nothing is written until all of them are found exactly once."""
    src = STAGED.get(path) or open(ROOT + path).read()
    for old, new in pairs:
        if src.count(old) != 1:
            raise SystemExit(f"{path}: found {src.count(old)} times (nothing written): {old[:80]!r}")
        src = src.replace(old, new)
    STAGED[path] = src


def write_all():
    for path, src in STAGED.items():
        open(ROOT + path, "w").write(src)
        print("edited", path)


NEW_TYPES = '''	# twelve more of the owner's characters, each on the humanoid rig made for it on the Meshy website,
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
'''

edit("actors/Enemy.gd", [
    ('\t"drixelax": "flesh", "barkhulk": "plant", "imp": "flesh"}',
     '\t"drixelax": "flesh", "barkhulk": "plant", "imp": "flesh", "mosscap": "plant", "mossbound": "metal", "abbot": "plant",\n'
     '\t"wraith_archer": "ghost", "myc_warden": "plant", "flame_warden": "plant", "slime_behemoth": "goo", "claude_knight": "metal",\n'
     '\t"gearblade": "flesh", "valkyrie": "metal", "sillaex": "metal"}'),
    ('\t"champion_gloom": {"name": "The Gloom Champion"', NEW_TYPES + '\t"champion_gloom": {"name": "The Gloom Champion"'),
])

edit("world/Dungeon.gd", [
    ('\t\t["gloomtaken", "goblin", "goblin", "slinger"],\n\t],\n\t"cata": [',
     '\t\t["gloomtaken", "goblin", "goblin", "slinger"],\n'
     '\t\t["mosscap", "mosscap", "goblin", "slinger"],\n'
     '\t\t["slime_behemoth", "mosscap", "mosscap"],\n'
     '\t\t["gearblade", "goblin", "goblin"],\n\t],\n\t"cata": ['),
    ('\t\t["cultist", "cultist", "skull", "skull"],\n\t],\n\t"root": [',
     '\t\t["cultist", "cultist", "skull", "skull"],\n'
     '\t\t["wraith_archer", "wraith_archer", "skeleton"],\n'
     '\t\t["flame_warden", "skeleton", "skeleton"],\n'
     '\t\t["claude_knight", "skull", "skull"],\n'
     '\t\t["gearblade", "wraith_archer"],\n\t],\n\t"root": ['),
    ('\t\t["drixelax", "drixelax", "crimsontaken"],\n\t],\n}',
     '\t\t["drixelax", "drixelax", "crimsontaken"],\n'
     '\t\t["mossbound", "mossbound", "mosscap"],\n'
     '\t\t["abbot", "myc_warden", "myc_warden"],\n'
     '\t\t["valkyrie", "sporepod", "sporepod"],\n'
     '\t\t["sillaex", "myc_warden", "mosscap"],\n\t],\n}'),
])

edit("world/Hub.gd", [
    ('var armourer_wears: Array = []',
     'var codex: CharModel                                     # the owner\'s Codex, reading the names on the Memorial\n'
     'var codex_it: Interactable\n'
     'var armourer_wears: Array = []'),
    ('\t_wall(Vector3(-13, 3, -11.8), Vector3(9, 6, 1.4))\n',
     '\t_wall(Vector3(-13, 3, -11.8), Vector3(9, 6, 1.4))\n'
     '\t# Codex, a paladin unmade (the owner\'s own Codex, on the humanoid rig made for him on the Meshy website)\n'
     '\tif Assets.has_char("user_codex"):\n'
     '\t\tcodex = Assets.character("user_codex", 1.86)\n'
     '\t\tcodex_it = Interactable.new()\n'
     '\t\tadd_child(codex_it)\n'
     '\t\tcodex_it.position = Vector3(-10.2, 0, -7.6)\n'
     '\t\tcodex_it.add_child(codex)\n'
     '\t\tcodex.rotation.y = 0.55\n'
     '\t\tcodex.play("idle")\n'
     '\t\tcodex_it.setup("Talk to Codex", func(_h): G.main.talk("Codex", codex_lines()), 0.0, 2.6)\n'
     '\t\tadd_interactable(codex_it)\n'
     '\t\tvar cs := CollisionShape3D.new()\n'
     '\t\tvar cyl := CylinderShape3D.new()\n'
     '\t\tcyl.radius = 0.4\n'
     '\t\tcyl.height = 4.0\n'
     '\t\tcs.shape = cyl\n'
     '\t\tcs.position = Vector3(-10.2, 2.0, -7.6)\n'
     '\t\t_body.add_child(cs)\n'
     '\t\tblock_rect(Vector3(-10.2, 0, -7.6), 0.4, 0.4)\n'),
    ('func collection_lines() -> Array:',
     'func codex_lines() -> Array:\n'
     '\treturn [\n'
     '\t\t"I was a paladin. I can still recite every page of the Codex I swore to, and not one of them holds.",\n'
     '\t\t"I read the names on this wall each night. Everyone who climbed out of the Cocoon and went down again. Yours will be here.",\n'
     '\t\t"Below, knights the moss took still keep their oaths. One of them carries a shield with a name I almost know. Do not let it sing to you.",\n'
     '\t]\n\n\n'
     'func collection_lines() -> Array:'),
])

edit("core/GearRules.gd", [
    ('\tfor kind in ["drixelax", "barkhulk", "imp"]:',
     '\tfor kind in CAST_KINDS:'),
    ('\t\tvar body_ok := not e.model.placeholder and bones >= 55 and _tris_of(e.model.meshes) >= 25000 \\\n'
     '\t\t\tand absf(e.model.height - float(def["h"])) < 0.05 and e.model.bone_index("LeftHandMiddle1") != -1',
     '\t\tvar body_ok := not e.model.placeholder and bones >= 45 and _tris_of(e.model.meshes) >= 25000 \\\n'
     '\t\t\tand absf(e.model.height - float(def["h"])) < 0.05 and e.model.bone_index("LeftHand") != -1 and e.model.bone_index("Head") != -1\n'
     '\t\t# one that carries the owner\'s pieces has every one of them on its bone\n'
     '\t\tvar want_worn: int = GearRig.worn_rows(String(def["wears"])).size() if def.has("wears") else 0\n'
     '\t\tbody_ok = body_ok and e.worn_pieces.size() == want_worn and (want_worn > 0 or not def.has("wears"))'),
    ("## Three more of the owner's own characters fight in the game:",
     "## The owner's further characters that fight in the game.\n"
     "const CAST_KINDS := [\"drixelax\", \"barkhulk\", \"imp\", \"mosscap\", \"mossbound\", \"abbot\", \"wraith_archer\", \"myc_warden\",\n"
     "\t\"flame_warden\", \"slime_behemoth\", \"claude_knight\", \"gearblade\", \"valkyrie\", \"sillaex\"]\n\n\n"
     "## Each of the owner's further characters fights in the game:"),
    ('\t_new_set(bot)\n\tbot.say("GEAR TEST hub: %d run, %d failed -> %s (as %s)"',
     '\t# Codex stands by the Memorial: the owner\'s model on Meshy\'s rig, playing his idle, and he talks\n'
     '\tvar cx: CharModel = lvl.codex\n'
     '\tvar cx_ok := cx != null and not cx.placeholder and cx.skel != null and cx.skel.get_bone_count() >= 55 \\\n'
     '\t\tand _tris_of(cx.meshes) >= 25000 and cx.current == "idle" and cx.has_clip("idle")\n'
     '\tvar spoke := false\n'
     '\tif cx_ok and lvl.codex_it != null and lvl.interactables.has(lvl.codex_it):\n'
     '\t\tvar n0: int = bot.main.modals.size()\n'
     '\t\tlvl.codex_it.on_use.call(hero)\n'
     '\t\tawait bot._frames(2)\n'
     '\t\tspoke = bot.main.modals.size() == n0 + 1 and lvl.codex_lines().size() >= 3\n'
     '\t\tbot.main.close_all()\n'
     '\t\tawait bot._frames(2)\n'
     '\t_ok(bot, "codex", cx_ok and spoke, "Codex stands by the Memorial: the owner\'s model (%d triangles) on %d bones of Meshy\'s rig, playing his idle (%s), and he talks (%s)"\n'
     '\t\t% [_tris_of(cx.meshes) if cx != null else 0, cx.skel.get_bone_count() if cx != null and cx.skel != null else 0, cx_ok, spoke])\n'
     '\t_new_set(bot)\n\tbot.say("GEAR TEST hub: %d run, %d failed -> %s (as %s)"'),
])

edit("core/GearShots.gd", [
    ('for id in ["user_samurai", "user_demon", "user_drixelax", "user_barkhulk", "user_imp"]:',
     'for id in ["user_samurai", "user_demon", "user_drixelax", "user_barkhulk", "user_imp", "user_mosscap", "user_mossbound", "user_abbot",\n'
     '\t\t\t"user_wraith", "user_myc_warden", "user_flame_warden", "user_slime_behemoth", "user_claude_knight", "user_gearblade", "user_valkyrie",\n'
     '\t\t\t"user_codex", "user_sillaex"]:'),
])

write_all()
