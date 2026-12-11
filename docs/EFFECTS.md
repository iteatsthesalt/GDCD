# Effects in ASHROOT

This is the effects pass written down: every item of the reference list *Master List of Game Effects* against what the game does about it, the rules those effects stand for, and the game's own library of 202 named effects with the six things the list ends by asking for (components, parameters, triggers, dependencies, performance cost, supported engines).

It is generated. `tools/make_effects_doc.py` builds it from the list itself (`tools/effects_master_list.txt`, kept word for word), the item-by-item map (`tools/effects_map.txt`) and the library as the game writes it out (`tools/effects_library.json`). The script refuses to run if the map skips or reorders an item, or if a note names an effect that does not exist. Edit those files, not this one.

## In short

- The list has **722 items** in 19 sections (the nineteenth is its worked example, a meteor impact).
- **109** were in the game before this pass, **308** were added by it, **127** are there in part (each says what is missing) and **178** are not in this game (each says why).
- The effects themselves are data: **202 named effects** in 20 groups, each a short list of parts (particles, light, ground mark, debris, shockwave, camera, screen, sound, rumble) played by one function, `FxLib.play(level, "fire_explosion", position)`. **26 statuses** sit on top of them.
- Every one of the 202 is played somewhere by the game (the thirteen `cam_*` entries are the screen effects shown alone; in play they ride on other effects).

| | Section | Items | Was there | Added | Partly | Not here |
|---|---|---|---|---|---|---|
| 1 | Visual Effects (VFX) | 58 | 20 | 25 | 5 | 8 |
| 2 | Combat Effects | 57 | 11 | 28 | 6 | 12 |
| 3 | Magic and Spell Effects | 91 | 4 | 63 | 13 | 11 |
| 4 | Environmental Effects | 57 | 4 | 17 | 12 | 24 |
| 5 | Physics and Destruction Effects | 28 | 1 | 7 | 5 | 15 |
| 6 | Character Effects | 44 | 5 | 20 | 6 | 13 |
| 7 | Advanced Shader and Material Effects | 40 | 6 | 9 | 11 | 14 |
| 8 | Post-Processing and Camera Effects | 34 | 10 | 13 | 4 | 7 |
| 9 | Sci-Fi and Futuristic Effects | 28 | 0 | 5 | 8 | 15 |
| 10 | Horror and Supernatural Effects | 22 | 0 | 14 | 7 | 1 |
| 11 | UI and HUD Effects | 26 | 6 | 11 | 5 | 4 |
| 12 | Audio Effects | 40 | 8 | 20 | 6 | 6 |
| 13 | Gameplay Status Effects | 42 | 8 | 25 | 5 | 4 |
| 14 | Procedural and Simulation Effects | 16 | 3 | 4 | 6 | 3 |
| 15 | Animation Effects | 22 | 9 | 0 | 3 | 10 |
| 16 | Specialized Effects for Next-Generation Games | 31 | 2 | 2 | 8 | 19 |
| 17 | Additional Effects for Roguelikes and Bullet-Hell Games | 51 | 12 | 25 | 8 | 6 |
| 18 | Effects Often Overlooked | 25 | 0 | 15 | 4 | 6 |
| 19 | How all game effects fit together (the worked example: a meteor impact) | 10 | 0 | 5 | 5 | 0 |
| | **All** | **722** | **109** | **308** | **127** | **178** |

### How far to trust this

- The rules are tested by the game playing itself: the scenes `fxrules`, `fxweather`, `fxlab` and `fxcensus` (see `README.md`). Each rule test was also checked the other way round, by breaking the rule on purpose and seeing the test fail.
- What it looks like was judged from stills rendered in software, with no graphics card. Nobody has played this build by hand, and it has never run on a real GPU.
- Every sound is synthesised by a script and checked by numbers (level, length, silence). Nobody has listened to it.
- Gamepad, mouse and touch input were simulated, not held.
- Only the Forward+ renderer was run. What is said below about Mobile and Compatibility comes from what those renderers support, not from running them.

## Where to see them

- **Effects Lab** (title screen): every effect, by group or by search (`fire`, `sound thunder`, `decals`, `gamepad` ...). Picking one plays it and shows what it is made of, what it takes, what it needs, what it costs and where it draws. Repeat, tint, slow motion and the screen filters are on the panel.
- **Settings → Effects and accessibility**: switches for screen effects, flashes, screen shake, controller rumble, blood and damage numbers; a film-grain slider; the screen filter (None, Film, Noir, CRT, Pixel).
- **`tools/effects_library.json`**: the same library as plain data, for other tools.

## The rules behind the effects

An effect here is never only a picture: it is the look and sound of a rule. These are the rules.

### Statuses

| Status | Kind | What it does | Shown by |
|---|---|---|---|
| Burning | hurts over time | Fire damage over time; put out by water and cold | `st_burn`, worn: flame |
| Poisoned | hurts over time | Damage over time; healing is weaker | `st_poison`, worn: dissolve |
| Bleeding | hurts over time | Damage over time, more while moving; stacks five times | `st_bleed` |
| Chilled | slows | Slower with each stack; the third freezes | `st_chill`, worn: frost |
| Frozen | takes control (hard) | Cannot act; the next real blow shatters for half again as much | `st_freeze`, worn: frost |
| Shocked | hurts over time | Jolts every second; leaps between the drenched | `st_shock`, worn: electric |
| Drenched | changes how damage lands | Cannot burn; shock hits harder and spreads; cold freezes at once | `st_wet` |
| Stunned | takes control (hard) | Cannot act | `st_stun` |
| Rooted | takes control (hard) | Cannot move, can still strike | `st_root` |
| Slowed | slows | Moves slower | `st_slow` |
| Quickened | helps | Moves and strikes faster | `st_haste` |
| Sundered | changes how damage lands | Takes a quarter more damage | `st_weak` |
| Cursed | changes how damage lands | Deals a quarter less; healing is halved | `st_curse`, worn: wisps |
| Terrified | takes control (hard) | Runs from what frightened it | `st_fear` |
| Silenced | changes how damage lands | Cannot cast | `st_silence` |
| Warded | helps | A shield takes the damage until it breaks | `st_shield` |
| Emboldened | helps | Deals more damage | `st_might` |
| Fury | helps | Attacks faster | `st_fury` |
| Mending | helps | Heals over time | `st_regen` |
| Enraged | helps | Hits harder and moves faster, but is easier to hurt | `st_enrage` |
| Untouchable | helps | Cannot be hurt | a tint |
| Held in time | takes control (hard) | Stopped mid-motion | `st_timestop` |
| Unseen | helps | Foes lose track of you; the first blow from hiding hits harder | a tint |
| Blessed | helps | Takes a fifth less damage | `bless`, worn: halo |
| Fractured | changes how damage lands | Takes a tenth more damage | `st_weak` |
| Withered | changes how damage lands | Deals 15% less damage | `st_curse` |

Hard control (stun, freeze, root, fear, held in time) is shorter on the mighty, and whatever it lets go of cannot be taken again for some seconds. Each status has a picture and a timer on the HUD, and the rim of the screen takes the colour of the worst thing on you.

### How they meet

- **Water and fire.** Drenching something that burns puts it out in a hiss of `steam`; something drenched cannot be set alight.
- **Cold.** Three chills freeze. Cold on something drenched freezes at once. A real blow on something frozen shatters it for half again as much (`st_shatter`), and what dies frozen leaves ice (`ice_spikes`).
- **Lightning.** Shock jolts every second; on something drenched it hits harder and leaps to others (`chain_zap`, `overcharge`).
- **Fire and spores.** Fire reaching a spore cloud lights the whole cloud (`fire_explosion`). Fire lights ember kegs, and a Deathless body lying on the floor does not get up from it.
- **Kegs.** A struck keg burns a fuse (`keg_fuse`), then goes up and lights every keg and cloud in reach, a beat at a time.
- **Marks on damage.** Sundered takes a quarter more; Blessed a fifth less; Enraged hits harder and is easier to hurt; a ward takes the damage first (`block`, then `shield_break`).
- **Every mark works on everyone.** A hero's blow that would make something bleed, on something that cannot bleed (bone, stone, metal, chitin, goo), leaves it Fractured for 4 s instead: it takes a tenth more. The Unwritten's burst, which poisons, leaves what cannot be poisoned (bone, stone, a Spore-ridden elite) Withered for 4 s: it deals 15% less. A ghost shrugs off both. Fractured and Withered borrow Sundered's and Cursed's pictures on the HUD, in a tint of their own.

### What things are made of

What a blow looks and sounds like, how the thing dies and what cannot take hold of it all follow from its material.

| Material | Who | A blow on it | It dies as | Shrugs off |
|---|---|---|---|---|
| flesh | Goblin Scout, Goblin Slinger, Gloam Cultist, Gloom Bat, Gloomtaken, Crimsontaken, Reanimated Corpse, The Red Hierophant, Drixelax, Cinder Imp, Crimson Gearblade | `hit_flesh` | `death_ash` | nothing |
| bone | Bone Pilgrim, Bone Archer, Horned Skull | `hit_bone` | `death_bones` | bleeding, poisoned |
| stone | Lava-Scaled Demon, the six golems | `hit_stone` | `death_crumble` | bleeding, poisoned |
| metal | The Pit Warden, The Gloom Champion, The Crimson Ascendant, Mossbound Knight, The Claude Knight, Celestial Valkyrie, Sillaex | `hit_metal` | `death_ash` | bleeding |
| ghost | Called Ghost, Ashen Wraith Archer | `hit_ghost` | `death_ghost` | bleeding, poisoned, drenched, rooted, fractured, withered |
| goo | Vein Slime, Slimelet, Crimson Slime Behemoth | `hit_goo` | `death_splat` | bleeding |
| plant | Spore Pod, Mycelial Beastfolk, The Ascended, Sporebark Hulk, Mosscap Goblin, The Spore Abbot, Mycelium Warden, Mycelial Warden | `hit_plant` | `death_spores` | nothing |
| chitin | Dragon Crab | `hit_chitin` | `death_crumble` | bleeding |

Three deaths overrule the material: anything killed frozen shatters; something small hit far harder than it could take is blown away (`vaporize`); a boss gets `death_boss`.

### Elites

Any of 10 affixes can sit on any ordinary creature. An elite, a champion or a Chaos Lord brought down is a triumph (`triumph`).

| Affix | What it does |
|---|---|
| Burning | Sets you alight with every blow; its shots are fire; dying, it leaves a ring of fire and burning ground |
| Rimebound | Chills with every blow (three chills freeze); its shots are shards of ice; now and then it lets go a pulse of cold |
| Charged | Builds a charge and lets it go as six bolts, each of which arcs on to two more bodies |
| Spore-ridden | Poisons with every blow; its shots are spores; dying, it leaves a spore cloud (which fire will light) |
| Runed | Takes a third less damage and silences with every blow; runes scatter when it is struck |
| Vampiric | Opens wounds, and heals itself by six tenths of whatever it deals |
| Volatile | Its corpse swells for a second and goes off, friend or foe; kegs and spore clouds in reach go with it |
| Deathless | The first time it should die it only falls, and stands up again at just under half health unless fire reaches it first |
| Warded | Wears a ward that soaks damage, and puts it back some seconds after it breaks |
| Quickened | Moves fast and strikes more often |

### Golems

Six golems share one body and differ by element. The slam throws the element up and leaves a patch of it; the call brings it down on where you stand.

| Golem | Element | The slam throws up | What the call brings down | It lands as | And leaves |
|---|---|---|---|---|---|
| Amethyst Golem | Sundering | `crystal_burst` | rock from the roof | `crystal_burst` | nothing |
| Emerald Golem | Poison | `corruption` | a thrown glob | `break_mushroom` | a patch of it for 3.0 s |
| Frost Golem | Cold | `ice_ring` | icicles | `icicle` | nothing |
| Obsidian Golem | Fire | `lava_cracks` | rock from the roof | `fire_pillar` | a patch of it for 2.5 s |
| Sapphire Golem | Water | `water_burst` | nothing to see in the air: only the ring on the floor warns you | `water_burst` | a patch of it for 5.0 s |
| Topaz Golem | Lightning | `spark_nova` | nothing to see in the air: only the ring on the floor warns you | `lightning_strike` | nothing |

### Shots

| Whose | Looks like | What it does besides fly straight |
|---|---|---|
| Goblin Slinger | stone | glances off a wall once |
| Bone Archer, Ashen Wraith Archer | arrow | nothing |
| Gloam Cultist, The Spore Abbot, Mycelial Warden | hex | turns after you |
| Horned Skull | fire | bursts where it lands |
| Crimsontaken | shard | 3 at once; breaks in two where it lands |
| The Crimson Ascendant, The Ascended | fire | 12 at once, let go one after another |
| The Red Hierophant | arcane | 3 at once; turns after you |
| The Red Hierophant | hex | 14 at once; weaves from side to side |
| Celestial Valkyrie, The Gloom Champion | blade | comes back the way it went; goes through what it hits |
| The Ascended | arcane | 5 at once; circles its thrower before flying out |

A Charged elite's bolts arc on to two more bodies. A Burning, Rimebound or Spore-ridden elite's shots take the look of what they carry.

### Things that break

| Thing | Health | Breaks as | And |
|---|---|---|---|
| Crate | 14 | `break_wood` | may hold embers |
| Burial urn | 6 | `break_pot` | about 1 in 12 has something in it; may hold embers |
| Ember keg | any touch | `break_wood` | burns a fuse, then explodes and lights what is near |
| Glowcap | 10 | `break_mushroom` | 3 in 10 leave a spore cloud; may hold embers |
| Bloodcap | 10 | `break_mushroom` | 3 in 10 leave a spore cloud; may hold embers |
| Rubble | 30 | `break_rubble` | may hold embers |
| Stalagmites | 40 | `break_rubble` | may hold embers |
| Bone pile | 8 | `break_bones` | 1 in 10 stands up; may hold embers |

Anyone's blow will do: yours, a golem's slam, a stray bolt, an explosion. (For scale: a Goblin Scout has 24 health.)

### The air and the weather

- **The mines**: `amb_dust`, `amb_glints`.
- **The catacombs**: `amb_dust`, `amb_fog`, `amb_wisps`.
- **The Root**: `amb_spores`, `amb_fireflies`.
- **The Lab stage (title screen)**: `amb_dust`.
- **Lastlight** has weather. It moves on by itself every minute or two through: ashfall (`amb_ash`); a clear night (`amb_fireflies`); fog (`amb_fog`); rain (`amb_rain`, wet underfoot); a storm (`amb_rain`, `amb_fog`, wet underfoot); snow (`amb_snow`, cold: breath shows and snow lies).
- Underfoot follows the weather: dust on dry earth, splashes and ripples in rain, puffs of snow; footprints are left and fade.
- The place answers: roofs shed grit and braziers flare when something heavy lands, trees drop leaves as you brush past, and in the catacombs something you are not looking at shifts now and then.

### Ember Arts

Each being has one great working. It fills as you land blows and roll through attacks, and is spent all at once.

| Being | Art | What it does | Lasts |
|---|---|---|---|
| Knight | Cinderstorm | A whirl of fire turns round you for a few seconds and burns what it touches. | 4.5 s |
| Nightfox | Gloamstep | Unseen, quick and furious for a while. The first blow from hiding always crits. | 6.0 s |
| Unwritten | Unmaking | Time stops for everything near you. When it starts again, they pay for it. | 3.2 s |

### Later rules

- **Guard.** What never flinches can still be broken: three heavy blows or crits inside six seconds (five on a boss) stagger it and leave it Sundered (`poise_break`). A guard just broken rests before it can break again.
- **Mending.** A flask heals at once, washes off what ails you and goes on mending for a few seconds.
- **Wells.** Resting at an Ember Well leaves you Blessed and Warded for a while.
- **Healing ground.** Where a boss falls, the ground mends whoever stands on it for a few seconds.
- **Spore-sickness.** Too long in a spore cloud and the air swims; things appear that are not there. It passes when you are out of it.
- **Dread.** The thing that killed your last life wakes as a Chaos Lord, and for a moment your legs will not hold.

## The list, item by item

**was there**: in the game before this pass (the note says what the pass added to it). **added**: new in this pass. **partly**: the note says what is and is not. **no**: not in this game, and why.

### 1. Visual Effects (VFX)

58 items: 20 were there, 25 added, 5 partly, 8 not here.

| Item | Here | |
|---|---|---|
| **Particle effects** | | |
| Sparks | added | stretched spark sprites thrown by steel, stone and parries (`hit_metal`, `parry`, `ricochet`) |
| Smoke | added | billowing smoke sprites: explosions, braziers, chimneys, bodies burning away |
| Fire | added | flame sprites with a flickering light: fire fields, the `fire_*` effects |
| Flames | added | a standing flame on every brazier and street lamp (`FxParts.flame`); flame worn by anything burning |
| Embers | was there | ember motes over the town and the wells, ember pickups (now the `amb_embers` emitter) |
| Ash | added | ashfall weather (`amb_ash`); flesh burning away to ash (`death_ash`) |
| Dust | added | `step_dust` under running feet, `land` as a roll ends, `dust_fall` off the roof, dust in the air of the mines and catacombs |
| Dirt | partly | dust and chips take the colour of the ground underfoot; there are no separate clods of dirt |
| Sand | no | there is no sand in this world (mines, catacombs, the Root, a walled town) |
| Debris | added | chunks of rock, bone, wood and crystal thrown on real arcs and left lying (`FxDebris`) |
| Shrapnel | added | shards from explosions, shattering ice and crystal (`st_shatter`, `crystal_burst`) |
| Glowing particles | was there | every bright mote is additive and blooms |
| Floating particles | was there | motes over fixtures; now also the air of each biome (`amb_*`) |
| Energy particles | was there | the rig effects' sparks and circuits; now also `mana_burst`, `arcane_hit` |
| Particle trails | was there | behind every shot; now a different trail for each kind of shot |
| Particle bursts | was there | `Fx.burst`; now about two hundred composed effects |
| Particle explosions | added | `fire_explosion`, `proj_explode`, `death_explode` |
| Particle attraction | added | particles drawn in to a point: `charge_up`, `implosion`, `spawn_in` |
| Particle repulsion | added | particles driven out from a point: `air_blast` |
| Particle swirls | added | `cinderstorm`, `cyclone`, the gravity well |
| Particle spirals | added | a swirl that climbs: `fire_tornado` |
| Particle vortexes | added | `cyclone`, `void_portal`, the Hierophant's well |
| Particle ribbons | was there | the blade's trail ribbon; now also lightning ribbons (`FxBolt`) and the crescent of each swing |
| Particle streams | added | standing emitters: flames, chimney smoke, the breath of the pits, weather |
| Particle clouds | added | spore clouds, ground fog, smoke |
| Particle collisions | partly | thrown chunks land and lie on the floor; sprite particles pass through things (they are CPU particles, which do not collide) |
| Particle disintegration | added | a body burns away from the edges into ash and embers (`dissolve`, `death_ash`) |
| Particle reconstruction | added | motes gathering into a body: `spawn_in`, `necro_rise` |
| Particle morphing | partly | colour and size change over each particle's life; there are no shape-to-shape morphs |
| Particle spawning | was there |  |
| Particle fading | was there |  |
| Particle dissolving | added | the dissolve shader on dying bodies and fading ghosts |
| Particle scattering | was there | bursts; now also bones scattering and crates splintering |
| **Lighting effects** | | |
| Dynamic lighting | was there | the hero's lantern, lamps, fixtures; now a light in about sixty of the effects, and one on every shot |
| Global illumination | no | not used: flat ambient light and a fill light instead. Godot's SDFGI costs more than weak GPUs can pay and every level is built in code, so nothing can be baked |
| Ray-traced lighting | no | Godot 4.7 has no hardware ray tracing |
| Path-traced lighting | no | Godot 4.7 has no path tracer at run time |
| Volumetric lighting | was there | volumetric fog lit by every lamp (High quality, Forward+ renderer) |
| God rays | partly | lamps throw visible shafts through the volumetric fog; there is no separate god-ray pass |
| Light shafts | added | columns of light: `holy_beam`, `loot_beam`, `level_up`, `fire_pillar` |
| Bloom | was there | with a Bloom slider in Settings |
| Lens flares | added | a flare sprite on the hardest hits (`hit_crit`, `finisher`); not a screen-space lens flare |
| Light flickering | was there | the lantern; now every flame, fire field and keg (`FxFlicker`) |
| Pulsating lights | added | glowing fungus breathes (`FxFlicker`) |
| Strobe effects | no | left out on purpose (photosensitivity). Lightning is two brief lifts of the town's light; with Flashes switched off the light does not flicker at all |
| Light trails | partly | the blade's ribbon and every shot's trail glow; there are no long-exposure streaks |
| Light beams | added | the Ascended's turning beams (`FxBeam`, `BeamSweep`) |
| Energy beams | added | the draining tether of `soul_drain` |
| Lightning illumination | added | a storm's lightning lights the whole town for an instant |
| Emissive glow | was there |  |
| Bioluminescence | was there | glowing fungus and Root growths; now fireflies and drifting spores too |
| Rim lighting | was there | a rim shader on every character (auras, the flash when struck); now status tints as well |
| Backlighting | was there | a second, shadowless light opposite the sun |
| Contact shadows | no | not switched on: directional shadows and ambient occlusion only |
| Ambient occlusion | was there | SSAO on Medium and High |
| Screen-space reflections | no | not switched on: almost nothing in these places is glossy |
| Light scattering | was there | fog and volumetric fog scatter the lamplight |
| Caustics | no | there are no bodies of water |

### 2. Combat Effects

57 items: 11 were there, 28 added, 6 partly, 12 not here.

| Item | Here | |
|---|---|---|
| **Melee combat** | | |
| Sword slashes | added | a crescent swept along every swing (`slash`, `slash_heavy`, `slash_spin`, `slash_enemy`) |
| Weapon trails | was there | a ribbon from the blade's bones (Trail.gd) |
| Blade glows | was there | the Emberbrand's aura along the blade |
| Impact sparks | added | sparks by what was struck (`hit_metal`, `hit_stone`) |
| Hit flashes | was there | a white rim flash on anything struck; now also a pop of light at the point of impact |
| Slash waves | added | the Gloom Champion throws its blade: it cuts on the way out and again on the way back |
| Shockwaves | added | a ring that bends the air under slams and explosions (screen-space refraction) |
| Ground slams | added | `ground_slam`, `slam_small`, and each golem's element thrown up with it |
| Weapon clashes | added | `parry`: your blow meeting a blow that was on its way |
| Parry sparks | added | the same |
| Block effects | partly | `block` plays when a ward soaks a blow; there is no block button (this game dodges) |
| Critical hit effects | added | `hit_crit`, gold numbers |
| Armor breaking | added | guard break: three heavy blows or crits on something that never flinches stagger it and leave it Sundered (`poise_break`) |
| Shield impacts | added | `block` on a ward, `shield_break` when it goes |
| Stagger effects | was there | the stagger state and its animation; now `hit_heavy` with it |
| Knockback effects | was there |  |
| Execution effects | partly | `finisher` on a killing heavy blow or crit; there are no scripted execution animations |
| Finisher effects | added | `finisher` |
| Combo effects | added | a combo counter on the HUD, `combo_burst` every tenth blow |
| Weapon charging | partly | `charge_up` gathers on an enemy's heavy wind-up and when your Ember Art fills; there is no hold-to-charge attack |
| **Ranged combat** | | |
| Muzzle flashes | added | `muzzle` where a stone, arrow or bolt is loosed |
| Bullet tracers | no | no guns; arrows and stones have their own shapes and trails |
| Projectile trails | was there |  |
| Bullet impacts | partly | by kind of shot (`arrow_hit`, `stone_hit`, `proj_hit`, `fire_hit`); there are no bullets |
| Ricochet sparks | added | `ricochet`: a slinger's stone glances off a wall once |
| Shell ejection | no | no guns |
| Gun smoke | no | no guns |
| Recoil effects | no | no guns |
| Laser beams | partly | the Ascended's turning beams of light; not lasers |
| Plasma bolts | no | not this world; hex and arcane bolts are the nearest thing |
| Energy projectiles | was there | hex bolts, arcane bolts |
| Explosive rounds | added | the Horned Skull's spit bursts where it lands |
| Piercing projectiles | was there | the pierce flag (now used by the thrown blade) |
| Homing projectiles | was there |  |
| Charged shots | no | the heroes have no ranged attack to charge |
| Projectile splitting | added | a Crimsontaken's shards each break in two |
| Projectile bouncing | added | sling stones |
| Projectile explosions | added | `proj_explode` |
| **Damage effects** | | |
| Blood splatter | added | `hit_flesh` (and a Blood switch in Settings) |
| Blood mist | added | a red haze with the drops |
| Blood decals | added | `d_blood` marks from blows on flesh, from bleeding and from the Hierophant's rain |
| Wounds | no | the models are not changed by damage |
| Bruising | no | the same |
| Burns | partly | something burning wears flame and an orange tint; no burn marks stay on its skin |
| Scorch marks | added | `d_scorch` under explosions and fire |
| Bullet holes | no | no guns |
| Cracks | added | `d_cracks` under slams and craters; glowing cracks under an Obsidian Golem's slam |
| Armor dents | no | the models are not changed by damage |
| Shield fractures | added | `shield_break` |
| Limb damage | no | no dismemberment |
| Destruction effects | added | crates, kegs, urns, glowing fungus, bone piles, rubble and stalagmites break |
| Enemy disintegration | added | flesh burns away from the edges inward |
| Enemy vaporization | added | `vaporize`: something small hit far harder than it could take |
| Death explosions | added | Volatile elites; `death_boss` |
| Ragdoll impacts | no | no ragdolls: deaths are animations and effects chosen by what the thing was made of |
| Damage numbers | was there | now with a switch |
| Critical damage indicators | was there | gold numbers with a mark; now `hit_crit` |

### 3. Magic and Spell Effects

91 items: 4 were there, 63 added, 13 partly, 11 not here.

| Item | Here | |
|---|---|---|
| **Fire magic** | | |
| Fireballs | partly | fire bolts (the Horned Skull's spit, the ring the Crimson Ascendant and the Ascended let go, a Burning elite's shots) with `fire_hit`; nothing the size of a thrown fireball |
| Flame waves | added | `fire_nova`: a ring of fire running outward |
| Fire tornadoes | added | `fire_tornado`; the Knight's `cinderstorm` |
| Meteor strikes | added | the Pit Warden's meteors: a Meshy model falling with a trail, an explosion, a crater and fire left burning |
| Burning ground | was there | fire fields; now with flames and scorch, and spreading to spore clouds and kegs |
| Fire pillars | added | `fire_pillar` |
| Flame explosions | added | `fire_explosion` |
| Infernos | partly | the Cinderstorm and a chain of kegs are as large as fire gets here |
| Phoenix effects | partly | Kindled Heart: rise once from a killing blow in fire (`revive`) |
| Hellfire | partly | `shadow_flame` is the dark fire of hexes; there is no separate hellfire |
| Fire auras | was there | flame on Burning elites; now on anything that is burning |
| Lava eruptions | partly | `lava_cracks`: an Obsidian Golem's slam leaves the floor glowing; there are no pools of lava |
| **Ice magic** | | |
| Ice spikes | added | `ice_spikes` (a Meshy model bursting up) |
| Frost blasts | added | `ice_nova`: a Rimebound elite's pulse of cold |
| Freezing effects | added | three chills freeze; ice grows up round a frozen body, which stops mid-motion |
| Ice shards | added | `ice_hit`, `st_shatter`; a Rimebound elite's shots are shards of ice |
| Ice walls | no | nothing raises walls in a fight |
| Ice storms | added | a Frost Golem's call: three icicles on where you stand |
| Frozen ground | added | chill fields with a frost mark |
| Icicle rain | added | `icicle` |
| Snow explosions | partly | `snow_puff` under running feet in the snow; nothing bursts in snow as an attack |
| Crystal formation | partly | ice closing round a frozen body, spikes growing out of the floor |
| Ice shattering | added | `st_shatter`: a blow on something frozen deals half again as much |
| **Lightning magic** | | |
| Lightning bolts | added | `lightning_strike`: a jagged ribbon from above |
| Chain lightning | added | `chain_zap`: Charged bolts arc on to two more bodies; shock leaps between the drenched |
| Electric arcs | added | `static_crackle` |
| Thunder strikes | added | thunder over the town in a storm; a Topaz Golem's call |
| Static electricity | added | small arcs crawling over anything shocked |
| Electrical fields | added | shock fields left by a Topaz Golem's slam |
| Energy discharges | added | `spark_nova` |
| Lightning storms | added | the storm in Lastlight |
| Electric explosions | added | `spark_nova`, `overcharge` |
| Overcharge effects | added | `overcharge`: a shock that reaches two or more others at once |
| **Water magic** | | |
| Water jets | partly | `water_burst`: a geyser |
| Water whips | no | nothing in this world fights with water |
| Water spheres | no | the same |
| Tidal waves | no | no open water |
| Water vortexes | no | the same |
| Healing water | added | `heal_water`: drinking a flask |
| Water explosions | added | `water_burst` |
| Bubble effects | added | `bubbles`; bubbles off anything poisoned |
| Whirlpool attacks | no | no open water |
| **Earth magic** | | |
| Rock spikes | added | `rock_spikes` (a Meshy model) along a golem's fists |
| Stone walls | no | nothing raises walls in a fight (rooms do seal with gates) |
| Earthquakes | added | `quake`; grit off the roof (`dust_fall`) |
| Ground cracks | added | `d_cracks` |
| Boulder projectiles | partly | rock called down by Amethyst and Obsidian Golems; sling stones |
| Sandstorms | no | no sand |
| Crystal spikes | partly | `crystal_burst`; standing crystal is scenery |
| Rock explosions | added | golems crumble (`death_crumble`); `break_rubble` |
| Terrain deformation | no | floors are fixed meshes; a crater is marks and rubble, not a dent |
| **Wind magic** | | |
| Tornadoes | partly | `cyclone` round a spin attack; nothing roams |
| Wind blades | added | `wind_blade` |
| Air blasts | added | `air_blast`: the Hierophant's repelling slam |
| Cyclones | added | `cyclone` |
| Gust waves | added | `gust` |
| Vacuum effects | added | `implosion`; the gravity well pulls |
| Wind tunnels | no | nothing here blows you along |
| Air distortion | added | the air bends in shock rings and over flames |
| **Dark magic** | | |
| Shadow flames | added | `shadow_flame` |
| Black smoke | added | the dark smoke of `dark_nova` and explosions |
| Void portals | added | `void_portal` |
| Dark energy | added | hex bolts, `dark_nova` |
| Shadow tendrils | added | `tendrils`: the Ascended's grasp roots you where you stand, and the patch holds whoever steps in for a moment after |
| Soul extraction | added | `soul_rise`, `soul_drain` |
| Life draining | added | Vampiric elites heal on what they deal; the corpse that drinks your embers |
| Dark explosions | added | `dark_nova` |
| Corruption spreading | added | `corruption` |
| Black holes | partly | the Hierophant's well: a field that drags everything toward its middle |
| **Light magic** | | |
| Holy beams | added | `holy_beam`: the Pit Warden's and the Ascended's judgment |
| Divine explosions | added | `radiant_burst` |
| Healing light | added | `heal_light` |
| Radiant auras | was there | the halo rig effect; now on anyone Blessed |
| Light shields | added | the ward bubble |
| Angelic wings | no | no winged forms |
| Purification effects | added | `st_cleanse`: a flask washes off what ails you, and so does resting at a well |
| Blinding flashes | partly | flashes are capped and reduced by the Flashes switch; nothing blinds the player as a rule of the game |
| **Arcane magic** | | |
| Magic circles | added | `magic_circle` under every caster while it casts |
| Runes | added | eight glyph sprites (`p_rune0`-`p_rune7`); `rune_burst` |
| Glyphs | added | the same sheet |
| Sigils | added | ground marks drawn by Meshy: `d_circle_arcane`, `d_circle_summon`, `d_circle_holy` |
| Spell casting circles | added | the same `magic_circle` |
| Arcane projectiles | was there | homing bolts; now with their own look and `arcane_hit` |
| Magic shields | added | wards |
| Mana explosions | added | `mana_burst` |
| Energy portals | added | `portal`, `void_portal` |
| Teleportation effects | added | `blink_out`, `blink_in`, and the afterimage left behind |
| Summoning effects | added | `summon`, `spawn_in`, `apparition` |
| Reality distortion | added | `rift`; the picture warps and tears |
| Spatial tearing | added | `rift` |
| Time manipulation | added | the Unwritten's Unmaking stops time for everything near; hit-stop and slow motion |

### 4. Environmental Effects

57 items: 4 were there, 17 added, 12 partly, 24 not here.

| Item | Here | |
|---|---|---|
| **Weather** | | |
| Rain | added |  |
| Snow | added |  |
| Hail | no | not among the six weathers |
| Fog | was there | distance fog and volumetric fog; now fog as weather, and ground fog |
| Mist | was there | mist in the pits; now ground fog |
| Wind | partly | a wind bed in the sound, gusts, leaves coming down; the wind pushes nothing |
| Thunderstorms | added |  |
| Lightning storms | added |  |
| Dust storms | no | no open ground for one |
| Sandstorms | no | no sand |
| Blizzards | partly | snow falls quietly; there is no blizzard |
| Tornadoes | no |  |
| Hurricanes | no |  |
| Heatwaves | no | heat shows only as haze over flames |
| Falling leaves | added |  |
| Ashfall | added |  |
| Acid rain | no | (the Hierophant's blood rain is an attack, not weather) |
| **Atmosphere** | | |
| Volumetric fog | was there |  |
| Ground fog | added |  |
| Cloud shadows | no | it is always night; the sky is a shader of stars |
| Atmospheric scattering | partly | fog only |
| Heat haze | added | over flames (High quality) |
| Humidity effects | partly | rain wets the ground and it dries again; there is no model of humidity |
| Smog | no |  |
| Pollution | no |  |
| Floating spores | was there | in spore clouds; now the air of the Root |
| Pollen | partly | the spores stand in for it |
| Fireflies | added |  |
| Atmospheric dust | added |  |
| **Water** | | |
| Ocean waves | no | there is no body of water anywhere in the game |
| River currents | no | the same |
| Waterfalls | no | the same |
| Water splashes | added | `splash` (a Sapphire Golem's drenching; a roll ending on wet ground), `rain_splash` |
| Ripples | added | `ripple`: slow steps on wet ground, rain, drips |
| Foam | no |  |
| Bubbles | added |  |
| Underwater distortion | no |  |
| Underwater caustics | no |  |
| Water reflections | no |  |
| Refraction | partly | the picture is refracted in shock rings and heat haze, not by water |
| Wet surfaces | partly | puddles (dark marks) where a Sapphire Golem strikes; in rain the ground splashes underfoot and takes prints, but surfaces do not change their look |
| Water droplets | added | drips from the roofs of the mines and catacombs; rain |
| Wake trails | no |  |
| Water displacement | no |  |
| **Terrain** | | |
| Footprints | added |  |
| Tire tracks | no | no vehicles |
| Mud splashes | partly | splashes underfoot on rain-wet ground |
| Snow deformation | partly | footprints in the snow are marks, not dents |
| Sand deformation | no |  |
| Craters | added | `crater`: cracks, scorch and thrown rubble |
| Ground cracks | added |  |
| Rockslides | partly | grit and stones off the roof when something heavy lands |
| Avalanches | no |  |
| Erosion | no |  |
| Destructible terrain | partly | what stands on it breaks (crates, rubble, stalagmites); walls and floors do not |
| Grass bending | no | no grass |
| Vegetation interaction | partly | trees shed leaves as you brush past; fungus bursts when struck |

### 5. Physics and Destruction Effects

28 items: 1 were there, 7 added, 5 partly, 15 not here.

| Item | Here | |
|---|---|---|
| Ragdoll physics | no | deaths are animations and effects, chosen by material |
| Cloth simulation | no | Meshy's rigs carry no cloth bones |
| Hair physics | no | the same |
| Soft-body physics | partly | slimes squash and stretch in code; nothing is simulated |
| Rigid-body physics | partly | characters are kinematic; thrown chunks fly on arcs and come to rest; there are no stacked rigid bodies |
| Fluid simulation | no |  |
| Smoke simulation | no | smoke is sprites |
| Fire simulation | partly | fire spreads by rule (spore clouds, kegs, a Deathless corpse); the flames are sprites |
| Destructible buildings | no |  |
| Destructible walls | no |  |
| Fracturing | added | what breaks goes to chunks of what it was made of |
| Shattering glass | no | no glass; ice and crystal shatter |
| Wood splintering | added | `break_wood` |
| Concrete destruction | partly | stone: `break_rubble`, golems crumbling |
| Metal deformation | no |  |
| Explosive forces | added | an explosion throws back everything in reach |
| Shockwave propagation | added | shock rings; a keg chain runs outward a beat at a time |
| Debris physics | added | `FxDebris` |
| Chain reactions | added | keg to keg to crate to spore cloud to a Deathless thing on the floor |
| Rope simulation | no |  |
| Chain simulation | no |  |
| Vehicle suspension | no | no vehicles |
| Collision reactions | was there | knockback, stagger, bodies eased apart |
| Buoyancy | no |  |
| Wind forces | no |  |
| Gravity manipulation | added | the gravity well |
| Zero-gravity effects | no |  |
| Magnetic forces | partly | embers fly to you when you come near |

### 6. Character Effects

44 items: 5 were there, 20 added, 6 partly, 13 not here.

| Item | Here | |
|---|---|---|
| **Movement** | | |
| Motion trails | was there | the blade's ribbon; now afterimages too |
| Speed lines | added | lines at the edge of the screen while Quickened |
| Dash effects | added | `dodge`, `dash_burst` |
| Sprint dust | added | `step_dust`, `sprint_dust` |
| Jump bursts | no | there is no jump; you drop into every floor instead (`land_heavy`) |
| Double-jump effects | no | the same |
| Landing shockwaves | added | `land_heavy` when you arrive; `slam_small` under anything that leaps |
| Sliding effects | no |  |
| Wall-running effects | no |  |
| Grappling trails | no |  |
| Teleport dashes | partly | the Red Hierophant steps out of the world and back in; the Nightfox's Gloamstep begins by vanishing; nobody dashes by teleport |
| Afterimages | added | ghost copies left by dodges, dashes, blinks and the Gloamstep |
| Ghost trails | added | the same copies |
| **Character transformation** | | |
| Morphing | no |  |
| Shapeshifting | no |  |
| Growth | partly | elites and Chaos Lords are spawned larger; nothing grows while you watch |
| Shrinking | no |  |
| Mutation | partly | an elite's affix changes what a creature is and does |
| Evolution | no |  |
| Demon transformation | no |  |
| Angel transformation | no |  |
| Mechanical transformation | no |  |
| Elemental transformation | partly | a status re-skins a body: cased in ice, burning, crawling with arcs |
| Invisibility | added | Gloamstep: unseen, and lost to anything not close enough to touch |
| Camouflage | partly | the same |
| Holographic appearance | partly | ghosts and afterimages are drawn see-through with a bright rim |
| Disintegration | added |  |
| Reconstruction | added | `spawn_in`, `necro_rise`, `revive` |
| **Character states** | | |
| Burning | was there | now worn on the body, with a picture on the HUD |
| Frozen | added |  |
| Electrified | added | Shocked |
| Poisoned | was there |  |
| Bleeding | added |  |
| Stunned | added |  |
| Confused | no | left out: reversed controls are unfair with one life. Terrified takes your legs instead |
| Slowed | was there |  |
| Hasted | added | Quickened |
| Shielded | added | Warded |
| Invulnerable | was there | the frames of a dodge; now also the Untouchable status |
| Regenerating | added | Mending |
| Cursed | added |  |
| Blessed | added |  |
| Enraged | added |  |
| Stealthed | added | Unseen |

### 7. Advanced Shader and Material Effects

40 items: 6 were there, 9 added, 11 partly, 14 not here.

| Item | Here | |
|---|---|---|
| Dissolve shaders | added | `CharModel.dissolve` |
| Hologram shaders | partly | the ghost shader of afterimages |
| Force-field shaders | added | the ward bubble: fresnel rim and moving cells |
| Energy shield shaders | added | the same |
| Water shaders | no | no water |
| Lava shaders | partly | glowing crack marks, not a flowing surface |
| Glass shaders | no | no glass |
| Ice shaders | partly | ice is a Meshy model round a frost-tinted body |
| Crystal shaders | partly | crystal is a Meshy model with emission |
| Metal shaders | was there | PBR metal from Meshy's textures |
| Skin shaders | was there | PBR, no subsurface layer |
| Subsurface scattering | no |  |
| Parallax mapping | no |  |
| Displacement mapping | no |  |
| Normal mapping | was there |  |
| Bump mapping | was there | by normal maps |
| Tessellation | no | Godot 4 has none |
| Vertex animation | partly | billboards and strips are built in vertex shaders; no mesh is animated by one |
| Procedural textures | added | every particle sprite and status picture is drawn by tools/make_fx_textures.py (eight of the ground marks are painted by Meshy and cut into masks there) |
| Animated textures | partly | scrolling beams and noise |
| Flow maps | no |  |
| Triplanar mapping | was there | floors and walls |
| Refraction | added | screen-space, in shock rings and heat haze |
| Reflection | partly | from the ambient light only |
| Fresnel effects | was there | the rim shader; now the ward and expanding shells |
| Iridescence | partly | the Opal Dragon Crab's shell is painted so; no thin-film shader |
| Chromatic dispersion | added | a colour fringe on crits and blasts |
| Heat distortion | added |  |
| Cloaking shaders | partly | the Unseen are drawn ghosted |
| Portal shaders | no | portals are particles, rings and marks |
| Outline shaders | partly | rim light stands in for outlines |
| Cel shading | no | not this look |
| Toon shading | no | not this look |
| Pixelation shaders | added | the Pixel screen filter |
| Glitch shaders | added | on death and at rifts |
| Corruption shaders | partly | `corruption` is particles and a root mark |
| Wetness shaders | no | puddles are marks |
| Snow accumulation | no |  |
| Dirt accumulation | no |  |
| Damage masks | no |  |

### 8. Post-Processing and Camera Effects

34 items: 10 were there, 13 added, 4 partly, 7 not here.

| Item | Here | |
|---|---|---|
| Motion blur | no | Godot 4.7 has none built in; a radial blur stands in on dodges and when a boss falls |
| Depth of field | partly | the game behind a menu goes soft; there is no lens model |
| Bloom | was there |  |
| Chromatic aberration | added |  |
| Film grain | added | a slider, off unless you turn it up |
| Vignette | was there | now part of the screen layer, and it closes in at low health |
| Lens distortion | added |  |
| Barrel distortion | added |  |
| Color grading | was there | the environment's own; now filters and colour draining |
| Exposure adaptation | no | exposure is fixed |
| Tone mapping | was there | ACES |
| Screen shake | was there | with a switch |
| Camera recoil | partly | your own heavy blows shake the view |
| Camera zoom | was there | draws back as a fight grows |
| Camera tilt | no |  |
| Camera roll | no |  |
| Camera sway | no |  |
| Camera bob | no | left out on purpose for a third-person view |
| Camera lag | was there |  |
| Camera smoothing | was there |  |
| Slow-motion effects | was there | on a boss's death and your own; now on perfect dodges and finishers |
| Time-freeze effects | added | the Unmaking; hit-stop |
| Speed ramping | partly | slow motion eases back to full speed; there are no authored ramps |
| Radial blur | added |  |
| Directional blur | no |  |
| Screen flashes | added |  |
| Damage vignette | added | a red rim on the side the blow came from |
| Hit-stop effects | was there |  |
| Screen distortion | added |  |
| Glitch effects | added |  |
| VHS effects | partly | the nearest are the Film filter (grain, a vignette, a little colour fringe) and the CRT filter (scan lines, a bulged picture); no tape artefacts |
| CRT effects | added |  |
| Pixelation | added |  |
| Retro filters | added | Noir, CRT, Pixel |

### 9. Sci-Fi and Futuristic Effects

28 items: 0 were there, 5 added, 8 partly, 15 not here.

| Item | Here | |
|---|---|---|
| Laser beams | partly | the Ascended's turning beams |
| Plasma weapons | no | this is not a science-fiction world |
| Railgun effects | no | the same |
| Particle cannons | no | the same |
| Energy shields | added | wards |
| Force fields | added | the ward bubble; fields on the ground |
| Holograms | no |  |
| Hard-light constructs | no |  |
| Warp drives | no |  |
| Hyperspace travel | no |  |
| Wormholes | partly | `rift`, `void_portal` |
| Teleportation | added | blinks |
| Quantum distortion | no |  |
| Gravity wells | added | the Hierophant's well |
| Antigravity fields | no |  |
| Tractor beams | partly | the `soul_drain` tether takes embers, not bodies |
| Nanobot swarms | no |  |
| Nanotechnology reconstruction | no |  |
| EMP blasts | partly | `spark_nova`; Silenced is the nearest rule |
| Electromagnetic pulses | partly | the same |
| Shield collapse | added | `shield_break` |
| Reactor explosions | partly | a chain of kegs |
| Fusion energy | no |  |
| Cybernetic activation | no |  |
| Digital corruption | partly | the screen glitch |
| Data streams | no |  |
| Matrix-style effects | no |  |
| Digital disintegration | partly | the dissolve |

### 10. Horror and Supernatural Effects

22 items: 0 were there, 14 added, 7 partly, 1 not here.

| Item | Here | |
|---|---|---|
| Ghost apparitions | added | `apparition`: called ghosts, haunted urns, phantoms in spore-sickness |
| Spectral trails | added | afterimages; lost wisps |
| Haunted fog | added | ground fog and lost wisps in the catacombs |
| Shadow creatures | partly | ghosts and the Gloomtaken; nothing made only of shadow |
| Possession effects | added | `possess`: what was you standing up again |
| Demonic portals | partly | `void_portal` |
| Blood rituals | partly | the Hierophant's blood rain and the circles of its rite |
| Summoning circles | added | `d_circle_summon` |
| Reality glitches | added | `rift`; the screen tearing |
| Hallucination effects | added | spore-sickness: the air swims and things that are not there appear |
| Screen warping | added |  |
| Darkness spreading | partly | weather thickens the fog; `dread` drains the colour |
| Paranormal activity | added | things in the catacombs shift when you are not looking at them |
| Floating objects | partly | they rattle and shift; they do not rise |
| Poltergeist effects | added | `poltergeist` |
| Soul particles | added | `soul_rise` |
| Spirit flames | added | a cold flame on every memorial |
| Necromancy effects | added | `necro_rise`; bone piles that stand up |
| Undead resurrection | added | Deathless elites |
| Flesh mutation | no |  |
| Organic growth | partly | roots bursting from the floor (`root_spikes`, `tendrils`, `corruption`) |
| Tentacle effects | partly | `tendrils` |

### 11. UI and HUD Effects

26 items: 6 were there, 11 added, 5 partly, 4 not here.

| Item | Here | |
|---|---|---|
| Health bar animations | was there | the trailing bar; now a green flash on healing and a pulse at low health |
| Mana bar animations | partly | there is no mana; the Ember Art bar fills, flashes when ready and runs down while the art burns |
| Shield indicators | added | a ward shows over the health bar (yours, and a boss's) |
| Damage numbers | was there |  |
| Critical hit numbers | was there |  |
| XP gain effects | added | `xp_motes` from each kill |
| Level-up animations | added | a band across the HUD and `level_up` round you |
| Skill unlock effects | added | `star_bought` at the Orrery |
| Achievement notifications | partly | toasts and banners; there is no achievement list |
| Quest completion effects | partly | banners (a boss destroyed, a floor cleared); there are no quests |
| Item pickup effects | added | `pickup_item`, `pickup_ember`, and a running count of what you gained |
| Loot rarity glows | added | `loot_beam` over a dropped flask (there is one rarity) |
| Inventory highlights | no | no inventory |
| Cursor trails | no |  |
| Button hover effects | was there |  |
| Menu transitions | partly | an iris and a fade between places; menus themselves appear at once |
| Screen wipes | added | the iris |
| HUD distortion | added | the HUD jolts when you are hit |
| Holographic interfaces | no |  |
| Radar pulses | no |  |
| Minimap effects | was there | rooms appear as you find them |
| Target lock indicators | was there |  |
| Cooldown animations | partly | the Ember Art bar; a timer under every status |
| Buff icons | added |  |
| Debuff indicators | added |  |
| Combo counters | added |  |

### 12. Audio Effects

40 items: 8 were there, 20 added, 6 partly, 6 not here.

| Item | Here | |
|---|---|---|
| **Combat audio** | | |
| Weapon swings | was there |  |
| Sword clashes | added | the clash of a parry |
| Gunshots | no | no guns |
| Explosions | added |  |
| Impact sounds | was there | now by material |
| Armor hits | added | `hit_metal` |
| Shield impacts | added |  |
| Critical hit sounds | added |  |
| Death sounds | was there | now by material (bones rattle, stone crumbles, slime splats) |
| **Magic audio** | | |
| Spell casting | was there |  |
| Elemental bursts | added |  |
| Energy charging | partly | a chime when your Ember Art comes ready and a heavy sound on big wind-ups; there is no rising charge tone |
| Teleportation | added |  |
| Summoning | was there |  |
| Magical humming | partly | the Root's bed of sound hums |
| Arcane resonance | partly | the same bed |
| Supernatural whispers | partly | the catacombs' bed is breath and a low drone; no voices |
| **Environmental audio** | | |
| Rain | added |  |
| Thunder | added |  |
| Wind | added |  |
| Fire crackling | added | on every brazier, from where it stands |
| Water flowing | partly | drips only |
| Footsteps | was there | now by what is underfoot (stone, earth, soft ground, wet) |
| Ambient wildlife | no |  |
| Cave echoes | added | each place has its own reverb |
| Machinery | no |  |
| Destruction | added | wood, pottery, bone and stone breaking |
| **Advanced audio** | | |
| Spatial audio | added | every sound in the world is played from where it happens |
| 3D positional audio | added | the same |
| Doppler effects | no | left off: nothing here moves fast enough to need it |
| Reverb | added |  |
| Echo | partly | as reverb |
| Occlusion | added | a sound with no line of sight to you is duller and quieter |
| Obstruction | added | the same rule |
| Audio distortion | no |  |
| Dynamic mixing | added | the music opens up in a fight; everything dulls when you are near death or in a menu |
| Adaptive music | was there | a theme for each biome and for bosses; now it also follows the fight |
| Procedural audio | was there | every sound in the game is synthesised by tools/make_audio.py |
| Physics-driven sound | no |  |
| Low-health audio filtering | added |  |

### 13. Gameplay Status Effects

42 items: 8 were there, 25 added, 5 partly, 4 not here.

| Item | Here | |
|---|---|---|
| **Damage over time** | | |
| Burn | was there |  |
| poison | was there |  |
| bleed | added | stacks five times; worse while you move |
| corrosion | no | Sundered (more damage taken) already does this job |
| curse | added | deals a quarter less; healing halved |
| **Crowd control** | | |
| Stun | added |  |
| freeze | added |  |
| root | added |  |
| silence | added | no casting (for you: the Ember Art will not come) |
| fear | added | Terrified: runs from what frightened it |
| charm | no | taming is how you win a beast over here, and it is permanent |
| **Movement** | | |
| Slow | was there |  |
| haste | added |  |
| dash | was there | the dodge |
| knockback | was there |  |
| pull | added | the gravity well |
| **Defense** | | |
| Shield | added |  |
| armor | partly | a resistance stat from boons; no armour meter |
| barrier | added | the same ward |
| invulnerability | was there |  |
| **Offensive buffs** | | |
| Damage boost | added | Emboldened (a perfect dodge gives it) |
| critical boost | partly | crit chance comes from boons and stars; a blow from hiding always crits |
| attack speed | added | Fury |
| **Healing** | | |
| Regeneration | added | Mending |
| lifesteal | was there | health on kill from the constellation; now Vampiric elites |
| healing over time | added | Mending after a flask; the field a fallen boss leaves |
| **Resource effects** | | |
| Mana regeneration | partly | stamina plays this part |
| energy drain | partly | the corpse of your last life drinks your embers |
| resource steal | partly | the same |
| **Special** | | |
| Invisibility | added |  |
| resurrection | was there | Kindled Heart; now Deathless elites too |
| time stop | added |  |
| reflection | no | nothing turns damage back |
| **Elemental** | | |
| Ignite | added | fire lights spore clouds, kegs and the Deathless |
| freeze | added |  |
| shock | added |  |
| wet | added |  |
| electrify | added | shock on something drenched leaps to others |
| **Psychological** | | |
| Panic | added | Terrified |
| confusion | no | see Confused above |
| hallucination | added | spore-sickness |
| berserk | added | Enraged |

### 14. Procedural and Simulation Effects

16 items: 3 were there, 4 added, 6 partly, 3 not here.

| Item | Here | |
|---|---|---|
| Procedural destruction | partly | what breaks and what it sets off follow rules; the pieces are effect chunks |
| Procedural animation | was there | slimes, bats, ghosts, skulls, crabs and spore pods are moved by code |
| Procedural weather | added | the weather moves through six states on its own clock |
| Procedural terrain | was there | every floor is generated; the Dive goes on for ever |
| Procedural vegetation | partly | fungus and roots are scattered by rule |
| Procedural fire | partly | fire spreads by rule |
| Procedural smoke | no |  |
| Procedural clouds | no |  |
| Procedural oceans | no |  |
| Procedural physics interactions | partly | knockback into pits; chain reactions |
| Procedural character deformation | partly | squash on landing and in slimes |
| Procedural material generation | added | particle sprites and status pictures are generated by script |
| Procedural particles | added | every effect is data: a list of parts run by one player |
| Procedural sound generation | was there | all sound is synthesised by script |
| Procedural spell generation | partly | a golem's call is put together from its element; any elite affix goes on any creature |
| Procedural environmental reactions | added | roofs shed grit, braziers flare, trees rustle, things in the catacombs shift |

### 15. Animation Effects

22 items: 9 were there, 0 added, 3 partly, 10 not here.

| Item | Here | |
|---|---|---|
| Animation blending | was there |  |
| Additive animation | no |  |
| Inverse kinematics | no |  |
| Forward kinematics | was there | skeletal clips |
| Motion matching | no |  |
| Motion warping | partly | a swing turns and lunges toward its target while the clip plays |
| Root motion | partly | taken out of the clips on purpose; code moves the body |
| Animation retargeting | was there | every character shares Meshy's Mixamo-style skeleton and one clip library |
| Animation layering | no |  |
| Procedural animation | was there |  |
| Secondary motion | no |  |
| Facial animation | no |  |
| Lip synchronization | no | nobody speaks aloud |
| Cloth animation | no |  |
| Hair animation | no |  |
| Muscle simulation | no |  |
| Squash and stretch | was there | slimes; now landings too |
| Anticipation | was there | every enemy attack is wound up and drawn on the ground first; now casting circles and `charge_up` |
| Follow-through | was there | a recovery after every attack |
| Hit reactions | was there |  |
| Death animations | was there | now eight ways to die |
| Transition effects | partly | clip blends; the iris between places |

### 16. Specialized Effects for Next-Generation Games

31 items: 2 were there, 2 added, 8 partly, 19 not here.

| Item | Here | |
|---|---|---|
| **Realistic physical effects** | | |
| Real-time destruction | partly | breakable things |
| Dynamic fluid interaction | no |  |
| Volumetric explosions | no | sprites |
| Physically simulated fire | no |  |
| Physically simulated smoke | no |  |
| Dynamic material damage | no |  |
| Real-time surface deformation | no |  |
| Persistent environmental damage | partly | scorch, cracks, blood and craters stay for ten to forty seconds (at most 56 marks at once) |
| Interactive vegetation | partly | leaves and fungus |
| Real-time weather accumulation | partly | rain wets the ground over time and it dries; snow does not pile up |
| **Advanced rendering** | | |
| Hardware ray tracing | no | not in Godot 4.7 |
| Path tracing | no | the same |
| Real-time global illumination | no | Godot has SDFGI; it is left off here (cost) |
| Virtualized geometry | no | not in Godot (it makes mesh levels of detail on import, which this game uses) |
| Neural rendering | no |  |
| Neural upscaling | no |  |
| Frame generation | no |  |
| Advanced temporal reconstruction | no |  |
| Volumetric rendering | was there | volumetric fog |
| Spectral rendering | no |  |
| Procedural geometry generation | was there | floors, walls and pits are built as meshes in code |
| **Reality manipulation** | | |
| Time reversal | no |  |
| Time dilation | added | slow motion; the Unmaking |
| Spatial distortion | added | the picture warps and the air bends |
| Dimensional portals | partly | `rift`; the Dive |
| Gravity inversion | no |  |
| Reality fragmentation | partly | the screen tearing |
| World morphing | no |  |
| Object reconstruction | partly | `spawn_in` |
| Environment transformation | partly | the town grows tier by tier; the weather changes |
| Non-Euclidean visual illusions | no |  |

### 17. Additional Effects for Roguelikes and Bullet-Hell Games

51 items: 12 were there, 25 added, 8 partly, 6 not here.

| Item | Here | |
|---|---|---|
| **Offensive effects** | | |
| Projectile duplication | partly | volleys of three, rings of twelve to fourteen |
| Projectile splitting | added |  |
| Projectile chaining | added |  |
| Projectile piercing | was there |  |
| Projectile bouncing | added |  |
| Orbiting projectiles | added | the Ascended's orbs circle it, then fly out |
| Seeking projectiles | was there |  |
| Returning projectiles | added | the Gloom Champion's blade |
| Exploding projectiles | added |  |
| Expanding projectiles | no |  |
| Rotating beams | added | the Ascended's last attack |
| Sweeping lasers | added | the same beams |
| Radial bursts | was there | rings of bolts |
| Spiral barrages | added | the ring of fire the Crimson Ascendant and the Ascended throw is let go one bolt after another |
| Area explosions | added |  |
| Damage pulses | added | a Rimebound elite's pulse; the Cinderstorm's ticks |
| Chain explosions | added | kegs |
| Delayed detonations | added | a keg's fuse; a Volatile corpse |
| **Enemy and swarm effects** | | |
| Mass enemy spawning | partly | a room wakes all at once; bosses call help |
| Enemy mutation | partly | elite affixes; an elite's shots show what it carries (fire, shards of ice, spores) |
| Enemy evolution | partly | a Chaos Lord: what killed you comes back stronger, fed on your embers |
| Horde waves | partly | rooms, not timed waves |
| Enemy merging | no |  |
| Enemy splitting | was there | slimes |
| Swarm behavior | was there | one leads the attack while the rest circle |
| Elite enemy auras | was there |  |
| Boss phase transitions | was there | now with `enrage` and the Enraged status |
| Enemy death chains | added | a Volatile corpse sets off kegs and clouds |
| Corpse explosions | added | Volatile |
| Necromantic resurrection | added | Deathless; bone piles |
| **Progression effects** | | |
| Weapon evolution | partly | the Emberbrand: found once a life, and it changes every blow after |
| Skill evolution | no |  |
| Ability fusion | no |  |
| Elemental combinations | added | water against fire (`steam`), cold on the drenched, shock through the wet, fire in spores |
| Passive effect stacking | was there | boons stack; now bleed and chill stack too |
| Synergy activation | was there | boon flags; now the element reactions |
| Legendary transformations | no |  |
| Ultimate ability activation | added | the Ember Arts |
| Permanent upgrade effects | was there | the constellation; now `star_bought` |
| **Area-of-effect mechanics** | | |
| Persistent fire fields | was there |  |
| Poison clouds | was there | now they catch fire |
| Lightning zones | added |  |
| Ice fields | added |  |
| Gravity fields | added |  |
| Healing zones | added | where a boss falls, the ground mends you for a few seconds |
| Damage auras | added | the Cinderstorm |
| Rotating blade fields | partly | the turning beams are the nearest thing |
| Expanding shockwaves | added |  |
| Collapsing fields | no |  |
| Black hole zones | partly | the gravity well |
| Meteor storms | added | the Pit Warden's |

### 18. Effects Often Overlooked

25 items: 0 were there, 15 added, 4 partly, 6 not here.

| Item | Here | |
|---|---|---|
| Footstep dust based on surface | added |  |
| Different impact effects for different materials | added | flesh, bone, stone, metal, ghost, slime, plant, shell |
| Weapon heat and cooling | no |  |
| Reload feedback | no | nothing to reload |
| Environmental object reactions | added | braziers flare, roofs shed grit, trees rustle, urns rattle |
| Dynamic blood decals | added |  |
| Footprints that fade over time | added |  |
| Character breathing vapor | added | in the snow |
| Clothing getting wet | partly | Drenched tints the whole body; cloth itself does not change |
| Mud sticking to characters | no |  |
| Snow sticking to surfaces | no |  |
| Reactive foliage | partly | trees shed leaves; fungus bursts |
| Insect swarms | partly | moths round the lamps, fireflies |
| Interactive fire spread | added |  |
| Environmental chain reactions | added |  |
| Persistent scorch marks | added |  |
| Dynamic weather transitions | added |  |
| Object aging and decay | no |  |
| Dynamic cracks and fractures | added | crack marks under heavy blows |
| Crowd reaction effects | partly | a boss's followers flee when it falls; the town does not react to you |
| Camera feedback tied to damage | added | the shake and the red rim grow with the blow; a heavy one adds a colour fringe |
| Controller vibration | added | with a switch |
| Adaptive triggers | no | Godot has no way to drive them |
| Directional damage feedback | added | a red rim and a HUD arc on the side the blow came from |
| Accessibility alternatives to flashing effects | added | switches for flashes, screen effects, shake, rumble and blood |

### 19. How all game effects fit together (the worked example: a meteor impact)

10 items: 0 were there, 5 added, 5 partly, 0 not here.

| Item | Here | |
|---|---|---|
| Animation: Meteor falling and rotating. | added | the Warden's meteor is a Meshy model that falls, gathering speed, and tumbles |
| Particles: Fire, smoke, sparks, and debris. | added | a trail on the way down; fireball, smoke, sparks and thrown rock where it lands |
| Lighting: Dynamic illumination from the meteor. | added | it carries a light, and the blast flashes |
| Physics: Impact force throwing nearby objects. | partly | bodies are thrown back and crates break; loose objects are not flung about |
| Shaders: Heat distortion, glowing cracks, and molten surfaces. | partly | the blast bends the air; cracks and scorch are left, but not glowing |
| Audio: Falling whistle, impact explosion, and rumbling. | partly | a rush of fire as it falls and the explosion; no long rumble |
| Camera: Screen shake and brief hit-stop. | partly | shake, falling off with distance; hit-stop is kept for your own blows |
| Gameplay: Area damage, burning, knockback, and lingering fire. | added | all four |
| Environment: Crater formation, scorch marks, and persistent smoke. | added | crater marks and rubble, scorch, a whirl of fire on the first, grit off the roof |
| Optimization: Distance-based detail, particle limits, and effect pooling. | partly | far effects play only their sound; at most 260 emitters and 56 marks; counts follow the quality setting; nothing is pooled |

## The library

One row for each effect. **Plays when** is its trigger in this game. **Made of** is its components. **Takes** is what a caller may pass (*colour* tints the parts drawn in the caller's colour; *size* sizes everything it puts in the world; *direction* the way it faces or flies; *target point* where its far end lands; *height* how high off the ground the arc is drawn; *tilt* leans the arc; *reverse* swings the arc the other way; *screen side* which side of the screen the hurt rim favours; *quiet* leaves out its sound, shake, hit-stop, slow motion, screen effects and rumble). **Needs** is what must exist for it to play. **Cost** is a rough weight: a particle counts one, a light fifteen, a ground mark six, a bolt twenty (under 40 light, under 110 medium, above that heavy).

**Where it draws.** The game runs on Godot 4.7 (Forward+). Nothing in the library is particular to that renderer except ground marks, which are decals: the Compatibility renderer has none, so the 50 effects that leave a mark would play without it there. Mobile has what all of them need. Neither Mobile nor Compatibility was run.

### Melee combat (23)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Hit: flesh** `hit_flesh` | A blow lands on something that bleeds (goblins, cultists, bats, the Taken, the Red Hierophant) | 1 glow, 3 smoke1, 12 dot, 6 dot, 8 dot, blood, sound hit_flesh | size, direction, quiet | sprites: glow, smoke1, dot; marks: blood; sounds: `hit_flesh`; also: decals | 36 |
| **Hit: bone** `hit_bone` | A blow lands on a skeleton or a skull, or a piece of the Unwritten's graftshell takes a blow for it | 1 glow, 8 chip, 3 smoke1, 5 dot, sound hit_bone | size, direction, quiet | sprites: glow, chip, smoke1, dot; sounds: `hit_bone` | 17 |
| **Hit: stone** `hit_stone` | A blow lands on a golem | 1 glow, 12 spark, 6 chip, 3 smoke1, light, sound hit_stone | colour, size, direction, quiet | sprites: glow, spark, chip, smoke1; sounds: `hit_stone`; also: a light | 37 |
| **Hit: armour** `hit_metal` | A blow lands on plate: the Pit Warden, the two champions, or a piece of the Knight's or the Nightfox's armour taking a blow for its wearer | 1 glow, 18 spark, 6 spark, light, sound hit_metal | size, direction, quiet | sprites: glow, spark; sounds: `hit_metal`; also: a light | 40 |
| **Hit: spirit** `hit_ghost` | A blow passes through a ghost | 1 glow, 5 wisp, 8 dot, sound hit_ghost | size, quiet | sprites: glow, wisp, dot; sounds: `hit_ghost` | 14 |
| **Hit: slime** `hit_goo` | A blow sinks into a slime | 1 glow, 12 dot, 4 bubble, blood, sound hit_goo | size, direction, quiet | sprites: glow, dot, bubble; marks: blood; sounds: `hit_goo`; also: decals | 23 |
| **Hit: fungus** `hit_plant` | A blow lands on a spore pod, a Mycelial Beastfolk or the Ascended | 1 glow, 10 spore, 5 leaf, sound hit_goo | colour, size, quiet | sprites: glow, spore, leaf; sounds: `hit_goo` | 16 |
| **Hit: shell** `hit_chitin` | A blow lands on a Dragon Crab | 1 glow, 6 chip, 6 spark, sound hit_bone | size, direction, quiet | sprites: glow, chip, spark; sounds: `hit_bone` | 13 |
| **Critical hit** `hit_crit` | Added to any blow that crits | 1 flare, 14 spark, light, screen chroma, shake 0.22, rumble, sound crit | size, direction, quiet | sprites: flare, spark; sounds: `crit`; also: a light, the screen-effect layer, the camera rig, a gamepad | 30 |
| **Heavy blow** `hit_heavy` | Added to a heavy attack that connects | ring 1.6m, 5 smoke2, 4 rock chunks, shake 0.18, rumble | colour, size, direction, quiet | sprites: smoke2; also: meshes built in code, debris chunks, the camera rig, a gamepad | 13 |
| **Sword arc** `slash` | Every swing of a blade (the hero's colour, or ember gold with the Emberbrand) | arc 125° | colour, size, direction, height, tilt, reverse | also: meshes built in code | 6 |
| **Heavy arc** `slash_heavy` | A heavy swing | arc 175°, arc 150° | colour, size, direction, height, tilt, reverse | also: meshes built in code | 12 |
| **Spinning arc** `slash_spin` | A full-circle swing: the Nightfox's pounce landing | arc 359°, ring 3.0m | colour, size, direction, height, tilt, reverse | also: meshes built in code | 6 |
| **Enemy swing** `slash_enemy` | An enemy's arc attack as it lands | arc 110° | colour, size, direction, height, tilt, reverse | also: meshes built in code | 6 |
| **Blades clash** `parry` | Your swing meets an enemy in the middle of its own wind-up | 20 spark, 10 spark, light, ring 1.0m, shake 0.15, sound parry | size, direction, quiet | sprites: spark; sounds: `parry`; also: a light, meshes built in code, the camera rig | 45 |
| **Ward struck** `block` | A blow soaked by a ward: yours from an Ember Well, or a Warded foe's | shell 1.2m, 8 spark, sound shield_hit | colour, size, direction, quiet | sprites: spark; sounds: `shield_hit`; also: meshes built in code | 16 |
| **Ward broken** `shield_break` | A barrier or shield gives way | shell 2.4m, 16 shard, light, ring 2.6m, shake 0.20, sound shield_break | colour, size, direction, quiet | sprites: shard; sounds: `shield_break`; also: meshes built in code, a light, the camera rig | 39 |
| **Guard broken** `poise_break` | Three heavy blows or crits in a few seconds on something that never flinches: it staggers and is Sundered | ring 2.0m, 12 spark, 5 star, sound parry | size, direction, quiet | sprites: spark, star; sounds: `parry`; also: meshes built in code | 17 |
| **Ground slam** `ground_slam` | A golem's slam, and under any big area blow from a boss, a champion or a golem | air shock 4.0m, ring 3.6m, 14 smoke2, 10 rock chunks, cracks, light, shake 0.50, rumble, sound slam | colour, size, direction, quiet | sprites: smoke2; marks: cracks; sounds: `slam`; also: screen distortion, meshes built in code, debris chunks, decals, a light, the camera rig, a gamepad | 67 |
| **Small slam** `slam_small` | A slime's hop or a Beastfolk's pounce landing; any small area blow | ring 2.0m, 8 smoke2, cracks, shake 0.20, sound land | colour, size, quiet | sprites: smoke2; marks: cracks; sounds: `land`; also: meshes built in code, decals, the camera rig | 14 |
| **Gathering strength** `charge_up` | The wind-up of a big blow from a boss, a champion or anything large; your Ember Art coming ready | 16 dot, 10 dot | colour, size | sprites: dot | 26 |
| **Combo mark** `combo_burst` | Every tenth hit of an unbroken run | ring 1.8m, 10 sparkle, sound combo | colour, size, quiet | sprites: sparkle; sounds: `combo`; also: meshes built in code | 10 |
| **Killing blow** `finisher` | A heavy attack or a crit that kills | 1 flare, ring 2.6m, screen chroma, slow motion, rumble | colour, size, quiet | sprites: flare; also: meshes built in code, the screen-effect layer, the game clock, a gamepad | 1 |

### Ranged combat (7)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Shot loosed** `muzzle` | An enemy looses a stone, arrow or bolt | 6 dot, light | colour, size, direction | sprites: dot; also: a light | 21 |
| **Shot lands** `proj_hit` | A Spore-ridden elite's shot landing (the plain burst a shot with no look of its own gets) | 1 glow, 10 dot, ring 0.8m, light | colour, size | sprites: glow, dot; also: meshes built in code, a light | 26 |
| **Arrow strikes** `arrow_hit` | A Bone Archer's arrow hitting something | 5 splinter, 2 smoke1, sound hit_bone | size, direction, quiet | sprites: splinter, smoke1; sounds: `hit_bone` | 7 |
| **Sling stone strikes** `stone_hit` | A slinger's stone hitting something | 5 chip, 4 spark, sound hit_stone | size, direction, quiet | sprites: chip, spark; sounds: `hit_stone` | 9 |
| **Glancing shot** `ricochet` | A slinger's stone glancing off a wall | 8 spark, light, sound hit_metal | size, direction, quiet | sprites: spark; sounds: `hit_metal`; also: a light | 23 |
| **Shot splits** `proj_split` | Each of a Crimsontaken's shards breaking in two | ring 1.0m, 8 dot | colour, size | sprites: dot; also: meshes built in code | 8 |
| **Shot bursts** `proj_explode` | A Horned Skull's spit bursting where it lands | 6 smoke2, ring 2.2m, 12 spark, light, air shock 2.2m, shake 0.25, sound explosion | colour, size, direction, quiet | sprites: smoke2, spark; sounds: `explosion`; also: meshes built in code, a light, screen distortion, the camera rig | 45 |

### Damage and death (11)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Death: turned to ash** `death_ash` | Anything of flesh, or in plate, dying: the body burns away into embers | 22 dot, 16 ash, 4 smoke1, light | size | sprites: dot, ash, smoke1; also: a light | 57 |
| **Death: bones scatter** `death_bones` | A skeleton falling apart | 9 bone chunks, 4 smoke1, sound bone_rattle | size, direction, quiet | sprites: smoke1; sounds: `bone_rattle`; also: debris chunks | 22 |
| **Death: crumbles** `death_crumble` | A golem breaking into rubble and gem shards (a Dragon Crab's shell goes the same way, and so does anything killed frozen) | 14 rock chunks, 8 shard chunks, 12 smoke2, 10 shard, light, shake 0.30, sound crumble | colour, size, direction, quiet | sprites: smoke2, shard; sounds: `crumble`; also: debris chunks, a light, the camera rig | 81 |
| **Death: fades** `death_ghost` | A ghost coming apart | 10 wisp, shell 1.6m, 12 dot, sound ghost | size, quiet | sprites: wisp, dot; sounds: `ghost`; also: meshes built in code | 30 |
| **Death: bursts** `death_splat` | A slime popping | 22 dot, 8 bubble, blood, sound splat | size, direction, quiet | sprites: dot, bubble; marks: blood; sounds: `splat`; also: decals | 36 |
| **Death: goes to spores** `death_spores` | A spore pod or a Mycelial Beastfolk dying: the network takes it back | 24 spore, 8 leaf, 4 smoke1, sound puff | colour, size, quiet | sprites: spore, leaf, smoke1; sounds: `puff` | 36 |
| **A boss falls** `death_boss` | The last blow on the Pit Warden, the Red Hierophant or the Ascended | pillar 14m, air shock 9.0m, ring 8.0m, ring 10.0m, 40 dot, 16 rock chunks, light, screen flash, screen chroma, screen radial, shake 0.80, rumble | colour, size, direction, quiet | sprites: dot; also: meshes built in code, screen distortion, debris chunks, a light, the screen-effect layer, the camera rig, a gamepad | 109 |
| **Corpse bursts** `death_explode` | A Volatile foe going off after it dies | 10 smoke2, 20 spark, 6 smoke1, ring 3.2m, air shock 3.4m, scorch, light, shake 0.45, rumble, sound explosion | size, direction, quiet | sprites: smoke2, spark, smoke1; marks: scorch; sounds: `explosion`; also: meshes built in code, screen distortion, decals, a light, the camera rig, a gamepad | 69 |
| **Bleeding** `bleed_drip` | Each tick of a bleed | 3 dot, blood | size, direction | sprites: dot; marks: blood; also: decals | 9 |
| **Embers rise** `soul_rise` | What a kill leaves in the air before it flies to you | 8 dot, 2 wisp | colour, size | sprites: dot, wisp | 10 |
| **Blown away** `vaporize` | Something small killed by far more damage than it had health | 26 dot, ring 2.2m, light | colour, size | sprites: dot; also: meshes built in code, a light | 41 |

### Fire (10)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Fireball strikes** `fire_hit` | A Horned Skull's spit, one of a ring of fire bolts, or a Burning elite's shot landing | 6 smoke2, 10 spark, 3 smoke1, scorch, light, sound fire_whoosh | size, direction, quiet | sprites: smoke2, spark, smoke1; marks: scorch; sounds: `fire_whoosh`; also: decals, a light | 40 |
| **Explosion** `fire_explosion` | An ember keg going up, a meteor landing, a spore cloud catching fire | 12 smoke2, 8 smoke2, 30 spark, 9 smoke1, air shock 5.0m, ring 4.6m, 8 rock chunks, scorch, light, screen flash, screen chroma, screen barrel, shake 0.70, rumble, sound explosion | size, direction, quiet | sprites: smoke2, spark, smoke1; marks: scorch; sounds: `explosion`; also: screen distortion, meshes built in code, debris chunks, decals, a light, the screen-effect layer, the camera rig, a gamepad | 108 |
| **Pillar of fire** `fire_pillar` | The Pit Warden's or the Ascended's leap coming down; what an Obsidian Golem calls down | pillar 6m, 14 flame, 20 dot, scorch, light, sound fire_whoosh | size, quiet | sprites: flame, dot; marks: scorch; sounds: `fire_whoosh`; also: meshes built in code, decals, a light | 65 |
| **Ring of fire** `fire_nova` | A Burning elite dying; the Crimson Ascendant's and the Ascended's ring of fire bolts leaving their hands; the Cinderstorm going out | ring 3.4m, shell 3.2m, 18 flame, light, sound fire_whoosh | size, quiet | sprites: flame; sounds: `fire_whoosh`; also: meshes built in code, a light | 41 |
| **Burning ground** `fire_ground` | The flames standing on burning ground (what meteors, kegs, fire leaps and Burning elites leave behind) | 16 flame, scorch, light | size | sprites: flame; marks: scorch; also: decals, a light | 37 |
| **Cinderstorm** `cinderstorm` | The Knight's Ember Art: a ring of fire turning round him (played again every half second so that it follows) | 46 flame (0.5s), 16 dot (0.5s), light, sound fire_whoosh | size, quiet | sprites: flame, dot; sounds: `fire_whoosh`; also: a light | 139 |
| **Fire whirl** `fire_tornado` | A standing whirl of fire where the first of the Pit Warden's meteors lands | 40 flame (2.2s), 24 dot (2.2s), pillar 6m, light, sound fire_whoosh | size, quiet | sprites: flame, dot; sounds: `fire_whoosh`; also: meshes built in code, a light | 153 |
| **Meteor in the air** `meteor_trail` | What a falling meteor sheds on the way down | 3 smoke2, 2 smoke1, 3 spark | size, direction | sprites: smoke2, smoke1, spark | 8 |
| **Molten cracks** `lava_cracks` | An Obsidian Golem's slam leaving the floor glowing | glowing roots, cracks, 14 dot, light | size | sprites: dot; marks: roots, cracks; also: decals, a light | 41 |
| **Burst of embers** `ember_burst` | The Emberbrand striking | 12 spark, 10 dot, light | size, direction | sprites: spark, dot; also: a light | 37 |

### Ice (6)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Frost strikes** `ice_hit` | A ghost's chill landing; a Rimebound elite's shot striking | 10 shard, 10 flake, 3 smoke1, glowing frost, light, sound ice_form | size, direction, quiet | sprites: shard, flake, smoke1; marks: frost; sounds: `ice_form`; also: decals, a light | 44 |
| **Ice spikes** `ice_spikes` | Something killed while frozen: it shatters, and ice stands where it stood | 1 ice spikes, 8 shard, glowing frost, 4 smoke1, light, sound ice_form | size, direction, quiet | sprites: shard, smoke1; marks: frost; models: ice spikes; sounds: `ice_form`; also: decals, a light | 73 |
| **Ring of spikes** `ice_ring` | A Frost Golem's slam: a circle of ice bursting up round it | 6 ice spikes, ring 3.6m, 24 flake, glowing frost, light, shake 0.30, sound ice_form | size, quiet | sprites: flake; marks: frost; models: ice spikes; sounds: `ice_form`; also: meshes built in code, decals, a light, the camera rig | 285 |
| **Frost nova** `ice_nova` | A Rimebound elite's pulse of cold | ring 3.6m, shell 3.4m, 26 flake, glowing frost, light, sound ice_form | size, quiet | sprites: flake; marks: frost; sounds: `ice_form`; also: meshes built in code, decals, a light | 55 |
| **Icicle falls** `icicle` | Each icicle a Frost Golem calls down, as it hits the floor | 3 spark, 8 shard, glowing frost, sound ice_shatter | size, direction, quiet | sprites: spark, shard; marks: frost; sounds: `ice_shatter`; also: decals | 17 |
| **Puff of snow** `snow_puff` | Running steps in the snow of Lastlight | 4 smoke1, 6 flake | size | sprites: smoke1, flake | 10 |

### Lightning (5)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Lightning strike** `lightning_strike` | What a Topaz Golem calls down | bolt, bolt, ring 2.6m, 22 spark, scorch, light, screen flash, screen chroma, shake 0.40, rumble, sound thunder | size, direction, target point, quiet | sprites: spark; marks: scorch; sounds: `thunder`; also: meshes built in code, decals, a light, the screen-effect layer, the camera rig, a gamepad | 83 |
| **Arc between two** `chain_zap` | Lightning jumping from one body to the next (a Charged elite's bolts, shock among the drenched); the bolts that fall in a lightning field | bolt, 8 spark, light, sound zap | size, direction, target point, quiet | sprites: spark; sounds: `zap`; also: meshes built in code, a light | 43 |
| **Discharge** `spark_nova` | A Charged elite letting go of what it has built up; a Topaz Golem's slam | shell 2.6m, ring 2.8m, 24 spark, bolt, bolt, light, sound zap | size, direction, quiet | sprites: spark; sounds: `zap`; also: meshes built in code, a light | 87 |
| **Static** `static_crackle` | The floor of a lightning field; a Charged elite's bolt landing | bolt, 3 spark | size, direction | sprites: spark; also: meshes built in code | 23 |
| **Overcharge** `overcharge` | A jolt of shock leaping to two or more others at once | ring 5.0m, shell 3.0m, 30 spark, light, screen flash, shake 0.30, sound thunder | size, direction, quiet | sprites: spark; sounds: `thunder`; also: meshes built in code, a light, the screen-effect layer, the camera rig | 53 |

### Water (7)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Splash** `splash` | Whatever a Sapphire Golem drenches; the end of a roll on rain-wet ground or in a puddle | 16 dot, 3 smoke1, glowing ripple, sound splash | size, quiet | sprites: dot, smoke1; marks: ripple; sounds: `splash`; also: decals | 25 |
| **Steam** `steam` | Water meeting fire on a body: a burning thing drenched, or fire put to something drenched | 11 smoke1, 6 dot | size | sprites: smoke1, dot | 17 |
| **Geyser** `water_burst` | A Sapphire Golem's slam, and what it calls down | pillar 4m, 30 dot, ring 3.4m, puddle, glowing ripple, shake 0.25, sound splash | size, quiet | sprites: dot; marks: puddle, ripple; sounds: `splash`; also: meshes built in code, decals, the camera rig | 52 |
| **Ripple** `ripple` | A slow step on rain-wet ground or in a puddle | glowing ripple | size | marks: ripple; also: decals | 6 |
| **Drip** `drip` | Water falling from a cave roof | 1 spark, glowing ripple, sound drip | size, quiet | sprites: spark; marks: ripple; sounds: `drip`; also: decals | 7 |
| **Bubbles** `bubbles` | A pool of blood simmering (what the Hierophant's rain leaves) | 10 bubble | colour, size | sprites: bubble | 10 |
| **Healing draught** `heal_water` | Drinking a flask | 18 dot, 8 sparkle, ring 1.6m, light | size | sprites: dot, sparkle; also: meshes built in code, a light | 41 |

### Earth (5)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Stone spikes** `rock_spikes` | A golem's fists driving rock up out of the floor | 1 rock spikes, 6 rock chunks, 8 smoke2, cracks, shake 0.20, sound crumble | size, direction, quiet | sprites: smoke2; marks: cracks; models: rock spikes; sounds: `crumble`; also: debris chunks, decals, the camera rig | 66 |
| **Root spikes** `root_spikes` | The Ascended's roots bursting up under you | 1 root spikes, 6 leaf, 6 smoke2, glowing roots, light, sound roots | size, quiet | sprites: leaf, smoke2; marks: roots; models: root spikes; sounds: `roots`; also: decals, a light | 73 |
| **Tremor** `quake` | A boss crossing into its next phase: the room shakes | 18 smoke2, 8 smoke1, cracks, shake 0.60, shake 0.40, shake 0.30, rumble, sound collapse | size, quiet | sprites: smoke2, smoke1; marks: cracks; sounds: `collapse`; also: decals, the camera rig, a gamepad | 32 |
| **Grit from the roof** `dust_fall` | Grit off the roof after a heavy blow nearby, and as you drop into a floor | 5 smoke1, 4 chip | size | sprites: smoke1, chip | 9 |
| **Crystal shatters** `crystal_burst` | An Amethyst Golem's slam and what it calls down; a Crimsontaken's shard striking | 16 shard, 8 shard chunks, 10 sparkle, light, sound ice_shatter | colour, size, direction, quiet | sprites: shard, sparkle; sounds: `ice_shatter`; also: debris chunks, a light | 57 |

### Wind (5)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Gust** `gust` | Wind across the town, a bat's swoop | 12 spark, 3 smoke1 | size, direction | sprites: spark, smoke1 | 15 |
| **Blast of air** `air_blast` | The Red Hierophant's repelling slam throwing you back | air shock 5.0m, ring 5.0m, 14 smoke2, 22 dot, shake 0.35, sound whoosh | size, quiet | sprites: smoke2, dot; sounds: `whoosh`; also: screen distortion, meshes built in code, the camera rig | 48 |
| **Whirlwind** `cyclone` | The wake of a champion's or a boss's spin | 30 dot (1.2s), 14 smoke2 (1.2s), sound whoosh | size, quiet | sprites: dot, smoke2; sounds: `whoosh` | 88 |
| **Implosion** `implosion` | Air rushing in as the Hierophant's well opens | 30 dot, shell 0.3m, air shock 0.6m, sound gravity | colour, size, quiet | sprites: dot; sounds: `gravity`; also: meshes built in code, screen distortion | 50 |
| **Blade of wind** `wind_blade` | The Gloom Champion's thrown glaive striking | arc 100°, 8 spark | size, direction, height, tilt, reverse | sprites: spark; also: meshes built in code | 14 |

### Dark (8)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Shadow flame** `shadow_flame` | A cultist's hex bolt, or one of the Hierophant's ring, landing | 10 flame, 4 smoke1, ring 1.2m, light, sound curse | size, quiet | sprites: flame, smoke1; sounds: `curse`; also: meshes built in code, a light | 29 |
| **Dark nova** `dark_nova` | The Red Hierophant's ring of hex bolts leaving its hands | shell 3.0m, ring 3.2m, 6 smoke1, light, sound burst | colour, size, quiet | sprites: smoke1; sounds: `burst`; also: meshes built in code, a light | 29 |
| **Void opens** `void_portal` | The Red Hierophant stepping out of the world; its gravity well opening | glowing circle summon, 30 dot (1.6s), shell 1.2m, 5 smoke1, sound gravity | size, quiet | sprites: dot, smoke1; marks: circle summon; sounds: `gravity`; also: decals, meshes built in code | 79 |
| **Life drawn out** `soul_drain` | A Vampiric foe's blow, the reanimated corpse drinking your embers | beam, 8 dot, sound drain | size, direction, target point, quiet | sprites: dot; sounds: `drain`; also: meshes built in code | 18 |
| **Mark of the rite** `curse_mark` | Under a Deathless foe while it lies waiting to rise | glowing circle summon, 6 rune | colour, size | sprites: rune0-7; marks: circle summon; also: decals | 12 |
| **Corruption spreads** `corruption` | An Emerald Golem's slam; the floor of a rooting patch | glowing roots, 12 spore | colour, size | sprites: spore; marks: roots; also: decals | 18 |
| **Blood rain lands** `blood_rain` | One drop of the Hierophant's rain hitting the floor | 4 spark, 14 dot, ring 1.8m, blood | size | sprites: spark, dot; marks: blood; also: meshes built in code, decals | 24 |
| **Shadow tendrils** `tendrils` | The Ascended's grasp coming up out of the floor to hold you (the patch stays a moment and holds whoever steps in) | 3 root spikes, glowing roots, 6 wisp | size | sprites: wisp; marks: roots; models: root spikes; also: decals | 132 |

### Light (5)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Beam from above** `holy_beam` | The Pit Warden's and the Ascended's judgment: a line of light from above | pillar 12m, glowing circle holy, 14 sparkle, ring 2.8m, light, screen flash, sound holy | size, quiet | sprites: sparkle; marks: circle holy; sounds: `holy`; also: meshes built in code, decals, a light, the screen-effect layer | 45 |
| **Healing light** `heal_light` | Resting at an Ember Well; standing where a boss fell | pillar 3m, 14 dot, ring 1.4m, sound heal | size, quiet | sprites: dot; sounds: `heal`; also: meshes built in code | 24 |
| **Blessing** `bless` | The moment you are Blessed (leaving an Ember Well rested) | 14 sparkle, ring 1.6m, glowing circle holy, sound buff | size, quiet | sprites: sparkle; marks: circle holy; sounds: `buff`; also: meshes built in code, decals | 20 |
| **Level up** `level_up` | Gaining a level | pillar 8m, ring 4.0m, ring 6.0m, 40 dot, 16 sparkle, glowing circle holy, light, screen flash, rumble | size, quiet | sprites: dot, sparkle; marks: circle holy; also: meshes built in code, decals, a light, the screen-effect layer, a gamepad | 87 |
| **Radiant burst** `radiant_burst` | The Unwritten's Unmaking letting go | shell 4.0m, ring 4.4m, 20 sparkle, light, screen flash, sound holy | size, quiet | sprites: sparkle; sounds: `holy`; also: meshes built in code, a light, the screen-effect layer | 43 |

### Arcane (9)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Casting circle** `magic_circle` | Under a caster for as long as the spell takes | glowing circle arcane, 5 rune | colour, size | sprites: rune0-7; marks: circle arcane; also: decals | 11 |
| **Runes scatter** `rune_burst` | A Runed elite struck; the Ascended's orbs loosed; the floor of a sundering patch | 8 rune, ring 1.4m | colour, size | sprites: rune0-7; also: meshes built in code | 8 |
| **Arcane bolt strikes** `arcane_hit` | The Hierophant's bolts and the Ascended's orbs landing; where a turning beam burns; each foe as the Unmaking lets go | 12 dot, ring 1.1m, 2 rune, light | colour, size | sprites: dot, rune0-7; also: meshes built in code, a light | 29 |
| **Burst of power** `mana_burst` | The Unwritten's heavy attack | shell 4.4m, ring 4.4m, 48 dot, glowing circle arcane, light, air shock 4.4m, sound burst | colour, size, quiet | sprites: dot; marks: circle arcane; sounds: `burst`; also: meshes built in code, decals, a light, screen distortion | 89 |
| **Summoning** `summon` | A cultist or a boss calling something up | glowing circle summon, pillar 4m, 5 smoke1, 12 dot, light | colour, size | sprites: smoke1, dot; marks: circle summon; also: decals, meshes built in code, a light | 48 |
| **Time stops** `time_stop` | The Unwritten's Unmaking taking hold | air shock 14.0m, ring 14.0m, glowing circle arcane, screen flash, screen barrel, screen chroma, sound time_stop | size, quiet | marks: circle arcane; sounds: `time_stop`; also: screen distortion, meshes built in code, decals, the screen-effect layer | 18 |
| **Time resumes** `time_resume` | The held moment letting go | ring 10.0m, screen barrel, screen glitch, sound time_stop | size, quiet | sounds: `time_stop`; also: meshes built in code, the screen-effect layer | 0 |
| **Tear in the air** `rift` | The Dive opening under you; the air round the Ascended each time it is unbound | bolt, bolt, shell 1.6m, screen glitch, screen chroma, sound teleport | size, quiet | sounds: `teleport`; also: meshes built in code, the screen-effect layer | 48 |
| **Way opens** `portal` | The rootway down waking as you step in | 36 dot (1.6s), pillar 6m, glowing circle arcane, light | colour, size | sprites: dot; marks: circle arcane; also: meshes built in code, decals, a light | 103 |

### Character states (25)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Set alight** `st_burn` | Burn takes hold | 8 flame, 6 spark, light, sound ignite | size, direction, quiet | sprites: flame, spark; sounds: `ignite`; also: a light | 29 |
| **Poisoned** `st_poison` | Poison takes hold | 8 bubble, 3 smoke1, sound poison | size, quiet | sprites: bubble, smoke1; sounds: `poison` | 11 |
| **Opened up** `st_bleed` | Bleed takes hold | 8 dot, 5 dot, sound bleed | size, direction, quiet | sprites: dot; sounds: `bleed` | 13 |
| **Chilled** `st_chill` | A stack of chill lands | 8 flake, 2 smoke1 | size | sprites: flake, smoke1 | 10 |
| **Frozen solid** `st_freeze` | Chill builds into a freeze | shell 1.3m, 16 flake, 6 shard, glowing frost, light, sound ice_form | size, direction, quiet | sprites: flake, shard; marks: frost; sounds: `ice_form`; also: meshes built in code, decals, a light | 51 |
| **Shattered** `st_shatter` | A hard blow on something frozen | 22 shard, 10 shard chunks, 14 flake, ring 2.8m, light, shake 0.30, sound ice_shatter | size, direction, quiet | sprites: shard, flake; sounds: `ice_shatter`; also: debris chunks, meshes built in code, a light, the camera rig | 71 |
| **Shocked** `st_shock` | Shock takes hold, and each time it jolts | bolt, 8 spark, light, sound zap | size, direction, quiet | sprites: spark; sounds: `zap`; also: meshes built in code, a light | 43 |
| **Drenched** `st_wet` | Wet takes hold | 12 dot, glowing ripple, sound splash | size, direction, quiet | sprites: dot; marks: ripple; sounds: `splash`; also: decals | 18 |
| **Stunned** `st_stun` | A stun lands | 6 star, ring 1.2m, sound stun | size, quiet | sprites: star; sounds: `stun`; also: meshes built in code | 6 |
| **Rooted** `st_root` | Roots take hold of the feet | glowing roots, 4 smoke1, 4 leaf, sound roots | size, quiet | sprites: smoke1, leaf; marks: roots; sounds: `roots`; also: decals | 14 |
| **Slowed** `st_slow` | A slow lands | 8 dot, sound debuff | colour, size, quiet | sprites: dot; sounds: `debuff` | 8 |
| **Quickened** `st_haste` | Haste takes hold | 10 spark, ring 1.4m, sound buff | size, quiet | sprites: spark; sounds: `buff`; also: meshes built in code | 10 |
| **Sundered** `st_weak` | Armour is broken: more damage taken | 8 shard, ring 1.3m, sound debuff | size, direction, quiet | sprites: shard; sounds: `debuff`; also: meshes built in code | 8 |
| **Cursed** `st_curse` | A curse takes hold | 6 wisp, 4 rune, glowing circle summon, sound curse | size, quiet | sprites: wisp, rune0-7; marks: circle summon; sounds: `curse`; also: decals | 16 |
| **Terror** `st_fear` | Something turns and runs | text, 6 dot, sound fear | size, quiet | sprites: dot; sounds: `fear`; also: floating text | 6 |
| **Silenced** `st_silence` | A caster loses its voice | ring 1.2m, 3 rune, sound debuff | size, quiet | sprites: rune0-7; sounds: `debuff`; also: meshes built in code | 3 |
| **Warded** `st_shield` | A shield goes up | shell 1.2m, 8 sparkle, sound shield_up | colour, size, quiet | sprites: sparkle; sounds: `shield_up`; also: meshes built in code | 16 |
| **Emboldened** `st_might` | A damage boon takes hold | 12 dot, ring 1.5m, sound buff | size, quiet | sprites: dot; sounds: `buff`; also: meshes built in code | 12 |
| **Fury** `st_fury` | An attack-speed boon takes hold | 10 spark, ring 1.5m, sound buff | size, quiet | sprites: spark; sounds: `buff`; also: meshes built in code | 10 |
| **Mending** `st_regen` | Mending while it lasts (after a flask); the floor of healing ground | 8 dot, 4 sparkle | size | sprites: dot, sparkle | 12 |
| **Enraged** `st_enrage` | Something goes berserk | shell 1.8m, 14 dot, ring 2.4m, sound roar | size, quiet | sprites: dot; sounds: `roar`; also: meshes built in code | 22 |
| **Cleansed** `st_cleanse` | Afflictions washed off (a flask does this, and so does resting at a well) | shell 1.5m, 12 sparkle, ring 1.8m, sound cleanse | size, quiet | sprites: sparkle; sounds: `cleanse`; also: meshes built in code | 20 |
| **Shrugged off** `st_resist` | A status that cannot take hold (bosses and control effects) | ring 1.0m, text | size | also: meshes built in code, floating text | 0 |
| **Untouchable** `st_invuln` | A blow passes through someone who cannot be hurt right now | ring 0.9m, 5 dot | size | sprites: dot; also: meshes built in code | 5 |
| **Held in time** `st_timestop` | Something stopped mid-motion | shell 1.4m, 4 rune | size | sprites: rune0-7; also: meshes built in code | 12 |

### Movement (10)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Footfall** `step_dust` | Every running step, in the colour of the ground underfoot | 2 smoke2 | colour, size | sprites: smoke2 | 2 |
| **Footprint** `footprint` | Left behind in the earth of Lastlight and on the floor of the Root; fades with time | print | colour, size, direction | marks: print; also: decals | 6 |
| **Kicked-up dust** `sprint_dust` | Anything running fast, and your own feet while Quickened | 3 smoke2 | size | sprites: smoke2 | 3 |
| **Dodge** `dodge` | The start of every roll | 6 smoke2, 6 spark, screen lines, screen radial | size, direction, quiet | sprites: smoke2, spark; also: the screen-effect layer | 12 |
| **Perfect dodge** `dodge_perfect` | Rolling through a blow at the last instant | ring 2.4m, 10 sparkle, slow motion, screen chroma, screen radial, screen flash, sound perfect | size, quiet | sprites: sparkle; sounds: `perfect`; also: meshes built in code, the game clock, the screen-effect layer | 10 |
| **Landing** `land` | Feet planting as a roll ends | 8 smoke2, sound land | size, quiet | sprites: smoke2; sounds: `land` | 8 |
| **Hard landing** `land_heavy` | The fall into a floor | air shock 4.5m, ring 5.0m, 18 smoke2, 8 rock chunks, cracks, shake 0.70, rumble, sound slam | size, direction, quiet | sprites: smoke2; marks: cracks; sounds: `slam`; also: screen distortion, meshes built in code, debris chunks, decals, the camera rig, a gamepad | 52 |
| **Lunge** `dash_burst` | An enemy's dash taking off | 6 smoke2, 8 spark | colour, size, direction | sprites: smoke2, spark | 14 |
| **Blink away** `blink_out` | The Nightfox vanishing into Gloamstep | 20 dot, shell 0.2m, light, sound teleport | colour, size, quiet | sprites: dot; sounds: `teleport`; also: meshes built in code, a light | 43 |
| **Blink in** `blink_in` | Where the Red Hierophant steps back into the world | shell 1.6m, ring 2.2m, 16 dot, light, sound teleport | colour, size, quiet | sprites: dot; sounds: `teleport`; also: meshes built in code, a light | 39 |

### Transformation (8)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Takes shape** `spawn_in` | Something summoned or newly risen pulling itself together | 26 dot, glowing circle summon, pillar 4m, ring 1.8m, sound spawn | colour, size, quiet | sprites: dot; marks: circle summon; sounds: `spawn`; also: decals, meshes built in code | 42 |
| **An elite wakes** `elite_spawn` | An elite foe noticing you | ring 2.4m, 14 dot, light | colour, size | sprites: dot; also: meshes built in code, a light | 29 |
| **Phase change** `enrage` | A boss crossing a health threshold | air shock 9.0m, ring 9.0m, ring 6.0m, 60 dot, shell 5.0m, light, screen chroma, screen barrel, shake 0.60, rumble | colour, size, quiet | sprites: dot; also: screen distortion, meshes built in code, a light, the screen-effect layer, the camera rig, a gamepad | 95 |
| **Rises again** `revive` | Kindled Heart catching you at the edge of death | pillar 7m, shell 2.6m, 30 dot, ring 5.0m, glowing circle holy, light, sound revive | colour, size, quiet | sprites: dot; marks: circle holy; sounds: `revive`; also: meshes built in code, decals, a light | 69 |
| **Comes apart** `dissolve` | The moment a body's surface starts to burn away | 18 dot, 10 ash | colour, size | sprites: dot, ash | 28 |
| **Tamed** `tamed` | A beast accepting you | 16 dot, 10 sparkle, ring 2.4m | size | sprites: dot, sparkle; also: meshes built in code | 26 |
| **The Emberbrand wakes** `weapon_awaken` | Drawing the sword from where it lay | pillar 9m, ring 6.0m, ring 9.0m, 50 dot, 30 spark, scorch, light, screen flash, screen chroma, shake 0.50, rumble | size, direction, quiet | sprites: dot, spark; marks: scorch; also: meshes built in code, decals, a light, the screen-effect layer, the camera rig, a gamepad | 111 |
| **Armour reforged** `gear_reforge` | A tempered piece made into its next form at the Armourer's forge | pillar 5m, ring 3.0m, 28 spark, 16 sparkle, light, shake 0.25, rumble | colour, size, direction, quiet | sprites: spark, sparkle; also: meshes built in code, a light, the camera rig, a gamepad | 69 |

### Destruction (9)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Armour failing** `gear_crack` | A hero's armour piece falling under a third of its durability: from here on it hangs loose | 10 spark, 5 chip, sound hit_metal | colour, size, direction, quiet | sprites: spark, chip; sounds: `hit_metal` | 15 |
| **Armour breaks** `gear_break` | A hero's armour piece worn down to nothing: the piece itself comes off the body and flies, and this bursts round it | 1 glow, 22 spark, 12 shard, ring 2.2m, light, shake 0.30, rumble, sound shield_break, sound hit_metal | colour, size, direction, quiet | sprites: glow, spark, shard; sounds: `shield_break`, `hit_metal`; also: meshes built in code, a light, the camera rig, a gamepad | 50 |
| **Wood splinters** `break_wood` | A crate smashed; an ember keg's staves as it goes up | 14 splinter chunks, 10 splinter, 8 smoke2, sound wood_break | size, direction, quiet | sprites: splinter, smoke2; sounds: `wood_break`; also: debris chunks | 46 |
| **Urn shatters** `break_pot` | A burial urn smashed | 14 shard chunks, 8 chip, 6 smoke1, 2 wisp, sound pot_break | size, direction, quiet | sprites: chip, smoke1, wisp; sounds: `pot_break`; also: debris chunks | 44 |
| **Fungus bursts** `break_mushroom` | A glowing mushroom cluster cut down; a spore pod's or an Emerald Golem's glob bursting where it lands | 26 spore, 8 leaf, light, sound puff | colour, size, quiet | sprites: spore, leaf; sounds: `puff`; also: a light | 49 |
| **Bones scatter** `break_bones` | A pile of bones kicked apart | 10 bone chunks, 4 smoke1, sound bone_rattle | size, direction, quiet | sprites: smoke1; sounds: `bone_rattle`; also: debris chunks | 24 |
| **Stone breaks** `break_rubble` | Rubble and stalagmites giving way (they take a few blows, or one explosion) | 12 rock chunks, 10 smoke2, 6 spark, sound crumble | size, direction, quiet | sprites: smoke2, spark; sounds: `crumble`; also: debris chunks | 40 |
| **Fuse burning** `keg_fuse` | An ember keg that has been struck: a moment to get clear; a Volatile foe's body before it goes off | 14 spark (0.8s), 3 smoke1, light, sound fuse | size, quiet | sprites: spark, smoke1; sounds: `fuse`; also: a light | 46 |
| **Chest opens** `chest_open` | A chest giving up what it holds | pillar 4m, 16 sparkle, 18 dot, light | colour, size | sprites: sparkle, dot; also: meshes built in code, a light | 59 |

### World and weather (21)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Distant lightning** `thunder_far` | A storm over Lastlight: the sky flickers, the thunder follows | screen flash, screen flash, sound thunder | quiet | sounds: `thunder`; also: the screen-effect layer | 0 |
| **Raindrop lands** `rain_splash` | Rain hitting the ground near you; running steps on wet ground | glowing ripple, 2 dot | size | sprites: dot; marks: ripple; also: decals | 8 |
| **Crater** `crater` | Where each of the Pit Warden's meteors comes down | cracks, scorch, 10 rock chunks, 14 smoke2 | size, direction | sprites: smoke2; marks: cracks, scorch; also: decals, debris chunks | 46 |
| **Leaves shaken loose** `leaf_rustle` | Brushing past the trees of Lastlight | 6 leaf | size | sprites: leaf | 6 |
| **Ember Well stirs** `well_pulse` | Embers banked at a well | 30 dot (1.0s), ring 3.0m, 16 dot, light | size | sprites: dot; also: meshes built in code, a light | 91 |
| **Flame flares** `torch_flare` | Every brazier near a heavy blow | 8 flame, 8 spark, light | size, direction | sprites: flame, spark; also: a light | 31 |
| **Breath in the cold** `breath` | Your breath when it snows | 2 smoke1 | size, direction | sprites: smoke1 | 2 |
| **Air: dust motes** `amb_dust` | The mines and the catacombs | 46 dot (6.0s) | size | sprites: dot | 92 |
| **Air: mineral glints** `amb_glints` | The mines: veins catching the lantern | 10 sparkle (6.0s) | size | sprites: sparkle | 20 |
| **Air: drifting spores** `amb_spores` | The Root; and inside every spore cloud | 40 spore (6.0s) | size | sprites: spore | 80 |
| **Air: glowing motes** `amb_fireflies` | The Root, and Lastlight on a clear night | 14 glow (6.0s) | size | sprites: glow | 28 |
| **Air: rising embers** `amb_embers` | Over every Ember Well and across the town square | 26 dot (6.0s) | size | sprites: dot | 52 |
| **Weather: ashfall** `amb_ash` | Ashfall over Lastlight | 70 ash (6.0s) | size | sprites: ash | 140 |
| **Weather: snow** `amb_snow` | Snow over Lastlight | 110 flake (6.0s) | size | sprites: flake | 220 |
| **Weather: rain** `amb_rain` | Lastlight under rain or a storm | 260 drop (6.0s) | size | sprites: drop | 520 |
| **Weather: ground fog** `amb_fog` | The catacombs, and Lastlight on a foggy night | 16 smoke1 (6.0s) | size | sprites: smoke1 | 32 |
| **Air: lost wisps** `amb_wisps` | The catacombs: something pale at the edge of the light | 3 wisp (6.0s) | size | sprites: wisp | 6 |
| **Air: falling leaves** `amb_leaves` | Under the trees of Lastlight | 6 leaf (6.0s) | size | sprites: leaf | 12 |
| **Air: moths** `amb_moths` | Round the lamps of Lastlight | 5 dot (6.0s) | size | sprites: dot | 10 |
| **Air: chimney smoke** `amb_chimney` | The houses of Lastlight | 8 smoke1 (6.0s) | size | sprites: smoke1 | 16 |
| **Air: breath of the pit** `amb_updraft` | Ash and sparks lifting out of every hole in the floor | 14 dot (6.0s) | colour, size | sprites: dot | 28 |

### Supernatural (7)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Apparition** `apparition` | A called ghost showing itself; what comes out of a haunted urn; phantoms seen through spore-sickness | shell 1.4m, 8 wisp, sound whisper | size, quiet | sprites: wisp; sounds: `whisper`; also: meshes built in code | 16 |
| **Something enters the body** `possess` | The body you left behind standing up as you come near | 30 dot, 8 wisp, light, ring 2.4m, sound whisper | size, quiet | sprites: dot, wisp; sounds: `whisper`; also: a light, meshes built in code | 53 |
| **Bones knit** `necro_rise` | A Deathless foe pulling itself back together; a bone pile standing up | 24 dot, glowing circle summon, pillar 3m, sound bone_rattle | size, quiet | sprites: dot; marks: circle summon; sounds: `bone_rattle`; also: decals, meshes built in code | 40 |
| **Spirit flame** `spirit_flame` | The cold flame over a memorial leaping as you read it | 10 flame, 3 wisp | size | sprites: flame, wisp | 13 |
| **Dread** `dread` | A Chaos Lord noticing you | screen warp, screen desat, screen barrel, sound heartbeat, sound whisper | quiet | sounds: `heartbeat`, `whisper`; also: the screen-effect layer | 0 |
| **Something moves it** `poltergeist` | In the catacombs, now and then, an urn or a crate you are not looking at shifts | 3 smoke1, 2 wisp, sound bone_rattle | size, quiet | sprites: smoke1, wisp; sounds: `bone_rattle` | 5 |
| **Spore-sickness** `delirium` | Too long in spore clouds: the air swims, and things appear that are not there | screen warp, screen chroma, 8 spore | size, quiet | sprites: spore; also: the screen-effect layer | 8 |

### Camera and screen (14)

These are the screen and camera effects on their own, so that each can be seen in the Lab. In play they are parts of other effects; the trigger says which.

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Hurt** `cam_hurt` | The red rim on the side a blow came from | screen hurt | screen side, quiet | also: the screen-effect layer | 0 |
| **Colour fringe** `cam_chroma` | Crits, explosions, phase changes | screen chroma | quiet | also: the screen-effect layer | 0 |
| **Zoom blur** `cam_radial` | Dodges, a boss falling | screen radial | quiet | also: the screen-effect layer | 0 |
| **Lens bulge** `cam_barrel` | Explosions close by, a boss enraging, time stopping and starting | screen barrel | quiet | also: the screen-effect layer | 0 |
| **Wavering** `cam_warp` | Spore-sickness, dread | screen warp | quiet | also: the screen-effect layer | 0 |
| **Tearing** `cam_glitch` | Your death, rifts, time starting again | screen glitch | quiet | also: the screen-effect layer | 0 |
| **Colour drains** `cam_desat` | Low health, death, stopped time | screen desat | quiet | also: the screen-effect layer | 0 |
| **Speed lines** `cam_lines` | Dodging, haste | screen lines | quiet | also: the screen-effect layer | 0 |
| **Soft focus** `cam_blur` | Behind menus | screen blur | quiet | also: the screen-effect layer | 0 |
| **Flash** `cam_flash` | Lightning, level-ups (a gentle lift of brightness when flashing is reduced) | screen flash | quiet | also: the screen-effect layer | 0 |
| **Shake** `cam_shake` | Anything heavy | shake 0.60 | quiet | also: the camera rig | 0 |
| **Hit-stop** `cam_hitstop` | The instant one of your blows connects (longer for a heavy one) | hit-stop | quiet | also: the game clock | 0 |
| **Slow motion** `cam_slowmo` | Perfect dodges, a heavy blow or a crit that kills, a boss falling, your own death | slow motion | quiet | also: the game clock | 0 |
| **Death** `cam_death` | The moment the hero falls | screen glitch, screen chroma, screen desat, screen barrel, rumble | quiet | also: the screen-effect layer, a gamepad | 0 |

### Rewards (7)

| Effect | Plays when | Made of | Takes | Needs | Cost |
|---|---|---|---|---|---|
| **Armour mended** `gear_mend` | A piece made whole at the Armourer's forge in Lastlight, or patched at an Ember Well | 12 spark, 10 dot, ring 1.2m, light | colour, size, direction | sprites: spark, dot; also: meshes built in code, a light | 37 |
| **Ember taken** `pickup_ember` | Picking embers up | 5 dot | size | sprites: dot | 5 |
| **Item taken** `pickup_item` | Picking up a flask | 10 sparkle, ring 1.2m | colour, size | sprites: sparkle; also: meshes built in code | 10 |
| **Something worth having** `loot_beam` | A pillar of light over a dropped flask | pillar 7m, 6 sparkle | colour, size | sprites: sparkle; also: meshes built in code | 16 |
| **Experience** `xp_motes` | What a kill gives you | 6 dot | size | sprites: dot | 6 |
| **A star is lit** `star_bought` | A star kindled at the Orrery (it rises as you step back from it) | 24 sparkle, ring 3.0m, 20 dot, light | size | sprites: sparkle, dot; also: meshes built in code, a light | 59 |
| **Triumph** `triumph` | An elite, a champion or a lord brought down | ring 2.6m, 14 sparkle, 5 rune, sound triumph | size, quiet | sprites: sparkle, rune0-7; sounds: `triumph`; also: meshes built in code | 19 |

## Taking it elsewhere

The list this pass worked from ends by saying that a library is only useful if each effect is defined by its components, parameters, triggers, dependencies, performance cost and supported engines. `tools/effects_library.json` is that, written by the game from the same tables it plays from:

```
{
 "id": "fire_explosion",
 "group": "fire",
 "name": "Explosion",
 "trigger": "an ember keg going up, a meteor landing, a spore cloud catching fire",
 "components_in_words": "12 smoke2, 8 smoke2, 30 spark, 9 smoke1, air shock 5.0m, ring 4.6m, 8 rock chunks, scorch, light, screen flash, screen chroma, screen barrel, shake 0.70, rumble, sound explosion",
 "parameters": {
  "dir": "the way it faces or flies",
  "quiet": "leaves out its sound, shake, hit-stop, slow motion, screen effects and rumble",
  "scale": "sizes everything it puts in the world"
 },
 "dependencies": {
  "effects": [],
  "marks": [
   "d_scorch"
  ],
  "models": [],
  "sounds": [
   "explosion"
  ],
  "sprites": [
   "p_smoke2",
   "p_spark",
   "p_smoke1"
  ],
  "systems": [
   "screen distortion",
   "meshes built in code",
   "debris chunks",
   "decals",
   "a light",
   "the screen-effect layer",
   "the camera rig",
   "a gamepad"
  ]
 },
 "cost": 108,
 "renderers": {
  "compatibility": "without its ground mark (that renderer has no decals); not run",
  "forward_plus": "all of it (the renderer the game runs on)",
  "mobile": "all of it on paper; not run"
 },
 "engine": "Godot 4.7 (Forward+)",
 "components": "[ 15 parts, each with its type and numbers ]"
}
```

**Supported engines, plainly:** this library is built for, and has only ever run in, **Godot 4.7**. It has not been built or tested in Unity, Unreal or anything else. What it does give another engine is a complete description: every effect is made of the twenty part types below and nothing else, so porting the twenty ports the lot. The right-hand column is a map of where to start, not something that was tried.

| Part | What it is | Here (Godot 4.7) | The usual counterpart elsewhere (untested) |
|---|---|---|---|
| `puff` (279) | a burst (or, with a duration, a stream) of billboard sprites | CPUParticles3D, one draw call each | Shuriken / VFX Graph; Niagara sprite emitter |
| `flash` (64) | a point light that flares and dies | OmniLight3D on a tween | Point Light with an animated intensity |
| `ring` (70) | a flat ring that widens on the ground | a quad with a ring shader | the same: a quad and a ring shader |
| `shock` (11) | a sphere that bends the picture behind it as it grows | sphere mesh reading the screen texture | a distortion (refraction) pass or material |
| `shell` (23) | a hollow sphere of light, optionally with moving cells | sphere mesh with a fresnel shader | sphere and fresnel shader |
| `pillar` (16) | a column of light | cylinder mesh, additive, scrolling noise | cylinder and additive shader |
| `mark` (53) | a picture left on the floor that fades | Decal (Forward+ and Mobile only) | URP/HDRP Decal Projector; Unreal Decal Actor |
| `debris` (16) | chunks thrown on arcs that come to rest | one MultiMesh moved in code | pooled rigid bodies or a mesh particle emitter |
| `spikes` (5) | a model that bursts out of the floor and sinks back | a Meshy prop on a tween | a prefab on a timeline |
| `bolt` (9) | a jagged ribbon between two points, with forks | ImmediateMesh rebuilt each frame | Line Renderer / a ribbon emitter with noise |
| `beam` (1) | a straight ribbon between two points | quad strip with a scrolling shader | Line Renderer / beam emitter |
| `slash` (6) | the crescent a blade cuts | arc mesh with a sweep shader | the same: an arc mesh and a sweep shader |
| `text` (2) | a word in the world | Label3D | world-space text |
| `shake` (27) | camera shake, falling off with distance from the player | the camera rig's trauma value | Cinemachine Impulse; Camera Shake |
| `stop` (1) | a few hundredths of a second of frozen time | Engine.time_scale | Time.timeScale; Global Time Dilation |
| `slow` (3) | slow motion that eases back | Engine.time_scale on a tween | the same |
| `post` (51) | a pulse of one screen effect (fringe, blur, bulge, warp, tear, drain, lines, flash, hurt rim) | one full-screen canvas shader | a custom post-process pass or volume override |
| `sound` (107) | a sound played from where the effect is | AudioStreamPlayer3D from a pool | an audio source at the point |
| `rumble` (16) | controller vibration | Input.start_joy_vibration | the engine's gamepad rumble call |
| `after` (0) | another effect of the library, after a delay | FxLib.play again | the same idea |

The number after each part is how many times the library uses it.

### Limits kept on purpose

- Far from the camera an effect plays only its sound.
- At most 260 particle emitters and 56 ground marks are alive at once; the oldest mark goes first. Particle counts follow the quality setting.
- Shake, rumble and screen effects fade with distance from the player, and every one of them has a switch.
- Lightning is two soft flashes, softer still with flashes switched off. Nothing strobes.
- Nothing is pooled: effects are small nodes made and freed. On the software renderer used for testing that was not what cost time; it has not been measured on a real GPU.
