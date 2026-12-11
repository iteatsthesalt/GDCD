# ASHROOT

**One life. One character.** A third-person 3D action roguelite for Godot 4.7.

Every model, texture, rig and animation clip was generated with Meshy (see `docs/MESHY_NOTES.md` and
`docs/ASSETS.md`). The game is new; it is built on the ideas of the Cinderdeep / Magnum Opus of Ashes handoff,
not on its code or its rules.

## Run it

1. Install **Godot 4.7.2** (standard build, not .NET). That is the version this project was converted to,
   imported with and tested on.
2. **Fetch the 3D models first** if this folder is a git clone: they are on the branch `models` of the repository
   (1.5 GB), not on `main`. Run `tools/get_models.sh` (Linux, macOS) or `tools\get_models.bat` (Windows) before
   you open the project, so that Godot finds each model beside its import settings. Have 8 GB of disk free
   before you begin: the models are 1.5 GB, git keeps its own copy of them, and the import of step 3 writes
   about 4 GB more. A plain `git clone` downloads the models' branch along with the game; `git clone
   --single-branch` downloads the game alone (about 87 MB), and the script then fetches the models' newest state by
   itself and says how to give git's copy back.
3. Open `project.godot`. The first import takes several minutes: there is about 1.6 GB of high-poly models, and
   Godot builds LODs and stores each model's textures in a GPU format. Wait for it to finish.
4. Run `python3 tools/tex_modes.py apply`, then import once more (reopen the project, or
   `godot --headless --path . --import`). That marks the normal maps and gives the 89 colour maps listed in
   `data/tex_high_quality.json` the better GPU format. This second import took 20 minutes on two processor
   cores. `python3 tools/tex_modes.py check` must then end `-> ok`; it reads what was imported, so before the
   second import it says FAILED. It cannot see a normal map imported as a colour map:
   `godot --headless --path . -s tools/ci/tex_quality.gd` reads each imported texture's format and must end
   with two lines saying `-> ok`. The game runs without this step, with slightly coarser textures.
5. Press **F5**.

It needs a real GPU (Forward+ renderer). If it runs slowly, set **Settings → Graphics** to Medium or Low. Medium
drops volumetric fog and the shadows of the lantern and the lamps; Low also drops ambient occlusion and the sun's
shadows. The models themselves are never reduced. `Level.shadow_plan` says what casts shadows at each setting
(`tools/ci/shadow_rules.sh` checks that the lights follow it), and `tools/ci/perf_shots.sh` measures what each
place asks of a graphics card against a budget (`src/core/PerfProbe.gd`; "Graphics" in `docs/DESIGN.md`). The
probe measures as the heaviest being, the Unwritten, unless `--at-being=` names another, and fails when a model
is missing (drawn as a placeholder, or, for a piece of armour, not drawn at all) and when a place did not come
up as asked. A place reads the same triangles, draws and video memory with and without stills, and the same
triangles and draws alone as after other places (shown on 7 December for every floor: the Fall and the Mines by
`tools/ci/perf_shots.sh repeat`, the other four floors by runs of each alone against the run of all seven;
`repeat` checks the stills and one chosen place, the Mines unless another is named); the frame rate
is judged on a real card only, over the frames of its views, not those just after loading. Its own tests are the
scene `perfrules` (six tests), which needs no renderer.

### The play log, and F9

The game writes down what happens while it is played: each life begun, each place entered and how long it took
to appear, each return to the title and each visit to a lab, each blow taken and from whom, each death and what
caused it, each boss killed, what each visit of a floor came to when it was left (foes killed, damage dealt and
taken, healing, flasks, embers gained, banked and lost, armour broken), embers spent and on what, each armour piece
broken, each Chaos Lord crowned, each rest at a well, every frame that took longer than a quarter of a second
(but not those the game spends on its own work: the frame in which it builds a place, opens a lab or wakes the
second hero, and the frame after it, which are written together on a line of their own, however long they took,
with a mark when a flag's picture was saved in them; and the frame in which it saves a flag's picture), and every
model that had to be read from disk in the middle of play. Nothing else is recorded and nothing leaves the PC.
**F9** (or "Flag this moment" in the pause menu) saves a picture of the screen and marks the spot, for anything
that looks or feels wrong.

- On Windows, start the game with `play.bat`. When the game closes, the log and the flagged pictures are copied
  into `playlogs\` in the project folder. `python3 tools/playlog_report.py playlogs\ashroot_playlog.jsonl` prints
  each session (when, which version, how long, and whether it has no quit line: the game was cut off or crashed,
  or is still running), trouble with the saved world, deaths by place, damage by source, minutes in each place
  (the title and the labs are no place; the time after a death that seems the last hero's is put on a line of
  its own, marked as a guess), how long each place took to load (one over ten seconds is marked) with the frame
  it was built in and the one after, and each session's longest such frame after, named by what was built (a
  place, a lab, the second hero), models read from disk in play (those on the title or in a lab are said
  apart, as not play), stalls in play and flags (each with its session and its place). Last, from a game that
  writes `floor_exit` lines, a section Balance: per floor its visits and the medians of game seconds, kills,
  damage taken, flasks and embers gained and lost, damage taken a game minute, deaths by killer and by life (the
  session's first, later ones) and the share of damage from no foe.
- `perf_test.bat` lets the game walk through all seven places by itself and writes `perf_report.txt`: what each
  place asks of this PC's graphics card, and the frames a second it reached. Below the game's lines it adds its
  own, which begin with `perf_test.bat:`: the game's verdict (`PERF TEST all`) in plain words, the number of
  script errors in the run (the whole log is `perf_report_full.txt`), and last `ok` or `FAILED` for the run.
- Both look for Godot 4.7.2 in this order: an .exe dragged onto the file, `Godot_v4.7.2-stable_win64.exe` in or
  beside the project folder, `godot` on the PATH. A folder of that name, as Windows' "Extract All" makes of the
  Godot zip, is looked into for the .exe. Instead of their success text they say what went wrong: Godot not
  found, a copy never imported (no `.godot\global_script_class_cache.cfg`), no log written, Godot ending with
  an error code; for `play.bat` the play log that could not be copied into `playlogs\`; and for
  `perf_test.bat` an earlier report that could not be deleted (nothing is measured then), a run without its
  verdict line or with script errors.
- **None of this has been run on Windows yet**: not `play.bat`, not `perf_test.bat`, and not their tests,
  `tools\ci\bat_test.bat` (ten cases: three premises of cmd.exe that the two files rest on, then seven cases
  run with a stand-in for Godot that it compiles with the C# compiler Windows carries; best run from a Command
  Prompt). What can be checked without Windows is
  checked by `python3 tools/ci/bat_check.py`: every line of the three files and of `tools\get_models.bat` ends
  in CR LF, none is longer than cmd.exe allows, and none holds a byte-order mark or a byte that is not ASCII;
  and in the text of the files, that `play.bat` checks the copy of the play log, that `perf_test.bat` stops when
  an earlier report is still there after its `del`, and that `bat_test.bat` begins with delayed expansion off.
- The log itself is `ashroot_playlog.jsonl` in Godot's user folder for the project
  (`%APPDATA%\Godot\app_userdata\ASHROOT\` on Windows). `src/autoload/PlayLog.gd` lists the kinds of line.

### Godot versions

* **4.7.2** is the version everything here was run on: the import, the self-play tests and every picture in
  `docs/screenshots`.
* **Older versions (4.4 to 4.6)** have not been run with this build. The project file says 4.7, so an older editor
  will warn before opening it.
* Three things changed in Godot between 4.4 and 4.7 that this game had to answer, in case you are moving your own
  project the same way:
  * **Skinned meshes no longer find their skeleton by default** (4.6). A project upgraded by hand can end up with
    every character frozen in its T-pose while the bones animate unseen. `CharModel.setup` now ties each skinned
    mesh to its skeleton by name, whichever way the scenes were imported, and the self-test checks it.
  * **Volumetric fog adds its light in full** (4.6) instead of scaling it by the fog's thickness, which is several
    times brighter in thin fog. `Level.fog_scatter` scales it back.
  * **Bloom is added before tone mapping** (4.6) instead of after. Glow around flames, trails and telegraphs can
    read a little softer; **Settings → Bloom** goes from 0 to 200% (100% is the designed strength).

## The camera

A close third-person camera: behind the hero and a little over the right shoulder, the way action RPGs do it.

* The **mouse**, the **right stick** or a **finger on the right half of the screen** turns it. Leave it alone and
  it swings round behind you as you run (that can be turned off in Settings).
* Movement is by the camera: up on the stick runs away from it.
* **Lock on** (F, L, middle mouse, or click the right stick) holds the view on a foe. Your swings go at it and you
  square up to it when you stand still. A flick left or right moves to the next foe. When the foe dies the lock
  moves to the next one in view, or lets go; it also lets go of a foe that gets away. With nothing to lock, the same
  button swings the camera round behind you.
* It pulls in rather than pass through a wall, slides along the ground when you look up, and steps back a little
  when there is a fight to see, further for big things.
* Not locked on, a swing goes the way you are moving. Standing still it goes where you are looking (mouse and keys)
  or the way the hero faces (controller), and leans toward a foe that is close to that line.
* Red arrows round the middle of the view point at foes that are about to strike from where you cannot see them.
* **Settings**: look speed, invert up / down, camera follow. Screen shake has its switch under
  **Settings → Effects and accessibility**.

Models are drawn part-way between physics steps, so the hero glides at any frame rate instead of hopping at 60.

## Controls

| | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD or arrows | left stick |
| Look | mouse | right stick |
| Lock on / swing camera behind | F, L or middle mouse | click right stick |
| Attack (three-hit chain) | left mouse or J | X |
| Heavy attack | right mouse or K | Y |
| Dodge (brief invulnerability) | Space | B |
| Flask | Q | LB |
| Ember Art (when its bar is full) | R or V | RT |
| Use / hold to use | E | A |
| Swap being (Chaos mode) | Tab | RB |
| Constellation | C | Back |
| Pause | Esc or P | Start |

The mouse is captured while you play and is a pointer again in every menu. Touch controls appear on touch screens,
or turn them on in Settings. A menu stops the world under it: nothing can hurt you while you read one.

## What happens

You wake in **Lastlight**, a walled town above something called the Root. There is one road out, through the gate.
The first time you take it, the ground gives way.

* **Six floors**, three biomes, three bosses: The Fall, Gloomvein Mines, Crimson Ossuary, The Red Nave, The Rootdeep,
  The Root Throne. Layouts come from the world seed, so every life walks the same halls.
* **Embers** are everything. What you carry is lost when you die. What you put into an **Ember Well** is banked for
  good, and a kindled well can be reached again from the Old Well in town.
* **Death is the end of that character.** It goes on the Memorial. You rise as a new, level-one incarnation of the
  same being, and the world below is exactly as you left it.
* **Whatever killed you keeps your embers** and becomes a named **Chaos Lord** on that floor, larger and stronger
  for what it took. Kill it and they are yours again. A floor holds two lords at most: there, the strongest takes
  what a third death leaves. Bosses and champions add yours to their hoard. The map marks a lord's room.
* **Falling** into a pit leaves a glowing pit and a reanimated body that guards what it carried, and pulls at what
  you carry if you come near. Walking or dodging into a pit is a fall. Your own swing is not: the forward step of
  an attack stops at the edge.
* **Monuments** mark where lives ended and wear away as new lives begin.
* **Emberbrand** waits in the first hall. It is stronger than your own blade and it is lost when you die. It
  turns up again on the floor where you lost it, if not sooner. The Pit Warden takes a hero without it lightly.
* **The Orrery** holds a shared constellation of **277 stars**: one branch per being, bridged where neighbours meet.
  Embers alone do not open it. Stars also need triumphs (elites, champions, Chaos Lords, bosses slain) and time
  actually lived by that branch's being.
* **Spending stirs the dark.** The more banked embers you spend in one life, the more Chaos and Luck the next one
  wakes with: more and meaner enemies, better finds.
* **Lastlight grows** as embers are spent: an apothecary, a braced Dive shaft, a lit lantern tower.
* **Three beings**, each with one life at a time: the Ashen Knight (heavy, sturdy), the Nightfox (fast, fragile,
  pounces), the Unwritten (spore bursts, ember-greedy).
* **Normal or Chaos** (the Ordeal Board): alone with room to breathe, or a human-and-beast pair you swap between,
  with more enemies and no pauses. **Heat** (0 to 4) is separate and only inflates enemy health.
* **The Dive** is a bottomless practice shaft: nothing there can end your life, and only experience and embers
  come back.
* **Dragon crabs** can be tamed instead of killed: wear one down until it cowers, then hold Use. It fights for
  you and waits in town afterwards.
* When the Root Throne is emptied the Root regrows: a new cycle, everything back and stronger.

## Armour

Every being wears its own set of four separate pieces: head, shoulders, chest, limbs. Each piece is a model of its
own on the body, with its own durability. `docs/ARMOUR.md` has every rule and number.

The Knight is the exception in how it looks, not in how it works. He is one of the owner's own knights (the Claude
Knight, as the owner made him) and is in plate already. His four pieces are that plate: the same rules, the same
forge, the same squares on the HUD, but no separate models, so nothing hangs loose or flies off him.

* **It takes blows.** A blow lands on one of the four places. A whole piece there takes a share of it on itself
  and wears down. Poison, fire, bleeding and falls go past armour.
* **It breaks apart.** Below 30% a piece hangs loose and you are told. At nothing it comes off the body and
  flies, and what it gave you (health, stamina, crit, speed, embers ...) is gone. It stays broken across floors
  until it is mended; a new life finds it put back together at 30%, and coming into the town you are told which
  piece is broken. Deeper foes hit harder, but each blow wears a piece the less, so it lasts about as long on
  every floor.
* **The Armourer's Forge** in Lastlight (west of the plaza) mends pieces, reforges them into their next form, and
  lets you change between the forms you have forged. What you spend there does not stir the next life's Chaos.
  Resting at an Ember Well patches the worst piece (not in the Dive), and the well's Patch the next worst, once a
  visit.
* **Three forms a piece**, unique to its being, earned by kills while it is worn: the Knight's Ashen, Cinder and
  Dawn plate; the Nightfox's Moonsteel, Eclipse and Starfall; the Unwritten's Graftshell, Bloomshell and Written.
* The four squares beside the health bar are the four pieces: whole, failing (pulsing), or broken (struck through).

**The Ashen Knight** is the owner's own Claude Knight, carrying the owner's own sword and lettered shield.
**The Armourer** who stands at the forge is the owner's own Samurai, wearing the owner's own black-and-red
armour and greaves with the serrated katana at her hip. The **Lava-Scaled Demon** you meet in the Crimson Ossuary is
the owner's Demon Warrior, with the owner's burning sword in his hand and shield on his arm (a second sword and
shield stand on the rack beside the forge). **Codex**, a paladin unmade, reads the names on the Memorial and will
talk to you. Fourteen more of the owner's characters are foes met deeper down: **Drixelax**, the **Sporebark Hulk**
and the **Cinder Imp**; in the mines the **Mosscap Goblin**, the **Crimson Slime Behemoth** and the **Crimson
Gearblade**; in the Ossuary the **Ashen Wraith Archer**, the fire-casting **Mycelial Warden** and **the Claude Knight**
with the owner's own sword and lettered shield; in the Rootdeep the **Mossbound Knight** (carrying the owner's
Restored Knight Sword), **the Spore Abbot**, the **Mycelium Warden**, the **Celestial Valkyrie** and **Sillaex**. All
were made on the Meshy website and stand on Meshy's own rigs (`docs/MESHY_NOTES.md` says how they were brought in).

## Effects

Every effect in the game is the look and sound of a rule, and both are written down in `docs/EFFECTS.md`: the
reference list the effects pass worked from (722 items), item by item, and the game's own library of 202 named
effects. In short:

* **Statuses** (26 of them: burning, poisoned, bleeding, chilled, frozen, shocked, drenched, stunned, rooted,
  terrified, silenced, warded, blessed ...) show on the body, as a picture with a timer on the HUD, and as a tint
  at the rim of the screen. They meet: water puts fire out in steam, three chills freeze, a blow on something
  frozen shatters it, shock leaps between the drenched, fire lights spore clouds and ember kegs.
* **What a thing is made of** decides how a blow on it looks and sounds, how it dies and what cannot take hold of
  it: flesh, bone, stone, plate, ghost, slime, fungus, shell.
* **Elites** carry one of ten affixes (Burning, Rimebound, Charged, Spore-ridden, Runed, Vampiric, Volatile,
  Deathless, Warded, Quickened). Golems throw up and call down their own element. Bosses have meteors, turning
  beams, orbiting orbs, a well that pulls and a grasp that roots.
* **Guard.** What never flinches can still be broken: three heavy blows or crits close together (five on a boss).
* **Ember Arts.** Each being has one great working, filled by landing blows and rolling through attacks: the
  Knight's Cinderstorm, the Nightfox's Gloamstep, the Unwritten's Unmaking.
* **Things break**: crates, urns, ember kegs (which chain), glowing fungus, bone piles, rubble, stalagmites.
* **The air and the weather.** Each place has its own air. Lastlight has six weathers that move on by themselves;
  rain wets the ground, snow takes footprints and shows your breath.
* **Wells and flasks.** A flask washes off what ails you and goes on mending. Resting at an Ember Well leaves you
  Blessed and Warded for a while. Where a boss falls, the ground mends whoever stands on it.
* **Settings → Effects and accessibility** has switches for screen effects, flashes, screen shake, controller
  rumble, blood and damage numbers, a film-grain slider and screen filters (Film, Noir, CRT, Pixel). Nothing
  strobes; lightning is two soft flashes.

## Effects Lab

On the title screen. Every effect in the library, by group or by search (`fire`, `sound thunder`, `decals`,
`gamepad`). Picking one plays it on a stage and shows where the game uses it, what it is made of, what a caller can
pass to it, what it needs, what it costs and where it draws. It can repeat, be tinted, be slowed down and be seen
through each screen filter. The same data is in `tools/effects_library.json`.

## Rig Lab

On the title screen. Any of the 38 characters, any of its clips, and ten bone-driven effects (aura, trails, sparks,
circuit, frost, flame, halo, dissolve, wisps, electric) with emitter presets for full body, hands, feet, head and
spine. It is the Lumen Rig studio running on the real Meshy rigs; the same effects are used all through the game.
For the three beings there is also an **Armour** button: bare, or any of the three forms of the set.

## Project layout

```
project.godot
scenes/Main.tscn            the only scene; everything else is built in code
src/autoload/               G (constants, input), Save, Sfx, Assets (Meshy asset registry), Stars (constellation),
                            PlayLog (the play log and the F9 flag)
src/core/                   Main (game flow), CameraRig (third-person camera, lock-on), AutoBot (self-play test),
                            Gear (the armour rules), FxTest / FxRules / FxShots (the effects tests and photo scenes),
                            GearRules / GearShots (the armour tests and photo scenes), PerfProbe (the load probe),
                            Tune (the numbers of the rules) and BalanceRules (its tests),
                            ShadowRules / PlayLogRules / SaveRules / LoadRules (the other self-tests)
src/actors/                 Actor (health, statuses), Status (the 26 statuses), Hero, Enemy (bestiary, attacks, elites,
                            bosses), CharModel, GearRig (armour pieces on a rig), Projectile
src/world/                  Level, Dungeon (floor generator), Hub (Lastlight), Ambience (air and weather), Zone (ground
                            fields), Breakable, RigLab, SpikeTrap, Pickup, Interactable
src/fx/                     FxLib (plays a named effect), FxK (the kit effects are written with), defs/ (the 202 effects),
                            FxParts (the parts they are made of), PostFx (screen effects), FxDebris, FxBolt, FxBeam,
                            FxFall, BeamSweep, FxFlicker; Fx (telegraphs), RigFx (the ten rig effects), Trail, BoneAura
src/ui/                     Hud, Screens (menus), ArmourScreen (the forge), StarsScreen, RiseScreen, RigLabPanel, FxLabPanel,
                            Touch, UI, Modal
assets/chars  assets/props  Meshy GLBs
assets/tex    assets/ui     Meshy textures and pictures; assets/tex/fx holds the effect sprites and ground marks
assets/audio                synthesised sound and music (tools/make_audio.py)
data/assets.json            registry: path, size, clips for every asset
data/armour_fit.json        where every armour piece sits on its being (tools/armour_fit.py)
tools/                      the Meshy pipeline and helper scripts; the effects list, its map and the library as data
docs/                       ARMOUR.md, EFFECTS.md, MESHY_NOTES.md, ASSETS.md, DESIGN.md
```

To add an effect: write it in one of the files in `src/fx/defs/` with the kit in `src/fx/FxK.gd`, then play it by
name with `FxLib.play(level, "its_id", position, {"color": ..., "scale": ..., "dir": ...})`. It appears in the
Effects Lab by itself.

To retune: the numbers of the rules (for now, how a foe grows with its floor's level, the Heat and Chaos) are in
`src/core/Tune.gd`; stats and attacks are tables at the top of `src/actors/Enemy.gd` and `src/actors/Hero.gd`;
floors and beings are in `src/autoload/G.gd`; encounters are at the top of `src/world/Dungeon.gd`; the
constellation is generated in `src/autoload/Stars.gd`; the camera's distance, height, shoulder offset and limits are
the constants at the top of `src/core/CameraRig.gd`.

Dungeon walls stand full height on every side (the Meshy wall kit as their face, rock rising into the dark above),
and each floor carries an occluder made from those walls, so rooms on the far side of a wall are not drawn. Run with
`-- --no-occlusion` to switch that off.

## Self-test

```
godot --headless --path . -- --autotest --at-time=240 --at-speed=4 --at-seed=11
```

A bot opens every menu, starts a life, walks out of town, falls, draws the sword, fights through floors, dies and
rises again, printing a log. Along the way it checks:

* the camera: turning, steering by it, a few hundred views from the corners and walls of a room (never inside a
  wall, never under the floor), lock-on, and the mouse and right stick reaching it; and on every frame of play that
  the camera is somewhere real;
* every character: its clips still loop after each change of place, its skeleton is actually posed by them, and
  its meshes are bound to that skeleton;
* that the Bloom setting reaches the scene, and that a (simulated) controller works on any device slot.

It uses its own save file and never touches yours. Add `--at-chaos` for Chaos mode, `--at-dive` for the Dive.

The motion test draws more pictures a second than there are physics steps and measures whether the hero glides or
hops in front of the camera:

```
godot --headless --fixed-fps 144 --path . -- --autotest --at-scene=smooth
```

(add `--at-nosmooth` to see what it measures with the smoothing off).

The effects have their own scenes. Each prints lines beginning `FX TEST` that end in `ok` or `FAILED`:

```
godot --headless --path . -- --autotest --at-speed=5 --at-scene=fxrules     the rules, in a dungeon (twelve tests)
godot --headless --path . -- --autotest --at-speed=5 --at-scene=fxweather   the six weathers, in town
godot --headless --path . -- --autotest --at-speed=5 --at-scene=fxlab       the Effects Lab and the six facets
godot --headless --path . -- --autotest --at-speed=5 --at-scene=fxcensus    every effect played once; nothing left behind
godot --headless --path . -- --autotest --at-scene=fxdump                   writes tools/effects_library.json
python3 tools/make_effects_doc.py                                           writes docs/EFFECTS.md from it
```

`fxrules` takes `--at-only=dots,rules,control,kegs,shots,deaths,hero,switches,bosses,place,hooks` to run some of
them, and `--at-being=nightfox` (or `unwritten`) to run them as another being.

So has the armour. Its lines begin `GEAR TEST`:

```
godot --headless --path . -- --autotest --at-speed=5 --at-time=300 --at-scene=gearrules   the rules, blows, breaking, what is drawn, the Demon, the owner's cast, and the cast fighting (twelve tests)
godot --headless --path . -- --autotest --at-speed=5 --at-scene=gearhub     the forge, its screen, the Armourer in her armour, her collection, Codex (five tests)
godot --headless --path . -- --autotest --at-scene=geardump                 writes tools/armour_rules.json
python3 tools/make_armour_doc.py                                            writes docs/ARMOUR.md from it
```

Both take `--at-being=`; `gearrules` takes `--at-only=rules,gifts,words,forge,soak,breaks,rig,temper,play,demon,cast,brawl`
(`brawl` alone runs about 150 game seconds, hence the longer `--at-time`).

The saved world, loading, the play log, leaving the game, the shadows, the Knight's body, the screens in windows
of other shapes, the load probe's own rules and the hero's damage taken have theirs, and the armour, the effects
and the self-played runs are run as a whole, each by a script in `tools/ci/` that ends with a line saying `-> ok`
or `-> FAILED` (set `GODOT` to the Godot 4.7.2 binary first):

```
tools/ci/knight_test.sh     KNIGHT TEST: the Knight is one of the owner's own knights, all of the model, 1.85 m
                            tall, in plate of his own (no piece drawn over him), with the owner's sword and shield
tools/ci/save_test.sh       SAVE TEST: what is written comes back, a damaged save is kept and never overwritten,
                            and the game started twice in a row plays on
tools/ci/load_test.sh       LOAD TEST: once a place is on screen, nothing that happens there reads a model from
                            disk, and the forge's stand and a patched piece read no texture; then eight
                            self-played runs (add `quick` to leave those out)
tools/ci/playlog_test.sh    PLAY TEST: the play log and the F9 flag
tools/ci/exit_test.sh       EXIT TEST: every way out of the game silences its sounds first, so the engine has
                            nothing to report as left behind
tools/ci/shadow_rules.sh    SHADOW TEST: what casts shadows at each graphics setting; ok only when all nine tests
                            gave their line and the run had no script error
tools/ci/screens_test.sh    SCREEN TEST: nine screens (the pause menu, the settings, the beings, the Memorial, the
                            stars, the forge, the death screen, the HUD in the town and in a fight) in a 4:3, a
                            16:9 and a 21:9 window: every label, button and slider, and every string the HUD
                            draws, lies inside the window, and no two things to press overlap (27 tests). Not
                            seen: the Orrery's map (it draws its own strings and takes presses on its stars
                            itself) and the Memorial's scroll bar. `pictures <dir>` also makes one picture each,
                            for a person to look at (needs xvfb and Mesa's software Vulkan)
tools/ci/perf_rules.sh      PERF TEST: the load probe's own six rules (the scene perfrules), without a renderer; ok
                            only when "PERF TEST rules" says ok, with no script error, nothing left behind at exit
                            and Godot's exit status 0
tools/ci/fight_test.sh      FIGHT TEST: the hero's damage taken, in its order (the scene fightrules, eleven tests,
                            as the knight): a blow that never kills you and the Kindled Heart judged after
                            Sundered and the shatter of ice, the heart once per life, a ward that takes a blow
                            whole wears no armour, a keg does not burn through a roll; a boss's death holds its
                            slow motion (a heavy killing blow's finisher too), its killing blow changes no phase and damage over time does, Leave to
                            title wins over the sinkhole, the last hero's death lets go of its screen effects;
                            a menu that pauses the game stops the world under it (a floor, the town, each menu)
tools/ci/balance_test.sh    BALANCE TEST: the numbers of src/core/Tune.gd are the ones the game uses (the scene
                            balancerules, 41 tests, as the knight): a foe's health, damage, experience and
                            embers by its floor level, the Chaos Lord governor (at most two lords a floor, no
                            champion or boss lords, a lord's strength, the crowning where it kills, old saves
                            merged, a champion's hoard, a lord's room marked and named), the Emberbrand and its
                            Warden, and the rooms' budgets (each room within its budget, one brute room at most
                            on a floor of level 2 or 3, no pack never chosen, a role for every foe, at most 12
                            foes a room, the floor built as planned), and armour upkeep (wear scaled by depth,
                            the forge stirs no Chaos, a new life patches broken pieces, a rest at a well
                            patches and names the piece (the partner's too), the well's buttons say what they
                            will do, a toast names each hero's broken piece in the town), your own spark (half,
                            never lethal), a name for every death, and Ashen Mercy (its steps, its end on a
                            deeper floor, its line on the rise screen)
tools/ci/gear_test.sh       GEAR TEST: gearrules (12 tests) and gearhub (5 tests) as each of the three beings,
                            six runs; each must exit 0 without a script error or a line with FAILED
tools/ci/fx_test.sh         FX TEST: fxcensus, fxrules (the knight in full, the nightfox and the unwritten with
                            --at-only=hero,hooks), fxweather and fxlab, six runs; each must exit 0 without a
                            script error or a line with FAILED, and the census must say ok
tools/ci/selfplay_test.sh   SELFPLAY TEST: eight self-played runs (the floors, the Dive, two heroes, a hotter
                            game, the three beings); each must exit 0 and reach its "done:" line without a script
                            error, an ANIM CHECK FAILED or any other FAILED or "button not found".
                            `<seed> <seconds> [arguments]` plays one
tools/ci/balance_runs.sh    BALANCE RUN: the balance gate, the balance audit's ten self-played runs, then the
                            gate over their play logs against tools/ci/balance_limits.txt (docs/DESIGN.md "The
                            balance gate"). `check <dir>` only judges the logs in a folder
python3 tools/ci/report_test.py     the play-log report, its Balance section and the balance gate
python3 tools/ci/tex_modes_test.py  TEX TEST: tools/tex_modes.py check and apply, on textures it makes up in a
                                    temporary folder (apply fails on a texture never imported and on a project
                                    without models; --prune-cache reads Windows paths; six tests)
tools/ci/perf_shots_test.sh         PERFSHOTS TEST: the load probe's runner without Godot, on logs it makes up: a
                                    quality other than 0, 1 or 2 or a seed that is not a whole number starts no
                                    run, the log of seed 12 is named so, heaviest picks each place's largest
                                    reading, compare (seven tests)
tools/ci/guard_test.sh              GUARD TEST: the guard of the mutant runners without Godot, on files of its own: a
                                    file broken by a shell killed with kill -9 is put back at the next start, and
                                    a second break before that does not take the place of the only good copy; a
                                    copy that is gone or empty is never put back (seven tests)
python3 tools/ci/docs_check.py      the numbers in these documents against the project
python3 tools/ci/bat_check.py       BAT TEST: the .bat files' line ends (CR LF), line lengths and bytes (ASCII, no BOM);
                                    the copy of the play log checked, an earlier report that stays stops
                                    perf_test.bat, bat_test.bat with delayed expansion off
tools\ci\bat_test.bat               BAT TEST: play.bat and perf_test.bat, ten cases; Windows only, never run yet
```

Each of the eleven scripts from `knight_test.sh` to `gear_test.sh` takes `mutants`: it breaks every rule on
purpose, one at a time, and checks that the test meant to notice says FAILED. A run killed outright (no trap runs
after `kill -9`) leaves its mutant in `src/`: so each of the eleven, in every mode, first puts back a file its own
earlier run left broken (`tools/ci/mutant_guard.sh`, which marks a file as broken while it is) and says so in one
line, or stops with a line ending `-> FAILED` when the copy to put back is gone or empty. Every self-played run also ends
with a `LOAD TEST play` line: the number of models read from disk in the middle of play, which must be 0 (each
one is a moment the game stands still).

All of them run from one command, `tools/ci/battery.sh` (set `GODOT` first; it takes no lock of its own, so run
it whole where no other Godot runs), except what its header names as not run (`tex_quality.gd`, which Godot starts
with `-s`, and `bat_test.bat`, Windows only) and three modes it does not start: `screens_test.sh pictures`, and
`perf_shots.sh seeds` and `repeat`:

```
tools/ci/battery.sh quick    the checks that need no Godot, then the short suites without a window: knight,
                             save, load quick, play log, exit, shadows, screens, the load probe's rules, the
                             fights, the balance numbers
                             (about 3 minutes here; 6 at the first run, from a cold disk)
tools/ci/battery.sh full     quick, then loading in full, the armour, the effects, the self-played runs, every
                             mode mutants and tools/tex_modes.py check; src/ is copied aside before the mutants
                             and compared after them (about an hour by the times of its parts; not yet run here
                             as one command)
tools/ci/battery.sh slow     what needs xvfb and Mesa's software Vulkan: playlog_test.sh picture and
                             perf_shots.sh 2 (more than the 25 minutes perf_shots.sh 2 takes alone); then the
                             balance gate, tools/ci/balance_runs.sh (the balance audit's ten self-played runs and
                             a gate over their play logs, about 35 minutes; see docs/DESIGN.md "The balance
                             gate"); not yet run here as one command
```

Each part prints one line with its exit status, how long it took and its own verdict line; a part without a
verdict line has failed. The last line is `BATTERY ok` or `BATTERY FAILED:` with the parts that failed, and the
exit status says the same. When `GODOT` is neither an executable file nor a name on PATH, the battery stops
before the first part that needs Godot (quick and full run the checks without Godot first) and its last line is
`BATTERY FAILED: Godot not found (<what GODOT was>)`. `tools/ci/selfcheck.sh`, the battery's first part, fails when a script in `tools/ci/`
is neither run by the battery nor named in its header with the reason, when a runner's mode `mutants` is
missing from `full`, when a file there names a folder of one machine, or when a line of the balance gate's
limits (`tools/ci/balance_limits.txt`) names no metric of the gate or lacks its op, number or source.

## Save file

`user://ashroot_save.json` (on Windows: `%APPDATA%\Godot\app_userdata\ASHROOT`). Settings → "Burn the save" wipes it.

The save is written to a new file first (`ashroot_save.json.tmp`) and only then put in place, and the save from
before is kept beside it as `ashroot_save.json.bak`. It is also written when the window is closed. If the game
stops after the old save has been moved out of the way and before the new one is in its place, the next start
finds the new save whole in the `.tmp` file, goes on from it and says so on the title screen; it does the same
when the save cannot be read, since a whole save in `.tmp` is newer than the copy from before. Otherwise the
copy from before is used when the save is missing or cannot be read, and the title screen says so; a save
that cannot be read is set aside with "broken" and the date in its name, never overwritten. If that
copy cannot be read either, both files are kept, and the game goes on from the copy made at launch (below); only
without one does a new world begin. If a damaged file cannot be moved aside
(another program holding it open), the title screen says that instead, and the game saves nothing until it can
move it. If the copy from before cannot be moved, the new save takes the old one's place without a copy. A save
that cannot be written is tried again two seconds later; trouble with a save is noted in the play log as
`save_trouble`.

The copy from before changes at every save, about every two seconds in play, so a power cut can take it together
with the save. So each start that reads the save whole also keeps a copy of it as `ashroot_save.json.launch`
(written beside it first as `ashroot_save.json.launch.tmp`, checked, then given its name; it is not written again
until the next such start). When the save, the `.tmp` file and the copy from before all give no world, the game
goes on from that copy (from the `.launch.tmp` file, if a start could not give the new copy its name), and the
title screen says so: the world is as it was the last time the game started and read its save whole. Trouble
making the copy is noted in the play log as `save_trouble`. "Burn the save" removes the copy from before and the
copies made at launch as well: right after it saves the new world, and again once that save has gone through, if
it failed at first.
