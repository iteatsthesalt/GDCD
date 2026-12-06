# How Meshy made this game

Almost everything you can see in ASHROOT came out of Meshy: 20 rigged and animated characters, 76 props / kit
pieces / creatures / effect models / armour pieces, 12 second-form armour skins, 11 tiling textures (ground, wall
and three armour materials), 9 flat marks (eight for the effects, one for the forge), the title key art, and the
pictures in the Rise cinematic. On top of those are 25 models the owner made on the Meshy website (18 of them
characters, on rigs Meshy's website made; one character, the Claude Knight, is counted twice, as a foe and as the
Knight the player wakes as). `docs/ASSETS.md` lists every file with its origin and the steps that produced it. (What is not from
Meshy: particle sprites and the pictures on the HUD, which a script draws; see the end of this page.)

The work was done through `meshy-cli` (the same REST API the web app uses), driven by the scripts in `tools/`.

## The pipeline, step by step

| Step | Meshy feature | What it did here |
|---|---|---|
| Concept | **Text to Image** | One front-facing concept per new asset. Characters were prompted in a T-pose (`--pose-mode t-pose`) so they would rig cleanly. |
| Model | **Image to 3D** (standard model, PBR on) | Concept image → textured GLB. `should_remesh` + `target_polycount` set the triangle budget in the same call. Base colour, metallic-roughness and normal maps come back embedded. |
| Reuse | `--input-task-id` | Images and models already in the account were used directly by task id, without re-uploading: the mine and catacomb kits, both thrones, the ember token, the evolved knights, the unarmoured figure, the paladin, priest, six golems, beastfolk, nightfox, dragon crabs, sword, skull, arch, knight statue and mandala. |
| Budget | **Remesh** | The existing account models were about 1.5 million faces each. Rigging accepts at most ~380k, so heroes and bosses were remeshed to 300k and golems to 150k. Nothing went lower than that. |
| Skeleton | **Rigging**, `skeleton_template: "mixamo"` | Every biped got Meshy's Mixamo-compatible skeleton: bones are named `mixamorig:Hips`, `mixamorig:RightHand` and so on. Godot imports the colon as an underscore (`mixamorig_RightHand`). |
| Motion | **Animation** (library of 678 actions) | Clips were requested **one action per task** and merged into the rig locally (`tools/anim_merge.py`). A single-action task finishes in about half a minute; a ten-action task took over twelve. Six kits were used: player, mob, caster, golem, boss, NPC. |
| Ground | **Text to Image** | Eight square ground / wall pictures, made seamless and given a normal map by `tools/package_assets.py`. |
| Art | **Text to Image** | The 16:9 title art. The Rise cinematic uses 16:9 "dimension" images that were already in the account. |

Batching: the web app's **Batch Images to 3D** turns up to ten images into ten separate models in one run (paid
plans; one set of options for the whole batch; the Multi-view, Split and Texture options of single Image to 3D are
not offered there). Through the API the equivalent is to submit tasks in parallel, which is what
`tools/orchestrate.py` does (24 at a time here).

## Triangle counts

Godot has no hard polygon limit, so nothing was reduced for the engine's sake:

* heroes and bosses: about 300,000 triangles each
* golems, the Lamplighter, dragon crabs: about 150,000
* other enemies: 100,000 to 125,000
* props: 15,000 to 260,000

Godot builds automatic LODs for every mesh at import, so distant models cost less without touching the source files.
Textures were re-encoded from PNG to JPEG (quality 90) to keep the download reasonable; resolution is unchanged
(4K on the three heroes and the major bosses, 2K elsewhere).

## Clip timing

Library clips have long lead-ins and settles (a "slash" is three seconds long; the blade moves for a quarter of one).
`tools/anim_timing.py` runs forward kinematics on the Mixamo skeleton for every clip and finds when the weapon hand
moves fastest. Those times are what the attack tables in `src/actors/Hero.gd` and `src/actors/Enemy.gd` use
(`from` = where playback starts inside the clip, `hits` = when the blow lands), so damage, telegraphs and
animation line up.

## Mixamo and Blender

Because the rigs already use Mixamo bone names, a character can go to Mixamo for more motion:

1. Export from Meshy as FBX with the Mixamo skeleton (or convert `assets/chars/<id>.glb` in Blender).
2. If Mixamo refuses the upload, it is usually the dense mesh or the metallic / roughness maps: send a remeshed
   (10k to 30k) or untextured copy, animate that, and put the clip back on the full model. The skeleton is the same.
3. Download "FBX, with skin, in place". Add the clip to the GLB's animation list and give it a logical name in
   `data/assets.json` under the character's `anims`.

In Blender the stack order that matters is Armature first, Geometry Nodes after it, so effects read the posed mesh.
The in-engine equivalent is `src/fx/RigFx.gd`: every effect reads bone positions from the posed skeleton each frame.

## Lumen Rig, in engine

`RigFx.gd` is a 3D port of the Lumen Rig studio: the same ten effects (aura, trails, sparks, circuit, frost, flame,
halo, dissolve, wisps, electric), the same five bone chains, the same emitter presets (full body, hands, feet, head,
spine) and the same density / noise / size controls. The **Rig Lab** on the title screen is the studio itself running
on the real characters. In the game the effects mark things that matter: the sword hand that holds Emberbrand, elite
enemies (one effect per affix), Chaos Lords (halo and arcs), boss phases, tamed beasts, and bodies dissolving.

## Meshy in the effects pass

The effects (see `docs/EFFECTS.md`) are mostly particles, light and shaders, which are code. Meshy made the parts of
them that are things:

| What | Meshy feature | How it is used |
|---|---|---|
| `fx_ice_spikes`, `fx_rock_spikes`, `fx_root_spikes` | Text to Image, then Image to 3D with texture | Models that burst out of the floor and sink back: what dies frozen, a golem's fists, the Ascended's roots. The ice is also hung upside down as the icicles a Frost Golem calls down. |
| `fx_meteor` | the same | The Pit Warden's meteors: the model falls, gathering speed and tumbling, with a trail and a light. |
| `prop_crate`, `prop_ember_keg`, `prop_urn` | the same | Things to break. |
| eight flat marks: three magic circles, frost, roots, scorch, cracks, blood | **Text to Image** | Prompted as flat, top-down, on a plain ground. Meshy paints them white-on-black or black-on-white; `tools/make_fx_textures.py` turns each into a mask, and the game projects them on the floor as decals. |

Two things worth knowing if you do the same. A text-to-image picture has no transparency, so ask for a plain black
or plain white ground and cut the mask from brightness. And a model meant to be seen for a second (a spike, a
meteor) does not need a large triangle budget: these are 30,000 to 41,000 each.

## Separate armour

Every playable being wears four separate pieces of armour that break off and can be mended, changed and reforged
(`docs/ARMOUR.md` has the rules and the tables). What Meshy made for it:

| What | Meshy feature | Notes |
|---|---|---|
| Twelve armour pieces, four for each being | **Text to Image**, then **Image to 3D** with texture | Prompted as "one single isolated piece of armour floating upright exactly as it sits when worn by an invisible standing person, seen straight from the front", so that every piece comes back upright and facing forward. 80,000 to 100,000 triangles each. |
| Twelve second forms | **Retexture** with `--enable-original-uv` | The same mesh and the same texture layout with new base colour, metal / roughness and normal maps, so the game swaps textures and keeps the model. |
| Three third-form materials | **Text to Image** | One tiling material for each being. The game lays it over the piece; twelve more re-skins did not fit in the credits that were left. |
| The Knight without his plate | **Image to Image** from his concept, then Image to 3D, Rigging, Animation | His first body had the plate and the sword modelled in. An image-to-image edit ("the same man in his arming clothes, no armour, empty hands") kept him recognisable. Not in the game since 6 December 2026: the Knight is the owner's Claude Knight now (see "The user's own models" below). His thirteen clips live on in that body. |
| His sword | Text to Image, Image to 3D | A model of its own in his right hand. Not in the game since 6 December 2026: he carries the owner's sword. |

Two things worth knowing. A re-skin made by Retexture with the original UVs is the cheapest way to get a second look
for a model (10 credits against 39 for a new one), and it cannot misfit. And pieces made one at a time each come back
at their own size and position (every Meshy model is about 1.9 units tall, whatever it is), so fitting them to a body
is its own job: here `tools/armour_fit.py` does it from drawings, and the game reads the result.

## The user's own models, made on the Meshy website

Twenty-four models in the game were made by the game's owner on the Meshy website, not by this pipeline. Seven came
from the **Meshy 3D Agent** on 16 November; three are characters the owner had rigged there on 13 November; twelve
are characters the owner had made earlier and Smart Rigged, re-rigged as humanoids in the owner's browser on 16
November; two are weapons whose links had expired, remeshed there the same day so they could be fetched again.

| Model | From the website | In the game | Where |
|---|---|---|---|
| Female Samurai | 1,674,062 triangles; humanoid rig, 67 bones | 300,000 triangles on that rig, 13 clips | The Armourer, at her forge in Lastlight |
| Demon Warrior | 2,387,906 triangles; humanoid rig, 66 bones | 300,000 triangles on that rig, 8 clips | The Lava-Scaled Demon, in the Crimson Ossuary |
| Samurai Modular Armor Set | 3,511,028 triangles | 200,000 | Worn by the Armourer: cuirass and shoulder guards on her chest, belt and tassels on her hips |
| Samurai Greaves Boots | 3,063,550 triangles | 120,000 | Worn by the Armourer, one on each foot |
| Samurai Serrated Katana | 232,732 triangles | 60,000 | At the Armourer's hip |
| Demon Lava Sword | 232,766 triangles | 60,000 | In the Demon's right hand; a second on the rack beside the forge |
| Demon Lava Shield | 1,641,428 triangles | 100,000 | On the Demon's left forearm; a second beside the forge |
| Drixelax | 30,357 triangles; humanoid rig, 68 bones | as it is, 10 clips | An enemy of the Crimson Ossuary and the Rootdeep |
| (unnamed bark giant) | 30,872 triangles; humanoid rig, 62 bones | as it is, 8 clips | The Sporebark Hulk, in the Rootdeep |
| (unnamed winged imp) | 41,934 triangles; humanoid rig, 66 bones | as it is, 10 clips | The Cinder Imp, in the Crimson Ossuary |
| Mosscap Goblin | 49,627 triangles; re-rigged, 66 bones | as it is, the Goblin Scout's 10 clips | Gloomvein Mines and the Rootdeep; quick, poisons |
| Mossbound Knight | 47,379 triangles; re-rigged, 66 bones | as it is, the Bone Pilgrim's 10 clips | The Rootdeep, carrying the Restored Knight Sword |
| The Spore Abbot | 41,466 triangles; re-rigged, 66 bones | as it is, the Gloam Cultist's 9 clips | The Rootdeep: hexes from range, calls help |
| Ashen Wraith Archer | 52,116 triangles; re-rigged, 66 bones | as it is, the Bone Pilgrim's 10 clips | The Crimson Ossuary: shoots from range |
| Mycelium Warden | 26,186 triangles; re-rigged, 58 bones | as it is, the Crimsontaken's 10 clips | The Rootdeep; poisons |
| Mycelial Warden | 34,421 triangles; re-rigged, 50 bones | as it is, the Gloam Cultist's 9 clips | The Crimson Ossuary; sets you burning |
| Crimson Slime Behemoth | link expired: Meshy's rigged copy, 41,580 triangles, 89 bones | as it is, the Emerald Golem's 8 clips | Gloomvein Mines; poisons |
| Claude Knight | 40,318 triangles; re-rigged, 76 bones | as it is, the Pit Warden's 12 clips | The Crimson Ossuary, with the owner's sword and shield |
| Claude Knight, a second time (6 December) | the same model on the same rig, its textures as the owner made them (base colour 8192 x 8192) | as it is, the Knight's 13 clips | **The Ashen Knight**, the player's own knight, with the same sword and shield (`tools/build_hero.py`) |
| Crimson Gearblade | 32,077 triangles; re-rigged, 57 bones | as it is, the Knight's 13 clips | Gloomvein Mines and the Crimson Ossuary; makes you bleed |
| Celestial Valkyrie | 39,372 triangles; re-rigged, 82 bones | as it is, the Gloom Champion's 12 clips | The Rootdeep |
| Codex_Base_Paladin | 31,305 triangles; re-rigged, 63 bones | as it is, the Lamplighter's 4 clips | Codex, by the Memorial in Lastlight; he talks |
| Sillaex | link expired: Meshy's rigged copy, 28,665 triangles, 66 bones | as it is, the Unwritten's 13 clips | The Rootdeep; chills |
| Restored Knight Sword | remeshed: 51,525 triangles | as it is | In the Mossbound Knight's right hand, and on the rack beside the forge |
| Sword and shield (lettered CLAUDE) | remeshed: 38,935 triangles | as it is, cut in two at the gap between them | The Claude Knight's right hand and left forearm |

None of this cost a credit that is counted below: the Agent has its own credits, and rigging and remeshing on the
website left the website's balance where it was (1,071). The eleven new foes come with the last packs of their biome's
list, which the first floors do not draw from, so they are met deeper down.

### What the command line can see of the website

- Models the Agent generates show up in the account's ordinary lists, so `meshy image-to-3d get <id>` downloads them.
- **Rig tasks made on the website are in no list.** `meshy rigging list` shows only what the API made. But
  `meshy rigging get <id>` answers for a website rig once its id is known, with the rigged character and the walk and
  run that come with a humanoid rig. The ids are on the website's Assets page (each card's picture is stored under its
  task id). `tools/meshy_rig_get.py` fetches a rig by id; `tools/meshy_names.py` names a list of ids.
- **Links last three days.** A rig the owner made on 13 November could still be fetched on the afternoon of the 16th;
  another, made two hours earlier, could not. A model called Restored Knight Sword had gone the same way. **Remesh
  on the website gives a lapsed model fresh links**: it is a new task (no credits), and `meshy remesh get <id>`
  fetches it. The Restored Knight Sword and the owner's sword and shield came back that way.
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
Unwritten to Knight, all thirteen clips: bones turned 2.6 to 3.0 degrees off on average (the worst single bone at a
single moment, 14.5), joints 0.3 to 1.2% of body height out of place. Unwritten to Nightfox, four clips: 3.7 to 4.4
degrees, joints 3 to 4%. Obsidian Golem to Frost Golem, eight clips: 2.9 to 4.3 degrees on average (worst 37),
joints 6 to 11% (the two golems rest differently; from the same golem to the Topaz Golem, two clips, 2.2 and 2.3%).
No such number exists for the Samurai and the Demon themselves: Meshy made no copy of these clips for them.

The three older characters (Drixelax, the Sporebark Hulk, the Cinder Imp) skip steps 1 to 3: the owner had already
rigged them as humanoids, so they are used as fetched, textures brought from 8K to 2K, with the clips of the
Crimsontaken, the Obsidian Golem and the Goblin Scout carried onto them (`tools/build_cast.py`).

The twelve re-rigged characters skip step 1: their website models are already of a game's size (26,000 to 52,000
triangles), so step 3 carries the rig's weights onto the model as it is. For the Crimson Slime Behemoth and Sillaex
the original's link had expired, so the copy Meshy rigged is used as it is. All twelve were rigged standing in a
T-pose, and each takes the clips of the game character it fights like (`tools/build_cast2.py`; `tools/cast_stats.py`
reads the figures in the table above from the files). One texture needed a correction: Meshy's metal-and-roughness
map called 90% of the Crimson Slime Behemoth polished metal (`tools/glb_metal_stats.py`), so it was drawn as a black
mirror. Its metallic factor is set to 0 (`tools/glb_set_metal.py`) and it shows the crimson of its own texture. On
the other eleven, at most two thirds of the texture is metal (the armoured ones) and the stills show them as their
textures do, so they are drawn as Meshy made them.

### The owner's pieces, worn

The armour, boots and blades have no bones. `tools/armour_fit.py` places them on the two characters the same way it
places a playable being's set (its `WEARS` table; `data/armour_fit.json`, under `wearers`), and `GearRig.wear` hangs
each on its bone: the armour is cut at the waist so the belt rides the hips, and the pair of boots is cut down the
middle, one on each foot. `tools/fit_poke.py` measures where a body shows through a piece: the cuirass covers her
chest from every forward direction with 6 to 24 mm to spare. These pieces do not break, mend or change form; that
is the playable beings' armour.

The Mossbound Knight and the Claude Knight carry the owner's weapons the same way. They were rigged in a T-pose and
the Demon in an A-pose, so their weapons take the Demon's hold turned 60 degrees with the arm. The sword and shield
are one model; a cut at the gap between them gives the Claude Knight the sword in his right hand and the shield on
his left forearm, its lettered face outward.

### What is not in the game

- Four of the owner's Smart Rig characters: Neon Voidfang, Neon Abyss Wyrm and Stormblood Dragon are not built like
  a person, so the humanoid re-rig that brought the other twelve in does not fit them, and the Poison Mycelium
  Beastfolk was not re-rigged in this pass. The same goes for the owner's dragon-and-crab creature.
- The gauntlets: the Agent made a picture of them, not yet a model.
- Clips from the website's own library for these characters (see above).

## What Meshy was not used for

* **Code, UI, audio.** GDScript, menus and the synthesised sound are not Meshy output.
* **Particle sprites, runes, the puddle, ripple and footprint marks, the status pictures.** Drawn by
  `tools/make_fx_textures.py`.
* **Community models.** Downloading from the community library needs the signed-in website, and no browser was
  connected to this session. The CLI's showcase endpoint is Enterprise-only. So no community assets are in the game.
* **Level layout.** Floors are generated in code from the world seed and dressed with the Meshy kits and props.

## Credits spent

About 4,310 credits of the account's 4,313 went into this build (text-to-image 9, image-to-image 12, image-to-3D
with texture 30, retexture 10, remesh 5, rig 5, each animation clip 3); 2 were left at the end. No credits were
bought. The effects pass was about 350 of that: seven models at 39 each and eight flat marks at 9 each. The armour
pass was 749 (`docs/ARMOUR.md` has the breakdown). The owner's ten website-made models cost none of these: the Agent has its own credits, and rigging on the
website left the website's balance (1,071) as it was. That balance is not the API's: the command line still
reported 2.

The last two models were made when the camera came down to eye level and the edge of the town needed something to
look at: `town_wall` (a rampart segment, tiled along the plaza's limits) and `town_gate_tower` (one each side of
the gate). Same route as every other prop: one text-to-image concept, one image-to-3D with texture, 39 credits each.

## Regenerating

`tools/make_manifest.py` writes the asset list, `tools/orchestrate.py` runs the static assets,
`tools/char_pipeline.py` rigs and animates the characters, and `tools/package_assets.py` copies the results into
`assets/` and rewrites `data/assets.json`. They need `meshy-cli` signed in (`meshy auth login`). API-generated
assets are kept by Meshy for three days, so download promptly.
