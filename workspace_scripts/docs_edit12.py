#!/usr/bin/env python3
"""tools/make_asset_table.py: the owner's models are ten now, five of them characters on Meshy's own rigs."""
PATH = "/home/claude/ashroot/tools/make_asset_table.py"
src = open(PATH).read()
a = src.index("USER_NOTES = {")
b = src.index('lines.append("")\nopen(f"{ROOT}/docs/ASSETS.md"')
NEW = '''USER_NOTES = {
    "user_samurai": ("Female Samurai", "the Armourer at her forge in Lastlight", "thinned, textures to 2K; Meshy's humanoid rig from the website, its weights carried onto the thinned model; the Unwritten's clips carried onto its skeleton"),
    "user_demon": ("Demon Warrior", "the Lava-Scaled Demon, a foe of the Crimson Ossuary", "thinned, textures to 2K; Meshy's humanoid rig from the website, its weights carried onto the thinned model; the Obsidian Golem's clips carried onto its skeleton"),
    "user_drixelax": ("Drixelax", "Drixelax, a foe of the Crimson Ossuary and the Rootways", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Crimsontaken's clips carried onto its skeleton"),
    "user_barkhulk": ("(unnamed)", "the Sporebark Hulk, a foe of the Rootways", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Obsidian Golem's clips carried onto its skeleton"),
    "user_imp": ("(unnamed)", "the Cinder Imp, a foe of the Crimson Ossuary", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Goblin Scout's clips carried onto its skeleton"),
    "user_samurai_armour": ("Samurai Modular Armor Set", "worn by the Armourer: cuirass and shoulder guards on her chest, belt on her hips", "thinned, textures to 2K"),
    "user_samurai_boots": ("Samurai Greaves Boots", "worn by the Armourer, one on each foot", "thinned, textures to 2K"),
    "user_katana": ("Samurai Serrated Katana", "at the Armourer's hip", "thinned, textures to 2K"),
    "user_lava_sword": ("Demon Lava Sword", "in the Demon's right hand, and on the rack beside the forge", "thinned, textures to 2K"),
    "user_lava_shield": ("Demon Lava Shield", "on the Demon's left forearm, and beside the forge", "thinned, textures to 2K"),
    "user_knight_sword": ("Restored Knight Sword", "on the rack beside the forge", "thinned"),
}
lines += ["## The owner's own models, made on the Meshy website", "",
          "Made by the game's owner: seven with the Meshy 3D Agent (image to 3D with 4K textures), three rigged characters from the",
          "owner's workspace. The Agent's models were thinned for the game by `tools/agent_prep.py`. All five characters stand on",
          "humanoid rigs made by Meshy's website; the clips are the game's own, carried onto those rigs by `tools/retarget.py` (see",
          "`docs/MESHY_NOTES.md`). None of them cost API credits.", "",
          "| id | name in the account | what was done here | tris | clips | in the game |", "|---|---|---|---:|---|---|"]
for aid, (title, where, done) in USER_NOTES.items():
    if aid in reg["chars"]:
        c = reg["chars"][aid]
        lines.append(f"| `{aid}` | {title} | {done} | {c.get('tris', 0):,} | {', '.join(c.get('anims', {}).keys())} | {where} |")
    elif aid in reg["props"]:
        lines.append(f"| `{aid}` | {title} | {done} | {reg['props'][aid].get('tris', 0):,} | | {where} |")
'''
src = src[:a] + NEW + src[b:]
old = "The seven models at the end are the owner's own, made with the Meshy Agent: those were thinned, and two were given bones here."
if src.count(old) != 1:
    raise SystemExit("intro line not found")
src = src.replace(old, "The ten models at the end are the owner's own, made on the Meshy website: seven were thinned here, and the five characters among them stand on rigs Meshy's website made.")
open(PATH, "w").write(src)
print("edited tools/make_asset_table.py")
