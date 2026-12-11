# Design notes (spoilers, numbers, where to change them)

## The loop

Lastlight → the road south → fall → six floors → Ember Wells bank what you carry → return, spend at the Orrery,
go down again → die → Memorial → rise at level one into the same world.

In Chaos mode the being you rise as (or switch Chaos on as, or continue, when it is not of the party already led)
leads the party, and its partner is the Nightfox (the Knight beside a Nightfox lead). A swap (Tab) changes who you
play, not who leads: every place keeps the same two, and so does switching Chaos off and on again. A partner that
ends stays ended until the expedition ends, in one of four ways: both have ended; Normal is switched on at the
Ordeal Board; a Rise from the beings screen; a Continue of a life outside the party. Until then the other fights
on alone. A partner that wakes new takes the lead's Chaos and Luck, and
leaves what the next life was promised for the next life. (`Main._partner_of`, `Main._spawn_companion`)

A menu stops the world under it: every menu but the labs' panels pauses the game, and the place (a floor, a Dive
depth, the town) stops with everything in it, its foes, shots, statuses, hazards, heroes, camera and clocks (a
visit's game time too). The menus, the music and the ambience go on, the sound muffled and the picture blurred. The
death screen waits for a fall to end (out of sight, 1.5 s after it began), so the body never hangs in mid-fall behind
it. (`Level._init`, `Main.on_hero_death`)

## Hidden rules

* **Every death makes every later life slightly harder to kill.** +0.25% damage resistance per death, added to the
  being's resist, capped only by the overall 80% resist cap. It is never shown anywhere in the game.
  (`Save.end_life`, `Hero.recompute`)
* **Ashen Mercy, beside it and shown.** Each death in a row on one floor (a fall too) gives every later life +5%
  damage resistance and +1 flask, up to three deaths (+15%, +3), until a hero enters a deeper floor (on the Root
  Throne, until its cycle is finished); a death on another floor starts the row again there. It does not count in
  the Dive, and the resist stays under the 80% cap. The rise screen says it: "The ash remembers: +10% resist, +2
  flasks until you pass Gloomvein Mines." The numbers are `Tune.MERCY`. (`Save.note_mercy`, `Save.pass_floor`,
  `Save.mercy_steps`, `Hero.recompute`, `Main.mercy_line`, `Main._finish_cycle`)
* **Emberbrand rediscovery.** While it is lost, it waits on the floor where it was lost; any other floor you enter
  rolls 35% + 7% per point of Luck to hold it, and it is guaranteed after two dry floors. The numbers are
  `Tune.SWORD`. (`Dungeon.sword_here`, `Dungeon._world_memory`)
* **The Pit Warden waits for the Emberbrand.** When he is made for a hero who does not hold it (with his floor, the
  life about to enter decides), he has ×0.75 health and his one phase change comes at 35% of his health instead of
  50%; his bar says "The Warden underestimates you." If a hero has drawn the sword by the time he wakes, he wakes at
  his full strength. (`Enemy.setup`, `Enemy.wake`, `Tune.SWORD`)
* **Chaos Lords grow, and are governed.** A lord that kills again keeps those embers too. Its health multiplier is
  ×2.2, rising to ×3.4 at 1,000 embers held, and its damage ×1.3 rising to ×1.5, on top of what its floor's level
  gives the foe. A lord born of an elite comes back with the elite's affix and its name, and keeps what the affix
  does, but not the elite's extra strength: its health, damage, size, experience and embers are the lord's own.
  In the life where it kills, the foe is crowned where it stands with ×1.5 health (×1.25 for an elite, which already
  has the elite's ×2.2); its full strength as a lord comes when its floor is built again. There are at most 2 lords a
  floor: on a floor that holds them, a death to any other foe gives the life's embers and one kill to the strongest
  lord there (most embers, then most kills) instead of crowning a new one, and a save from before this rule keeps the
  strongest two of a floor, the strongest taking the others' embers and kills. Bosses and champions are never
  crowned: what they take goes to their hoard, which they drop when they fall (a champion's hoard is its floor's,
  and waits for it from one cycle to the next). A life that carried no embers leaves no lord. Each lord stands in a
  room of its own while there are rooms enough; the map marks a lord's room with a red dot, found or not, and
  entering a floor names its lords in one line ("... and ... wait in Gloomvein Mines."). The numbers
  are `Tune.LORD`. (`Save.crown_or_feed`, `Save.govern_lords`, `Dungeon.lord_fate`, `Enemy.setup`, `Enemy.crown`)
* **A fall leaves a pit, and your body rises over it.** "What was <name>" holds the embers you carried, to be fought
  for: its health ×(1 + embers/200 + 0.12 × (level − 1)) and its damage ×(1 + embers/500), on top of what its floor's
  level gives the foe; when it rises, never more than a Chaos Lord fed to its cap (×3.4 health, ×1.5 damage,
  `Tune.LORD`). The cap holds only as it rises: it drinks the embers of a hero within 7.5 m, and each ember drunk
  gives it +0.5 health and +0.02 damage on the spot, with no cap, so a hero carrying many embers who lingers by it
  makes it stronger than a fed lord until the floor is built again. It keeps what it drinks and what it takes from
  a life it kills, and gives them all back when it falls. Without the cap the body of a level-20 life that fell
  with 2,218 embers rose on the Fall at ×14.4 health and ×5.4 damage and killed the next four lives (a level-1
  Nightfox has 100 health) in a blow or two each; capped (374 health, 19.5 damage on the Fall) a level-1 hero of
  each being, from 60% health with one flask, beat it and lived in 24 of 24 duels (8 of 24 uncapped).
  (`Dungeon.hero_fell`, `Dungeon._world_memory`, `Enemy.setup`, `Enemy._affix_tick`)

## Numbers

| Thing | Rule | Where |
|---|---|---|
| Hero level | health at level 1: Knight 130, Nightfox 100, Unwritten 105; base damage at level 1: Knight 18.7, Nightfox 13.75, Unwritten 15.4; +9 health, +7% damage per level; XP to next = 55 × level^1.45 | `G.BEINGS`, `Hero.gd` |
| Emberbrand | ×1.35 damage, burn on hit, lost on death | `Tune.SWORD`, read by `Hero.recompute` |
| Enemy scaling | health ×(1 + 0.25 per floor level), damage ×(1 + 0.13 per floor level) | `Tune.FOE_SCALE`, read by `Enemy.setup` |
| Champions | grow by their floor level as every foe does; the Crimson Ascendant then has health ×0.8 and damage ×0.85 (his burns too), so 700 health and 26 damage on the Crimson Ossuary (level 4); the Gloom Champion has its own numbers | `Tune.CHAMPION`, read by `Enemy.setup` |
| Floor levels | 1, 2, 4, 6, 8, 10, +4 per completed cycle | `G.FLOORS`, `Dungeon.setup_floor` |
| Heat (0–4) | enemy health +50% each, ember gain +10% each | `Tune.FOE_SCALE` (read by `Enemy.setup`), `Hero.recompute` |
| Chaos mode | two beings, 2 melee attackers at once, rooms' budgets ×1.3, neighbours wake too, embers +25% | `Tune.ENCOUNTER`, `Dungeon`, `Main` |
| Elites | 5% + 3% per floor + 4% per Chaos point; health ×2.2, damage ×1.25, one affix | `Dungeon._spawn_all` |
| Affixes | ten: Burning, Rimebound, Charged, Spore-ridden, Runed, Vampiric, Volatile, Deathless, Warded, Quickened (what each does is under Effects below and in `docs/EFFECTS.md`) | `Enemy.AFFIXES` |
| Chaos / Luck | spending in one life: Chaos = spent / 900, Luck = spent / 1300, both capped at 3, applied to the next life; what is spent at the Armourer's forge is upkeep and does not count (it counts toward the town tiers) | `Save.spend` |
| Chaos effect | enemy damage +8% per point, rooms' budgets +10% per point, more elites, ember gain +12% per point | `Tune.FOE_SCALE` (read by `Enemy.setup`), `Tune.ENCOUNTER`, `Dungeon` |
| Luck effect | +2% crit per point, better chests, more flasks, faster sword rediscovery | `Hero.recompute`, `Dungeon` |
| Town tiers | 400 / 1,600 / 5,000 embers spent in total | `Save.spend`, `Hub` |
| Stars | cost = 30 × tier^1.5 (notables ×1.8, keystones ×4, bridges ×1.25) | `Stars._cost` |
| Star gates | tier 3+: 1 triumph · tier 5+: 3 triumphs and 15 min lived · tier 7+: 6 and 45 min · bridges: 8 stars on each side | `Stars.gate_for` |
| Triumphs | elite 1, champion 2, Chaos Lord 2, boss 3, emptying the Root Throne 5 | `Dungeon.on_enemy_death` |
| Other beings' stars | count at half strength; keystones only for their own being | `Stars.bonuses` |
| Health on kill | a lifesteal star gives 2.0 health a kill on tier 1, × (1 + 0.22 × (tier − 1)) deeper (about 5 on tier 8); a notable or a crossing that holds it gives more | `Stars.MINOR_VALUE`, `Hero.on_kill` |
| Dive | no life lost; all embers if you leave on foot, 50% if you fall (75% at town tier 2) | `Main.end_dive` |
| Attack tokens | Normal: one melee enemy commits at a time, the rest circle | `Level.take_token` |
| Camera | 4.0 m behind, pivot 1.5 m up, 0.42 m over the right shoulder, 56° field of view; looks up to 36° up and 60° down; stands back up to 32% further in a fight (more for tall foes) | constants in `CameraRig.gd` |
| Lock-on | foes within 22 m with a clear line; straight ahead beats near; lost after 2 s out of sight or beyond 25 m | `CameraRig.find_lock`, `_track_lock` |
| Aim assist | not locked: a swing turns to the foe nearest the point 1.5 m along its aim, within 4.2 m | `Hero._try_attack` |
| Spacing | between attacks a foe is eased out of the hero's own footprint (attacks themselves are not touched) | `Enemy.move_body` |
| Pits | walking in, or ending a dodge on one, is a fall, at once even while frozen, stunned or frightened (a dodge covers about 3.8 m, the Nightfox's 4.8 m; a pit is 4 m or 8 m across); the forward step of an attack and the Nightfox's pounce stop about a metre short of the edge | `Hero._physics_process`, `Hero._pit_check`, `Hero._hold_at_edge` |

## Effects: the rules and their numbers

`docs/EFFECTS.md` has the whole list. These are the numbers behind it.

| Thing | Rule | Where |
|---|---|---|
| Burning | 22% of the attacker's base damage a second for 3 s; water puts it out | `Status.inflict`, `Actor.add_status` |
| Poisoned | 18% a second for 4 s; healing is worth 60% while it lasts | the same |
| Bleeding | 9% a second per stack for 4 s, up to five stacks, half again as much while moving | `Actor.tick_status` |
| Shocked | 12% for 3.2 s, landing as a jolt every second; ×1.4 on the drenched, and it leaps to others | `Actor._jolt` |
| Chilled, Frozen | each chill slows; the third freezes for 2.2 s (at once if drenched); a real blow on the frozen does ×1.5 and ends it | `Actor.add_status`, `Actor.take_damage` |
| Marks | Sundered +25% damage taken; Fractured +10%; Blessed −20%; Enraged ×1.3 dealt and +15% taken; Withered ×0.85 dealt; a ward soaks damage first | `Actor.take_damage`, `Actor.dmg_out_mult`, `Enemy.dmg_out_mult` |
| Every mark works on everyone | a hero's blow that would make a foe bleed, on a foe that cannot bleed (bone, stone, metal, chitin, goo), leaves it Fractured for 4 s instead; the Unwritten's burst, which poisons, leaves a foe that cannot be poisoned Withered for 4 s; a ghost shrugs off both | `Hero._wound`, `Hero._strike`, `Tune.MARKS` |
| A blow on a hero, in order | the hero's resist, the Bulwark and Nine Lives; then Sundered, Enraged, Blessed and the shatter of ice; then the ward; then the armour takes its share of what got past the ward (a blow the ward takes whole wears no piece); only then the safety nets: a blow that never kills you (a spore cloud going up, or a keg your own fire lit by itself) leaves you at 1 health at most, and the Kindled Heart leaves you at 1, once per life (spent, it stays spent on every floor of that life) | `Actor.take_damage`, `Hero.soak_after_ward`, `Hero.cheat_death` |
| Control | stun, freeze, root, fear and time-stop last ×0.6 on heroes and on anything that never flinches, ×0.45 on champions and Chaos Lords, ×0.3 on bosses; afterwards the body cannot be controlled again for 4 s (heroes 6 s, bosses 8 s) | `cc_scale`, `cc_rest` |
| Guard | three heavy blows or crits within 6 s of each other (five on a boss) on something that never flinches: staggered 1.2 s (boss 0.7 s) and Sundered 5 s; then the guard rests 5 s (boss 8 s) | `Enemy.on_damaged` |
| Ember Art | fills to 100: +3.5 a light blow, +7 a heavy one, +4 more for a crit, +14 for a perfect dodge. Cinderstorm 4.5 s, Gloamstep 6 s, Unmaking 3.2 s | `Hero.charge_art`, `Hero.ARTS` |
| Perfect dodge | a roll is untouchable for 0.42 s, the Nightfox's for 0.48 s (`Tune.MARKS`); a blow passing through a roll: +15 stamina, Emboldened for 2.5 s, +14 art; at most once every 1.2 s | `Hero._try_dodge`, `Hero.on_evade` |
| Flask | 45% of health at once, washes off every affliction, then Mending: 1.2% of health a second for 5 s | `Hero._drink` |
| Ember Well | resting: full health and flasks, afflictions gone, Blessed for 45 s and a ward worth a quarter of your health; and, except in the Dive, the worst piece of armour patched as the well's Patch does, the partner's too in Chaos, each named in the toast (the Patch button stays, for the next piece; the Rest button promises a patch only when a piece is worn) | `Hero.rest`, `Hero.refill`, `Screens.well` |
| Where a boss falls | healing ground, 3.2 m in radius, for 8 s: 7% of your health a second (at least 14) | `Enemy.on_death` |
| Spore-sickness | builds while you stand in a spore cloud, fades out of it; past a little over half the air swims and phantoms appear until it has fallen back under a third | `Hero._feel`, `Zone` |
| Chaos Lord waking | Terrified for 2.5 s (1.5 s on a hero) if you are within 9 m | `Enemy.wake` |
| Deathless | falls for 2.8 s, rises at 45% health; fire reaching it on the floor ends it | `Enemy.cheat_death`, `Enemy.scorched` |
| Warded, Vampiric, Runed | a ward that returns 9 s after it breaks; heals 60% of what it deals; takes 35% less | `Enemy._affix_tick`, `Enemy._hurt`, `Enemy.modify_incoming` |
| Volatile | 1.1 s after dying the corpse goes off: 3.4 m, 1.6 × its damage to you, half that to its own side | `Enemy._go_off` |
| Ember keg | fuse 0.9 s (0.3 s when another explosion lights it), blast 3.7 m, lights every keg and spore cloud in reach; it sets burning only what the blast hurt (a roll through it, or a ward that takes it all, does not burn). Your own spark: a keg or a spore cloud that the Emberbrand's hit or the Cinderstorm lit by itself (and the kegs that one sets off) costs the hero who lit it half of what it would and never kills him, and the keg does not set him burning; nor does the burning ground it leaves kill him or set him burning; a keg he strikes on purpose costs him in full | `Breakable`, `Zone.detonate`, `Zone.spares`, `Level.ignite`, `Tune.SELF_HARM` |
| Who is to blame | the death screen, the Memorial and the play log's `hit_taken` name what hurt: a foe (its summoner if a living one called it up); "your own spark"; damage over time by what hurt and who laid it, even when that one is gone ("burns from the Horned Skull", "poison from the Sporepod", "bleeding", "shocks"); the ground by what it does ("burning ground", "a spore cloud", "a chilling mist"); "a keg"; "a spike trap"; a Volatile foe's corpse ("the corpse of the Volatile Goblin Scout"); "the fall". What it cannot name (a shot whose shooter is gone, say) is "a blow from nowhere", and the play log's death line then says `named` false; each `hit_taken` says in `foe` whether a foe was behind it | `Actor.blame`, `Dungeon.on_hero_death`, `PlayLog.hero_hit`, `Enemy._go_off` |
| Elite shots | a Burning, Rimebound or Spore-ridden elite's shots take that look, unless the shot already carries an effect of its own | `Enemy._shoot` |
| Weather | six states in Lastlight, moving on every 70 to 120 s | `Ambience` |

## Armour: where the numbers are

`docs/ARMOUR.md` is written from the game's own tables, so it is the place to read them. To change them:

| Thing | Where |
|---|---|
| Durability, how a blow is shared, wear, temper, prices | the constants at the top of `src/core/Gear.gd` |
| What each piece gives and is called, the three forms, what a whole set does | `Gear.SETS` |
| Where a blow lands (chest 40, shoulders 25, limbs 20, head 15) | `Gear.STRUCK` |
| Upkeep: on a floor of level n each blow wears a piece ×1 / (1 + 0.13 × (n - 1)), the inverse of the foes' damage by level, so it lasts about as many blows on every floor; a new life finds every broken piece it wears put back together at 30% of its durability; resting at a well patches the worst piece; spending at the forge stirs no Chaos | `Tune.UPKEEP` (read by `Hero._gear_soak`, `Gear.take_blow`, `Gear.rise_patch`, `Save.begin_life`), `Hero.rest`, `Save.spend` |
| A broken piece named on coming into the town, each hero's first in `Gear.SLOTS` order (the partner's too in Chaos): "Ashen Pauldrons are broken: what they gave (blows stagger 15% longer) is gone until the Armourer mends them." | `Gear.broken_note`, `Main.enter_hub` |
| Where a piece sits on the body | `tools/armour_fit.py` (the `FITS` table), which writes `data/armour_fit.json` |
| How the third forms look (which material, how large its pattern, how much it glows) | `GearRig.CLAD` |
| What the player is told | `Gear.broke_text`, `Gear.failing_text`, `Hero._gear_break`, `Hero._gear_warn` |

A fourth being needs a body with the standard bones, four piece models, a row for each in `FITS` and an entry in
`Gear.SETS`. The owner's Samurai already carries the whole player clip set (idle, walk, run, three attacks, heavy,
dodge, hit, death, rise, drink, cast), and her own armour, greaves and katana are in the game as models.

## Encounter grammar

Rooms wake when you step into them. Templates per biome sit at the top of `Dungeon.gd`:
goblin scouts with one slinger, a skeleton procession with one archer, a cultist calling ghosts, golems with
escorts, pods that lob spore clouds while something else keeps you busy. The Crimson Ossuary and the Red Nave also
have the **Lava-Scaled Demon** with two Horned Skulls: the owner's own Demon Warrior on Meshy's own rig, carrying
the owner's lava sword and shield, striking with the Obsidian Golem's three blows (swing, slam, both fists) at the
golem's timing. It is stone and fire: it does not burn or bleed. Three more of the owner's characters come in packs
of their own: **Drixelax** (fights like a Crimsontaken, sets you
burning) with two **Cinder Imps** (quick and weak, like Goblin Scouts) or a second Drixelax and a Crimsontaken, and
the **Sporebark Hulk** (a golem's blows, poison instead of fire, and it burns: it is wood) with two Spore Pods.

Eleven more of the owner's characters come after those, at the very end of the lists. Each fights like a kind
already here, with that kind's clips carried onto its own skeleton:

| Foe | Biome | Fights like | With |
|---|---|---|---|
| Mosscap Goblin | mines, roots | the Goblin Scout (a quick stab); poisons | other Mosscaps, goblins, a slinger |
| Crimson Slime Behemoth | mines | a golem (punch, slam, both fists); poisons | two Mosscaps |
| Crimson Gearblade | mines, ossuary | the Reanimated Corpse (slash, heavy blow); makes you bleed | goblins, or a Wraith Archer |
| Ashen Wraith Archer | ossuary | the Bone Archer (keeps 10 m away and shoots) | a second archer and a Bone Pilgrim |
| Mycelial Warden | ossuary | the Gloam Cultist (hex bolts, calls help); sets you burning | two Bone Pilgrims |
| The Claude Knight | ossuary | the Pit Warden's slash, combo and spin; carries the owner's sword and shield | two Horned Skulls |
| Mossbound Knight | roots | the Bone Pilgrim (cleave, jab); carries the Restored Knight Sword | a second knight and a Mosscap |
| The Spore Abbot | roots | the Gloam Cultist (hex bolts, calls help) | two Mycelium Wardens |
| Mycelium Warden | roots | the Crimsontaken (slash, lunge); poisons | the Abbot, or Sillaex and a Mosscap |
| Celestial Valkyrie | roots | the Gloom Champion's slash, combo, spin and glaive sweep | two Spore Pods |
| Sillaex | roots | the Reanimated Corpse (slash, heavy blow); chills | a Mycelium Warden and a Mosscap |

**Rooms by budget** (`Tune.ENCOUNTER`, `Dungeon.plan_rooms`). A pack's threat is the sum of its foes' base health
× the sum of their base damage / 1000. A room of floor level n, dist steps from the way in, has the budget
3.0 + 1.0 × (n − 1) + 1.2 × min(dist, 4). It is ×1.3 in Chaos mode and +10% for each point of the life's Chaos.
It takes one pack of its biome whose threat is at most 1.15 × the budget, drawn with weight equal to its threat (the
cheapest pack when none fits). Then the biome's fill foe joins (a Goblin Scout in the mines, a Cinder Imp in the
ossuary, a slime in the roots) while the room's threat stays within the budget, up to 12 foes. So a room holds 0.6
to 1.15 of its budget, with three exceptions: the brute room (below) goes up to 1.25, a room given the cheapest pack
because none fits can go over 1.15, and a room held at the 12-foe cap can fall under 0.6. That last happens on the
late cycles' deep floors and in the deep Dive, and it is accepted: twelve foes is the most a room holds. The plan
comes from the floor's own seed (the world seed, the floor and the cycle), so lives at the same Chaos and in the same
mode meet the same rooms; Chaos and the mode change the budget, and so the packs. The boss, the well's champion, the den's crabs and floor 0's first rooms (two goblins)
are not budgeted.

**Roles** (`Tune.ROLES`). Each foe of the packs is fodder (goblin, slime, bat, imp, Mosscap), ranged (slinger,
archer, cultist, skull, spore pod, Wraith Archer, Mycelial Warden, Spore Abbot), a brute (the golems, the Slime
Behemoth, the Lava-Scaled Demon, the Sporebark Hulk, the Claude Knight, the Valkyrie) or line (every other). A
brute pack never comes on a floor of level 1. On floors of level 2 and 3 it comes at most once: the first room at
dist 3 or more has an even chance of one, at a threat up to 1.25 × its budget, and no other room has one. From
level 4 on, brute packs are drawn like any other.

Every attack is drawn on the ground for exactly as long as its wind-up lasts (arc, circle, line or landing spot).
If the mark is gone, the blow has landed.

A lunge carries the attacker at its target, not through it: bodies do not collide, so a lunge stops a little short
of the target's front (`Enemy._short_of_target`). Before this, a stab begun from a step away ran through and past a
target standing still, and the blow, aimed the other way, missed.

## Bosses

* **The Pit Warden** (floor I): slash, three-hit combo, spin, a long judgment line, a leaping slam that leaves fire.
  At half health it roars, calls goblins and catches fire, and from then on calls down five meteors. Against a hero
  without the Emberbrand it has three quarters of its health and does all this at 35% (Hidden rules above).
* **The Red Hierophant** (floor IV): keeps its distance, blinks away when cornered, homing bolts, novas, blood rain,
  a repelling slam, ghosts; after its first phase change, a well that drags everything toward its middle. Two phase
  changes.
* **The Ascended** (floor VI): the Warden's kit plus novas and a grasp that roots; after its first phase change,
  root spikes that chase you, summoned Gloomtaken and orbs that circle it before flying out; after its second,
  turning beams of light. Two phase changes.

Every phase change enrages the boss for 12 s, and when a boss falls whatever followed it runs. A phase changes as the
boss's health crosses its line, by damage over time (a bleed, a burn) as much as by a blow; the blow that kills a
boss changes no phase (the Warden killed from above half health calls no goblins). A boss's death holds the game at
0.3 of its speed for 1.4 s, which neither the hit-stop of the swing that killed it nor the slow motion of
its finisher (a heavy blow or a crit) cuts short.

Champions guard the Ember Wells the first time (one per floor that has a well). The Gloom Champion throws its
blade, which cuts on the way out and again on the way back; the Crimson Ascendant lets go a ring of fire bolts one
after another, and every blow of his burns. He was the campaign's top killer (15 of 33 deaths in two passes; 9 of the
12 first lives of the natural runs ended at his well): on the Ossuary, two floor levels below the Gloom Champion's
Gloomvein, his 875 health and 30.6 damage, and the burns that add 40% to his blows, cost a fresh hero of level 5 1.4
times his health against the 0.43 the Gloom Champion costs one of level 4, and a hero who came to him at 60% health
with one flask lived in 31 of 96 duels. His row of `Tune.CHAMPION` (health ×0.8, damage ×0.85) trims both causes,
the fight's length and its rate: such a hero now lives in 84 of 96 duels and still loses about 0.8 of his
health. He stays the hard optional fight of his floor.

## Graphics: what casts a shadow, and what a frame costs

| Thing | Rule | Where |
|---|---|---|
| Settings | Low: no shadows, no ambient occlusion. Medium: ambient occlusion and the sun's shadow. High (the default): also the shadows of the lantern and of the lamps that ask for one, and volumetric fog | `Level.setup_environment`, `Level.shadow_plan` |
| The sun's shadow | drawn in 2 passes, out to 30 m from the camera | `Level.shadow_plan` |
| Lantern and lamp shadows | drawn on two half-spheres, not on six sides. Only a lamp that asks casts one: the first two street lamps of Lastlight, and the lantern tower once the town reaches tier 3. No lamp in the Root asks | `Level.shadow_plan`, `Hub._lamp`, `Level.add_light` |
| Load budget | at High and 1280x720 no place may ask for more than 19 million triangles a frame or 2,048 MB of video memory, or run under 50 frames a second on a real card (over the frames of its views, not those just after loading, with V-Sync off) | `PerfProbe.BUDGET`, `PerfProbe.judged` |
| Model textures | stored in GPU formats. The 89 colour maps that lost most in the plain format (under 34 dB against their source picture) get the better one, at twice the size | `project.godot` (`importer_defaults`), `tools/tex_modes.py`, `data/tex_high_quality.json` |

Shadows draw every model they touch a second time. Until 29 November 2026 the sun's was drawn in 4 passes out to
60 m and the lantern's and the lamps' on six sides, and shadows were 80 to 92% of all triangles in a frame. With
the rules above each of the seven places asks for 33 to 60% fewer triangles a frame, and stills of the same views
differ from the old ones by 42 to 50 dB (PSNR), which is hard to see. The heaviest place was Lastlight fully
grown: 18.7 million triangles a frame, where it had been 33.2 million. Model textures were stored lossless until
the same day and took 3.7 GB of video memory in the town; in GPU formats they take about a third of that.

What a place asks for also depends on who walks through it, because every shadow draws the hero again. The
Nightfox and the Unwritten are about 840 thousand triangles each as drawn (the body and its six pieces). The
Knight was heavier still until 6 December 2026; since then he is the owner's own knight, one model of
40 thousand triangles, 79 thousand with his sword and shield. Measured that day at High, as the Knight the
seven places asked for 5.8 to 11.5 million triangles a frame (the Mines most). As the Unwritten, measured at
High on 7 December 2026 in one run of all seven (software-rendered, on a machine with two threads), they ask for
these triangles a frame and this video memory: `town` (Lastlight fully grown) 17,359,281 and 1,283 MB, `fall`
10,995,402 and 1,134 MB, `mines` 15,783,812 and 1,223 MB, `ossuary` 12,274,225 and 1,389 MB, `nave` 14,638,394
and 1,535 MB, `rootdeep` 10,604,088 and 1,582 MB, `throne` 11,915,815 and 1,382 MB. The probe measures as the
heaviest being, the Unwritten (`PerfProbe.BEING`), unless it is started with `--at-being=`.

The numbers come from `tools/ci/perf_shots.sh` (the load probe, `src/core/PerfProbe.gd`). It enters each place
from that place's own seed once the place before is freed, with the HUD's line of controls turned off, and at
the same frame count modulo 9. The engine's occlusion culling shifts its test by one of nine offsets, picked by
the frame count modulo 9, and draws whatever passed the test once for nine frames more; until 7 December the
probe entered a place at whatever frame count the places before had left, and the Mines read 307,764 triangles
fewer after the town and the Fall than alone, and 2,628 more after the Fall alone (a room behind walls, 310,380
triangles as drawn, was in other measured frames). So a
place reads the same triangles, draws and video memory with and without stills, and the same triangles and draws
alone as after other places: shown on 7 December for every floor, the Fall and the Mines by `repeat`, the
Ossuary, the Nave, the Rootdeep and the Throne by runs of each alone compared with the run of all seven (the
town is always visited first). Its video memory in a run of all seven is that of the long session, since the
game's caches outlive a place (the Mines: 1,104 MB alone). `tools/ci/perf_shots.sh repeat` checks both: the
places without and with stills and one chosen place alone (the Mines unless another is named), three runs, its
last line `PERF TEST repeat`; for all seven and the Mines about 65 minutes by the sum of its parts as measured on
7 December (all seven took 23 minutes without stills and 37 with them); with its defaults it has not yet been
run as one command.
The triangles also depend on the measuring machine's processor: the engine sizes its occlusion buffer by the
number of threads, and with the buffer of eight threads instead of this machine's two the Mines read about a
million triangles fewer (shown by setting the buffer by hand, not on another machine). On the owner's card
(`perf_test.bat`) the probe measures 120 frames a view, more than the engine's cycle of nine; the software run
measures 6.
`tools/ci/shadow_rules.sh`
checks that the sun, the lantern and the lamps follow the plan at every setting, and `tools/ci/tex_quality.gd`
checks the format each texture was imported in and measures it against its source. The models themselves are never reduced.

## Loading: what is read from disk, and when

A model is read from disk the first time it is needed, and the game stands still while it is read. Between places
every model is dropped again (`Assets.clear_cache`), so only what the current place uses stays in memory.

| When | What is read | Where |
|---|---|---|
| While a place is built, behind its loading screen | what it is built with: the wall kit, the props, the foes put on it, the heroes. And for a piece broken on the way in, the textures of the skin of its form (three of its own for the second form, the clad texture of the being for the third), read when the hero's armour is set up, so that patching it at a well reads nothing | `Dungeon._build`, `Hub.setup_hub`, `Main._spawn_party`; `GearRig.refresh` |
| Straight after, still behind the loading screen | what the place can still need. Everywhere: the whole armour of each hero there, since a piece broken now can be mended there. In the town also: the set the Armourer's stand can show for each hero there, since the stand is built again in the set of the hero played whenever the forge does something, after a swap the other hero's, and the Knight's stand shows a set he does not wear (`Hub.later_ids`, `GearRig.stand_rows`); and the textures the stand's next forms are made with, for each hero there (three of a piece's own for its second form, the being's clad texture for the third), so that the first reforge, or the first press after a swap, reads nothing (`Hub.later_textures`, `GearRig.stand_textures`). On a floor and in the Dive also: what drops (`Pickup.MODELS`), the models effects are made of (the props named `fx_`), what the foes there can bring into a fight (called by an attack, called at a phase, split into) and what the breakables there can loose, with what that can bring in turn | `Level.later_ids`, `Main.read_later`; `Enemy.brings`, `Enemy.model_ids`, `Breakable.looses` |
| When Chaos is chosen at the Ordeal Board | the second hero, who wakes in the town at once, and its whole armour, a broken piece included (with the skin textures of that piece's form), and the textures the forge's stand can show for it, so that nothing of it is first read in play. After the heroes are swapped (Tab) the Armourer's forge opens on the woken hero and mends that broken piece; this read-ahead is what keeps the mend from reading a model in the middle of play. A pause at a menu; the play log writes a `companion_wake` line | `Main.mode_changed` |
| In the middle of play | nothing. A model read then (on a floor, in the town or in the Dive, the moments after the hero falls included) is a hitch: the play log writes it down as `model_read`, and a self-played run that has one ends with `LOAD TEST play ... -> FAILED`. The title and the labs read what they show; that is not play and is not written | `PlayLog`, `AutoBot` |

Until 2 December 2026 the second row did not exist, and every floor read the ember token and the flask the first
time one dropped, a spike effect's model the first time it played and a ghost the first time one was called: 46
such reads in 15 floors of self-play. A new way of bringing a model into play is covered as long as it goes through
those tables; `tools/ci/load_test.sh` checks them.

Each place's line in the play log says how long it took to appear and how much of that was reading models
(`build_ms`, `load_ms`, `files`), and `tools/playlog_report.py` prints it. Reading in the background, so that the
loading screen keeps moving, is not built: the plan asks for it only if a place takes over ten seconds on the
owner's PC, and that has not been measured yet.

## The balance gate

`tools/ci/balance_runs.sh` plays the balance audit's ten runs (`docs/reviews_2026-12-10/balance.md`, section 0)
with the self-play bot: six natural runs of 900 game seconds, two of each being (`nat_`), three that start deep
with a strong hero (`jump_`, at F4, F5 and F6) and one at Heat 2 (`heat_`). It keeps each run's play log and
judges them with `python3 tools/playlog_report.py --gate` against `tools/ci/balance_limits.txt`. Lives are
counted in the order of `life_begin` within a run's log; the first life is the run's first. Floors are 1-based
in the names (F1 is floor 0 in the log). The metrics (`--metrics` lists them):

- `first_life_deepest` (natural runs): the median over runs of the deepest floor the first life entered. The
  first life should reach F3.
- `later_deaths_shallow` (natural and Heat runs): of the deaths of second and later lives, the share on F1 or
  F2. A later life should not always die where the last one did.
- `later_deaths_to_lords` (all runs): of later lives' deaths, the share to a foe that was a Chaos Lord before the
  blow (the death line's `lord`).
- `top_killer_share` (all runs): the largest share of all deaths by one kind of killer (`killer_type`, every
  golem one kind; a death with no foe counts by its killer's name). No one foe should own the deaths.
- `unnamed_deaths` (all runs): the share of deaths that name nothing to blame: the death line's `named` is false
  (its killer "a blow from nowhere"), or, in an older log without that field, its killer is "the dark", "poison,
  fire or folly" or empty.
- `f2_f1_damage` (natural runs): damage taken a game minute on F2 over that on F1, from every `floor_exit` of
  those floors. The step from the first floor to the second should not be a wall.
- `death_streak` (all runs): the longest row of deaths in one run to the same `killer_type`.
- `nightfox_knight_deaths` (natural runs): mean deaths of a Nightfox run over those of a Knight run.

Every kind of run a metric is measured over must be among the logs: a metric with a kind missing (no Heat run,
say, or no log at all) is "no data", which fails. Within counted runs, a share with nothing to count (no later
death, say) is 0; a ratio whose floor or being was never measured (no Knight or no Nightfox run, Knight runs with
no death, no damage taken on F1 or F2) is "no data" too, and fails: a much easier game would have to have its
limits looked at again there. A run whose log has no quit line was cut short: it is named, not counted, and fails
the gate. The runner keeps only a play log written since its run began (every run names the same file). The bot is not a player: it walks to the nearest foe and swings, drinks below 40% health, never rests,
patches, forges or spends, and never walks round a lord. What it measures is a floor for difficulty, the game
against a reckless player who keeps nothing up; it says nothing of the upper half of skill.

The limits in `balance_limits.txt` were measured on 11 December 2026, from two passes of the campaign on the
balanced game (`2c6b788`). An "at most" limit is the worse pass plus a margin (0.10 for a share, 0.15 for a ratio,
1 for `death_streak`), rounded up to two places and never above the audit's provisional target; an "at least"
limit is the worse pass, never below the target. A third pass of the same game (the one `battery.sh slow`
plays) is shown beside them; only `later_deaths_shallow` is set from all three. The game of 10 December (the
audit's game, played again by the same campaign) fails five of them:

| Metric | Limit | Audit's target | Game of 10 December | Pass 1 | Pass 2 | Pass 3 |
|---|---|---|---|---|---|---|
| `first_life_deepest` | >= 3 | >= 3 | 3 | 3 | 3 | 3 |
| `later_deaths_shallow` | <= 0.44 | <= 0.75 | 0.78 | 0.14 | 0.17 | 0.33 |
| `later_deaths_to_lords` | <= 0.20 | <= 0.20 | 0.33 | 0.10 | 0 | 0.10 |
| `top_killer_share` | <= 0.25 | <= 0.25 | 0.41 | 0.20 | 0.20 | 0.16 |
| `unnamed_deaths` | <= 0.10 | <= 0.10 | 0.04 | 0 | 0 | 0 |
| `f2_f1_damage` | <= 1.57 | <= 1.6 | 2.21 | 1.41 | 1.10 | 1.09 |
| `death_streak` | <= 2 | <= 2 | 4 | 1 | 1 | 2 |
| `nightfox_knight_deaths` | <= 1.49 | <= 1.5 | 1.33 | 0.80 | 1.33 | 0.80 |

`top_killer_share` (0.20 + 0.10 = 0.30) is held at the target. Ten runs a pass give only 6 to 10 deaths of
later lives, so a share of those moves by about 0.1 with each death. That is why `later_deaths_shallow` comes
from three passes: the first two gave 0.27 (0.17 + 0.10), and the third pass of the same game measured 0.33
(three of nine later deaths on F1 or F2, all three falls into F2's pits), so its limit is 1/3 + 0.10 = 0.433,
rounded up to 0.44. A gate that fails by one such death is worth another pass before a change to the game.

## Things worth tuning first

The game has been exercised by the self-play bot, not balanced by human hands. If something feels off, look at:
hero stamina costs and attack `dur` values (`Hero.ATTACKS`), enemy `hp` / `dmg` in `Enemy.TYPES`, wind-up lengths
(`speed` in the attack tables: lower is slower and easier to read), and `FLOOR_TINT` / `KIT_TINT` / light energies
in `Dungeon.gd`, `Level.PALETTES` and `Hero.LANTERN` for brightness. The camera has only been judged from still
pictures and from numbers: how it feels in the hand (distance, look speed, how hard it follows) is the first
thing to tune by playing.
