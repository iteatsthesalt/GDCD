# What the lists left, the game's side: implementation plan (8 December 2026)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Take up, from "Next up" 14 of `AI_HANDOFF.md`, what a player can meet or see: a burn that keeps the
settings whatever the disk does, no texture read from disk at the forge's press, tests for the three hooks of
the play log that nothing covers, the hero's shadow in the sun's sharp pass, and a mutant for four spots of
saving and leaving that have none.

**Architecture:** No new systems. Each task changes the code its finding names and adds tests to the rules
class and runner that already cover that area (`SaveRules` + `tools/ci/save_test.sh`, `LoadRules` +
`load_test.sh`, `PlayLogRules` + `playlog_test.sh`, `tools/ci/report_test.py`, `ShadowRules` +
`shadow_rules.sh`, the exit scenes of `AutoBot` + `exit_test.sh`). Tasks 3 and 4 are built on branches of
their own, in working trees of their own, while tasks 1, 2 and 5 follow one another.

**Tech Stack:** Godot 4.7.2 (GDScript), bash runners in `tools/ci/`, Python 3 for the report and the checks.

**Spec:** `AI_HANDOFF.md`, "Next up" 14; `docs/reviews_2026-12-07/deferred.md` (Final.2 to Final.5, 1.2, 1.7,
3.2, 3.3); `docs/reviews_2026-12-06/bughunt.md` (minor 11); `docs/reviews_2026-12-06/phase2.md` (M3, first
sentence); `docs/reviews_2026-12-06/phase1.md` (the minors on `Level.gd:159-160` and `RigLab.gd:77`). A task
names the findings it answers; the finding's own text is the requirement, and this plan adds only what the
finding leaves open.

**Not in this plan.** The tools' side of "Next up" 14 is the plan after this one: a runner with mutants for
the load probe's own rules, the runners' guard against a mutant left in the source, the gate at three seeds,
the small points on `perf_shots.sh` and `tex_modes.py`, and the battery as one command inside `tools/ci/`
("Next up" 5). Left alone on purpose: the `.bat` files, until they have run once on Windows (every change to
them here is one more thing nobody has run); the texture defaults of `project.godot`, which touch no texture
the game has today.

## Global Constraints

- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.
- Every new test is seen `FAILED` on the code as it is, for the reason its finding names, before the fix. The
  report quotes that line and the passing line after the fix. A test that pins what the code already does (the
  plan says so where it is one) is seen `FAILED` under its mutant instead.
- Every new test in a Godot rules class gets at least one mutant in its runner: a `sed` expression that breaks
  one line of game code and makes that test say `FAILED`. The runner's `mutants` mode must kill all, and none
  may say `DID NOT APPLY`.
- Godot is `/home/claude/tools/godot_bin` (4.7.2). Only one Godot may run on this machine, and other tasks of
  this plan run beside yours. Start every Godot and every `tools/ci/*.sh` runner through
  `/home/claude/audit/lock_run.sh <command> [arguments]`: it waits for its turn. Never start a second one
  beside it, and never call `lock_run.sh` from inside a command that is already under it.
- Never run `--import`, and add no script with a `class_name`: `.godot` in your tree is a link into another
  working tree, which must not learn of a class it does not have. A new script is loaded by its path.
- Work only in the working tree and on the branch your task names. `assets` and `.godot` there are links into
  another working tree: never write to them, never `git add` them. Never touch `/home/claude/ashroot` or a
  working tree that is not yours.
- A shell hook refuses commands over 500 characters or with more than 10 statement separators (`;`, `&&`, `||`,
  `|` and `\|` inside a grep pattern all count), heredocs and inline scripts (`python3 -c`). Write scripts with
  the Write tool into `/home/claude/tmp/lists_<task number>/` and run them from there.
- Commit with `git -C <your tree> add <the files you changed, by name>` and `git commit -F <message file>`.
  Never `git add -A` or `git add .`. Never push. Every commit message ends with the two attribution lines your
  own session's instructions give you: the `Co-Authored-By:` line that names the model you are, and
  `Claude-Session: https://claude.ai/code/session_01UxT4cyN7GE5cLs6tAUUruh`
- Follow the file you are in: tabs in `.gd`, typed variables, comments in plain words that say what and why.
- Where a sentence in `README.md`, `docs/DESIGN.md` or the tests table of `AI_HANDOFF.md` stops being true,
  change that sentence (a test count, a mutant count, what is read ahead). Touch no other part of
  `AI_HANDOFF.md`, and neither list of deferred points (`docs/reviews_*/deferred.md`): the controller writes
  those when the plan closes. `python3 tools/ci/docs_check.py`, `python3 tools/ci/report_test.py` and
  `python3 tools/ci/bat_check.py` must stay ok.
- Models are never reduced and no texture is made smaller.
- No API key and no e-mail address in any file or output.
- Change only what the task names. A defect you find outside it goes into your report, not into the diff.

## Review Focus

- A file that another program holds open on Windows (a virus scanner, a sync tool) at any step of a burn: only
  a directory in the file's place can stand in for it here. Every state a burn can leave must be walked on
  paper: no file the game reads may bring a burned world back, and nothing may destroy the only whole copy of
  a world that was not burned, or of the settings.
- Video memory with two heroes in the town: the textures read ahead for the forge's stand add to it, and the
  load probe plays one hero. What is added must be stated in megabytes of imported texture, not guessed.
- The sun's first pass on a real graphics card: it now covers more ground with the same shadow map, so what
  stands within three metres of the camera is drawn coarser while the hero is drawn sharper. Every run here is
  software-rendered; pictures of the same view before and after are the only evidence.
- The triangle cap of the load gate: moving the split moves casters between the sun's two passes. The town
  reads 17,359,281 of 19,000,000. The probe must be run on all seven places after the change.
- A long frame made on purpose, on a machine that also makes long frames of its own: the new stall test must
  not count a frame it did not make, must not fail when the machine adds stalls of its own, and must not fall
  into the two frames after a place is built.

---

### Task 1: A burn keeps the settings

Answers `docs/reviews_2026-12-07/deferred.md` Final.3, and 1.2 and 1.7.

**Tree and branch:** `/home/claude/fix_tree`, `claude/lists-game-side`.

**Files:**
- Modify: `src/autoload/Save.gd` (only `wipe()`, `_remove_burned_copies()` and their comments)
- Modify: `src/core/SaveRules.gd` (the test `burn_after_failed_write`; `_clean()`)
- Modify: `tools/ci/save_mutants.txt`
- Modify: `README.md` (section "Save file", if a sentence there stops being true), `AI_HANDOFF.md` (the row
  "The saved world" in the tests table, if a count changes)

**Interfaces:**
- Consumes: `Save.wipe()`, `Save.write()`, `Save._remove_burned_copies()`, `Save.read_from(path) -> String`,
  `Save._write_failed(step)`, `Save._dirty`, `Save.settings`, `SaveRules._put`, `_save_text(embers)`,
  `_burned_in(path, embers)`, `_block_set_aside(path)`, `_clean()`.
- Produces: no new function and no new test name. `wipe()` removes `<path>.tmp` before its write;
  `_remove_burned_copies()` removes `.bak`, `.launch` and `.launch.tmp` only.

What is wrong today: when the burn's write stops at its last step (the old save has given up its name, the new
world lies whole in `<path>.tmp`), `wipe()` removes `.tmp` with the copies of the burned world. If no later
write goes through before the game ends, the next launch finds nothing and begins a new world with default
settings. Before a burn's write, `.tmp` can only hold a world from before the burn; after it, only the new one.

- [ ] **Step 1: Change the test first.** In `burn_after_failed_write`, the last case (a directory at the save
  path, so the last rename fails): before `Save.wipe()` set `Save.settings["master"]` to 0.31 and
  `Save.settings["look"]` to 1.7 (the defaults are 0.85 and 1.0). After the directory is removed and
  `Save.read_from(path)` has run as the next launch, the test also requires: the status is `"stranded"`, the
  embers are not 111, `Save.settings["master"]` is 0.31 and `Save.settings["look"]` is 1.7. Its printed line
  says the status and both settings. The other three cases keep what they require.
- [ ] **Step 2: Run `/home/claude/audit/lock_run.sh tools/ci/save_test.sh`.** Expected:
  `SAVE TEST burn_after_failed_write: ... 'none' ... -> FAILED`, every other test ok.
- [ ] **Step 3: Change `Save.gd`.** In `wipe()`, after `_burning = true` and before `write()`: a file at
  `<path>.tmp` is removed; if it cannot be removed, `_write_failed("remove the copies of the burned world")`
  tells the play log and the burn goes on. `<path>.tmp` leaves the list of `_remove_burned_copies()`. Both
  comments say what lies in `.tmp` before and after a burn's write and why it goes before and stays after.
- [ ] **Step 4: Run the suite.** Expected: `SAVE TEST all: 30 run, 0 failed -> ok` and
  `SAVE TEST everything: -> ok`.
- [ ] **Step 5: Mutants in `tools/ci/save_mutants.txt`**, both for `burn_after_failed_write`: the removal
  before the write taken out (the third case must fail: the burned world comes back from `.tmp`); `.tmp` put
  back into the list of `_remove_burned_copies()` (the last case must fail). The mutant that today takes
  `.tmp` out of that list no longer applies: replace it. Run
  `/home/claude/audit/lock_run.sh tools/ci/save_test.sh mutants`. Expected: all killed, none `DID NOT APPLY`.
- [ ] **Step 6: `SaveRules._clean()`** also removes the empty directories under `user://` whose names begin
  with the self-test save's stem: a scene that dies between making one and removing it leaves it, and the next
  run then meets a directory where it puts a file (1.2, 1.7). No test: say in the report how you saw it work.
- [ ] **Step 7: Documents, the three Python checks, commit.**

### Task 2: No texture is read at the forge's press

Answers `docs/reviews_2026-12-07/deferred.md` Final.2, Final.4 and Final.5.

**Tree and branch:** `/home/claude/fix_tree`, `claude/lists-game-side`, after task 1.

**Files:**
- Modify: `src/actors/GearRig.gd` (one new static function), `src/world/Level.gd` (one new function),
  `src/world/Hub.gd` (its override), `src/core/Main.gd` (only `read_later()`)
- Modify: `src/core/LoadRules.gd` (`stand_ready`; the printed words of the `<place>_named` test)
- Modify: `tools/ci/load_mutants.txt`
- Modify: `docs/DESIGN.md` and `README.md` (the sentences on what is read ahead), `AI_HANDOFF.md` (the row
  "Loading" in the tests table, if a count changes)

**Interfaces:**
- Consumes: `GearRig.stand_rows(being_id) -> Array`, `GearRig.CLAD`, `Gear.SLOTS`, `Assets.texture(id)`,
  `Assets.textures`, `Assets._tex_cache`, `Level.later_ids()`, `Hub.later_ids()`, `Main.read_later()`,
  `Hub.forge_changed()`, `GearRig.stand(being_id, forms)`, `LoadRules._ok`, `_mark()`, `_read_since()`,
  `_list()`, `_assets()`.
- Produces:
  - `static func stand_textures(being_id: String) -> Array` in `GearRig.gd`: the ids of the textures the
    Armourer's stand can come to show for that being, each once: for every row of `stand_rows(being_id)` whose
    slot is in `Gear.SLOTS`, `skin_<asset>_t2_albedo`, `skin_<asset>_t2_orm` and `skin_<asset>_t2_normal`
    (those `Assets.textures` has), and the being's clad texture (`CLAD[being_id]["tex"]`) if it has one.
  - `func later_textures() -> Array` in `Level.gd` (the base gives `[]`), overridden in `Hub.gd`:
    `stand_textures` of every hero in the town, each id once.
  - `Main.read_later()` also reads every id of `level.later_textures()` with `Assets.texture(id)`.

What is wrong today: the stand is built again in the set of the hero played whenever the forge does something,
and it shows the next form of every piece. `GearRig.skin` reads three textures for a second form and the clad
texture for a third the first time each is needed. For the hero the town was built as, the stand's second forms
are read when the town is built; the clad texture is not, and nothing of the other hero's stand is: the first
reforge, and the first press after a swap (Tab), read textures from disk in the middle of play.
`Assets.texture` is not counted among the reads of models, so no test sees it (`skin_ready` looks in the cache
for that reason).

- [ ] **Step 1: Extend the test `stand_ready` first.** Before `main.enter_hub(false)`: for both beings (the
  one shown and its partner) every id that the stand can come to show is erased from `Assets._tex_cache`, as
  `skin_ready` does for its own (write the ids down in the test from `GearRig.stand_rows`, `Gear.SLOTS` and
  `GearRig.CLAD`; the test must not call the function it tests to learn what to want). After the town is built
  and before `main._swap()`: none of them may be missing from the cache. The test also requires that the list
  is not empty for either being and that every id in it is in `Assets.textures`. Its printed line gains: how
  many textures the stand can show for each of the two, and which were not read before the press. It keeps
  everything it requires today.
- [ ] **Step 2: Final.5 in the same test:** it puts back `Save.meta["last_life"]` as it found it.
- [ ] **Step 3: Run `/home/claude/audit/lock_run.sh tools/ci/load_test.sh quick`.** Expected:
  `LOAD TEST stand_ready: ... -> FAILED`, naming textures that were not read.
- [ ] **Step 4: Write `GearRig.stand_textures`, `Level.later_textures`, the override in `Hub.gd`, and the
  reading in `Main.read_later()`.** The comments above `Level.later_ids`, `Hub.later_ids` and `read_later` say
  that textures are read ahead too, which, and why.
- [ ] **Step 5: Run the suite in full** (`load_test.sh`, about nine minutes). Expected:
  `LOAD TEST all: 20 run, 0 failed -> ok` and the eight self-played runs with 0 models read in the middle of
  play.
- [ ] **Step 6: One mutant in `tools/ci/load_mutants.txt`** for `stand_ready`: the town's `later_textures`
  gives nothing. Run `load_test.sh mutants`. Expected: all killed, none `DID NOT APPLY`.
- [ ] **Step 7: Final.4.** The `<place>_named` test prints "%d of them carried by ..." of a count that in the
  town includes the stand's set: its words say what the count holds. No logic changes.
- [ ] **Step 8: Say in the report how many megabytes are read ahead more** in a town with two heroes and in a
  town with one: the sum of the imported files (`.godot/imported/*.ctex`, named in each texture's `.import`
  file) of the ids `later_textures` gives there, less those the town's build reads anyway.
- [ ] **Step 9: Documents, the three Python checks, commit.**

### Task 3: The play log's three hooks that nothing tests

Answers `docs/reviews_2026-12-06/phase2.md` M3 (first sentence) and `docs/reviews_2026-12-07/deferred.md`
3.2 and 3.3.

**Tree and branch:** `/home/claude/review_tree`, `claude/lists-game-side-log`.

**Files:**
- Modify: `src/core/PlayLogRules.gd`, `tools/ci/playlog_test.sh` (its mutant lines; the check of `quit`)
- Modify: `tools/ci/report_test.py` (one case)
- Modify: `README.md`, `AI_HANDOFF.md` (the rows "The play log" and "The report" in the tests table: counts)
- Not `src/autoload/PlayLog.gd`, `src/world/Dungeon.gd` or `tools/playlog_report.py`: every test here pins
  what the code already does. If one of them shows a defect, stop and report it.

**Interfaces:**
- Consumes: `PlayLog.event`, `PlayLog.frame_took`, `PlayLog._process`, `PlayLog._exit_tree`, `PlayLog.path`,
  `PlayLog.STALL_MS`, `PlayLog.BUILT`, `PlayLogRules._ok`, `_of(events, kind)`, `read_log()`, the scene
  "playlog" of `AutoBot` (it runs on floor 0, The Fall, whose boss is the Pit Warden: `G.FLOORS[0]["boss"]`),
  `Dungeon.boss_id`, `Enemy.is_boss`, the function `mutant` of `tools/ci/playlog_test.sh`.
- Produces: four tests named exactly `wired`, `boss_dead`, `quit` and `flag_once`; one case of
  `report_test.py` named `flag_shown`.

All five pin what the code does today: each is seen `FAILED` under its mutant, not before a fix.

- [ ] **Step 1: `wired`** (in `PlayLogRules`). A long frame becomes a stall through `PlayLog._process`, with
  no call of `frame_took` by the test. The test waits until no frame of a first drawing is pending
  (`PlayLog._unwatched == 0`), notes how many `stall` lines the log holds, stands the game still for 400 ms
  inside one frame (`OS.delay_msec(400)`), lets three frames pass, and requires at least one new `stall` line
  whose `ms` is 400 or more and whose `floor` is the floor it is on. Stalls of the machine's own in those
  frames do not fail it. Mutant: in `PlayLog._process`, the line `frame_took(float(now - _last_ms))` made
  `pass`.
- [ ] **Step 2: `boss_dead`** (in `PlayLogRules`). The boss of floor 0 (`is_boss`) is ended the way a fight
  ends a foe (damage through its own `hit`, enough of it); if he is not in the level until the hero reaches
  his room, the test brings that about first, and the report says how. The log gains exactly one `boss_dead`
  line and its `boss` is the dungeon's `boss_id`. Whatever the test changes in the save or the level that a
  later test of the scene reads is put back, or the test runs last: say which in the report. Mutant: the line
  `PlayLog.event("boss_dead", {"boss": boss_id})` deleted in `src/world/Dungeon.gd`.
- [ ] **Step 3: `flag_once`** (3.3, in `PlayLogRules`). Two lines of BUILT, one after the other, made and
  measured the way the test `first_draw` does it; a flag is saved inside the two frames of the first only.
  The first `first_draw` line carries `"flag": true`, the second carries no `flag`. Mutant: the line
  `_drawing_flag = false` in `PlayLog.event` deleted.
- [ ] **Step 4: `quit`** (in the runner). The scene prints the log's absolute path
  (`ProjectSettings.globalize_path(PlayLog.path)`) in a line of its own. After Godot has ended, the runner
  reads the last line of that file and prints `PLAY TEST quit: the last line of the log is '<kind>' -> ok`
  (`FAILED` unless the kind is `quit`), and its verdict counts it. Mutant: `event("quit")` in
  `PlayLog._exit_tree` made `pass`. The `mutant` function reads the runner's own line for this test.
- [ ] **Step 5: `flag_shown`** (3.2, in `tools/ci/report_test.py`). A log whose longest first drawing of a
  session is one that carries `"flag": true`: the report's line for that session shows the flag's mark. Seen
  `FAILED` with the mark taken out of the report by hand, and the report put back.
- [ ] **Step 6: Run `/home/claude/audit/lock_run.sh tools/ci/playlog_test.sh`**, then `playlog_test.sh
  picture`, then `playlog_test.sh mutants`, then `python3 tools/ci/report_test.py`. Expected: every test ok
  (the scene's count grows by three, the runner adds `quit`), every mutant killed, none `DID NOT APPLY`, and
  the report's suite ok with one more case.
- [ ] **Step 7: Documents, the three Python checks, commit.**

### Task 4: The hero's shadow in the sun's sharp pass

Answers `docs/reviews_2026-12-06/phase1.md`, the minors on `Level.gd:159-160` and `RigLab.gd:77`.

**Tree and branch:** `/home/claude/screens_tree`, `claude/lists-game-side-shadow`.

**Files:**
- Modify: `src/world/Level.gd` (`shadow_plan`, its comment, and the lines that set up the sun)
- Modify: `src/core/ShadowRules.gd`, `tools/ci/shadow_rules.sh` (its mutant lines)
- Modify: `docs/DESIGN.md` and `README.md` (the sentences on the sun's shadow), `AI_HANDOFF.md` (the row
  of the shadow suite in the tests table: counts)
- Not `src/world/RigLab.gd`: the lab's one light stays as it is.

**Interfaces:**
- Consumes: `Level.shadow_plan(quality) -> Dictionary` (`sun_passes`, `sun_reach`, `lantern`, `lamps`),
  `CameraRig.DIST` (4.0 m behind the hero), `ShadowRules._ok`, `ShadowRules.TESTS`, the test `plans` and the
  three tests of a place (`<place>_<quality>`), the function `mutant` of `tools/ci/shadow_rules.sh`.
- Produces: the key `"sun_near"` in every plan: how deep from the camera the first, sharpest pass of the sun's
  shadow goes, in metres (8.0 at every quality); the sun's `directional_shadow_split_1` is `sun_near /
  sun_reach`; one test named exactly `hero_pass`; `ShadowRules.TESTS` is 10.

What is wrong today: the sun's shadow is drawn in two passes to 30 m, and the engine's default ends the first
pass at a tenth of that, 3 m from the camera. The camera stands 4 m behind the hero, so his own shadow, and
that of everything he fights, is drawn in the coarse pass.

- [ ] **Step 1: Pictures of today's shadows first**, software-rendered, in which the hero stands lit by the
  sun with his shadow on the ground. The load probe's stills are one way
  (`/home/claude/audit/lock_run.sh tools/ci/perf_shots.sh 2 6 /home/claude/tmp/lists_4/before town,fall`,
  about ten minutes; the runner's header says what it needs); any other still the project already knows how
  to make of the hero in play will do, if it shows his shadow closer. Keep the folder.
- [ ] **Step 2: Write the test `hero_pass`** in `ShadowRules.gd` and raise `TESTS` to 10: at every quality
  whose plan has sun passes, `sun_near` is at least `CameraRig.DIST + 3.0`, and in a place built at that
  quality the sun's `directional_shadow_split_1 * directional_shadow_max_distance` equals `sun_near` (within
  0.01). Its line names the depth of the first pass and the hero's distance.
- [ ] **Step 3: Run `/home/claude/audit/lock_run.sh tools/ci/shadow_rules.sh`.** Expected:
  `SHADOW TEST hero_pass: ... -> FAILED` (the first pass ends at 3 m), and `SHADOW TEST all` FAILED.
- [ ] **Step 4: `Level.gd`.** `shadow_plan` gives `"sun_near": 8.0` at every quality; the sun's first split
  is set from it; the comment of `shadow_plan` explains the key in the words of the others. The test `plans`
  also holds `sun_near` between `CameraRig.DIST + 3.0` and half of `sun_reach`.
- [ ] **Step 5: The rule on spot lights.** The three tests of a place also count `SpotLight3D`: none in a
  place casts a shadow at any quality, and the line of a place that has one names it. (`Dungeon.gd` makes one,
  a shaft of light.) If one does cast today, stop and report it.
- [ ] **Step 6: Run the suite.** Expected: `SHADOW TEST all: 10 of 10 run, 0 failed -> ok`.
- [ ] **Step 7: Mutants in `tools/ci/shadow_rules.sh`:** `sun_near` made 2.0 (`hero_pass`); the line that
  sets the first split deleted (`hero_pass`); a spot light in a place made to cast (the place's test). Run
  `shadow_rules.sh mutants`. Expected: all killed, none `DID NOT APPLY`.
- [ ] **Step 8: The same pictures after the change** into `/home/claude/tmp/lists_4/after`. That run is the
  load probe on those places too: the report sets its readings beside those of 7 December (town 17,359,281
  triangles a frame and 1,283 MB; fall 10,995,402 and 1,134), names the two pictures that show the hero's
  shadow best before and after, and says what you see in them. The cap is 19,000,000 triangles a frame. If
  the town goes over it, try 7.0 for `sun_near` (the least the tests allow) and say so; if that is over too,
  stop and report. The probe on all seven places holds the one Godot for 25 minutes: the controller runs it
  after this task, not you.
- [ ] **Step 9: Documents, the three Python checks, commit.** The pictures are not committed.

### Task 5: Four spots of saving and leaving get a mutant

Answers `docs/reviews_2026-12-06/bughunt.md` minor 11.

**Tree and branch:** `/home/claude/review_tree`, `claude/lists-game-side-log`, after task 3 and after the
controller has merged task 1 into that branch.

**Files:**
- Modify: `src/core/SaveRules.gd`, `tools/ci/save_mutants.txt`
- Modify: `src/core/AutoBot.gd` (one more way out for the exit suite), `tools/ci/exit_test.sh`
- Modify: `README.md`, `AI_HANDOFF.md` (the rows "The saved world" and "Leaving" in the tests table: counts)
- Not `src/autoload/Save.gd` or `src/core/Main.gd`: every test here pins what the code already does. If one
  of them shows a defect, stop and report it.

**Interfaces:**
- Consumes: `Save.write()`, `Save.load_game()`, `Save.notification(what)`, `Save._dirty`, `Save.TEST_PATH`,
  `SaveRules._ok`, `_put`, `_save_text`, `_trouble_lines(step)`, `_clean()`, the test `closing` as a model;
  in `tools/ci/exit_test.sh` the functions `way_out` and `mutant` and the ways out it has (`menu`, `bot`,
  `paused`, `long`); `Main.quit_game()`; the line `EXIT TEST hushed` that the game prints as it leaves.
- Produces: three tests of the save named exactly `torn_write`, `clean_start` and `leaving`; one more way out
  of the exit suite named `close`, judged by the game's own `EXIT TEST hushed` line.

All four pin what the code does today: each is seen `FAILED` under its mutant, not before a fix.

- [ ] **Step 1: `torn_write`.** A new save that does not read back whole never takes the save's place: after
  such a write the file at the save path still holds what it held, `Save._dirty` is still true, and the play
  log has one `save_trouble` line whose step begins "write the new save whole". How the test makes a write
  that does not read back is yours to choose and to say: a value in `Save.data` that `JSON.stringify` writes
  and the parser does not take back, if 4.7.2 has one, is the smallest; the file-size limit that
  `tools/ci/playlog_test.sh` uses for its test `unwritten` is the other. Mutant: in `Save.write()`,
  `if not stored or _parse(fresh_copy) == null:` made `if false:`.
- [ ] **Step 2: `clean_start`.** With a whole save that holds 555 at the self-test's path, `Save.load_game()`
  in a self-test that was not started with `--at-keep-save` reads nothing: the status is `"none"` and the
  embers are not 555. (The scene "saverules" is not started with it.) Mutant: the line
  `if G.autotest and not OS.get_cmdline_user_args().has("--at-keep-save"):` made `if false:`.
- [ ] **Step 3: `leaving`.** As `closing`, for the tree being left: a change marked and not yet written is on
  disk after the save's own handler has been called with `Node.NOTIFICATION_EXIT_TREE`. Call the script's
  handler, `Save._notification(...)`, not `Save.notification(...)`: the second would also run the engine's own
  leaving of the tree on a node that stays in it (it stops being processed). The test's line says that the
  handler was called as the engine calls it. Mutant: ` or what == NOTIFICATION_EXIT_TREE` taken out of
  `Save._notification`.
- [ ] **Step 4: The way out `close`** in the exit suite: the window's close button. A scene of `AutoBot`
  sends the tree the close request (`get_tree().notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)`, or what
  4.7.2 takes for it: say which) while sounds play, and does nothing more. The game must leave the way the
  menu's Quit does: `EXIT TEST hushed: Sfx left the tree hushed -> ok`, exit status 0. Mutant: the line
  `get_tree().set_auto_accept_quit(false)` deleted in `src/core/Main.gd` (the tree then quits at once, not
  hushed).
- [ ] **Step 5: Run** `/home/claude/audit/lock_run.sh tools/ci/save_test.sh`, then `save_test.sh mutants`,
  then `exit_test.sh`, then `exit_test.sh mutants`. Expected: every test ok (the save's count grows by
  three, the exit suite's by one), every mutant killed, none `DID NOT APPLY`.
- [ ] **Step 6: Documents, the three Python checks, commit.**

## After the review of the whole branch

All five tasks were built, each read by a second agent; the branch as a whole was read by a third (no critical
or important finding) and merged into `main` on 9 December. Where the work differs from the text above, a
ruling in the plan's ledger decided it, and `AI_HANDOFF.md` (the log of 9 December, "Decisions made") lists
them all. The ones that change what this plan says:

- **Task 3, `flag_once`**: the scenario above cannot fail under its mutant. The test builds a second place
  inside the two frames of the first one, after a flag saved in its first frame, and asks for one `first_draw`
  line, the second one's, with no flag.
- **Task 4**: the first shadow pass of 8 m was built (`claude/lists-game-side-shadow`, `ab6bfc2`) and not
  merged: it costs the town 1,456,883 triangles a frame (17,359,281 to 18,816,164, 1% under the cap) and
  showed no gain in the pictures made by the software renderer here. Only the spot-light rule was merged. The
  choice is the owner's ("Decisions waiting" 14 in `AI_HANDOFF.md`); that branch no longer merges cleanly.
- **Task 5, step 4**: the way out `close` was there already (scene `quitclose`); it asked the nodes only. The
  scene now asks for the close as a real window does in 4.7.2 (the nodes' notification, then the root
  window's `close_requested`), and the exit suite keeps its eleven tests.
- Tasks 2 and 5 were built in working trees of their own, task 3 beside them; each was merged into
  `claude/lists-game-side` when its review was clean.
