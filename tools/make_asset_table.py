#!/usr/bin/env python3
"""Write docs/ASSETS.md: every Meshy asset in the game, where it came from and what was done to it."""
import json, os

ROOT = "/home/claude/ashroot"
man = {a["id"]: a for a in json.load(open("/home/claude/pipeline/manifest.json"))["assets"]}
reg = json.load(open(f"{ROOT}/data/assets.json"))
cs = json.load(open("/home/claude/pipeline/char_state.json"))

KIT_NAMES = {"PLAYER": "player", "MOB": "mob", "CASTER": "caster", "GOLEM": "golem", "BOSS": "boss", "NPC": "npc"}


def origin(a):
    s = a["steps"][0]
    if s["op"] == "remesh":
        return "existing 3D model in the account"
    if s["op"] == "i23d" and "from" in s:
        return "existing concept image in the account"
    if s["op"] == "i2i":
        return "existing image, re-posed with image-to-image"
    return "new: text-to-image concept"


def chain(a, aid):
    names = {"t2i": "text-to-image", "i2i": "image-to-image", "i23d": "image-to-3D + PBR texture", "remesh": "remesh",
             "rig": "rig (Mixamo skeleton)", "anim": "animation", "retex": "retexture (original UVs)"}
    out = []
    for s in a["steps"]:
        if s["op"] == "anim":
            n = len(reg["chars"].get(aid, {}).get("anims", {})) or len(s.get("actions", []))
            out.append(f"{n} animation clips")
        else:
            out.append(names.get(s["op"], s["op"]))
    return " → ".join(out)


lines = ["# Asset list", "",
         "Every model, texture, rig and animation clip below was produced with Meshy. `tris` is the triangle count of the file",
         "shipped in `assets/`. Nothing this pipeline made was decimated after Meshy; textures were only re-encoded from PNG to JPEG.",
         "The models in the last section are the owner's own, made on the Meshy website; that section says how many there are and what was done to each.", ""]

lines += ["## Characters (rigged on Meshy's Mixamo skeleton, animated from the Meshy animation library)", "",
          "| id | origin | Meshy steps | tris | height | clips |", "|---|---|---|---:|---:|---|"]
for aid, a in man.items():
    if aid in reg["chars"]:
        c = reg["chars"][aid]
        lines.append(f"| `{aid}` | {origin(a)} | {chain(a, aid)} | {c.get('tris', 0):,} | {c.get('height')} m | {', '.join(c.get('anims', {}).keys())} |")

lines += ["", "## Props, kit pieces, creatures and items", "", "| id | origin | Meshy steps | tris |", "|---|---|---|---:|"]
for aid, a in man.items():
    if aid in reg["props"]:
        lines.append(f"| `{aid}` | {origin(a)} | {chain(a, aid)} | {reg['props'][aid].get('tris', 0):,} |")

lines += ["", "## Textures and pictures", "", "| id | origin | use |", "|---|---|---|"]
for aid, a in man.items():
    if aid.startswith("tex_arm_"):
        lines.append(f"| `{aid}` | new: text-to-image | the tiling material a being's third-form armour is clad in (laid over the pieces by `src/actors/GearRig.gd`) |")
    elif aid.startswith("tex_"):
        lines.append(f"| `{aid}` | new: text-to-image | tiling ground / wall texture (made seamless and given a derived normal map by `tools/package_assets.py`) |")
    elif aid.startswith("arm_") and aid.endswith("_t2"):
        lines.append(f"| `{aid}` | Meshy retexture of `{aid[:-3]}` with its original UVs | the second-form skin of that piece: base colour, metal / roughness and normal maps (`assets/tex/skin_{aid}_*.jpg`) |")
    elif aid == "ui_title":
        lines.append(f"| `{aid}` | new: text-to-image | title screen key art |")
    elif aid == "fxtex_armourer":
        lines.append(f"| `{aid}` | new: text-to-image | the sign on the ground at the Armourer's forge (`assets/ui/armourer_sigil.png`) |")
    elif aid.startswith("fxtex_"):
        mark = "d_" + aid[len("fxtex_"):]
        lines.append(f"| `{aid}` | new: text-to-image | ground mark `{mark}` for the effects (painted flat by Meshy, turned into a mask by `tools/make_fx_textures.py`) |")
n_v = len([k for k in reg["textures"] if k.startswith("vista_")])
lines.append(f"| `vista_01` … `vista_{n_v:02d}` | existing 16:9 images in the account | the Rise from Ashes cinematic |")
lines += ["", "The other effect pictures in `assets/tex/fx` (particle sprites, runes, the puddle, ripple and footprint marks, the status",
          "pictures on the HUD) are not from Meshy: `tools/make_fx_textures.py` draws them. Every sound is synthesised by",
          "`tools/make_audio.py`.", ""]
USER_NOTES = {
    "user_samurai": ("Female Samurai", "the Armourer at her forge in Lastlight", "thinned, textures to 2K; Meshy's humanoid rig from the website, its weights carried onto the thinned model; the Unwritten's clips carried onto its skeleton"),
    "user_demon": ("Demon Warrior", "the Lava-Scaled Demon, a foe of the Crimson Ossuary", "thinned, textures to 2K; Meshy's humanoid rig from the website, its weights carried onto the thinned model; the Obsidian Golem's clips carried onto its skeleton"),
    "user_drixelax": ("Drixelax", "Drixelax, a foe of the Crimson Ossuary and the Rootdeep", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Crimsontaken's clips carried onto its skeleton"),
    "user_barkhulk": ("(unnamed)", "the Sporebark Hulk, a foe of the Rootdeep", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Obsidian Golem's clips carried onto its skeleton"),
    "user_imp": ("(unnamed)", "the Cinder Imp, a foe of the Crimson Ossuary", "as the owner rigged it on the website (humanoid); textures 8K to 2K; the Goblin Scout's clips carried onto its skeleton"),
    "user_mosscap": ("Mosscap Goblin", "a foe of the Gloomvein Mines and the Rootdeep", "re-rigged as a humanoid on the website; the Goblin Scout's clips"),
    "user_mossbound": ("Mossbound Knight", "a foe of the Rootdeep, carrying the Restored Knight Sword", "re-rigged as a humanoid on the website; the Bone Pilgrim's clips"),
    "user_abbot": ("The Spore Abbot", "a foe of the Rootdeep", "re-rigged as a humanoid on the website; the Gloam Cultist's clips"),
    "user_wraith": ("Ashen Wraith Archer", "a foe of the Crimson Ossuary", "re-rigged as a humanoid on the website; the Bone Pilgrim's clips"),
    "user_myc_warden": ("Mycelium Warden", "a foe of the Rootdeep", "re-rigged as a humanoid on the website; the Crimsontaken's clips"),
    "user_flame_warden": ("Mycelial Warden", "a foe of the Crimson Ossuary", "re-rigged as a humanoid on the website; the Gloam Cultist's clips"),
    "user_slime_behemoth": ("Crimson Slime Behemoth", "a foe of the Gloomvein Mines", "re-rigged as a humanoid on the website (the original's link had expired: the rigged copy as it is); the Emerald Golem's clips"),
    "user_claude_knight": ("Claude Knight", "a foe of the Crimson Ossuary, with the owner's sword and shield", "re-rigged as a humanoid on the website; the Pit Warden's clips"),
    "user_claude_hero": ("Claude Knight (the same model, a second time)", "the Ashen Knight: the player's knight and the first of the three beings, with the owner's sword and shield",
                         "the same website rig; the model and its textures as the owner made them (base colour 8K, nothing made smaller); the thirteen clips of the player kit, carried from the Knight's earlier body (`tools/build_hero.py`)"),
    "user_gearblade": ("Crimson Gearblade", "a foe of the Gloomvein Mines and the Crimson Ossuary", "re-rigged as a humanoid on the website; the Knight's clips"),
    "user_valkyrie": ("Celestial Valkyrie", "a foe of the Rootdeep", "re-rigged as a humanoid on the website; the Gloom Champion's clips"),
    "user_codex": ("Codex_Base_Paladin", "Codex, by the Memorial in Lastlight", "re-rigged as a humanoid on the website; the Lamplighter's clips"),
    "user_sillaex": ("Sillaex", "a foe of the Rootdeep", "re-rigged as a humanoid on the website (the original's link had expired: the rigged copy as it is); the Unwritten's clips"),
    "user_samurai_armour": ("Samurai Modular Armor Set", "worn by the Armourer: cuirass and shoulder guards on her chest, belt on her hips", "thinned, textures to 2K"),
    "user_samurai_boots": ("Samurai Greaves Boots", "worn by the Armourer, one on each foot", "thinned, textures to 2K"),
    "user_katana": ("Samurai Serrated Katana", "at the Armourer's hip", "thinned, textures to 2K"),
    "user_lava_sword": ("Demon Lava Sword", "in the Demon's right hand, and on the rack beside the forge", "thinned, textures to 2K"),
    "user_lava_shield": ("Demon Lava Shield", "on the Demon's left forearm, and beside the forge", "thinned, textures to 2K"),
    "user_knight_sword": ("Restored Knight Sword", "in the Mossbound Knight's right hand, and on the rack beside the forge", "remeshed on the website (its link had expired); textures to 2K"),
    "user_claude_kit": ("sword and shield, lettered CLAUDE", "the sword and shield of the Ashen Knight and of the Claude Knight (one model, cut in two at the gap between them)", "remeshed on the website (its link had expired); textures to 2K"),
}
lines += ["## The owner's own models, made on the Meshy website", "",
          "Made by the game's owner: seven with the Meshy 3D Agent (image to 3D with 4K textures), three rigged characters from the",
          "owner's workspace, twelve more characters re-rigged as humanoids on the website, and two weapons remeshed there. The",
          "Agent's models were thinned for the game by `tools/agent_prep.py`. All seventeen characters stand on humanoid rigs made",
          "by Meshy's website; the clips are the game's own, carried onto those rigs by `tools/retarget.py` (see",
          "`docs/MESHY_NOTES.md`). None of them cost API credits. One of the seventeen, the Claude Knight, is in the list twice:",
          "as the foe he was, and as the Knight the player wakes as (`user_claude_hero`).", "",
          "| id | name in the account | what was done here | tris | clips | in the game |", "|---|---|---|---:|---|---|"]
for aid, (title, where, done) in USER_NOTES.items():
    if aid in reg["chars"]:
        c = reg["chars"][aid]
        lines.append(f"| `{aid}` | {title} | {done} | {c.get('tris', 0):,} | {', '.join(c.get('anims', {}).keys())} | {where} |")
    elif aid in reg["props"]:
        lines.append(f"| `{aid}` | {title} | {done} | {reg['props'][aid].get('tris', 0):,} | | {where} |")
lines.append("")
open(f"{ROOT}/docs/ASSETS.md", "w").write("\n".join(lines))
print("chars", len(reg["chars"]), "props", len(reg["props"]), "-> docs/ASSETS.md")
