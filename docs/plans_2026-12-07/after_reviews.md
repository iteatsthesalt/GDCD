# After the reviews: implementation plan (7 December 2026)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Take up what the review fixes left that a player or the owner's first run on the PC can meet: a
copy of the save made at launch, what Continue remembers, the first drawing of a place in the play log, the
last reads from disk in the middle of play, `.bat` files that cannot say ok over something old, and the
screens in windows of other shapes.

**Architecture:** No new systems. Each task changes the code its finding names and adds tests to the rules
class and runner that already cover that area (`SaveRules` + `tools/ci/save_test.sh`, `PlayLogRules` +
`playlog_test.sh`, `tools/ci/report_test.py`, `LoadRules` + `load_test.sh`, `tools/ci/bat_check.py`). Task 6
adds one test scene, one rules script and one runner for the screens.

**Tech Stack:** Godot 4.7.2 (GDScript), bash runners in `tools/ci/`, Python 3 for the report and the checks,
Windows batch files that cannot be run here.

**Spec:** `docs/reviews_2026-12-06/bughunt.md` (findings 6, 7 and 9), `docs/reviews_2026-12-06/deferred.md`
(the points each task names) and `AI_HANDOFF.md`, "Next up" 9 and 14. A task names the findings it answers;
the finding's own text is the requirement, and this plan adds only what the finding leaves open.

## Global Constraints

- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.
- Every new test is seen `FAILED` on the code as it is, for the reason its finding names, before the fix. The
  report quotes that line and the passing line after the fix. A test that pins what the code already does (the
  plan says so where it is one) is seen `FAILED` under its mutant instead.
- Every new test in a Godot rules class gets at least one line in its runner's mutant list: a `sed` expression
  that breaks one line of game code and makes that test say `FAILED`. The runner's `mutants` mode must kill all.
- Godot is `/home/claude/tools/godot_bin` (4.7.2). Only one Godot may run on this machine. Start every Godot and
  every `tools/ci/*.sh` runner through `/home/claude/audit/lock_run.sh <command> [arguments]`. Never start a
  second one, and never call `lock_run.sh` from inside a command that is already under it.
- Never run `--import`, and add no script with a `class_name`: `.godot` in this tree is a link into another
  working tree, which must not learn of a class it does not have. A new script is loaded by its path.
- Work only in `/home/claude/fix_tree` (branch `claude/after-reviews`). `assets` and `.godot` there are links
  into another working tree: never write to them, never `git add` them. Never touch `/home/claude/ashroot`.
- A shell hook refuses commands over 500 characters or with more than 10 statement separators (`;`, `&&`, `||`,
  `|` and `\|` inside a grep pattern all count), heredocs and inline scripts (`python3 -c`). Write scripts with
  the Write tool into `/home/claude/tmp/next_<task number>/` and run them from there.
- Commit with `git -C /home/claude/fix_tree add <the files you changed, by name>` and `git commit -F <message
  file>`. Never `git add -A` or `git add .`. Never push. Every commit message ends with the two attribution
  lines your own session's instructions give you: the `Co-Authored-By:` line that names the model you are, and
  `Claude-Session: https://claude.ai/code/session_01UxT4cyN7GE5cLs6tAUUruh`
- Follow the file you are in: tabs in `.gd`, typed variables, comments in plain words that say what and why.
- Where a sentence in `README.md`, `docs/DESIGN.md` or the tests table of `AI_HANDOFF.md` stops being true,
  change that sentence (a test count, a new line of the play log, a new file beside the save).
  `python3 tools/ci/docs_check.py`, `python3 tools/ci/report_test.py` and `python3 tools/ci/bat_check.py` must
  stay ok.
- No API key and no e-mail address in any file or output.
- Change only what the task names. A defect you find outside it goes into your report, not into the diff.

## Review Focus

- A power cut in the middle of a write, or of the copy made at launch: it cannot be made here. Only the order
  of steps can be reasoned about: at every moment one whole save must lie under a name the next launch reads.
- Burned is for good: no file the game reads may bring a burned world back. The copy made at launch is a new
  place where one could hide.
- Windows file semantics (a rename onto an existing file, a file another program holds open) and the `.bat`
  files as `cmd.exe` runs them: cannot be run here; every step must check its result.
- A save the PC line's game wrote, read by this game: its shape is not known here. Nothing this plan adds may
  destroy a file it did not read whole.
- The first drawing on a real graphics card (shaders are compiled then): every run here is software-rendered.
  The new line must say what it measures and no more.

---

### Task 1: A copy of the save made at launch; burned stays burned

Answers `bughunt.md` finding 7 and `deferred.md` O1 and Final.1.

**Files:**
- Modify: `src/autoload/Save.gd`
- Modify: `src/core/Main.gd` (only `save_notice()`)
- Modify: `src/autoload/PlayLog.gd` (only the header's words on `save_trouble`)
- Modify: `src/core/SaveRules.gd`, `tools/ci/save_test.sh`, `tools/ci/save_mutants.txt`
- Modify: `src/core/AutoBot.gd` (only the one line the second launch prints, step 4)
- Modify: `README.md` (section "Save file"), `AI_HANDOFF.md` (the row "The saved world" in the tests table)

**Interfaces:**
- Consumes: `Save.read_from(path) -> String`, `Save._parse(path)`, `Save.write()`, `Save.wipe()`,
  `Save.load_game()`, `Save._write_failed(step)`, `Save.load_status`, `SaveRules._ok(bot, test, good, detail)`,
  `SaveRules._put(path, text)`, `SaveRules._text(path)`, `SaveRules._save_text(embers)`,
  `SaveRules._holding(embers)`. In the suite "a save that holds 111" is one whose `bank.embers` is 111.
- Produces: `Save.keep_launch_copy(path: String) -> bool`; the file `<save path>.launch`; the value
  `"from_launch"` of `Save.load_status`; five tests named exactly `launch_copy`, `launch_copy_kept`,
  `burn_launch`, `burn_after_failed_write`, `tmp_beside_save`; the line `SAVE TEST launch_made` in the second
  launch of `tools/ci/save_test.sh`.

- [ ] **Step 1: Write the five tests in `SaveRules.gd`** and add them to `SaveRules.all`.
  - `launch_copy`: a save that holds 111 is written; `Save.keep_launch_copy(path)` is true and
    `<path>.launch` parses and holds 111. Then saves that hold 222 and 333 are written (the save holds 333,
    `.bak` 222), and `{ torn` is put at the save path and at `<path>.bak`: `Save.read_from(path)` gives 111, its
    status is `"from_launch"`, and both torn texts still lie in the folder under other names.
  - `launch_copy_kept`: with a whole `<path>.launch` that holds 111 and `{ torn` at the save path,
    `keep_launch_copy` is false and `.launch` still holds 111. Then with a whole save that holds 222 and
    `<path>.launch.tmp` made a directory (the copy cannot be written), `keep_launch_copy` is false and
    `.launch` still holds 111.
  - `burn_launch`: a save that holds 111, its `.bak` and a `.launch` exist; after `Save.wipe()` neither `.bak`
    nor `.launch` exists.
  - `burn_after_failed_write` (O1): as `burn_launch`, but `<path>.tmp` is a directory while `wipe()` runs, so
    its write fails; the directory is removed and `Save.write()` goes through: no file in the folder that the
    game reads (`path`, `.tmp`, `.bak`, `.launch`) holds 111.
  - `tmp_beside_save` (Final.1, a pin): a whole save that holds 222 and a whole `<path>.tmp` that holds 333:
    `read_from` gives 222 and `"ok"`.
- [ ] **Step 2: Run `/home/claude/audit/lock_run.sh tools/ci/save_test.sh`** and see the first four say
  `FAILED` (`tmp_beside_save` says ok: it is a pin).
- [ ] **Step 3: Change `Save.gd`.**
  - `keep_launch_copy(path)` copies a save that parses to `<path>.launch`: the copy is written beside it
    (`<path>.launch.tmp`), checked to parse, and only then takes the old copy's place. Every step is checked.
    When one fails the old `.launch` stays as it was, `_write_failed("keep a copy of the save at launch")` tells
    the play log, and the function returns false. A save that does not parse is never copied.
  - `load_game()` calls it when `read_from` said `"ok"`, and only then.
  - `read_from` uses a whole `<path>.launch` when the save, `<path>.tmp` and `<path>.bak` gave no world; its
    status is `"from_launch"`. Every other case keeps the status it has today. A `.launch` that does not parse
    is passed over and left where it is: it is the game's own copy, and the next good launch replaces it.
  - `wipe()`: `.bak` and `.launch` are removed once the write of the new world has gone through, also when
    it goes through only at a later try.
  - The comment above `load_status` and the one above `read_from` say the new status and the new file.
- [ ] **Step 4: `Main.save_notice()`** shows a true sentence for `"from_launch"` (the save and the copy from
  before could not be read; the world is as it was when the game was last started), and the launch's
  `save_trouble` line carries the status as it does for the others. In the second launch of the runner (the
  one started with `--at-keep-save`) the game prints `SAVE TEST launch_made: ... -> ok` when
  `<save path>.launch` parses, `FAILED` when it does not; the runner prints the line and counts a missing or
  `FAILED` line as a failure of `two_launches`.
- [ ] **Step 5: Mutants.** One line in `tools/ci/save_mutants.txt` for each of the five tests (for
  `tmp_beside_save`: `read_from` prefers `.tmp`), and one that takes the call out of `load_game`, killed by
  `launch_made`: for that line the mutants mode starts the two launches.
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/save_test.sh` ends
  `SAVE TEST all: 24 run, 0 failed -> ok` and `SAVE TEST everything: -> ok`;
  `/home/claude/audit/lock_run.sh tools/ci/save_test.sh mutants` kills every line.
- [ ] **Step 7: Documents, then commit.**

*Amended on 7 December, after this task's review (the rulings are in the plan's ledger).* Two more tests were
made, `launch_copy_stranded` and `told_later`: the suite has 26. `<save path>.launch.tmp` is a file the game
reads too: a whole one is the newest copy made at launch and is used before `.launch`, because this code
never renames onto a file that exists and the old copy must give up its name before the new one takes it. A
burn removes `.bak`, `.launch` and `.launch.tmp` right after its write, whether or not that write went
through, and again when a later write goes through. A step that fails before the play log has its file is
kept and told once the log can take it.

### Task 2: What Continue remembers

Answers `bughunt.md` finding 6.

**Files:**
- Modify: `src/core/SaveRules.gd`, `tools/ci/save_test.sh`, `tools/ci/save_mutants.txt`
- Modify: `src/core/AutoBot.gd` (only what the two launches of the runner need)
- Modify: whichever of `src/world/Dungeon.gd`, `src/world/Hub.gd`, `src/autoload/Save.gd` the new tests prove
  wrong, and nothing else in them
- Modify: `AI_HANDOFF.md` (the row "The saved world")

**Interfaces:**
- Consumes: `SaveRules._build_world()` (the fixture), the test `second_launch` (it reads the fixture back from
  its file and continues the saved life on the third floor, `floor_index` 2), `Save.add_chaos_lord(lord)`,
  `Save.lords_on(floor)`, `Save.pits_on(floor)`, `Save.monuments_on(floor)`, `Dungeon._world_memory()`,
  `<save path>.launch` from Task 1.
- Produces: the test `world_memory` (27 tests in the suite: Task 1 left 26), the line `SAVE TEST seed_kept` in
  the second launch of the runner.

- [ ] **Step 1: Write `world_memory`** inside the flow of `second_launch`, after the life was continued: on
  the continued floor stand one foe that carries the saved lord (its kind and level those of the save), one
  corpse whose `pit` is the saved pit, and the saved monument at its place with its name. The detail says what
  was found of each. Run the suite and see it `FAILED` on the fixture as it is (its lord, pit and monument are
  on floors 1, 0 and 4, and its lord says `kind` where the game reads `type`).
- [ ] **Step 2: Make the fixture what the game writes.** The lord, the pit and the monument get the keys the
  game itself writes (`Dungeon.gd`, where it calls `Save.add_chaos_lord` and appends to `pits` and
  `monuments`), lie on the continued floor, and the lord's kind is not the default `goblin`. Whatever of
  `world_memory` still fails is the game's: fix the game, not the test.
- [ ] **Step 3: The runner's two launches.** The comment and the flags must agree (today both launches run
  `--at-god` and the comment says "a mortal life"). The second launch must keep the first one's world: its
  `--at-seed` may seed the bot's own choices but not replace the saved world's seed. At its end the second
  launch prints `SAVE TEST seed_kept: ... -> ok` when `Save.world["seed"]` equals the seed in
  `<save path>.launch` (the first launch's save, copied when the second began), `FAILED` when not. See it
  `FAILED` first; the runner prints the line and counts a missing or `FAILED` line as a failure of
  `two_launches`.
- [ ] **Step 4: Mutants.** At least: `Save.lords_on` gives nothing; `_world_memory` reads `kind`; the pit's
  corpse is not spawned.
- [ ] **Step 5: Verify.** `/home/claude/audit/lock_run.sh tools/ci/save_test.sh` ends
  `SAVE TEST all: 27 run, 0 failed -> ok` and `SAVE TEST everything: -> ok`; the mutants mode kills every line.
- [ ] **Step 6: Documents, then commit.**

### Task 3: The play log records the first drawing of a place

Answers `deferred.md` 2.1, 3.1 and 3.2.

**Files:**
- Modify: `src/autoload/PlayLog.gd` (and its header, which lists the lines)
- Modify: `src/core/PlayLogRules.gd`, `tools/ci/playlog_test.sh`
- Modify: `tools/playlog_report.py`, `tools/ci/report_test.py`
- Modify: `README.md` (the play log), `AI_HANDOFF.md` (the rows "The play log" and "The play-log report")

**Interfaces:**
- Consumes: `PlayLog.event(kind, data)`, `PlayLog.frame_took(ms)`, `PlayLog.BUILT`, `PlayLog._unwatched`,
  `PlayLog.flag()`, the tests and helpers of `PlayLogRules`, the made-up logs of `report_test.py`.
- Produces: the play-log line `first_draw {after, frame_ms, next_ms, floor}`: `after` is the kind of the line
  that was written when the place was built (one of `PlayLog.BUILT`), `frame_ms` the whole frame in which it
  was built, `next_ms` the frame after it, both in real time. Tests named exactly `first_draw` (in
  `PlayLogRules`) and `first_draw`, `title_reads`, `still_running` (in `report_test.py`).

- [ ] **Step 1: Write `PLAY TEST first_draw`.** After a floor is entered, exactly one `first_draw` line
  follows its `floor_enter`, with `after` equal to `floor_enter`, `frame_ms` not smaller than that line's
  `build_ms` and `next_ms` not negative; no `stall` line was written for those two frames; a flag (F9) writes
  no `first_draw`. See it `FAILED`.
- [ ] **Step 2: Change `PlayLog.gd`.** The two frames after a line of `BUILT` are measured and written as one
  `first_draw` line when the second has passed. They are still not stalls. When a second line of `BUILT` comes
  before the two frames have passed, one `first_draw` is written, for the later one. The frame a flag saves its
  picture in is let pass as before and writes nothing.
- [ ] **Step 3: The report.** "Loading" shows for each place its two first frames beside the time it took to
  appear, and names the longest `next_ms` of the session with its place. A log without `first_draw` lines (an
  older game) reads as before. `REPORT TEST first_draw` checks both.
- [ ] **Step 4: Two riders in the report.** `title_reads` (3.1): a `model_read` written while the player was
  on the title or in a lab is not counted "in the middle of play". `still_running` (3.2): a session without a
  `quit` line is not said to have been cut off or crashed when it may still be running; the sentence names all
  three. Each is seen `FAILED` first.
- [ ] **Step 5: Mutants** for `first_draw` in the play log's runner (at least: the line is never written; it
  is written for a flag's frame).
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/playlog_test.sh` ends with every test ok,
  its `mutants` mode kills every line, and `python3 tools/ci/report_test.py` ends
  `REPORT TEST all: 17 run, 0 failed -> ok`.
- [ ] **Step 7: Documents, then commit.**

*Amended on 7 December, after this task's review (the rulings are in the plan's ledger).* A `first_draw`
line carries one more field, `"flag": true`, only when a flag's picture was saved inside its two frames: a
player who presses F9 at a freeze right after a loading screen flags that very drawing, so the line is kept
and says so. The header of `PlayLog.gd` says what was seen of where the first drawing falls (with the
software renderer, in the frame after the build) and that a real graphics card is not known. The wait of the
older test `menu_sharp` was lengthened for a slow renderer; its assertion is as it was.

### Task 4: Nothing is read from disk in the middle of play, the rest

Answers `bughunt.md` finding 9 and `deferred.md` O3.

**Files:**
- Modify: `src/core/Main.gd` (only where the second hero is woken), `src/world/Level.gd` (only what a place
  reads ahead), `src/actors/GearRig.gd` (only where a patched piece gets its skin)
- Modify: `src/core/LoadRules.gd`, `tools/ci/load_test.sh`, `tools/ci/load_mutants.txt`
- Modify: `AI_HANDOFF.md` (the row "Loading")

**Interfaces:**
- Consumes: what a place reads ahead (`Level.later_ids()` and `read_later()`), `Enemy.brings`, `Assets.reads`,
  `Assets._tex_cache`, the tests and helpers of `LoadRules`.
- Produces: three tests named exactly `partner_ready`, `skin_ready`, `loosed_ready`.

- [ ] **Step 1: Write the three tests in `LoadRules.gd`.**
  - `partner_ready` (finding 9, second point, and O3): the second hero is woken in the town after the town was
    built (Chaos chosen at the Ordeal Board); one of its pieces is then mended at the Armourer: no model is read
    from disk (`Assets.reads` stays empty).
  - `skin_ready` (third point): before a broken piece is patched at a well, the three textures of its
    second-form skin are already in `Assets._tex_cache`.
  - `loosed_ready` (first point): a kind that a breakable can loose has what `Enemy.brings` names for it among
    what the place read ahead.
  See each `FAILED` for its reason. A test that says ok at once on the code as it is goes into the report with
  the reason, and gets its mutant all the same.
- [ ] **Step 2: Fix** what each test names, where the finding points.
- [ ] **Step 3: Mutants**, one for each test.
- [ ] **Step 4: Verify.** `/home/claude/audit/lock_run.sh tools/ci/load_test.sh` ends with 19 tests ok, its 8
  self-played runs without a script error and `LOAD TEST play: 0 models read from disk in the middle of play
  -> ok` in each; the mutants mode kills every line.
- [ ] **Step 5: Documents, then commit.**

### Task 5: The .bat files cannot say ok over something old

Answers `deferred.md` 7.2, 7.3, 7.6 and 7.7.

**Files:**
- Modify: `play.bat`, `perf_test.bat`, `tools/ci/bat_test.bat`, `tools/ci/bat_check.py`
- Modify: `AI_HANDOFF.md` (the two rows on the `.bat` files, and "Next up" 6 where it counts the cases)

**Interfaces:**
- Consumes: `tools/ci/bat_check.py` (it reads the files and prints `BAT TEST` lines), the labels and the
  stand-in `fake_godot.exe` of `tools/ci/bat_test.bat`.
- Produces: three checks in `bat_check.py` named exactly `copy_checked`, `old_report_checked`, `delayed_off`;
  two cases in `bat_test.bat` named exactly `stale_copy` and `stale_report` (ten cases).

- [ ] **Step 1: Write the three checks in `bat_check.py`** and see each `FAILED` on the files as they are.
  - `copy_checked` (7.2): in `play.bat` the line that copies the play log is followed, before any other
    command, by a test of `errorlevel` that leaves for the "not copied" text, and no line deletes the copy
    before it is made.
  - `old_report_checked` (7.3): in `perf_test.bat` each line that deletes an earlier run's report is followed
    by a test that the file is gone, which says in plain words that the old report could not be removed and
    ends the file with a result that is not 0 before anything runs.
  - `delayed_off` (7.6): the first `setlocal` of `tools/ci/bat_test.bat` turns delayed expansion off.
- [ ] **Step 2: Change the three files** so that the checks say ok. In `bat_test.bat` the folder premise uses
  `%ComSpec%` where it uses `%SystemRoot%\notepad.exe` (7.7), and two cases are added: `stale_copy` (the copy
  of the play log cannot be replaced: `play.bat` says the copy failed and does not print its success text) and
  `stale_report` (an earlier `perf_report.txt` cannot be deleted: `perf_test.bat` says so and ends with 1).
- [ ] **Step 3: Walk every changed line through `cmd.exe`'s rules** in the report: what it does when things
  go right and when they go wrong, and what `errorlevel` is at that point. Nothing here can run these files.
- [ ] **Step 4: Verify.** `python3 tools/ci/bat_check.py` ends `BAT TEST all: 4 files, 0 failed -> ok` with the
  three new lines among its output; every line of the three files still ends in CR LF and is ASCII.
- [ ] **Step 5: Documents, then commit.**

### Task 6: The screens in windows of other shapes

Answers `AI_HANDOFF.md`, "Next up" 9.

**Files:**
- Create: `src/core/ScreenRules.gd` (no `class_name`), `tools/ci/screens_test.sh`, `tools/ci/screens_mutants.txt`
- Modify: `src/core/AutoBot.gd` (a scene `screens` that loads the rules by path)
- Modify: whichever scripts under `src/ui/` and `src/core/` the rules or the pictures prove wrong
- Modify: `README.md` and `AI_HANDOFF.md` (a row for the new runner; "Next up" 9)

**Interfaces:**
- Consumes: the menus `Main` opens (`open_beings()`, `open_memorial()`, `open_stars(true)`, `open_settings()`,
  `close_all()`, the pause menu, the forge at the Armourer, the death screen), the HUD, the bot's picture
  route (`--at-shots=<dir>`), the engine's `--resolution WxH`.
- Produces: the scene `screens`; the lines `SCREEN TEST <screen>_<shape>` and the summary
  `SCREEN TEST all: <n> run, <k> failed -> ok|FAILED`; `tools/ci/screens_test.sh` (the rules at every shape,
  without a window), `tools/ci/screens_test.sh mutants`, and `tools/ci/screens_test.sh pictures <dir>` (one
  picture a screen and shape; it needs xvfb and Mesa's software Vulkan).

- [ ] **Step 1: The shapes and the screens.** Shapes: 4:3 (960 x 720), 16:9 (1280 x 720), 21:9 (1680 x 720).
  Screens: the pause menu, the settings, the beings, the memorial, the stars, the forge, the death screen, the
  HUD in the town, and the HUD on a floor with a foe locked on and a boss's bar shown. Find out first how a
  run without a window takes a shape (`--resolution`, or the root window's size set by the scene) and say in
  the report how it was proved that the rules see the shape.
- [ ] **Step 2: Write the rules in `ScreenRules.gd`** and the scene. For each screen at each shape, one line:
  every visible control that carries text or can be pressed lies wholly inside the window, and no two
  controls that can be pressed overlap. The detail names the first control that breaks the rule and by how
  many pixels.
- [ ] **Step 3: Run the rules.** A line that says `FAILED` on the game as it is names a defect: fix the screen,
  not the rule. If every line says ok at once, the rules are proved by their mutants alone (Step 5), and the
  report says so.
- [ ] **Step 4: The pictures.** Make one picture a screen and shape with
  `/home/claude/audit/lock_run.sh tools/ci/screens_test.sh pictures /home/claude/tmp/next_6/pictures` and look
  at every one. Text that is cut off, lies over other text, leaves its panel or is stretched is a defect the
  rules did not see: fix it, and where a rule can show it, add the rule and see it `FAILED` first. The report
  lists each picture with what was looked for and what was seen. The pictures are not committed.
- [ ] **Step 5: Mutants.** At least two lines in `tools/ci/screens_mutants.txt` (a panel made wider than a 4:3
  window; two buttons put on one spot), each killed by a named line.
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/screens_test.sh` ends
  `SCREEN TEST all: 27 run, 0 failed -> ok`; its mutants mode kills every line; the self-play of the tests
  table still ends without a script error.
- [ ] **Step 7: Documents, then commit.**

## After the review of the whole branch

*Added on 7 December, when the plan was closed. The decisions made on the way are in `AI_HANDOFF.md`, the log
of 7 December, later, under "Decisions made".* One review read the branch as a whole, and one wave of fixes
followed it (`ca36fd1`, `8bdc979`, `c817181`):

- A Chaos Lord that comes back keeps what its affix does in a fight and a lord's own strength. Task 2 had let
  the elite's strength stack on the lord's.
- The forge's stand is read ahead for each hero in the town (the test `stand_ready`): after a swap it had read
  four models in the middle of play.
- The sentences of task 4 that said no action of the game mends the woken partner's armour were wrong: Tab
  swaps the heroes, and the Armourer then serves the partner. They say so now, and the test `partner_ready`
  swaps and mends as the game does.
- A burn whose write does not go through removes `<save>.tmp` too.
- Tests for what tasks 1 and 2 had left without one: `launch_copy_only`, `notice_from_launch`, `unknown_affix`.

The save suite has 30 tests and 45 mutants, the loading suite 20 and 31. What the reviews set aside is in
`docs/reviews_2026-12-07/deferred.md`, with what became of each point.
