#!/usr/bin/env python3
"""Rewrite the section of docs/MESHY_NOTES.md about the owner's own models (they are now on Meshy's own rigs,
wear the owner's own pieces, and three more of them are in the game)."""
PATH = "/home/claude/ashroot/docs/MESHY_NOTES.md"
src = open(PATH).read()
a = src.index("## The user's own models, made with the Meshy Agent")
b = src.index("## What Meshy was not used for")
NEW = """## The user's own models, made on the Meshy website

Ten models in the game were made by the game's owner on the Meshy website, not by this pipeline. Seven came from the
**Meshy 3D Agent** on 16 November; three are characters the owner had rigged there on 13 November.

| Model | From the website | In the game | Where |
|---|---|---|---|
| Female Samurai | 1,674,062 triangles; humanoid rig, 67 bones | 300,000 triangles on that rig, 13 clips | The Armourer, at her forge in Lastlight |
| Demon Warrior | 2,387,906 triangles; humanoid rig, 66 bones | 300,000 triangles on that rig, 8 clips | The Lava-Scaled Demon, in the Crimson Ossuary |
| Samurai Modular Armor Set | 3,511,028 triangles | 200,000 | Worn by the Armourer: cuirass and shoulder guards on her chest, belt and tassels on her hips |
| Samurai Greaves Boots | 3,063,550 triangles | 120,000 | Worn by the Armourer, one on each foot |
| Samurai Serrated Katana | 232,732 triangles | 60,000 | At the Armourer's hip |
| Demon Lava Sword | 232,766 triangles | 60,000 | In the Demon's right hand; a second on the rack beside the forge |
| Demon Lava Shield | 1,641,428 triangles | 100,000 | On the Demon's left forearm; a second beside the forge |
| Drixelax | 30,357 triangles; humanoid rig, 68 bones | as it is, 10 clips | An enemy of the Crimson Ossuary and the Rootways |
| (unnamed bark giant) | 30,872 triangles; humanoid rig, 62 bones | as it is, 8 clips | The Sporebark Hulk, in the Rootways |
| (unnamed winged imp) | 41,934 triangles; humanoid rig, 66 bones | as it is, 10 clips | The Cinder Imp, in the Crimson Ossuary |

None of this cost a credit that is counted below: the Agent has its own credits, and rigging on the website left the
website's balance where it was (1,071).

### What the command line can see of the website

- Models the Agent generates show up in the account's ordinary lists, so `meshy image-to-3d get <id>` downloads them.
- **Rig tasks made on the website are in no list.** `meshy rigging list` shows only what the API made. But
  `meshy rigging get <id>` answers for a website rig once its id is known, with the rigged character and the walk and
  run that come with a humanoid rig. The ids are on the website's Assets page (each card's picture is stored under its
  task id). `tools/meshy_rig_get.py` fetches a rig by id; `tools/meshy_names.py` names a list of ids.
- **Links last three days.** A rig the owner made on 13 November could still be fetched on the afternoon of the 16th;
  another, made two hours earlier, could not. A model called Restored Knight Sword had gone the same way.
- **Smart Rig is not a humanoid rig.** The 28 rigs the owner made on 16 November were Smart Rig: about 70 bones named
  `Bone_001` and so on, no clips, and the website's own animation library says it does not support Smart Rig models
  yet. The **Humanoid** type gives a mixamorig skeleton with fingers, and extra chains for hair and loose cloth.
- Clips added to a humanoid rig from the website's library stay on the website: its download button exports them, the
  command line does not return them.

### How the two characters were made to move

1. **Thinning.** Agent models are far heavier than a game can carry (the armour set alone is 3.5 million triangles
   and 131 MB). `tools/agent_prep.py` thins them by quadric edge collapse that keeps the texture layout (pymeshlab),
   so each model's own textures still fit, and brings the textures from 4K to 2K.
2. **Meshy's rig.** Each was rigged as a Humanoid in the website's Animate tool, in the owner's browser: the markers
   Meshy places by itself, with the groin marker moved down from the sash to the pelvis (and the Samurai's knees a
   little lower, under her trousers). The rigged character was then fetched with the command line.
3. **Its weights on the denser model.** The website rigs a 48,000-triangle (Samurai) or 29,000-triangle (Demon) copy.
   `tools/retarget.py` carries that copy's skin weights onto the 300,000-triangle model of step 1, which is the same
   surface: the two lie 1.1 mm and 1.5 mm apart at the median, 3 mm at the 99th percentile.
4. **The game's clips on its skeleton.** The game's clips were made by Meshy for other characters on the same family
   of skeleton. `tools/retarget.py` carries them across bone by bone: each bone turns as far from its rest as the
   donor's bone has turned in the world, after a swing that lays the two resting bones along each other, so every
   limb points where the donor's points whatever pose either was rigged in. Feet take no swing, so flat stays flat;
   the hips travel in proportion to hip height. The Samurai takes the Unwritten's thirteen clips, the Demon the
   Obsidian Golem's eight (so his moves keep the timing the game already has for them).

How close that is to Meshy's own work was measured where Meshy's answer is known: carry one of the game's characters'
clips onto another's skeleton and compare with the clip Meshy made for that other (`tools/retarget_checks.sh`).
Unwritten to Knight, all thirteen clips: bones turned 2.6 to 3.0 degrees off on average (worst single bone and
moment 14.5), joints 0.4 to 1.2% of body height out of place. Obsidian Golem to Frost Golem, eight clips: 2.9 to
4.3 degrees, joints 6 to 11% (the two golems rest differently; the same golem to the Topaz Golem is 2.2%). No such
number exists for the Samurai and the Demon themselves: Meshy made no copy of these clips for them.

The three older characters (Drixelax, the Sporebark Hulk, the Cinder Imp) skip steps 1 to 3: the owner had already
rigged them as humanoids, so they are used as fetched, textures brought from 8K to 2K, with the clips of the
Crimsontaken, the Obsidian Golem and the Goblin Scout carried onto them (`tools/build_cast.py`).

### The owner's pieces, worn

The armour, boots and blades have no bones. `tools/armour_fit.py` places them on the two characters the same way it
places a playable being's set (its `WEARS` table; `data/armour_fit.json`, under `wearers`), and `GearRig.wear` hangs
each on its bone: the armour is cut at the waist so the belt rides the hips, and the pair of boots is cut down the
middle, one on each foot. `tools/fit_poke.py` measures where a body shows through a piece: the cuirass covers her
chest from every forward direction with 6 to 24 mm to spare. These pieces do not break, mend or change form; that
is the playable beings' armour.

### What is not in the game

- The owner's other Smart Rig characters (Mosscap Goblin, Mossbound Knight, The Spore Abbot, Ashen Wraith Archer,
  Mycelium Warden, Mycelial Warden, Poison Mycelium Beastfolk, Crimson Slime Behemoth, Claude Knight,
  Codex_Base_Paladin, Crimson Gearblade, Celestial Valkyrie, Neon Voidfang, Neon Abyss Wyrm, Stormblood Dragon,
  Sillaex). Each needs the Humanoid re-rig of step 2, which is done in the owner's browser; the browser was no longer
  linked when their turn came.
- The gauntlets: the Agent made a picture of them, not yet a model.
- Clips from the website's own library for these characters (see above).

"""
open(PATH, "w").write(src[:a] + NEW + src[b:])
print("rewrote the owner's-models section:", len(NEW.split("\n")), "lines")
