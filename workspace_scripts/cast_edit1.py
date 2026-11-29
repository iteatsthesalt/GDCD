#!/usr/bin/env python3
"""Add three more of the owner's own rigged characters to the game as enemies (run only when no Godot is running):
Drixelax (the owner's name for it) in the Crimson Ossuary and the Rootways, the Sporebark Hulk in the Rootways,
the Cinder Imp in the Ossuary. Each takes the moves of a kind already in the game, whose clips it carries."""
import re

ROOT = "/home/claude/ashroot/src/"


def edit(path, pairs):
    src = open(ROOT + path).read()
    for old, new in pairs:
        if old not in src:
            raise SystemExit(f"{path}: not found: {old[:70]!r}")
        if src.count(old) != 1:
            raise SystemExit(f"{path}: found {src.count(old)} times: {old[:70]!r}")
        src = src.replace(old, new)
    open(ROOT + path, "w").write(src)
    print("edited", path)


edit("actors/Enemy.gd", [
    ('\t"champion_gloom": "metal", "champion_crimson": "metal", "demon_lava": "stone"}',
     '\t"champion_gloom": "metal", "champion_crimson": "metal", "demon_lava": "stone",\n'
     '\t"drixelax": "flesh", "barkhulk": "plant", "imp": "flesh"}'),
    ('\t"champion_gloom": {"name": "The Gloom Champion"',
     '\t# three more of the owner\'s own characters, each on the humanoid rig the owner had Meshy make for it;\n'
     '\t# each fights like a kind already here, whose clips tools/retarget.py carried onto its skeleton\n'
     '\t"drixelax": {"name": "Drixelax", "model": "user_drixelax", "h": 2.0, "hp": 115.0, "dmg": 17.0, "speed": 4.8, "r": 0.48, "ai": "melee",\n'
     '\t\t"attacks": [A_TAKEN_SLASH, A_TAKEN_LUNGE], "xp": 30.0, "embers": 17, "aura": Color(1.0, 0.3, 0.12), "on_hit": "burn"},\n'
     '\t"barkhulk": {"name": "Sporebark Hulk", "model": "user_barkhulk", "h": 2.7, "hp": 240.0, "dmg": 21.0, "speed": 2.3, "r": 0.9, "ai": "melee", "poise": 1.0,\n'
     '\t\t"attacks": [A_GOLEM_PUNCH, A_GOLEM_SLAM, A_GOLEM_FISTS], "xp": 50.0, "embers": 32, "element": "poison", "aura": Color(0.75, 0.95, 0.35), "big": true},\n'
     '\t"imp": {"name": "Cinder Imp", "model": "user_imp", "h": 1.1, "hp": 28.0, "dmg": 8.0, "speed": 5.9, "r": 0.38, "ai": "melee",\n'
     '\t\t"attacks": [A_STAB], "xp": 7.0, "embers": 4, "aura": Color(1.0, 0.4, 0.12), "on_hit": "burn"},\n'
     '\t"champion_gloom": {"name": "The Gloom Champion"'),
])

src = open(ROOT + "world/Dungeon.gd").read()
old_cata = '\t\t["demon_lava", "skull", "skull"],\n'
old_root = '\t\t["sporepod", "sporepod", "sporepod", "skull", "skull"],\n\t],\n}'
for old in (old_cata, old_root):
    if src.count(old) != 1:
        raise SystemExit(f"Dungeon.gd: found {src.count(old)} times: {old[:50]!r}")
src = src.replace(old_cata, old_cata + '\t\t["drixelax", "imp", "imp"],\n\t\t["imp", "imp", "imp", "skull"],\n')
src = src.replace(old_root, '\t\t["sporepod", "sporepod", "sporepod", "skull", "skull"],\n'
                            '\t\t["barkhulk", "sporepod", "sporepod"],\n\t\t["drixelax", "drixelax", "crimsontaken"],\n\t],\n}')
open(ROOT + "world/Dungeon.gd", "w").write(src)
print("edited world/Dungeon.gd")
print(re.findall(r'"(?:drixelax|barkhulk|imp)": \{"name": "[^"]*"', open(ROOT + "actors/Enemy.gd").read()))
