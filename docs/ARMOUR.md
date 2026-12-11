# Armour and equipment

*Made by `tools/make_armour_doc.py` from `tools/armour_rules.json`, which the game writes from its own rules (`src/core/Gear.gd`, scene `geardump`). Do not edit the numbers here by hand: change the rules and run the two again.*

Every playable being wears its own set of four separate pieces of armour. Each piece is its own Meshy model, carried on the rig by a bone, with its own durability. Blows wear a piece down; at nothing it breaks apart, comes off the body and flies, and what it gave is gone. It stays broken, across floors and across lives, until it is mended, or changed for another form of the piece that you have forged. Every piece has three forms, unique to its being.

The Knight is the exception in how it looks, not in how it works. His body is one of the owner's own knights (the Claude Knight, as the owner made him), a model that is in plate already. His four pieces are that plate: every rule below holds for them, the forge mends and reforges them, the HUD shows them, but they are not drawn as separate models, so on him nothing hangs loose, flies off, or changes its look with its form.

## The rules in one place

- **Where a blow lands.** One of four places, out of 100: chest 40, shoulders 25, limbs 20, head 15.
- **What a piece does with it.** If a whole piece is worn where the blow lands, it takes a share of the blow on itself (the tables below) and the hero is spared that much. A place with nothing whole on it takes the whole blow.
- **Wear.** A piece loses 2 durability for every point it takes on itself, and 2 more for every blow it takes at all. A heavy blow (one worth a fifth of the hero's health or more) wears it 1.5 times as fast. Deeper foes hit harder, so on a floor of level n each blow wears it 1 / (1 + 0.13 × (n - 1)) as much (the town and the first floor are level 1): a piece lasts about as many blows on every floor.
- **What goes past it.** Poison, burning, bleeding and falls do not touch armour and are not reduced by it.
- **Failing.** Under 30% of its durability a piece hangs loose on the body, its square on the HUD pulses red, and you are told.
- **Breaking.** At nothing the piece comes off as a flying model, with a burst, a sound and its name over it. It gives nothing and takes nothing until it is mended. If it would have taken more than it had left, it takes only what it had.
- **Temper.** A kill tempers every piece that is worn and whole: 1 for an ordinary foe, 3 for an elite or a champion, 10 for a boss or a Chaos Lord. A piece needs 30 to be reforged into its second form and 70 more into its third.
- **The Armourer's Forge** (Lastlight, west of the plaza). Paid from the bank. The forge is upkeep: what is spent there counts toward the town's growth but not toward the next life's Chaos or Luck.
  - *Mend*: 0.5, 0.8 or 1.2 embers for each point of durability missing on a first, second or third form, never less than 5.
  - *Reforge*: 150 embers into the second form, 400 into the third. The new form is made whole and put on; the old one stays yours as it was.
  - *Change*: wear any form you have forged. Free. Each form keeps its own wear, so a broken second form can be changed for the first.
- **Ember Wells.** Once a visit a well patches the worst worn piece: it gets back 50% of its durability (a broken piece is put back on at that). Resting at the well does it too, and the well's own Patch then does the next worst piece. In the Dive a rest patches nothing.
- **Whose it is.** The gear belongs to the being, not to the life. A new incarnation finds it as the last one left it, but for a broken piece it wears: its rising puts that back together at 30% of its durability. Coming into the town with a piece broken, you are told which, and what it gave. The Dive wears a copy: nothing that happens to armour there is kept.

## The Ashen Knight (Aldric): the Ashen Plate

Forms: **Ashen**, **Cinder**, **Dawn**. While all four pieces are worn and whole, *Bulwark*: every piece takes a tenth more of each blow.

| Place | Piece | Form | Gives | Durability | Share of a blow | Mend from broken |
|---|---|---|---|---|---|---|
| Head | Ashen Helm | I | +12 health | 100 | 30% | 50 embers |
|  | Cinder Helm | II | +20 health | 140 | 36% | 112 embers |
|  | Dawn Helm | III | +30 health | 190 | 42% | 228 embers |
| Shoulders | Ashen Pauldrons | I | blows stagger 15% longer | 100 | 30% | 50 embers |
|  | Cinder Pauldrons | II | blows stagger 25% longer | 140 | 36% | 112 embers |
|  | Dawn Pauldrons | III | blows stagger 40% longer | 190 | 42% | 228 embers |
| Chest | Ashen Cuirass | I | 4% less damage from everything | 130 | 35% | 65 embers |
|  | Cinder Cuirass | II | 6% less damage from everything | 182 | 42% | 146 embers |
|  | Dawn Cuirass | III | 9% less damage from everything | 247 | 49% | 297 embers |
| Limbs | Ashen Greaves | I | +10 stamina | 90 | 25% | 45 embers |
|  | Cinder Greaves | II | +16 stamina | 126 | 30% | 101 embers |
|  | Dawn Greaves | III | +24 stamina | 171 | 35% | 206 embers |

## The Nightfox (Sable): the Moonsteel

Forms: **Moonsteel**, **Eclipse**, **Starfall**. While all four pieces are worn and whole, *Moonstep*: dodging costs a fifth less stamina.

| Place | Piece | Form | Gives | Durability | Share of a blow | Mend from broken |
|---|---|---|---|---|---|---|
| Head | Moonsteel Mask | I | +4% critical chance | 100 | 30% | 50 embers |
|  | Eclipse Mask | II | +6% critical chance | 140 | 36% | 112 embers |
|  | Starfall Mask | III | +9% critical chance | 190 | 42% | 228 embers |
| Shoulders | Moonsteel Mantle | I | 3% faster on foot | 100 | 30% | 50 embers |
|  | Eclipse Mantle | II | 5% faster on foot | 140 | 36% | 112 embers |
|  | Starfall Mantle | III | 8% faster on foot | 190 | 42% | 228 embers |
| Chest | Moonsteel Harness | I | stamina returns 10% faster | 130 | 35% | 65 embers |
|  | Eclipse Harness | II | stamina returns 16% faster | 182 | 42% | 146 embers |
|  | Starfall Harness | III | stamina returns 24% faster | 247 | 49% | 297 embers |
| Limbs | Moonsteel Claws | I | +6% damage | 90 | 25% | 45 embers |
|  | Eclipse Claws | II | +9% damage | 126 | 30% | 101 embers |
|  | Starfall Claws | III | +13% damage | 171 | 35% | 206 embers |

## The Unwritten (Nil): the Graftshell

Forms: **Graftshell**, **Bloomshell**, **Written**. While all four pieces are worn and whole, *Closed Circuit*: the Ember Art fills a quarter faster.

| Place | Piece | Form | Gives | Durability | Share of a blow | Mend from broken |
|---|---|---|---|---|---|---|
| Head | Graftshell Crown | I | +8% embers | 100 | 30% | 50 embers |
|  | Bloomshell Crown | II | +12% embers | 140 | 36% | 112 embers |
|  | Written Crown | III | +18% embers | 190 | 42% | 228 embers |
| Shoulders | Graftshell Spurs | I | poison, burn and bleed you deal do 15% more | 100 | 30% | 50 embers |
|  | Bloomshell Spurs | II | poison, burn and bleed you deal do 25% more | 140 | 36% | 112 embers |
|  | Written Spurs | III | poison, burn and bleed you deal do 40% more | 190 | 42% | 228 embers |
| Chest | Graftshell Ribs | I | +10 health | 130 | 35% | 65 embers |
|  | Bloomshell Ribs | II | +16 health | 182 | 42% | 146 embers |
|  | Written Ribs | III | +24 health | 247 | 49% | 297 embers |
| Limbs | Graftshell Greaves | I | embers come to you from 0.6 m further | 90 | 25% | 45 embers |
|  | Bloomshell Greaves | II | embers come to you from 1.0 m further | 126 | 30% | 101 embers |
|  | Written Greaves | III | embers come to you from 1.5 m further | 171 | 35% | 206 embers |

## How the pieces were made (Meshy)

| What | How | Meshy credits |
|---|---|---|
| Twelve piece models (four for each being) | text to image, then image to 3D with textures, 80,000 to 100,000 triangles each | 12 x 39 = 468 |
| Twelve second forms | Meshy retexture of each piece: same mesh, same UVs, new base colour, metal/roughness and normal maps | 12 x 10 = 120 |
| Three third-form materials | text to image, one tiling material for each being | 3 x 9 = 27 |
| The Knight's body without plate (no longer in the game) | image to image from his concept, image to 3D (about 300,000 triangles), rig, 13 clips | 12 + 30 + 5 + 39 = 86 |
| The Knight's sword (no longer in the game) | text to image, image to 3D | 39 |
| The Armourer's sign | text to image | 9 |
| **Total** | | **749** |

The first and second forms are full Meshy skins. A third form is the same piece clad by the game in its being's Meshy-made material: the material is laid over the piece from three sides, the piece's own first skin still shades it, its own normal map still shapes it, and the bright parts of the material glow. Twelve more re-skins would have cost 120 credits; 77 were left when the second forms were done.

The Knight has had three bodies. The first had his plate and his sword modelled into it, so armour could not come off it. The second (`knight_body`, a man in arming clothes, made by an image-to-image edit of his concept) wore the plate as pieces and held a sword that was a model of its own. Since 6 December 2026 he is one of the owner's own knights: `user_claude_hero`, the owner's Claude Knight as the owner made him (40,318 triangles, no texture made smaller), on the humanoid rig Meshy's website made for him, with the Knight's thirteen clips carried onto that rig (`tools/build_hero.py`). That model is in plate already, so his set is not drawn on him. He carries the owner's sword and shield, two parts of one model. Neither older body is shipped, nor the second one's sword. The four pieces made for his set are still his set: on the Armourer's stand and in the forge's pictures.

## Where each piece sits

`data/armour_fit.json` says, for every piece, which bone carries it and where it sits on the body in the rest pose. It is written by `tools/armour_fit.py`, which reads the bodies' and pieces' GLB files, measures the body from its joints, and draws the result from five sides so that the numbers can be chosen by looking.

- **Twins.** Shoulder and limb pieces are one model worn twice. The second is the mirror image of the mesh (made once, when it is first worn), laid on the other side's own joints: a rig is rarely quite symmetric, and the Nightfox's is not even centred. It is a mirrored mesh on an ordinary placement, not an ordinary mesh on a mirroring placement, because these skins are seen from both sides and the engine lights a two-sided skin on a mirrored model from the wrong side.
- **A piece on two bones.** A cuirass with a skirt of plates is one model. Worn whole on the chest, the skirt swings out of the body whenever its wearer leans. So the model is cut at its waist (`tools/piece_profile.py` finds it): the breastplate hangs from the chest bone and the skirt from the hips. The Armourer's own cuirass is worn that way, and the Knight's is cut that way on the stand.
- **One model, two things.** The owner's sword and shield are one model. A row of the table names which side of a cut it keeps, so the Knight (and the Claude Knight he meets in the Ossuary) has the sword in his right hand and the shield on his left forearm. The sword's row also names two points along its blade: the ribbon of light a swing draws runs between them.

| Being | Place | Model | Carried by |
|---|---|---|---|
| Knight | Right hand (sword) | `user_claude_kit` (38,935 triangles) | RightHand |
| Knight | Left forearm (shield) | `user_claude_kit` (38,935 triangles) | LeftForeArm |
| Knight (on the Armourer's stand only) | Head | `arm_knight_head` (102,449 triangles) | Head |
| Knight (on the Armourer's stand only) | Shoulders | `arm_knight_shoulder` (79,702 triangles) | LeftShoulder and RightShoulder |
| Knight (on the Armourer's stand only) | Chest | `arm_knight_chest` (100,957 triangles) | Spine2 and Hips |
| Knight (on the Armourer's stand only) | Limbs | `arm_knight_legs` (81,538 triangles) | LeftLeg and RightLeg |
| Nightfox | Head | `arm_fox_head` (101,214 triangles) | Head |
| Nightfox | Shoulders | `arm_fox_shoulder` (81,950 triangles) | LeftArm and RightArm |
| Nightfox | Chest | `arm_fox_chest` (102,064 triangles) | Spine2 |
| Nightfox | Limbs | `arm_fox_arms` (81,470 triangles) | LeftForeArm and RightForeArm |
| Unwritten | Head | `arm_nil_head` (103,518 triangles) | Head |
| Unwritten | Shoulders | `arm_nil_shoulder` (82,779 triangles) | LeftShoulder and RightShoulder |
| Unwritten | Chest | `arm_nil_chest` (103,766 triangles) | Spine2 |
| Unwritten | Limbs | `arm_nil_legs` (82,657 triangles) | LeftLeg and RightLeg |

## The Armourer, the Demon and the owner's other characters

The woman at the forge and what she wears, the Lava-Scaled Demon and what he carries, Codex by the Memorial, and
fourteen further foes (two of them carrying the owner's weapons) are the owner's own models, made on the Meshy
website. None of them is part of the three beings' sets; they are in the game as themselves.

| In the game | The owner's model | What it does |
|---|---|---|
| The Armourer | Female Samurai, on the humanoid rig Meshy's website made for her | Stands at her anvil and plays her idle. She wears the owner's Samurai Modular Armor Set (cuirass and shoulder guards on her chest, belt and tassels on her hips), the Samurai Greaves Boots (one on each foot) and the Samurai Serrated Katana at her hip. The forge is used at the anvil, as before. |
| The Armourer's Collection | A second Demon Lava Sword and Demon Lava Shield | On a rack a few steps south-west of the forge. *Look closer* and she says where they came from. |
| The Lava-Scaled Demon | Demon Warrior, on Meshy's humanoid rig, with the Demon Lava Sword in his right hand and the Demon Lava Shield on his left forearm | A foe: 260 health, 23 damage, the Obsidian Golem's three blows (swing, slam, both fists) at the golem's timing. Stone and fire: burning and bleeding do nothing to it. Comes with two Horned Skulls. |
| Drixelax | Drixelax, on the humanoid rig the owner had made for it | A foe of the Crimson Ossuary and the Rootdeep: 115 health, 17 damage, the Crimsontaken's slash and lunge. Its blows set you burning. |
| The Sporebark Hulk | A bark giant the owner left unnamed, on its humanoid rig | A foe of the Rootdeep: 240 health, 21 damage, a golem's three blows, poison. It is wood, so it burns. Comes with two Spore Pods. |
| The Cinder Imp | A winged imp the owner left unnamed, on its humanoid rig | A foe of the Crimson Ossuary: 28 health, 8 damage, quick, a Goblin Scout's stab. Its blows set you burning. Comes in twos and threes. |
| Codex | Codex_Base_Paladin, re-rigged as a humanoid on the website | Stands by the Memorial in Lastlight and plays his idle. *Talk to Codex* and he says who he was. |
| Mosscap Goblin | Mosscap Goblin, re-rigged as a humanoid | Gloomvein Mines and the Rootdeep: 30 health, 8 damage, quick, a Goblin Scout's stab. Poisons. |
| Crimson Slime Behemoth | Crimson Slime Behemoth, re-rigged | Gloomvein Mines: 230 health, 21 damage, a golem's three blows. Poisons. |
| Crimson Gearblade | Crimson Gearblade, re-rigged | Gloomvein Mines and the Crimson Ossuary: 110 health, 15 damage, the Reanimated Corpse's slash and heavy blow. Makes you bleed. |
| Ashen Wraith Archer | Ashen Wraith Archer, re-rigged | Crimson Ossuary: 34 health, 12 damage, keeps 10 m away and shoots. |
| Mycelial Warden | Mycelial Warden, re-rigged | Crimson Ossuary: 60 health, 12 damage, keeps 8 m away, hex bolts, calls help. Sets you burning. |
| The Claude Knight | Claude Knight, re-rigged, with the owner's sword in his right hand and shield on his left forearm | Crimson Ossuary: 300 health, 19 damage, the Pit Warden's slash, combo and spin. Comes with two Horned Skulls. |
| Mossbound Knight | Mossbound Knight, re-rigged, with the owner's Restored Knight Sword in his right hand | Rootdeep: 120 health, 15 damage, the Bone Pilgrim's cleave and jab. Come in twos. |
| The Spore Abbot | The Spore Abbot, re-rigged | Rootdeep: 70 health, 12 damage, keeps 8 m away, hex bolts, calls help. Comes with two Mycelium Wardens. |
| Mycelium Warden | Mycelium Warden, re-rigged | Rootdeep: 95 health, 14 damage, the Crimsontaken's slash and lunge. Poisons. |
| Celestial Valkyrie | Celestial Valkyrie, re-rigged | Rootdeep: 280 health, 18 damage, the Gloom Champion's slash, combo, spin and glaive sweep. Comes with two Spore Pods. |
| Sillaex | Sillaex, re-rigged | Rootdeep: 100 health, 15 damage, the Reanimated Corpse's slash and heavy blow. Chills. |

The further foes come with the last packs of a biome's list (the eleven newest at the very end), so they are met
on deeper floors only. `docs/MESHY_NOTES.md` says how all of them were brought in.

## How this was checked

Run on Godot 4.7.2, headless, on the build machine:

* `gearrules`: twelve tests (`rules`, `gifts`, `words`, `forge`, `soak`, `breaks`, `rig`, `temper`, `play`, `demon`, `cast`,
  `brawl`), run as the Knight, as the Nightfox and as the Unwritten: 36 of 36 `ok`.
* `gearhub`: five tests (`forge_stands`, `forge_screen`, `armourer`, `collection`, `codex`), run as each being:
  15 of 15 `ok`.
* `knightrules` (`tools/ci/knight_test.sh`, since 6 December 2026): seven tests of the Knight's body (`body`, `hero`,
  `plate`, `arms`, `stand`, `named`, `portrait`): 7 of 7 `ok`, and nine rules broken on purpose, each noticed. Four
  of the seven failed on the game as it was before his body changed. The armour tests above know a being in plate
  of its own: for the Knight they check the rules, the HUD and the forge, and that nothing is drawn or thrown.
  What is drawn on a body, and what flies off it, is therefore proved on the Nightfox (the rules broken on purpose
  for `rig` and for the break run as the Nightfox), and the cut on the Armourer's samurai pieces and on the
  Knight's own sword and shield.
* The tests were themselves tested: thirty-five rules were broken on purpose, one at a time (a durability constant,
  where blows land, a gift, the grammar list, a price, the dot exemption, the break, the twin's mirror image, the
  cut, a twin made twice, the Demon's nature, the Demon disarmed, the Armourer's idle, her armour taken off, a worn
  piece hung without its bone's rest, a rack piece missing, a new foe's pack removed, a new foe given another's
  model, Codex taken out of the town, Codex standing still, Codex silent, the Mossbound Knight disarmed, the Claude
  Knight handed the wrong weapon, a lunge that runs through its target again, wind-ups that never start ...). Each
  time the test that should notice failed: 35 of 35.
* The effects tests still pass with armour in the game (`fxrules` 12 of 12 as the Knight, `hero` and `hooks` as the
  other two beings, `fxweather`, `fxlab`, and `fxcensus` playing all 202 effects with nothing left behind).
* Every script parses, and the static audits against the 4.7.2 class reference find nothing.

What the tests look at, for the parts you can see: each piece is a real mesh on a bone and counts as part of the
body (it flashes, tints and fades with it); the helm stays on the head through a swing; a twin is the mirror image of
the mesh on a right-handed placement, and is made once however often the models are reloaded; the two parts of the
cuirass add up to the whole model and hang from two bones; a broken piece leaves the body as flying models that are
cleared away. The Armourer stands on the 67 bones of Meshy's rig and her hand moves while she idles; what she wears
is five parts that add up to the owner's three models (200,000, 120,000 and 60,000 triangles), on her chest, hips,
feet and hip, each within reach of its bone. The Demon stands on 66 bones; his sword's mount is at his hand and the
sword travels more than a metre in a swing; his shield is at the middle of his forearm. Each of the fourteen
further foes is the owner's model on 50 to 89 of Meshy's bones, comes with a pack, has every clip its moves call
for, carries exactly the owner's pieces it should and on the right bones (the Mossbound Knight his sword in his
right hand; the Claude Knight the sword in his right hand and the shield on his left forearm; every other,
nothing), moves a hand in its first move, loses 10 health to a blow of 10, and can be ended. Each also fights as
the game runs it: woken three steps from a hero who stands still, it begins its own moves and its own blows reach
him within nine seconds (only its blows, shots and what they leave on him count, not foes it calls up). Codex stands
on 63 bones by the Memorial, plays his idle, and says his lines when spoken to.

## What was not checked, and what is rough

* **Nobody has played it.** The durability, share and price numbers are a first guess that passes its own
  arithmetic. Whether armour breaks too often or too seldom in a real run is not known. The further foes' numbers
  are copied from the kinds they fight like, a little up or down.
* **Never run on a real GPU.** The pictures in `docs/screenshots` are software-rendered. Fit, glow and colour were
  judged from those.
* **Fit is by eye, in a few poses.** Pieces are rigid and sit where drawings of the rest pose put them. They were
  looked at standing, in two frames of a swing, running and in a heavy blow. Other poses will clip: a skirt
  through a thigh in a deep lunge, a pauldron into the neck with the arm straight up.
* **The Knight's forged forms do not show on him.** His plate is his model. A Cinder or Dawn piece changes his
  numbers, its square on the HUD and the stand at the forge, not his look; a broken piece is said, shown on the
  HUD and heard, but nothing leaves his body. How (or whether) to show forms on him is the owner's to choose.
* **The Knight meets his own likeness.** The Claude Knight is still a foe of the Crimson Ossuary, the same model
  with smaller textures and the Pit Warden's moves.
* **The Knight's sword lies in an open hand.** His rig, like those of the owner's other characters, has finger
  bones, but the clips carried onto it do not move them. The Nightfox's and the Unwritten's rigs have no finger
  bones at all.
* **Third forms are a material, not a re-skin.** The being's Meshy-made material is laid over the piece from three
  sides. It follows the piece's shape and normal map but not its seams: a pattern can run across a strap.
* **The owner's characters move on clips Meshy made for other characters.** The rigs are Meshy's own; the clips
  were carried across bone by bone. How close that comes to Meshy's own work was measured only between the game's
  other characters (2.6 to 4.4 degrees a bone on average), because Meshy made no copy of these clips for these
  seventeen. Codex has only the Lamplighter's four clips (two idles, a drink, a wave), so he stands and does not walk.
* **Hair and loose cloth ride stiffly.** The Samurai's rig has extra chains of bones for her hair and trouser cloth.
  Nothing drives them, so they follow her head and hips as one piece. She only stands at the forge, where it shows
  little; in a stride her legs would pass through the cloth.
* **The Armourer's armour is worn, and that is all.** It is laid rigidly over her clothes: her sleeves pass under the
  shoulder guards and show at their edges. It does not break, mend or change form. A fourth playable being with
  this set was not asked for and was not done.
* **The Demon's sword and shield change how he looks, not how he fights.** His blows land where the golem's do. In
  the two-handed blows the shield rides up over his head with his arm. The same goes for the Mossbound Knight's
  sword (in his idle it rests on his shoulder) and the Claude Knight's sword and shield (in his slam the shield
  rides up over his head).
* **The further foes were looked at on a stage and tested without a screen.** The twelve newest were drawn
  standing, turned round and at moments of their clips (`docs/screenshots` 26 and 27), and the `brawl` test has
  each of the fourteen fight a hero who stands still, but nobody has watched them fight a player who moves.
* **A fault in every lunging foe was found and mended.** The `brawl` test found that a lunge begun close to its
  target carried the attacker through and past it (bodies do not collide), so the blow, aimed the other way,
  missed: in nine seconds the Cinder Imp's stabs never landed on a hero standing still, the Mosscap Goblin's
  almost never did, and the Crimson Gearblade and Sillaex landed about one blow in six or seven moves. The game's own Goblin Scouts and Reanimated Corpses have the
  same moves and had the same fault. A lunge now stops a little short of its target. That changes how often every
  lunging foe lands a blow; the game's numbers were not re-tuned for it. In the eight self-play runs the bot died
  twice where it had not before: as the Unwritten at heat 2 (no god mode), both times to the Pit Warden on the first
  floor. One effects test (`bosses`) had been passing only because the woken Pit Warden's blows went through the
  hero: it now keeps the hero out of reach for those few seconds, as it already did for the falling meteors.
* **One texture was corrected.** Meshy's texture called 90% of the Crimson Slime Behemoth polished metal, which drew
  it as a black mirror; its metallic factor is set to 0, so it shows the crimson of its own texture. The other
  models are drawn as Meshy made them.
