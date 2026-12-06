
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
