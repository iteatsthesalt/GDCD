# ASHROOT: AI handoff log

One file that every AI working on ASHROOT reads first and writes last. It says what was done, where it
stopped, what comes next, and who is working on what right now, so the owner can switch between AIs, or
run two at once, without anything being done twice or undone.

## How every AI uses this file

1. **Read it first.** Then `README.md`. The plans are in `docs/plans_2026-11-29/`.
2. **Claim before you change anything.** Add an entry under "In progress": which AI you are, the date, your
   branch, and the files or areas you will touch.
3. **Work on your own branch**, named `<ai>/<short-task>`, for example `claude/phase-1-fit-graphics-card`.
   `main` only moves by merging a branch that is finished and tested.
4. **Stay out of claimed files.** If an "In progress" entry lists a file, do not edit it. Leave a note under
   that entry instead.
5. **Write when you stop, finished or not.** Move your entry to the top of "Log" with: what changed (commits),
   what was tested and the result, what is left, and anything the next AI must know. If you stopped half-way,
   say exactly where.
6. **Keep "Next up" true.** Strike what is done, add what you found.
7. **Decide what is yours to decide, and write it down.** Put it in your log entry under "Decisions made",
   with what it costs if it is wrong. "Decisions waiting for the owner" is only for what the owner alone can
   decide.
8. Short and factual. Newest first. No secrets: never an API key, a signed link or an e-mail address.

## The owner's rules for this project

- Models are never reduced: no decimation, no smaller textures. Textures may be stored in a GPU format.
- Change only what was asked for.
- The engine stays Godot 4.7.2 until a build has shipped.
- Never print or copy an API key.
- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.

## State of the project

**Two lines of work exist.** Know which one you are in.

| Line | Where | State |
|---|---|---|
| Cloud line | this repository; the cloud workspace at `/home/claude/ashroot` | `main` is the tag `v1.1.0-baseline`: the game exactly as packed on 16 November 2026. Three branches, each on top of the one before: `claude/phase-1-fit-graphics-card` (phase 1), `claude/phase-2-play-log` (the play log), `claude/bug-hunt` (the bug hunt of 2 December; see "Log"). All tested, none merged: the owner has not seen the phase 1 pictures yet. **The newest code is `claude/bug-hunt`.** |
| PC line | the owner's PC, under its own git | Began from the same archive. Its HANDOFF document of 17 November 2026 reports 479 audit findings, 333 fixed and committed ("Baseline", then "Parallel fix round"), and an integration pass under way. Not in this repository yet. Nothing here has been checked against it. |

The PC line's "Baseline" commit holds the same files as the tag `v1.1.0-baseline` here, so the two lines can
be merged: push the PC history into this repository as its own branch, then merge.

- Engine: Godot 4.7.2 standard build, Forward+ renderer, GDScript. One scene, everything else built in code.
- After adding a script with a `class_name`, run an import once (`godot --headless --path . --import`) or the
  game cannot find the new class.

### Tests, and how to run them

| What | Command | Needs |
|---|---|---|
| Self-play | `godot --headless --path . -- --autotest --at-time=240 --at-speed=5 --at-seed=71`. It must end with `LOAD TEST play: 0 models read from disk in the middle of play -> ok` and without a script error | nothing |
| One test scene | `godot --headless --path . -- --autotest --at-scene=<name> --at-time=300 --at-speed=5 --at-seed=77`; names: `gearrules`, `gearhub`, `fxrules`, `fxcensus`, `shadowrules`, `playlog`, `saverules`, `loadrules`, `hush` | nothing |
| What casts shadows | `tools/ci/shadow_rules.sh`, and `tools/ci/shadow_rules.sh mutants` (breaks each rule on purpose; 10 of 10 must be killed) | nothing |
| The play log | `tools/ci/playlog_test.sh`, and `tools/ci/playlog_test.sh mutants` (11 of 11 must be killed) | nothing; `tools/ci/playlog_test.sh picture` also checks the flag's picture and needs xvfb and Mesa's software Vulkan |
| The saved world | `tools/ci/save_test.sh` (13 tests, then the game started twice in a row), and `tools/ci/save_test.sh mutants` (16 of 16) | nothing; 2 minutes, the mutants 1 |
| Loading | `tools/ci/load_test.sh` (15 tests, then 8 self-played runs; `quick` leaves the runs out), and `tools/ci/load_test.sh mutants` (22 of 22) | nothing; 9 minutes, the mutants 4 |
| Leaving the game | `tools/ci/exit_test.sh` (7 tests), and `tools/ci/exit_test.sh mutants` (8 of 8) | nothing; 1 minute, the mutants 1 |
| The play-log report | `python3 tools/ci/report_test.py` (7 tests) | Python only |
| Numbers in the documents | `python3 tools/ci/docs_check.py` | Python only |
| Textures in GPU formats | `python3 tools/tex_modes.py check` | an imported project |
| Texture quality | `godot --headless --path . -s tools/ci/tex_quality.gd` (2 minutes) | an imported project |
| Load on a graphics card | `tools/ci/perf_shots.sh 2` (all seven places at High; the line `PERF TEST all` is the gate) | xvfb and Mesa's software Vulkan; 25 minutes. On a real card, run the scene `perf` instead |
| The whole battery | the scripts in `workspace_scripts/` (`gear_regress.sh`, `final_regression.sh`, `static_audits.sh`, `fx_strict.py`, `map_claims.py`, `mutants_gear.sh`) | the cloud workspace: they use paths under `/home/claude/` |

Set `GODOT` to the Godot 4.7.2 binary for the scripts in `tools/ci/`. In the cloud workspace run one Godot at a
time: two ran it out of memory.

## Where everything is

| What | Where |
|---|---|
| The game | this repository. The 122 models in `assets/chars` and `assets/props` (1.4 GB, the largest 44 MB) are part of the project but not committed yet: the workspace disk is too full. They are in the four archive parts. |
| Plans | `docs/plans_2026-11-29/`: the audit of 29 November and the continuation, implementation and improvement plans. Each begins with a correction about the PC line. |
| Tests that travel with the project | `tools/ci/` and `tools/tex_modes.py` (see the table above). |
| The cloud workspace's helper scripts | `workspace_scripts/`: the test battery, the packing scripts and the model pipeline, as they are. Not portable yet. |
| Google Drive folder (owner's account, private) | "ASHROOT - Godot 4.7.2 third-person build": `START_HERE.md`, this file, the baseline's code and documents, the plans, and a zip of every file added or changed since the baseline. |
| PC line | Drive folder "Claude handoff - ASHROOT and Lumen Rig" holds its HANDOFF document. |
| Raw Meshy downloads | cloud workspace only, `/home/claude/dl` (3.6 GB). Their download links have lapsed. Not backed up anywhere yet. |
| Full-game archives of the baseline | four zip parts, 1.24 GB. Sent to the owner in chat on 16 November; on the PC according to its HANDOFF document. They do not hold phase 1. |

## In progress

*(nothing claimed)*

## Next up

In order. The plans in `docs/plans_2026-11-29/` give the detail; where this list and the plans differ, this
list is newer.

1. **The owner looks at the phase 1 pictures.** Then merge `claude/bug-hunt` into `main` (it contains phases 1
   and 2), or undo commit `cafd4d9` first to get the old shadows back.
2. **Join the two lines.** Push the PC line's git history into this repository as a branch. Merge the cloud
   line's work into it (or the other way round), run both lines' tests, and make the result `main`. Phase 1
   touches few lines of the game itself (`Level.gd`, `Hub.gd`, `Hero.gd`, `AutoBot.gd`), so it should carry
   over; measure again afterwards.
3. **Get this repository onto GitHub.** The cloud session could not create a repository; it can push once the
   owner names one that exists.
4. **Phase 1, what is left** (implementation plan, task 3): check a fresh copy made from a new archive (import,
   `python3 tools/tex_modes.py apply`, import again, `check`, then the load probe); change the packing scripts
   `make_dist.py` and `accept.sh` to do that; build the new archive. Needs about 6 GB of free disk.
5. **Phase 0, what is left** (task 1): commit the 122 models; make the battery portable inside `tools/ci/` (with
   `shadow_rules.sh`, the texture check and a `perf` mode in it); run the restore drill; back up the raw Meshy
   downloads.
6. **Phase 2** (task 4), the part on the owner's PC. The play log, the F9 key, `play.bat` and `perf_test.bat`
   are built and tested in the cloud. Left: run `perf_test.bat` on the PC from a folder with a space in its
   name and read `perf_report.txt` (frames a second on the real card); the owner plays 20 minutes with
   `play.bat`; read `playlogs\` with `tools/playlog_report.py`. The two .bat files have never run on Windows.
   The report's "Loading" section says how long each place took to appear on that PC.
7. **Phase 3** (tasks 5 to 7). Loading (task 5): the hitches in the middle of play are gone since 2 December
   (see "Log"). What is left of it is reading in the background so that the loading screen keeps moving, and
   only if the owner's play log shows a place taking over ten seconds to appear. Then the Beastfolk and three
   creatures (task 6), and documents that cannot drift (task 7; a first check exists, `tools/ci/docs_check.py`).
8. **Phase 4** (task 8): a Windows build that starts with a double-click.
9. **Windows of other shapes, the rest.** The title's menus and the HUD over the town were looked at in 4:3 and
   the menus in 21:9 on 2 December, and were fine. Not looked at: the other screens (pause, the forge, the
   stars, the death screen), the HUD in 21:9, and the HUD in a fight. It needs a renderer and someone to look
   at the pictures (`--resolution WxH` with a picture scene of the bot, such as `--at-scene=title`).
10. **Make the load probe read the same with and without stills** (see the log of 2 December, "must know"):
    in `PerfProbe.run`, clear the place before, wait a frame, and only then set the seed and enter the next.
    Then run it both ways and compare.

## Decisions waiting for the owner

1. Delete the leftover test copy in the cloud workspace (`/home/claude/accept`, 7.8 GB). It blocks "Next up"
   4 and 5: the disk has 1.9 GB free.
2. The phase 1 pictures: do the cheaper shadows and the GPU-format textures look right? (Sent in chat on
   29 November; the same views before and after.)
3. Which repository on GitHub holds the project, and whether it is public.
4. Which line is the real one, cloud or PC. Recommended: the PC line, with the cloud line's work merged in.
5. The Pit Warden: keep him or soften him. Every death of the test bot since the lunge fix is to him.
6. Agent credits on Meshy are spent only on the owner's word.
7. Godot 4.8: stay on 4.7.2 until a build ships.

## Log

### 2 December 2026 · Claude, cloud session · branch `claude/bug-hunt`

The owner asked: "Test for bugs fix, polish, improve everything". This is not a task of the plan. Built on top of
`claude/phase-2-play-log`. Stopped with everything committed and the tree clean.

**Commits**, on top of `f8030b6`: "Bug hunt: saves, loading hitches, a clean exit, stale documents" (`636706c`),
then "Show the project's own version on the title screen".

**What was looked at**

- A sweep of 33 self-played runs without a window: each of the three beings on each of the six floors in god
  mode, six mortal runs from other seeds, and nine runs in the modes (Chaos, the Dive, heat, the bank, a fall,
  closing, a quick run). All 33 ended by themselves with 0 script errors and no other engine error or warning
  in play; the camera checks found 0 bad views.
- Every ERROR and WARNING line of the battery's logs, and one verbose run for what is left behind at exit.
- The saved world: missing, damaged, half written, and the game started twice in a row.
- Loading: how long each place takes to appear, which models are read from disk, and when.
- Nodes and objects alive over long runs, for leaks.
- The 425 pieces of prose the game can show, proof-read.
- The numbers in the documents against the project.
- Stills in windows of other shapes: the title, the screen of the three beings and the settings in 4:3, the
  first two in 21:9, and the HUD over the town in 4:3. Nothing was cut off or out of place.

**Found and fixed**

| What | What was wrong | What it does now | Its test |
|---|---|---|---|
| The saved world | A save that could not be read was replaced by a new world at the next write, without a word. The file was rewritten in place, so a crash in the middle of a write tore it. Closing the window wrote nothing. No test ever read a save back | Written to a new file and then put in place; the save from before is kept as `.bak`. A damaged save is set aside with "broken" in its name, the one before it is used, and the title screen says so. Written on closing too. "Burn the save" removes the kept copy as well | `tools/ci/save_test.sh` |
| Loading | The game stood still for a moment in the middle of play each time a model was needed for the first time on a floor: the ember token and the flask on every floor, a spike effect's model, a called ghost. 46 such reads in 15 floors of self-play (the token and the flask 15 times each, a spike model 10 times, a ghost 6 times). The sweep's three stalls in play (0.4 to 1.1 s, each in the first ten seconds on a floor, on a cold disk) fit this | A place reads what it can still need before it is shown (`Level.later_ids`, `Main.read_later`). The play log names every model read in play (`model_read`), and every self-played run ends with a count of them. Each place's line says how long it took to appear and how much of that was reading | `tools/ci/load_test.sh` |
| Leaving the game | In about 6 runs of 10 the log ended with "ObjectDB instances were leaked" and "resources still in use": sounds still being played. Harmless, but it reads like a fault and would hide a real leak | Every way out (Quit in the menu, the window's close button, the end of a self-test) silences every sound first (`Sfx.hush`) | `tools/ci/exit_test.sh` |
| Documents | README said 26 characters and 198 effects, MESHY_NOTES ten models | 38, 202 and 24, as in the project | `tools/ci/docs_check.py` |
| The title screen | It showed version 1.0.0 (a number of its own in `G.gd`); the project is 1.1.0 | It shows the project's own version, the one the play log writes at launch | `tools/ci/playlog_test.sh` (PLAY TEST version) |
| The play-log report | After a return to the town alive it went on counting the time as the floor's; it did not know the Dive; a death was taken to end the visit even when the second hero fought on | Counts by the lines `town_enter`, `dive_enter` and `life_begin`; new sections for loading times (a place over ten seconds is marked), for models read in play and for a save that could not be read | `tools/ci/report_test.py` |

**Looked for and not found**

- A leak in play: the nodes alive fall over a stay on a floor (the Mines: 1,878 on arriving, 1,454 on leaving),
  and over six lives the town began at 560 to 580 nodes and The Fall at 1,048 to 1,074 every time. No orphan
  node at any point.
- A misspelling in the game's prose.
- A script error, in any of the runs above.

**Tested** on the committed tree, in one pass on 2 December (14:44 to 15:39)

- `LOAD TEST all: 15 run, 0 failed -> ok`, then 8 self-played runs (each floor, the Dive, two heroes), each
  ending with 0 models read in the middle of play. Its mutants: 22 of 22 killed. Before the fix, against
  empty stubs, 13 of 14 tests failed.
- `SAVE TEST all: 10 run, 0 failed -> ok`, and the game started twice in a row: the second start read the
  first one's save and continued its life. Its mutants: 12 of 12.
- `EXIT TEST all: 7 run -> ok`; its mutants 8 of 8. Before the fix every way out ended with the leak lines.
- `PLAY TEST all: 8 run, 0 failed -> ok`; its mutants 10 of 10. `SHADOW TEST all: 9 run, 0 failed -> ok` (its
  mutants were not run again: no shadow code was touched).
- `REPORT TEST all: 7 run, 0 failed -> ok`. `DOCS TEST numbers: 8 claims checked, 0 stale -> ok`. `TEX TEST
  modes: 369 model textures, 0 not in a GPU format -> ok`.
- The whole battery: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors and 0 models read in play, static audits 0 findings, 27 of 27 claims true, 35 of 35 mutants killed,
  source identical afterwards.
- The load probe at High: `PERF TEST all: 7 places, 0 over budget -> ok`. Video memory 1,150 to 1,599 MB (it
  was 1,061 to 1,495: what a place now reads ahead costs about 100 MB; the cap is 2,048). Triangles as on
  29 November in five places. The Fall and the Mines read 11.94 and 18.25 million in this run, which saved no
  stills, and 11.45 and 17.78 million, the numbers of 29 November, in a run that did: see "must know".
- After the second commit (one line in `G.gd` and its test): `PLAY TEST all: 9 run, 0 failed -> ok`, its
  mutants 11 of 11; then the load suite with its 8 self-played runs, and the save, shadow and exit suites
  again, all ok. The battery and the load probe were not run again for that line.
- Reviewed by its author only. No second reviewer has read this branch.

**Decisions made** (each with what it costs if wrong)

1. Loading was fixed in the spirit of the plan's task 5, not to its letter. The plan reads every model a biome
   can spawn before the floor is built (11, 15 and 20 kinds of foe in the three biomes; a floor is built with
   only some of them). That would add 23
   to 174 MB of model files a floor against the 2,048 MB video memory cap, and what a floor is built with is
   read while it is built anyway. Instead the place, once built, reads what it can still need, from the tables
   the fights themselves use (`Enemy.brings`, `Enemy.model_ids`, `Breakable.looses`, `Pickup.MODELS`, the props
   named `fx_`). Cost: a new way of bringing a model into play that is not in those tables hitches again; it
   shows as a `model_read` line and fails `LOAD TEST play` in any self-played run that meets it.
2. Reading in the background (so the loading screen keeps moving) was not built. The plan makes it depend on a
   place taking over ten seconds on the owner's PC, which nobody has measured; the play log and its report
   now say it. Cost: on a slow disk a loading screen stands still for some seconds, as it always has.
3. The plan's "stalls" line in the load probe was not built: the probe stands still in each place, and under a
   software renderer every frame is over 250 ms. The count at the end of every self-played run does its work.
   Cost: `perf_test.bat` prints no verdict on stalls; the play log has them.
4. One commit for the whole hunt. `Main.gd`, `AutoBot.gd`, `PlayLog.gd`, `PlayLogRules.gd` and `README.md` each
   carry lines of several fixes, and only the final tree was tested. Cost: one fix cannot be undone alone
   without picking lines by hand.
5. The window's close button no longer ends the game at once: the game leaves by `Main.quit_game` (it saves,
   silences the sounds, waits 0.2 s, quits). Cost: if `quit_game` ever failed, the window would not close.
6. `Sfx.hush` is for good: after it nothing sounds again. It is only for the way out. Cost: none while nobody
   uses it for anything else.
7. The mutants of the exit test break the silence itself, not the ways out. Without the silence the engine
   reports something only in about 6 runs of 10, so a mutant there would pass or fail by chance. Cost: a way
   out that forgets the silence is caught about 6 times in 10 by one run of the test.
8. In the Dive the play log still says floor -1, as in the town; the report tells them apart by the
   `dive_enter` line. Cost: anyone reading the raw log must know it.
9. The saves' and the loading's self-tests are their own scenes (`saverules`, `loadrules`), not part of the old
   battery. Cost: the battery in `workspace_scripts/` does not run them; the scripts in `tools/ci/` do.

**Not done, and why**

- Most screens in windows of other shapes: only the title's menus and the HUD over the town were looked at.
  See "Next up" 9.
- Self-play that repeats exactly from a seed: frames are not of fixed length without a window, so two runs
  from one seed differ. Not needed for anything found.
- A typo checker could not be installed in the workspace (the install was refused), so the prose was read
  by its author's eye only.
- Everything that needs the owner's PC or more disk is where it was (see "Next up").

**What the next AI must know**

- A new foe that calls, splits or changes into another kind is covered if it does so through `Enemy.TYPES`
  (`summon` in an attack, `phase_summon`, `split`). Anything else that puts a model into play after a place is
  built has to be added to `Level.later_ids`, and `tools/ci/load_test.sh` will say so if it is forgotten and
  a run meets it.
- Chaos chosen at the Ordeal Board wakes the second hero in the town at once, and its five models are read at
  that moment: a pause at a menu. The play log writes it as `companion_wake`, not as a hitch.
- The self-play bot puts two foes of its own on a floor for its tests (a skeleton, a crab). They go through
  `AutoBot._own_foe` so that their models do not count as the game's hitches.
- The bot's status line now ends with `nodes=`, `objects=` and `orphans=`.
- What the engine reports at exit is partly chance. Twelve of the sweep's 33 runs ended clean before the fix.
- A `SceneTreeTimer` counts whole frames: one asked for 0.2 s fired after 0.19 s.
- `floor`, `hub_tier` and `level` come back from a save as decimal numbers; the game casts them where it reads.
- In the town the forge shows the hero's whole armour on a stand, so the town has read those models already;
  `read_later` there changes nothing today and is kept so that every place is entered the same way.
- The load probe reads The Fall and the Mines differently with and without stills: 11.45 and 17.78 million
  triangles when it saves stills, 11.94 and 18.25 million when it does not. The same code gave each pair
  twice, exactly; the other five places read the same either way, and so does a place probed alone. It is the
  probe, not the game: most likely because a place's seed is set before the fade-out, while the place before
  it is still running, and saving a still moves that by a frame (not checked further). Both pairs are under
  the cap of 19 million. See "Next up" 10.
- At 1920x1080 the Mines read 17.97 million triangles and 1,222 MB (17.78 and 1,120 at 1280x720): the picture
  size hardly moves the count. A 4K picture was not tried.

### 29 November 2026, evening · Claude, cloud session · branch `claude/phase-2-play-log`

Phase 2 of the plan, the part that needs no PC: implementation plan task 4, "Steps in the workspace". Built on
top of the phase 1 branch. Stopped with everything committed and the tree clean.

**Commit**: "Add the play log and the F9 flag key", on top of `0c336e4`.

**What it did to the game**

- The game writes down what happens while it is played, one JSON line an event: `launch`, `life_begin`,
  `floor_enter`, `hit_taken`, `death`, `boss_dead`, `stall` (a frame over 250 ms), `flag`, `quit`. The file is
  `ashroot_playlog.jsonl` in Godot's user folder. A self-test writes to its own file and never touches it.
- **F9**, or "Flag this moment (F9)" in the pause menu, saves a picture of the screen and marks the spot. From
  the menu, the menu closes first, so the picture shows the game.
- `tools/playlog_report.py <file>` prints deaths by floor, damage by source, minutes on each floor, stalls and
  flags. `play.bat` copies the log and the pictures into `playlogs\` when the game closes. `perf_test.bat` runs
  the load probe in a window and writes `perf_report.txt`.
- New files: `src/autoload/PlayLog.gd` (autoload), `src/core/PlayLogRules.gd` (scene `playlog`),
  `tools/ci/playlog_test.sh`, `tools/playlog_report.py`, `play.bat`, `perf_test.bat`, `.gitattributes`.
  Hooks, one line each: `Save.begin_life`, `Main._spawn_hero`, `Main.enter_floor`, `Main.on_hero_death`,
  `Dungeon.on_enemy_death`. The key is in `G.gd`, the button in `Screens.pause`.

**Tested** on the committed tree

- `PLAY TEST all: 7 run, 0 failed -> ok` without a window, and again under a software renderer, where the
  flag's picture is 1280x720. Before `PlayLog` existed the scene failed with "Identifier PlayLog not declared".
- Its mutants: 10 of 10 killed (each hook taken away in turn, the key, the button, the stall watch).
- The report on the test log: 1 death on floor 0 to the Goblin Scout, 136 damage in 2 hits, 3 flags.
- The whole battery again: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors, static audits 0 findings, 35 of 35 mutants killed, source identical afterwards. The shadow tests and
  the texture check still pass.
- Reviewed by its author only.

**Decisions made** (each with what it costs if wrong)

1. Task 4 was begun with the gates of tasks 1 and 3 still open: what is open there needs disk or the owner.
   Cost: as before, nothing yet proves a wiped workspace can be rebuilt.
2. `life_begin` is written in `Save.begin_life`, not in `Main.begin_life` as the plan said: every life passes
   through it, also the companion's and a self-test's. Cost: none known.
3. A `launch` line (version, date and time) was added. Without it two sessions cannot be told apart when the
   first ends without `quit`. Cost: none.
4. A hit is written as the health actually lost. The game's signal also fires for blows that did nothing and
   reports a killing blow at full strength; neither is damage taken. Cost: none known.
5. A flag's picture is named by date and time, not by seconds since launch as the plan said: a second session
   would have overwritten the first one's pictures. Cost: none.
6. F9 is caught in `PlayLog`, not in `Main`: it works in menus and on the title screen too, and `Main` carries
   one line less to merge. Cost: none known.
7. One `PLAY TEST` line a behaviour instead of the plan's single line, and the scene also runs without a
   window (all but the picture). Cost: none.
8. The .bat files take the game's output through Godot's `--log-file` (checked on Linux) and wait with
   `start /wait`. `play.bat` puts an empty `.gdignore` into `playlogs\` so Godot does not import the pictures.
   Cost: they have never run on Windows; a mistake there shows only on the owner's PC.

**Not done, and why**

- The steps on the owner's PC (see "Next up" 6): they need the owner.
- A new archive: about 6 GB of disk needed, 1.9 GB free.

**What the next AI must know**

- The log grows by about 100 KB an hour of play and is never trimmed.
- Under a software renderer every frame is a stall, so a rendered test log is full of `stall` lines. In a
  headless test the one real stall is the floor loading: about 1 second in one frame.
- A hero takes no damage while it falls into a floor (`Hero.St.CINEMATIC`). A test that hits the hero must
  wait for the landing first.
- An object freed in GDScript compares equal to `null`. Ask "was it found" before a call that may free it.

### 29 November 2026 · Claude, cloud session · branch `claude/phase-1-fit-graphics-card`

Phase 1 of the plan, "fit the graphics card", on the cloud line: implementation plan tasks 2 and 3, and the
git part of task 1. Stopped with everything committed and the tree clean.

**Commits** (on top of `c2e7a45`, the tag `v1.1.0-baseline`)

| Commit | What |
|---|---|
| `3417a37` | The plans of 29 November as text, and the workspace's 284 helper scripts as a record |
| `88f9e22` | The load probe: `src/core/PerfProbe.gd`, scene `perf`, `tools/ci/perf_shots.sh` |
| `0899e30` | Model textures in GPU formats: import defaults in `project.godot`, `tools/tex_modes.py`, `tools/ci/tex_quality.gd`, `data/tex_high_quality.json` |
| `cafd4d9` | Cheaper shadows through `Level.shadow_plan`; `src/core/ShadowRules.gd`, scene `shadowrules`, `tools/ci/shadow_rules.sh`; README and DESIGN |
| the next one | This file |

**What it did to the game.** No model, no source picture and no rule of play changed.

- Textures: all 369 model textures were stored lossless and went to the card uncompressed. They are in GPU
  formats now; the 90 colour maps that lost most in the plain format use the better one. Video memory: the
  small town of a new world took 3,653 MB before; the fully grown town takes 1,300 MB now.
- Shadows at High: the sun's in 2 passes out to 30 m (was 4 passes, 60 m); the lantern's and the lamps' on two
  half-spheres (was six sides). Medium: the sun's only. Low: none, as before.

**Measured** at High, 1280x720, software Vulkan. Triangles a frame, same views, only the shadows changed:

| Place | Before | After | Change |
|---|---|---|---|
| Lastlight, fully grown | 33,200,510 | 18,652,758 | -43.8% |
| Lastlight, new world | 27,309,133 | 14,287,284 | -47.7% |
| The Fall | 20,229,763 | 11,693,848 | -42.2% |
| Mines | 29,888,071 | 17,732,023 | -40.7% |
| Crimson Ossuary | 23,122,098 | 10,210,250 | -55.8% |
| Nave | 25,737,974 | 13,726,801 | -46.7% |
| Rootdeep | 26,723,768 | 10,796,446 | -59.6% |
| Root Throne | 19,528,577 | 13,075,181 | -33.0% |

Stills of those views before and after differ by 42.5 to 49.9 dB (PSNR). Looked at side by side: the town from
the gate, the Armourer's forge, the Rootdeep. No shadow ends early.

The gate run on the final code (each place from its own seed, so not the same foes as in the table above):
town 17,983,901 · fall 11,446,792 · mines 17,781,682 · ossuary 13,454,801 · nave 15,285,094 · rootdeep
11,055,478 · throne 12,659,671 triangles; video memory 1,061 to 1,495 MB. Budget: 19 million triangles and
2,048 MB. `PERF TEST all: 7 places, 0 over budget -> ok`.

**Tested** on the committed tree

- The whole battery: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors, static audits 0 findings, 27 of 27 claims true, 35 of 35 mutants killed, source identical afterwards.
- `SHADOW TEST all: 9 run, 0 failed -> ok`; its mutants 10 of 10 killed.
- `TEX TEST modes: 369 model textures, 0 not in a GPU format -> ok`. `TEX TEST quality: 249 colour maps, 0 under
  34 dB -> ok` (it said 90 under 34 dB before the better format; lowest then 29.8 dB, now 34.0).
- The probe without a renderer says `PERF TEST all: no renderer -> FAILED`, as it should.
- Reviewed by its author only. No second reviewer has read this branch.

**Decisions made** (each with what it costs if wrong)

1. Tasks 2 and 3 were done before task 1 was finished. The owner said to continue on the game, and task 1's
   restore drill needs disk that is not free. Cost: until that drill runs, nothing proves a wiped workspace can
   be rebuilt.
2. The models are held back from git by `.git/info/exclude`, not by `.gitignore`, because the repository is
   meant to hold every project file once there is room. Cost: a clone has no models until they are committed or
   the archive parts are unzipped over it.
3. The battery was run from the workspace's scripts, not from a portable `tools/ci/battery.sh`. Cost: another
   AI cannot run the whole battery yet, only the tests in the table above.
4. The other workspace scripts went to `workspace_scripts/`, not `tools/attic/` as the plan said. Cost: a rename.
5. A fresh copy gets its GPU formats from import defaults in `project.godot`, not from packed `.import` files as
   the plan said. Tried on one model in a sandbox, not yet on a whole fresh copy. Cost: a copy that skips
   README step 3 has normal maps stored as colour and none of the 90 better-format textures; `tex_modes.py
   check` says FAILED on such a copy.
6. The 34 dB floor for colour maps is the plan's number. 90 textures fell under it and take twice the size
   now: the import cache grew from 2,632 to 2,952 MB and a place takes 5 to 10% more video memory. Cost: if the
   plain format would have been good enough, that memory is spent for nothing.
7. The probe measures the town fully grown (hub tier 3), not the small town of a new world. Cost: none known;
   it is the heavier state of the same place.
8. Every place in the probe starts from its own seed. Without that the foes of a floor moved by whatever was
   measured before, and the Ossuary read 10.2 and then 13.9 million triangles. Cost: none known.
9. Added `--at-only=<places>` to the probe. Such a run ends `PERF TEST part`, which is not the gate. Cost: a
   part run taken for the gate.
10. Added the shadow self-tests, which the plan did not name: the probe only has a ceiling, so a shadow that
    stopped being cast would pass it. Cost: one more test to keep.
11. The plan's step "first write `shadow_plan` with the old values and expect the same numbers" was skipped. The
    old values were put back for one run in the grown town instead (33.2 million), and the mutants cover the
    four places that read the plan. Cost: none found.
12. The triangle cap is 19 million: the heaviest reading of any place, 18,652,758 in the grown town, rounded
    up. The plan's first guess was 18 million. Nothing was cut further to get under it. Cost: if the owner's
    card needs less, phase 2 shows it, and the choices (Medium as the default, fewer shadow casters, coarser
    level of detail) go to the owner with pictures.
13. The sun's reach is 30 m in the town too. The plan allowed 60 m there if shadows ended visibly early; in the
    stills they do not. Cost: a view not photographed might show it.
14. The branch is not merged into `main`. Cost: the next AI has to check out the branch.

**Not done, and why**

- Phase 1 on a fresh copy made from a new archive, and the new archive itself: about 6 GB of disk needed,
  1.9 GB free.
- The close-up pictures of each being before and after: the lossless state no longer exists in the workspace.
  The owner got the town before and after instead.
- The 122 models are not in git: 1.4 GB, same disk.
- GitHub: this session cannot create a repository.

**What the next AI must know**

- On a fresh copy: import, then `python3 tools/tex_modes.py apply`, then import again. The second import
  stores 90 textures in the better format and took 20 minutes on two cores.
- In a run of all seven places, a place's video memory includes textures of the places before it. Alone, the
  Mines read 1,031 MB; in the full run, 1,150 MB.
- The grown town read 18.65 million triangles in one run and 17.98 million in another: what moves at random
  there differs. The cap has room for both.
- The workspace's test copy at `/home/claude/accept` is patched and stale. Do not test in it.
