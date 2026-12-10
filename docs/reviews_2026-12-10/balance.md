# ASHROOT balance report (10 December 2026, `main` at `d4d7c77`)

Evidence and proposals for the balance part of the owner's request ("implement more advanced balanced systems").
No game file was changed. Every Godot run went through `/home/claude/audit/lock_run.sh`, and the play log and save
of each run were copied while the lock was still held.

**Measured** means it comes from the self-played runs below. **Reasoned** means it comes from the code's formulas,
computed by `static_model.py`, `packs.py` and `econ.py` (all in this folder). Each section says which it is.

---

## 0. What was run, and the limits of the evidence

| Tag | Being | Seed | Game s | Bot arguments | Lives / deaths | Deepest | Wall clock |
|---|---|---|---|---|---|---|---|
| k101 | knight | 101 | 600 | (none) | 3 / 2 | F3 | ~5 min (bot log only, see below) |
| k201 | knight | 201 | 900 | (none) | 4 / 3 | F3 | 187 s |
| k202 | knight | 202 | 900 | (none) | 4 / 3 | F3 | 187 s |
| n203 | nightfox | 203 | 900 | `--at-being=nightfox` | 7 / 6 | F2 | 188 s |
| n204 | nightfox | 204 | 900 | `--at-being=nightfox` | 6 / 5 | F3 | 187 s |
| u205 | unwritten | 205 | 900 | `--at-being=unwritten` | 5 / 4 | F3 | 197 s |
| u206 | unwritten | 206 | 900 | `--at-being=unwritten` | 4 / 3 | F3 | 185 s |
| k207f3 | knight | 207 | 600 | `--at-floor=3` | 3 / 2 | F5 | 132 s |
| n208f4 | nightfox | 208 | 600 | `--at-floor=4 --at-being=nightfox` | 6 / 5 | F6 | 127 s |
| u209f5 | unwritten | 209 | 600 | `--at-floor=5 --at-being=unwritten` | 1 / 0 | F6, then a second cycle to F4 | 123 s |
| k210h2 | knight | 210 | 600 | `--at-heat=2` | 5 / 4 | F2 | 126 s |

Floors are written F1..F6 (the game's floor index 0..5): F1 The Fall, F2 Gloomvein Mines, F3 Crimson Ossuary,
F4 The Red Nave, F5 The Rootdeep, F6 The Root Throne.

How it was run: `run_one.sh` uses the exact command line of `tools/ci/selfplay_test.sh`'s `play()` (speed 5,
`--at-debug`, the bot's own `--at-*` arguments), with a longer wall-clock limit (runs of 900 game seconds). The
runner's own limit is `seconds/5 + 180` real seconds, which a 900-second run would have hit if the machine had
been slow. Each run then copied `ashroot_playlog_test.jsonl` and `ashroot_autotest.json` from the Godot user
folder and gzipped the bot's log without its per-5-second debug lines. Every run exited 0 with no script error and
no FAILED line. k101 was run through `selfplay_test.sh` itself. Its play log and save were overwritten by
another agent's run before they were copied, so only its bot log is used. Logs: `runs/<tag>/` (about 0.9 MB in
all). Analysis: `analyze.py` → `analysis.out`, and `gear_breaks.py` → `gear_breaks.out`.

**Limits of the evidence (read these before the numbers):**

1. **The bot is not a player.** `AutoBot._drive` (`src/core/AutoBot.gd:1480-1547`) walks to the nearest
   foe and swings (heavy 12% of the time, light 50% a frame). It dodges only when a foe is winding up within
   4.5 m, with a 6% chance each frame. It drinks below 40% health (`:1512`). It clears every room before it
   takes the exit (`:1491-1495`). At a modal it presses the **first** button and closes it (`:1444-1450`). So
   at an Ember Well it **banks but never rests or patches**. It **never** uses the forge, the Orrery (stars),
   the Apothecary or the Dive, and it never walks round a Chaos Lord. Everything measured is therefore the game
   against a reckless, upkeep-free player. That player is a fair floor for difficulty but says nothing about the
   upper half of skill.
2. Each run also does test chores: it tames a crab at 25 s, which gives an ally, "Soot", and it shoots the
   lunge test at a pit. A small effect.
3. The `--at-floor=N` runs start at level `6 + 3N` with the Emberbrand and boons hp 4 / dmg 4 / flask 3
   (`AutoBot.gd:700-702`). By the natural runs' pace that hero is about twice the level a player would have
   there. These runs are an upper bound for deep floors, not a sample of them.
4. The play log's `t` is real time, not game time. Game time per floor was counted from the bot's state lines
   (one every 5 game seconds).
5. **What the play log does not record** (a gap, which proposal 5 fills): damage dealt, kills by type and
   floor, flasks drunk and healing, embers gained or lost by floor, armour breaks, spending, Chaos Lords
   crowned, XP by source, and what "the world" is (traps, zones, kegs, your own sparks). `hit_taken` also counts
   damage-over-time ticks as hits. Kills, levels, embers and armour below come from the save's Memorial and
   the bot's state lines, by life or by run, not by floor.

---

## 1. Every balance lever, with file:line and current values

### 1.1 Beings (`src/autoload/G.gd:22-44`)

| Being | HP | Stamina | Dmg | Speed | Crit | Special |
|---|---|---|---|---|---|---|
| Knight | 130 | 100 | 17.0 | 5.4 | 5% | Heavy 2.5x, 180° arc, stagger 0.7, Sunders (weak +25% taken) |
| Nightfox | 90 | 135 | 12.5 | 6.9 | 18% | Pounce 1.9x through all in 7 m path; bleed on 35% of hits |
| Unwritten | 105 | 115 | 14.0 | 6.0 | 8% | Burst 1.7x, 360°, 4.4 m: silence 4 s, weak 5 s, poison 18%/s |

Attack chains: `src/actors/Hero.gd:12-37` (`mult`, `dur`, `stam`, `reach`, `arc`). Light-chain damage per
second (reasoned): Knight 2.08 x base = 35.3/s, Nightfox 2.39 x base = 29.9/s, Unwritten 2.25 x base =
31.5/s. With crits (x1.75) that is Knight 36.6, Nightfox 33.9 and Unwritten 33.3, before bleed or poison. **The
Knight has the most health and the most damage. The Nightfox has 31% less health for about 7% less damage**,
and pays for it with speed and dodge distance (6.8 m roll against 5.4, `Hero.gd:966`).

Ember Arts (`Hero.gd:41-46`, charge `:804-813`): 3.5 per light hit, 7 per heavy, +4 on a crit, +14 on a perfect
dodge. Knight: Cinderstorm, 0.55 x base every 0.5 s for 4.5 s plus 1.5 x base at the end (`:868-887`). Nightfox:
stealth, haste and fury for 6 s. Unwritten: time stop for 3.2 s, then 1.2 x base and weak on everything held.

### 1.2 Hero growth and defence (`Hero.gd`)

| Lever | Value | Where |
|---|---|---|
| Health by level | +9 per level | `Hero.gd:206` |
| Damage by level | +7% per level (multiplicative with stars) | `Hero.gd:207` |
| Emberbrand | **x1.6 damage**, burn 22% base for 3 s, ignites spores and kegs near what it hits | `Hero.gd:208-209, 750-752` |
| Crit multiplier | 1.75 + stars | `Hero.gd:218` |
| Resist | stars + armour + hidden 0.25% per death; cap 80% | `Hero.gd:220`, `Save.gd:444` |
| Flasks | 3 + stars + boons; 45% of max HP, cleanses, then 1.2%/s for 5 s | `Hero.gd:221, 991-1002` |
| Stamina | regen 30/s after 0.55 s (attack) or 0.5 s (dodge); dodge costs 22 | `Hero.gd:439, 926-932` |
| Dodge | 0.42 s untouchable; perfect dodge +15 stamina, might 2.5 s, +14 art, once per 1.2 s | `Hero.gd:936, 949-961` |
| XP to next level | 55 x L^1.45 (L5→6: 567; L10→11: 1,550) | `Hero.gd:1228-1229` |
| On level up | full health gain plus 30% of max HP healed | `Hero.gd:1219` |
| Control on heroes | x0.6 duration, 6 s immunity after | `Hero.gd:1160-1165` |

### 1.3 Enemies (`src/actors/Enemy.gd`)

- Bestiary `TYPES` at `Enemy.gd:146-242`: 46 kinds. Examples (hp/dmg): goblin 24/7, skeleton 44/10, gloomtaken
  90/14, golems 190-230/19-22, demon 260/23, Claude Knight 300/19, Valkyrie 280/18, champions 430/19 and
  500/22, bosses Warden 640/22, Hierophant 520/20, Ascended 620/26.
- **Scaling by floor level** `Enemy.gd:410-414`: HP x(1 + 0.25(L-1)), damage x(1 + 0.13(L-1)), XP
  x(1 + 0.2(L-1)), embers x(1 + 0.15(L-1)). Heat: HP +50% per point, embers +10% per point. Chaos: damage +8% per
  point. Bosses use the same formula: there is no separate boss curve.
- Floor levels `G.gd:47-54`: 1, 2, 4, 6, 8, 10, and +4 per completed cycle (`Dungeon.gd:109`). The Dive uses
  `round(0.8 x hero level) + depth - 1` (`Dungeon.gd:123`), the only level that follows the player.
- Elites `Enemy.gd:418-428`: HP x2.2, damage x1.25, size x1.15, XP x3, embers x3, one of ten affixes
  (`:244-257`), picked uniformly. Chance per foe `Dungeon.gd:1184`: 5% + 3% per floor index + 4% per Chaos point
  (+3% in Chaos mode). At most 2 per room, never in the first rooms (`dist > 1`), never on big foes.
- Chaos Lords `Enemy.gd:430-441`: HP x(2.6 + fed), damage x(1.35 + 0.2 fed), fed = embers/500 capped at 2,
  XP x5, poise 1. In the session where it kills, the killer is crowned with **max_hp x1.5** only
  (`Dungeon.gd:1561`). A lord that comes back with an affix does not take the elite's multipliers
  (`Enemy.gd:419`). Its level is `max(floor level, level at crowning)` (`Dungeon.gd:1215`). **There is no
  limit on the number of lords on a floor** (`Save.gd:512-523`).
- Corpses of fallen heroes `Enemy.gd:442-447`: HP x(1 + embers/200 + 0.12(level-1)), damage x(1 + embers/500).
  **Neither is capped.**
- Boss phases `Enemy.gd:1619-1653`: at each threshold (Warden 0.5; Hierophant 0.6/0.3; Ascended 0.6/0.25) the
  boss's cooldowns go x(1 - 0.2 x phase) with a floor of 0.55, it moves 10% faster per phase, is untouchable for
  1.6 s and enraged for 12 s (x1.3 dealt, +15% taken). The Warden calls 3 goblins, the first of them Burning.
- Guard `Enemy.gd:1534-1561`: 3 heavy blows or crits within 6 s (5 on a boss) give a stagger of 1.2 s (0.7 s
  on a boss) and Sundered for 5 s. Control scaling `:626-637`: boss x0.3, lord or champion x0.45, poise x0.6.
- Attack tokens `Level.gd:379-391`: one melee attacker at a time (two in Chaos mode, `Dungeon.gd:111`). Ranged
  and cast attacks take no token.

### 1.4 Statuses (`src/actors/Status.gd`, `Actor.gd:524-579`, `docs/DESIGN.md` "Effects")

Burn 22% of the attacker's base damage per second for 3 s. Poison 18%/s for 4 s, healing x0.6. Bleed 9% per
stack per second for 4 s, 5 stacks, x1.5 while moving. Shock 12% for 3.2 s. Chill x3 freezes for 2.2 s, and the
next blow on a frozen target does x1.5. Weak +25% taken. Bless -20%. Enrage x1.3 dealt and +15% taken.
Immunities by material `Enemy.gd:131-141, 599-623`: bone and stone shrug off bleed and poison; metal, goo and
chitin shrug off bleed; ghosts shrug off bleed, poison, wet and root.

### 1.5 Armour (`src/core/Gear.gd:19-45`, sets `:49-89`)

Durability by form 100/140/190 x slot factor (chest 1.3, limbs 0.9). Where a blow lands: chest 40%, shoulders
25%, limbs 20%, head 15%. Share soaked: chest 35%, others 25-30%, x1.0/1.2/1.4 by form, +10% for the Knight's whole
set. Wear per blow = 2 x soaked + 2, x1.5 for a heavy blow or one of 20% or more of max HP (`Hero.gd:1035`).
Temper: 1 per kill, 3 per elite, 10 per boss, needs 30 then 70. Reforge costs 150, then 400. Mending costs 0.5,
0.8 or 1.2 embers per point. An Ember Well patches the worst piece by 50%, once a visit. Gifts: Knight +12 hp,
+15% stagger, 4% resist, +10 stamina (whole set: +10% soak). Nightfox +4% crit, +3% speed, +10% stamina regen,
+6% damage (whole set: dodge -20%). Unwritten +8% embers, +15% DoT, +10 hp, +0.6 m magnet (whole set: art +25%).
DoT and falls go past armour (`Hero.gd:1033`).

### 1.6 Economy

| Faucet / sink | Value | Where |
|---|---|---|
| Enemy embers | `embers` x(1 + 0.15(L-1)) x heat; elites x3; plus whatever a lord or corpse held | `Enemy.gd:414`, `Dungeon.gd:1457` |
| Chests | (40..90) x (1 + 0.3(L-1)) x (1 + 0.3 Luck); 45% + 10% per Luck point for a flask | `Dungeon.gd:1110-1113` |
| Flask drops | 4% + 2% per Luck point a kill; 35% from an elite; 100% from a boss, champion or lord | `Dungeon.gd:1459-1465` |
| Ember gain | x(1 + stars + 0.12 Chaos + 0.1 heat), +25% in Chaos mode | `Hero.gd:222-224` |
| Banking | only at an Ember Well (floors F2-F5, `Dungeon.gd:68`); carried embers go to the killer on death | `Save.gd:474`, `Dungeon.gd:1512-1586` |
| Dive | all embers if you leave on foot, 50% (75% at town tier 2) if you fall | `Main.gd:663-676` |
| Stars | 30 x tier^1.5, notables x1.8, keystones x4; **one branch costs 34,700 and all three 104,100** | `Stars.gd:64-71`, `econ.out` |
| Apothecary | flask 120, +8% damage 150, +20 hp 130, +0.25 Luck 200; xN for the Nth, up to 4 each | `Screens.gd:464-473` |
| Forge | mending a broken set costs 210 (form 1), 471 (form 2) or 959 (form 3); reforging all four costs 600, then 1,600 | `Gear.gd:41-43`, `econ.out` |
| **Every sink feeds Chaos** | spending in a life gives the next life Chaos = spent/900 and Luck = spent/1300, each capped at 3 | `Save.gd:488-496` (stars `Stars.gd:245`, Apothecary `Screens.gd:479`, forge `ArmourScreen.gd:106,119,127`) |
| Town tiers | 400 / 1,600 / 5,000 spent in total | `Hub.gd:8`, `Save.gd:497-501` |

### 1.7 Difficulty settings

Heat 0-4 (enemy HP +50% per point, embers +10% per point; `Enemy.gd:410,414`, `Hero.gd:222`). Chaos mode (two
heroes, two melee tokens, more foes, neighbouring rooms wake, more elites, embers +25%; `Dungeon.gd:111,
1163-1168, 1184`). Chaos and Luck that come from spending. The hidden +0.25% resist per death (`Save.gd:444`).
No setting adapts to how the player is doing, except the Dive's level.

### 1.8 Run length

Six floors (3x2 to 4x4 rooms, `G.gd:47-54`). Wells on F2-F5. Measured (natural runs, the bot clears every room):
F1 takes a median of 70 game s, F2 90 s (up to 180), and F3 was a death in every natural run. A life lasts
5-6 game minutes when it is the run's first, 2.5 minutes after that.

---

## 2. Measured findings

### 2.1 The curve: damage taken rises 3x from F1 to F3; the hero's health rises 1.3x

| Floor | Visits | Median game s | Median level on entry | Damage taken per game minute | Largest single hit seen |
|---|---|---|---|---|---|
| F1 The Fall | 43 | 70 | 1 | 100 | 34 |
| F2 Gloomvein Mines | 33 | 90 | 2 | 185 | 47 |
| F3 Crimson Ossuary | 10 | 70 | 5 | 296 | 49 (59 at L22) |
| F4 Red Nave (L15-22 heroes) | 2 | 175 | 22 | 510 | 70 |
| F5 Rootdeep (L15-18) | 2 | 220 | 18 | 392 | 56 |
| F6 Root Throne (L18-21) | 2 | 70 | 21 | 427 | 81 |

The hero's max HP over the same span (natural runs): 142 at F1 → 160-187 at F3 (x1.3). Flasks heal 45% of max
HP, so each flask is worth about 90 s of F1 and about 20 s of F3. Reasoned: the static model gives packs on
F3 3x the HP of F1 (105 → 315). The hero's damage per hit grows x1.28 by level 5. So a fight lasts x2.3
longer, and longer fights are where the damage comes from. Individual blows stay at 5-20% of the hero's HP on
every floor (`static_model.out`), so the curve is about attrition, not spikes.

### 2.2 The run's first life carries the run; every later life is weaker and dies on F2

| | Lives | Mean deepest | Mean level at death | Mean life | Emberbrand at death | Banked per game minute |
|---|---|---|---|---|---|---|
| First life of a run (natural runs: k201, k202, n203, n204, u205, u206, k210h2) | 7 | F2.6 | 4.7 | 288 s | 7/7 | ~105 |
| Later lives (all runs) | 26 | F1.96 | 3.0 | 150 s | **9/26** | **29** |

Of the 26 later lives, 25 died on F1 or F2: 12 of them to golems or golem lords, 4 to a Gloom Champion lord, 4
to the Pit Warden, and the rest to F2 packs. Why the later lives are weaker (measured, then reasoned):

- **The Emberbrand (x1.6 damage, the largest single multiplier) is lost on death.** It comes back with a
  chance of 16% per floor entered, sure after five dry floors (`Dungeon.gd:1236`). 17 of the 26 later lives died
  without it.
- **The armour is broken for good.** At the end of all ten runs with a save, every piece of every set was at
  durability 0, except one helm at 5 (`analysis.out`). A Knight's helm broke 91-369 s into a life
  (`gear_breaks.out`). The chest's temper stopped at 8-23 kills while the other pieces reached the cap of 30, so
  the chest breaks first, after about 10-20 kills. Mending costs embers and Chaos and nothing prompts it. From
  the second life on, every bot hero fought with no armour at all (Knight 130 max HP at L1, not 142).
- **Chaos Lords pile up where the last life died** (next finding).

### 2.3 Chaos Lords make a death loop: 9 of 26 later deaths, up to 4 lords on one floor

- 9 of the 35 deaths in the campaign were to a lord crowned by an earlier death in the same run (Urkarn, Ixul,
  Goresh, Voroon, Tharvek x2, Drarim x3).
- n203 (Nightfox) ended with **four lords on F2**: a Gloom Champion lord and three Emerald Golem lords. The
  same room's golem killed lives 4, 5 and 6, each time a new golem that was crowned in turn
  (`Save.add_chaos_lord` has no limit).
- **A Champion can become a lord.** k210h2: the Gloom Champion killed life 1. "Drarim, The Gloom Champion Lord of
  the Pit" then killed lives 2, 3 and 4, each at level 2-3, in 97-144 s. Reasoned: a champion lord on F2 has
  430 x 1.25 x (2.6..4.6) = 1,398 to 2,473 HP. A level-2 hero with the Emberbrand hits for about 24. The
  champion also still guards the well, because only its kill marks the well's champion as done
  (`Dungeon.gd:1170-1174`).

### 2.4 Who and what kills (35 deaths)

| Killer | Deaths | Note |
|---|---|---|
| Golems (Emerald, Topaz, Obsidian) and golem lords | 11 | 31%. The F2 pool draws golem packs from floor 2 on |
| Gloom Champion and its lords | 6 | at the F2 well |
| The Pit Warden | 5 | 4 of them in a row in n208f4: Nightfox lives at L1-2 **without the Emberbrand**, dead in 59-68 s each |
| No foe named: "poison, fire or folly" (4), "the dark" (1), "a spike trap" (1) | 6 | 17%: the embers go to a monument, and the death screen names nothing to blame |
| Horned Skull (and its lord), Gloom Bat, Claude Knight, Mycelium Warden, The Ascended | 7 | |

Damage with no foe behind it: the play log's source "the world" took 102-564 a run (7-18% of all damage
taken). **The hero's own Emberbrand** (the hero named as the source: spore clouds it lit, `Zone.gd:226`, and
kegs, `Breakable.gd:205`, 18% of max HP and lethal) took 105-212 a run (5-6%). The one "the dark" death (k207f3,
life 2) fits a keg the hero lit himself: the killer is set but is not an Enemy.

### 2.5 The beings

| Being | Natural runs | Deaths in 1,800 game s | First-life deepest / level | Later lives' deepest |
|---|---|---|---|---|
| Knight | k201, k202 (+ k101) | 6 (+2) | F3 L6, F3 L6 | F2, F2, F3, F2 |
| Nightfox | n203, n204 | **11** | F1 L2, F3 L5 | F2 in 9 of 9 |
| Unwritten | u205, u206 | 7 | F3 L5, F3 L5 | F2, F2, F2, F3, F3 |

The Nightfox dies about twice as often as the Knight. The bot does not use its speed, which is part of why.
Reasoned: it also has less health and less damage than the Knight. Its mark, bleed, does nothing to 46% of the
mines' foe HP, **74% of the catacombs'** and 34% of the roots' (bone, metal, stone, goo and chitin). The
Unwritten's poison does nothing to 63% of the catacombs' HP. The Knight's mark, Sundered, works on everything.

### 2.6 Economy (measured on the bot, which never spends)

- A first life gathers about 150-180 embers per game minute, banked plus lost (k201 938 in 353 s; k202 1,061 in
  354 s; u205 875 in 308 s; n204 736 in 297 s; u206 886 in 298 s). **23-49% of it is lost at death**, and it
  goes to the lord that killed. Later lives bank 29 per game minute.
- After 15 game minutes the bank held 510-1,089 (natural runs). Against that, the sinks: mending a broken
  first-form set costs 210, reforging the four pieces 600, the first tier of stars 340, one branch 34,700. Every
  ember spent adds Chaos to the next life: 900 spent gives +1 Chaos (+8% enemy damage, +1 foe per room on
  average, +4% elites).
- Temper is not the limit: every piece reached 30 temper (ready to reforge) within the first life. Embers are.

### 2.7 What the bot reaches

The bot never passed F3 on its own (natural runs: deepest F3, at levels 4-6). A seasoned hero passes the deep
floors: L15 with boons killed the Hierophant and died on F5 at 4% HP. L18 died to the Ascended on F6. L21 to 23
with boons cleared F6, cycled, and played F1-F4 of the second cycle at level scale +4 without dying. So the
deep floors are tuned for a hero far ahead of the natural curve. The gap between the natural run (L5 at F3)
and the floor-jump hero (L15 at F4) is the space the curve has to cover.

---

## 3. Analysis

### 3.1 Difficulty curve across floors and bosses

- *Measured:* the wall is **F2**, not a boss. F2 draws from the whole mine pool (`Dungeon.gd:1154-1157`: F1 is
  capped at its first 5 packs, and from level 2 on all packs are possible). Its packs' threat varies by 5x on
  the same floor (`packs.out`: 2.1 to 10.7). The golem packs (8.4-8.6) and the Behemoth pack (10.7) arrive on a
  floor where the hero is level 2-4.
- *Reasoned:* the pools are ordered by when a pack was added to the game, not by threat (in the catacombs, the
  "tier 3" tail is weaker than the middle). So "the first N packs" is no difficulty ramp.
- *Reasoned:* bosses use the common formula only. The Warden (640 HP at L1) is a fair fight with the Emberbrand
  (first lives always beat him, though k201's dropped to 5% HP) and almost impossible without it (4 of 4). The
  Hierophant at L6 has 1,170 HP and the Ascended at L10 2,015 HP, 56 damage. Both were measured only against
  floor-jump heroes.

### 3.2 Dominant and useless options

- **The Emberbrand dominates.** One item gives x1.6. A life without it is about a third as productive (29 banked
  per minute against about 105).
- **Bleed and poison are dead in the catacombs**, so the Nightfox's and the Unwritten's identities switch off on
  F3-F4.
- **The `lifesteal` minor star is useless:** 0.4 HP per kill (1.0 at tier 8, `Stars.gd:33`), about 15 HP a
  minute at the measured 15 kills a minute.
- **Spending is punished twice:** every sink raises Chaos (`Save.gd:495`), so mending armour, the act that keeps
  a life alive, makes the next life harder. Reasoned: a player who learns this stops mending.

### 3.3 Snowballing and dead ends

- **A death snowball:** a death costs the Emberbrand, leaves the armour broken, gives the killer the embers and
  a crown, and puts the next life at level 1 into the same floor. Measured: 25 of 26 later lives died on F1 or
  F2. The hidden +0.25% resist per death is far too small to answer it (+1.5% after six deaths).
- **Dead end:** a Champion lord on the well's floor (k210h2) or a stack of lords (n203) blocks the floor that
  holds the only well before F3. The bot cannot get round it. A human can (lords stand in normal rooms), but
  only by skipping rooms.
- **Uncapped growth:** corpse HP (`Enemy.gd:446`) and the number of lords per floor. The lord's ember feed is
  capped at fed 2.

### 3.4 Economy sinks and faucets

The faucet is steady (about 15 kills a minute, chests, elites x3) but leaks 23-49% at death to lords. The sinks
are large: stars need about 6 hours of first-life income for one branch, and they are all taxed by Chaos. The
forge sink is small (210 to mend), but it is recurring and invisible: nothing prompts it, and on the Knight
nothing shows a broken piece (decision 8).

### 3.5 Fairness of deaths

- *Measured:* 6 of 35 deaths had no foe named, and 7-18% of damage came from "the world". The hero's own
  automatic ignition did 5-6% of all damage taken, and its keg blast is lethal, though its spore blast is not.
- *Reasoned:* a death to "poison, fire or folly" sends the embers to a monument, which is kind, but the player
  is not told which DoT or zone it was.

### 3.6 Pacing

The bot clears F1 in about 70 s and F2 in about 90-180 s. A natural run is 5-6 minutes for the first life, and
the run's later lives are short (2.5 min) and repetitive (F1 again, then F2 again). Most of the play time
measured is the F1-F2 loop.

---

## 4. Proposals, ranked by value for a player against cost

Each proposal has: what, files, numbers and why, test, risk. Tests follow the project's pattern: a GDScript scene
reached by `--at-scene=<name>` that prints `<SUITE> TEST <name>: ... -> ok|FAILED`, a runner in `tools/ci/`, and
a mutant list where the suite already has one.

### P1. Chaos Lord governor (includes "Decisions waiting" 12). Value: high. Cost: low.

**What.** Keep lords as the world's memory, but bound them:
1. **At most 2 lords per floor.** A death on a floor that already holds 2 feeds the strongest of them (embers,
   kills) instead of crowning a new one.
2. **Champions and bosses never become lords.** Their embers go to a hoard, as a boss's already do
   (`Dungeon.gd:1529-1533`).
3. **A lord's strength is measured against its floor:** HP x(2.2 + 0.6 fed), damage x(1.3 + 0.1 fed), fed =
   embers/500 capped at 2. That is x2.2-3.4 HP and x1.3-1.5 damage, where today it is x2.6-4.6 and
   x1.35-1.75. In the session of the crowning: x1.5 for an ordinary foe, x1.25 for an elite, written in
   `docs/DESIGN.md` (it is not there today).
4. **Mark a lord's room on the map, and toast once on entering a floor** ("Urkarn waits in these mines"), so a
   player can choose to go round.

**Files.** `src/world/Dungeon.gd` (`on_hero_death` 1512-1586, `_world_memory` 1199-1216), `src/autoload/Save.gd`
(`add_chaos_lord` 512, a new `strongest_lord_on`), `src/actors/Enemy.gd:430-441`, `docs/DESIGN.md`.

**Why these numbers.** Measured: 9 of 26 later-life deaths were to lords, 4 lords sat on one floor, and a
Champion lord killed 3 lives in a row. Reasoned: at fed 0, x2.2 makes a golem lord on F2 550 HP, about 23 hits
of a level-3 hero with the Emberbrand, a hard fight but not a wall. Today's x2.6 + 1.5 in session already
crowns an elite at x3.3.

**Test.** A new scene `lordrules` (inside `SaveRules` or its own suite): three deaths on F2 to three different
foes give `lords_on(1).size() == 2`, with the third's embers added to the strongest. A death to a champion
gives `boss_hoard` and no lord. A lord's `max_hp / base` lies within [2.2, 3.4] x floor scaling for fed 0..2. An
elite-born lord keeps its affix and not x2.2. Mutants: remove the cap, let champions crown, stack the elite's
multiplier. Each must FAIL.

**Risk.** Low. Saves from before hold more than 2 lords on a floor: merge them at load into the two strongest,
and test that too.

**Decision 12: four ways, from the wildest to the plainest:**
- (a) **Stacked**: the elite's strength on top of the lord's (x5.7-10.1 HP). Chaotic, and measured walls are
  already common without it.
- (b) **As now**: the affix is kept, the lord's own strength only (x2.6-4.6), no limit on how many.
- (c) **No affix** (as before 7 December).
- (d) **Recommended: governed.** The affix is kept for what it does in a fight. Strength is the lord's own at
  P1's x2.2-3.4. At most 2 lords per floor, and no champion lords. This keeps the story (the thing that killed
  you comes back, wearing its affix) and removes the measured death loop.

### P2. Emberbrand comeback and the Warden gate (touches "Decisions waiting" 5). Value: high. Cost: low.

**What.**
1. Rediscovery: the chance per floor goes from 16% + 7% Luck to **35% + 7% Luck**, sure after **2** dry floors
   (not 5), and the shrine on the floor where it was lost is first in line.
2. Split the sword's power: x1.6 becomes **x1.35**, and every being's base `dmg` goes **+10%** (Knight 18.7,
   Nightfox 13.75, Unwritten 15.4). A first life with the sword then hits as today (x1.35 x 1.1 = 1.49, about
   7% less). A life without it hits 10% harder than today.
3. The Pit Warden: while the hero lacks the Emberbrand, his HP x0.75 and his phase-2 meteors start at 35%,
   not 50%. A short line on the boss bar says why ("the Warden underestimates you").

**Files.** `src/world/Dungeon.gd:1228-1248`, `src/actors/Hero.gd:207-209`, `src/autoload/G.gd:27,33,39`,
`src/actors/Enemy.gd` (`setup` for `warden`, `_check_phase`), `docs/DESIGN.md` ("Emberbrand rediscovery",
Numbers).

**Why.** Measured: 17 of 26 later lives died without it, and the Warden killed 4 of 4 sword-less lives at L1-2.
Lives with it bank about 3.6x as much per minute. The sword stays the best find; it stops being the whole run.

**Test.** `knightrules`, or a new `swordrules` scene: with `weapon.state = "lost"` and 2 misses, the next floor
holds the shrine (forced 100 rolls of seeds: always). The ratio of `base_dmg` with and without the sword is
1.35. The Warden's `max_hp` without the sword is 0.75 x with it. Self-play: a seed like n208f4 (L1 lives after a
lost sword) no longer dies 4 times in a row to the Warden (a balance gate, P5).

**Risk.** Low to medium. The x1.6 is in `DESIGN.md`, `docs/EFFECTS.md` and the HUD text. `docs_check.py` should
catch the numbers.

### P3. Encounter budgets and archetype roles (the F2 wall). Value: high. Cost: medium.

**What.** Give every pack in `ENCOUNTERS` a **threat** cost (computed once: sum(hp) x sum(dmg) / 1000, see
`packs.out`) and a **role mix** tag: fodder (goblin, slime, bat, imp), line (skeleton, gloomtaken, gearblade),
ranged (slinger, archer, cultist, skull, pod), brute (golem, behemoth, demon, hulk, Claude Knight, Valkyrie).
Then:
1. **Room budget** = 3.0 + 1.2 x floor index + 0.8 x min(dist, 4), in base threat. F1's first rooms get
   about 3; F2's far rooms about 7; F6's far rooms about 12. Pick only packs whose threat is within the budget,
   weighted toward the budget's top.
2. **At most one brute pack per floor until level scale 4** (F3). On F2 a golem pack can appear once, in a room
   at `dist >= 3`.
3. Rooms then fill toward their budget with fodder (Chaos mode adds the same way, by budget, not by copying the
   first entries as `Dungeon.gd:1163-1166` does).

**Files.** `src/world/Dungeon.gd` (`ENCOUNTERS` 15-62, `_spawn_all` 1135-1192), a new table (see P6),
`docs/DESIGN.md` "Encounter grammar".

**Why.** Measured: F2's damage per minute is 1.85x F1's, 11 of 35 deaths were golems, mostly on F2, and the
same golem room killed three lives in n203. Reasoned: F2's packs span 2.1 to 10.7 in threat, 5x on one floor. A
budget keeps a floor's mean and narrows its spread. Roles keep packs readable (a brute with ranged support is
the dangerous mix, and it becomes the late-floor treat, not an F2 surprise).

**Test.** A new scene `encounterrules`: for 200 seeds of each floor, every room's threat is at most its budget
x 1.15 and at least 0.6 x it. F2 has at most one brute pack while level scale < 4. Every pack of the pools is
chosen at least once over the six floors (no dead content). Mutants: drop the brute cap, ignore the budget.

**Risk.** Medium. It changes what the load tables must read ahead (`Level.later_ids`): a pack's models are
already read for the whole biome, so low. Layout tests of the self-played runs could see different rooms:
seeds' contents change.

### P4. Armour upkeep that a player does without being taught (touches "Decisions waiting" 8). Value: medium-high. Cost: low-medium.

**What.**
1. **Forge spending does not count toward Chaos** (only stars and the Apothecary do). The forge is upkeep, not
   ambition.
2. **Resting at a well also patches** (the separate button stays for a second piece), and **a new life rises
   with every broken piece patched to 30%**: the being, not the life, owns the gear, so the being's rising
   mends it a little.
3. **Wear scales with depth so a piece lasts the same number of blows on every floor:** wear x 1/(1 + 0.13(L-1)),
   the inverse of the enemy damage curve. Ashen chest: about 10-20 kills on any floor, where today a piece on
   F5 lasts half as long as one on F1.
4. A HUD line on the town's map, and a toast on waking, when a piece is broken: "The Cuirass is broken (4% less
   damage from everything is gone)."

**Files.** `src/autoload/Save.gd:488-496` (a `spend(amount, kind)`), `src/ui/ArmourScreen.gd:106,119,127`,
`src/ui/Screens.gd:422-431`, `src/autoload/Save.gd:400-434`, `src/core/Gear.gd` (`take_blow`, a new
`rise_patch`), `src/actors/Hero.gd:1031-1048`, `docs/ARMOUR.md` (made by `geardump`).

**Why.** Measured: in 10 of 10 runs every piece ended at durability 0, and from the second life on every hero
fought bare. The chest broke after 8-23 kills. Mending is cheap (210) but taxed by Chaos and never prompted.

**Decision 8: four ways, from the wildest to the plainest** (as the log of 6 December gives them), judged for
balance:
- (a) Trophies: each forged piece hangs a plume, tabard or crest, and a broken one knocks it off. Readable, but
  it adds models and says nothing about wear.
- (b) **Recommended: a map of his own plate.** Each piece's part of his model changes with its form and goes dark
  when it breaks. It is the only way that shows **which** piece is broken, which the player needs to know to
  mend it. It is buildable without touching the model: a mask per region from the skin's bone weights (head:
  Head/Neck; shoulders: the Shoulder and UpperArm bones; chest: the Spine bones; limbs: forearms, legs), passed
  to a shader that tints and darkens by region. That keeps the owner's rule that models are never reduced.
- (c) One look for the whole plate, from the set's lowest form. Cheap, but it cannot show a single broken piece.
- (d) Leave it (numbers, HUD and stand only). That is what the runs measured: nobody mends.

**Test.** `gearrules`, extended: the wear of one fixed blow at level 1 and at level 10 is in the ratio
1/(1+0.13 x 9). `Save.spend(…, "forge")` leaves `next_chaos` unchanged. A new life finds every broken piece at
30%. Resting at a well patches the worst piece. Mutants in `gear_mutants.txt` for each. For (b): `knightrules`,
a region-mask test (every vertex weighted to the chest bones gets the chest's tint, measured on the mask, no
picture needed).

**Risk.** Low for 1-4. Medium for 8(b): a shader on his material, and his own clad textures; check with
`perf_shots.sh` (no triangle change, a small shader cost).

### P5. Balance telemetry and a balance gate. Value: high (it keeps everything else honest). Cost: medium.

**What.**
1. New play-log lines (`src/autoload/PlayLog.gd`, documented at the top as the others are):
   - `floor_exit {floor, why (exit|death|fell|town), game_s, level_in, level_out, kills, kills_by {type: n},
     elites, dealt, taken, healed, flasks, embers_gained, embers_banked, embers_lost, gear_broke [slots],
     lords_met}`. Counted in `Hero` and `Dungeon` and written once a visit, so the log grows by about one line a
     floor.
   - `gear_break {slot, form, floor}`, `spend {what, cost, bank_after, next_chaos}`, `lord_crowned {type,
     affix, floor, embers}`, `rest {floor}`.
   - `hit_taken` gains `dot: true` for ticks, and `by` names the zone, trap or keg ("keg (yours)", "spore
     blast (yours)", "spike trap", "burning ground").
   - `death` gains `cause` (wounds, fell, dot kind) and `had_weapon`.
2. `tools/playlog_report.py` gets a "Balance" section: per floor, the median of each `floor_exit` field, deaths
   by killer and by life order, damage taken per minute, and the share from no foe.
3. `tools/ci/balance_runs.sh`: N self-played runs over seeds and beings (the shape of this campaign: 6 natural
   runs of 900 s and 3 floor-jump runs), then a gate over the play logs. Proposed guardrails, from this
   campaign's numbers, to be retuned when the owner's own play log exists:
   - the first life's median deepest floor is at least F3;
   - the share of later-life deaths to lords is at most 20% (today 35%);
   - no killer accounts for more than 25% of deaths (today golems 31%);
   - deaths with no foe named are at most 10% (today 17%);
   - F2's damage per minute is at most 1.6x F1's (today 1.85x).
   It prints `BALANCE TEST <name>: <measured> (limit <x>) -> ok|FAILED` and `BALANCE TEST all`. It is not a
   part of `battery.sh quick`. It belongs in `full`, as the self-played runs are.

**Files.** `src/autoload/PlayLog.gd`, `src/actors/Hero.gd` (counters), `src/world/Dungeon.gd`
(`on_enemy_death`, `on_hero_death`, the exit), `src/world/Zone.gd:226`, `src/world/Breakable.gd:205`,
`tools/playlog_report.py`, `tools/ci/report_test.py`, a new `tools/ci/balance_runs.sh`, `src/core/PlayLogRules.gd`
(tests for the new lines), `tools/ci/selfcheck.sh` (it must know the new runner).

**Test.** `PlayLogRules`: one scripted floor (spawn, kill 3, take 2 hits, drink, exit) writes exactly one
`floor_exit` with kills 3 and flasks 1. A keg the hero lit writes `by: "keg (yours)"`. `report_test.py`: the
Balance section's medians over a made-up log. Mutants: drop a field, double-count a kill.

**Risk.** Low for play. The log grows by about 2 KB an hour. `PlayLogRules` and its 26 mutants must be extended,
not weakened.

### P6. One table for every balance number (`src/core/Tune.gd`). Value: medium (cost of every later change). Cost: medium-high.

**What.** A `class_name Tune` holding `const` dictionaries, typed and checked at load, the way `Gear.SETS` is
already done: `HERO` (beings, growth +9/+7%, sword, flask, dodge), `FOE` (scaling 0.25/0.13/0.2/0.15, elites,
lords, corpses, phases), `ENCOUNTER` (budgets, roles, pack threat from P3), `LOOT` (drops, chests, flask
chances), `ECON` (prices, Chaos rates, town tiers), `HEAT`. Every number the sections above cite moves there and
the code reads `Tune.X`. Plus `Tune.rules()` → `tools/balance_rules.json` (as `Gear.rules()` → `armour_rules.json`)
and the tables of `docs/DESIGN.md` made from it, so `docs_check.py` can hold them.

A `const` GDScript table, not JSON: the game is built in code, a typo is a parse error at import, not a silent
default, and the existing `Gear` pattern proves the approach. The owner can still edit one file.

**Files.** All the files of section 1 (read sites only), a new `src/core/Tune.gd`, a `tunedump` scene,
`docs/DESIGN.md`.

**Test.** A `tunerules` scene: every number in `Tune` equals the value the game uses (spawn a goblin at L4 and
compare `max_hp` with `Tune.FOE`, a hero at L5 with `Tune.HERO`, and so on). `balance_rules.json` matches
`Tune.rules()` (as the armour test does). Before the move, `tunerules` and the self-played runs must give the
same numbers bit for bit on fixed seeds.

**Risk.** Medium: it touches many files, and the mutant lists that name lines (`load_mutants.txt`,
`gear_mutants.txt`) must follow. Do it after P1-P4 have settled their numbers, or move each system as its
proposal touches it.

### P7. Mercy for a losing streak, in the open. Value: medium. Cost: low.

**What.** Replace the hidden +0.25% resist per death with a visible, bounded **Ashen Mercy**: each death on the
same floor in a row gives the next life +5% resist and +1 flask, up to +15% and +3, until that floor is cleared
or passed. It shows on the rise screen ("The ash remembers: +10% resist, +2 flasks until you pass the
Gloomvein Mines"). Keep the hidden resist as it is, since `DESIGN.md` makes it a rule, or fold it in: the
owner's word.

**Files.** `src/autoload/Save.gd:437-461` (a streak in `meta`), `src/actors/Hero.gd:220-221`,
`src/ui/Screens.gd` (rise screen), `src/world/Dungeon.gd` (clear on passing the floor), `docs/DESIGN.md` "Hidden
rules".

**Why.** Measured: lives 4, 5 and 6 of n203 and 2, 3 and 4 of k210h2 died on the same floor to the same thing,
each faster than the last (126 → 118 → 99 s, 143 → 104 → 97 s).

**Test.** `saverules`: three deaths on floor 1 in a row give streak 3 and the bonuses; passing floor 1 clears it;
a death on another floor resets it to 1. Mutant: no reset.

**Risk.** Low. It softens the roguelite edge a little, and only after repeated failure.

### P8. Every mark works on everyone, and the Nightfox is not the Knight's lesser copy. Value: medium. Cost: low.

**What.**
1. On a foe that shrugs off bleed (bone, metal, stone, chitin, goo), the Nightfox's and the Knight's bleed
   becomes **Fractured**: +10% damage taken for 4 s, not stacking. On a foe that shrugs off poison, the
   Unwritten's burst poison becomes **Withered** (its damage dealt -15% for 4 s). Ghosts still shrug both: a
   ghost is the point.
2. Nightfox: HP 90 → 100, perfect-dodge window: the untouchable time of its roll 0.42 → 0.48 s.
3. The `lifesteal` minor star: 0.4 → 2.0 HP per kill (at tier 8 about 5 a kill, about 75 a minute: a real
   choice against the other minors).

**Files.** `src/actors/Status.gd` (two marks), `src/actors/Hero.gd:761-772, 936`, `src/actors/Enemy.gd:599-623`,
`src/autoload/G.gd:33`, `src/autoload/Stars.gd:33`, `docs/EFFECTS.md`.

**Why.** Measured: the Nightfox died 11 times in 1,800 s against the Knight's 6. Reasoned: bleed does nothing
to 74% of the catacombs' foe HP, and the Nightfox has 31% less HP and about 7% less damage than the Knight.

**Test.** `fxrules` has the status rules: a skeleton struck by a Nightfox crit gets `fracture`, not `bleed`,
and takes x1.1; a golem hit by the burst gets `wither`. In self-play, the Nightfox's deaths per 900 s across
seeds 203 and 204 fall toward the Knight's (P5's gate).

**Risk.** Low. `assets/ui/status_icons.png` is 384 x 144, which is 8 x 3 cells of 48 px, and all 24 are in use.
The two marks need a fourth row (the sheet grows to 384 x 192) or must borrow the Sundered and Cursed icons in
another tint.

### P9. Elites and bosses that grow with depth by design, not by multiplier. Value: medium. Cost: medium.

**What.**
1. Affix tiers: minor (Burning, Rimebound, Charged, Spore-ridden, Quickened) from F1; major (Runed, Vampiric,
   Warded, Volatile, Deathless) from F3. **Two affixes** (one of each) from level scale 8 (F5) at 25% of
   elites. Elite HP x(1.8 + 0.05 L) in place of a flat 2.2: x1.85 on F1, x2.3 on F6.
2. Bosses: their own row in the table (P6) with HP per floor set by hand, not by the common formula, and a
   third phase for the Hierophant and the Ascended at 15%: "last stand", no new attacks, cooldowns x0.55 and a
   heal-denial aura (poison's healing cut on the hero) so the end is a sprint.

**Files.** `src/actors/Enemy.gd:244-257, 415-428, 1619-1653`, `src/world/Dungeon.gd:1184-1187`, the table of
P6, `docs/DESIGN.md`, `docs/EFFECTS.md`.

**Why.** Reasoned: today elites are one flat x2.2, and the affixes, from Burning to Deathless, are equally likely
on F1. The deep bosses were only reached by floor-jump heroes (the Hierophant fell to L15, the Ascended beat L18
and fell to L21), so their numbers need P5's data before any tuning. This proposal gives the structure.

**Test.** `encounterrules` (P3): over 500 elites per floor, no major affix before F3, the two-affix share on F5
is 0.2-0.3. A boss scene: each phase threshold triggers once, and phase 3 lowers the cooldowns to 0.55.

**Risk.** Medium. Two-affix elites multiply effects, and the effects census (`fxcensus`) and the load tables must
see the new combinations.

### P10. Deaths you can read: your own sparks, and a name for every death. Value: medium. Cost: low.

**What.**
1. A keg or a spore cloud lit by the hero's **automatic** ignition (the Emberbrand's hit, `Hero.gd:752`, or the
   Cinderstorm) hurts that hero by half (keg 18% → 9% of max HP) and is **non-lethal** (as the spore blast
   already is, `Zone.gd:226`). A keg the hero strikes on purpose stays as it is.
2. The death screen and the Memorial always name a cause: "your own spark", "Burning (from the Horned Skull)",
   "a spike trap". A DoT keeps the name of who laid it, so the embers go to that foe's monument or crown.

**Files.** `src/world/Breakable.gd:195-210`, `src/world/Level.gd:429-441`, `src/actors/Hero.gd:750-752`,
`src/world/Dungeon.gd:1518-1573`, `src/actors/Actor.gd` (keep the source of a DoT), `src/ui/Screens.gd`.

**Why.** Measured: 6 of 35 deaths named no foe ("poison, fire or folly" 4, "the dark" 1, a spike trap 1), and
the hero's own sparks took 105-212 a run (5-6%).

**Test.** A scene in `fxrules` or `saverules`: a keg lit by an Emberbrand hit next to the hero at 10% HP leaves
it at 1 HP or more; a burn laid by a skull that kills names the skull. Mutant: lethal again.

**Risk.** Low.

---

## 5. Ranked list

| Rank | Proposal | Value | Cost | Measured basis |
|---|---|---|---|---|
| 1 | P1 Chaos Lord governor (decision 12: governed) | high | low | 9/26 later deaths to lords; 4 lords on one floor; a Champion lord killed 3 lives |
| 2 | P2 Emberbrand comeback and the Warden gate | high | low | 17/26 later lives without the sword; Warden 4/4 against sword-less L1-2 lives |
| 3 | P3 Encounter budgets and archetype roles | high | medium | F2 1.85x F1's damage per minute; golems 31% of deaths |
| 4 | P4 Armour upkeep (decision 8: map of his own plate) | medium-high | low-medium | 10/10 runs ended with every piece broken |
| 5 | P5 Balance telemetry and a balance gate | high | medium | the gaps of section 0; gives the gate numbers |
| 6 | P10 Deaths you can read | medium | low | 17% unnamed deaths; 5-6% of damage self-inflicted |
| 7 | P7 Ashen Mercy | medium | low | same-floor death streaks of 3, each faster |
| 8 | P8 Marks for everyone; the Nightfox | medium | low | Nightfox 11 deaths against the Knight's 6; 74% bleed immunity in the catacombs |
| 9 | P6 One table (`Tune.gd`) | medium | medium-high | enables the rest; do it as each proposal touches a system |
| 10 | P9 Elites and bosses by design | medium | medium | deep bosses are untested by natural play; needs P5 first |

**What not to change yet:** the floor scaling formula (HP +25% and damage +13% per level). The measured wall
comes from the pools, the lords, the lost sword and the broken armour, not from the formula. Change it only
after P1-P4 and with P5's data from the owner's own play.

---

## 6. Files of this work (all outside the repository)

- `/home/claude/tmp/balance/balance_report.md` (this report)
- `run_one.sh`, `campaign.sh`: the runs. `runs/<tag>/`: each run's `bot.log.gz`, `playlog.jsonl`, `save.json`,
  `verdict.txt`
- `analyze.py` → `analysis.out`; `gear_breaks.py` → `gear_breaks.out`; `static_model.py` → `static_model.out`;
  `packs.py` → `packs.out`; `econ.py` → `econ.out`
