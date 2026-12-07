# Review fixes: implementation plan (6 December 2026)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix what three fresh reviewers found in phase 1, phase 2 and the bug hunt, each fix with a test that
failed first.

**Architecture:** No new systems. Each task changes the code the finding names and adds tests to the rules
class and runner that already cover that area (`SaveRules` + `tools/ci/save_test.sh`, `PlayLogRules` +
`playlog_test.sh`, `tools/ci/report_test.py`, the exit scenes + `exit_test.sh`, `ShadowRules` +
`shadow_rules.sh`, `PerfProbe`).

**Tech Stack:** Godot 4.7.2 (GDScript), bash runners in `tools/ci/`, Python 3 for the report and the texture tool.

**Spec:** the three review reports in `docs/reviews_2026-12-06/` (`phase1.md`, `phase2.md`, `bughunt.md`). A task
names the findings it answers; the finding's own text (what is wrong, the scenario, the test) is the requirement.

## Global Constraints

- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.
- Every new test is seen `FAILED` on the code as it is, for the reason its finding names, before the fix. The
  report quotes that line and the passing line after the fix.
- Every new test in a Godot rules class gets at least one line in its runner's mutant list: a `sed` expression
  that breaks one line of game code and makes that test say `FAILED`. The runner's `mutants` mode must kill all.
- Godot is `/home/claude/tools/godot_bin` (4.7.2). Only one Godot may run on this machine. Start every Godot and
  every `tools/ci/*.sh` runner through `/home/claude/audit/lock_run.sh <command> [arguments]`. Never start a
  second one, and never call `lock_run.sh` from inside a command that is already under it.
- Never run `--import`, unless you add a script with a `class_name`; then run
  `/home/claude/audit/lock_run.sh /home/claude/tools/godot_bin --headless --path /home/claude/fix_tree --import`
  once and say so in the report.
- Work only in `/home/claude/fix_tree` (branch `claude/review-fixes`). `assets` and `.godot` there are links into
  another working tree: never write to them, never `git add` them. Never touch `/home/claude/ashroot`.
- A shell hook refuses commands over 500 characters or with more than 10 statement separators (`;`, `&&`, `||`,
  `|` and `\|` inside a grep pattern all count), heredocs and inline scripts (`python3 -c`). Write scripts with
  the Write tool into `/home/claude/tmp/fix_<task number>/` and run them from there.
- Commit with `git -C /home/claude/fix_tree add <the files you changed, by name>` and `git commit -F <message
  file>`. Never `git add -A` or `git add .`. Never push. Every commit message ends with the two attribution
  lines your own session's instructions give you: the `Co-Authored-By:` line that names the model you are, and
  `Claude-Session: https://claude.ai/code/session_01UxT4cyN7GE5cLs6tAUUruh`
- Follow the file you are in: tabs in `.gd`, typed variables, comments in plain words that say what and why.
- Where a sentence in `README.md`, `docs/DESIGN.md` or the tests table of `AI_HANDOFF.md` stops being true,
  change that sentence. `python3 tools/ci/docs_check.py` and `python3 tools/ci/report_test.py` must stay ok.
- No API key and no e-mail address in any file or output.
- Change only what the task names. A defect you find outside it goes into your report, not into the diff.

## Review Focus

- Windows file semantics (a rename onto an existing file, a file held open by another program): cannot be run
  here; the save code must be right by its order of steps and by checking every result.
- The two `.bat` files as `cmd.exe` runs them: cannot be run here.
- Frame rates on a real graphics card: every run here is software-rendered.
- A power cut in the middle of a write: only the order of steps can be reasoned about.
- Two copies of the game running at once: not a stated use, but the play log must not be corrupted by it.

---

### Task 1: A save cannot be lost at the edges

Answers `bughunt.md` findings 1, 2 and 5.

**Files:**
- Modify: `src/autoload/Save.gd`
- Modify: `src/core/Main.gd` (only `save_notice()` and the `save_trouble` line it writes)
- Modify: `src/core/SaveRules.gd`
- Modify: `tools/ci/save_test.sh`, `tools/ci/save_mutants.txt`
- Modify: `README.md` (section "Save file"), `AI_HANDOFF.md` (the row "The saved world" in the tests table)

**Interfaces:**
- Consumes: `Save.save_path()`, `Save.read_from(path) -> Dictionary`, `Save.load_status`, `Save.last_set_aside`,
  `Save.write()`, `Save.mark()`, `Save._dirty`, `Save._set_aside(path)`, `PlayLog.event(kind, fields)`,
  `SaveRules._ok(bot, test, good, detail)`, `SaveRules._put(path, text)`.
- Produces: three new tests named exactly `never_overwritten`, `interrupted`, `write_fails`; any new value of
  `Save.load_status` you introduce is documented in the comment above `load_status` and shown by
  `Main.save_notice()` with a true sentence.

- [ ] **Step 1: Write the three failing tests in `SaveRules.gd`** and add them to `SaveRules.all` (the summary
  line then counts 13).
  - `never_overwritten`: put the text `{ torn` at the save path; call `Save.write()`; afterwards some file under
    the save's folder still holds exactly `{ torn`. (Today the write replaces it.)
  - `interrupted`: write a save that holds 111, then one that holds 222; move the save file onto `<path>.bak`;
    put a whole, parsing save that holds 333 at `<path>.tmp`; `Save.read_from(path)` gives 333 and its status is
    not `"restored"`. (Today: 222 and `"restored"`.)
  - `write_fails`: make `<path>.tmp` a directory; `Save.mark()`; `Save.write()`; `Save._dirty` is still true.
    (Today false.) Remove the directory afterwards.
- [ ] **Step 2: Run `/home/claude/audit/lock_run.sh tools/ci/save_test.sh`** and see the three say `FAILED` for
  those reasons.
- [ ] **Step 3: Fix `Save.gd`.**
  - `write()` never replaces a file at the save path that does not parse: it sets it aside first; if that cannot
    be done it writes nothing and keeps `_dirty`.
  - `read_from` uses `<path>.tmp` when the save path is missing and the `.tmp` parses (the newest save, stranded
    between the two renames), with a status of its own; the next `write()` must not destroy that `.tmp` before
    its content is safe at the save path.
  - Every step of `write()` checks its result. On a failure `_dirty` stays true and one `save_trouble` line is
    written to the play log (`PlayLog.event("save_trouble", {...})`, as `Main.save_notice()` does).
  - The notice on the title says what happened: it must not say a damaged file "was kept, with broken in its
    name" when it was not.
- [ ] **Step 4: Finding 5.** `SaveRules` compares whole numbers exactly (not `is_equal_approx`). Add the mutant
  the finding names (`_merge` skips `"seed"`; `roundtrip` must then fail).
- [ ] **Step 5: Mutants.** One line in `tools/ci/save_mutants.txt` for each of the three new tests.
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/save_test.sh` ends
  `SAVE TEST all: 13 run, 0 failed -> ok` and its two launches pass;
  `/home/claude/audit/lock_run.sh tools/ci/save_test.sh mutants` kills every line.
- [ ] **Step 7: Documents, then commit.**

### Task 2: The play log tells play from what is not play

Answers `phase2.md` I2, I4, M1 and M3 (its last sentence), and the game's side of `bughunt.md` 3 and 8.

**Files:**
- Modify: `src/autoload/PlayLog.gd` (and its header, which lists the events)
- Modify: `src/core/Main.gd` (where a place is entered, the title is shown, a lab is opened)
- Modify: `src/ui/Screens.gd` (only the pause menu's "Flag this moment")
- Modify: `src/core/PlayLogRules.gd`, `src/core/LoadRules.gd`
- Modify: `tools/ci/playlog_test.sh` and its mutant list, `tools/ci/load_test.sh`, `tools/ci/load_mutants.txt`
- Modify: `README.md`, `docs/DESIGN.md`, `AI_HANDOFF.md` tests table, where they describe the play log

**Interfaces:**
- Consumes: `PlayLog.event(kind, fields)`, `PlayLog.frame_took(ms)` and the stall watch in `PlayLog._process`,
  `PlayLog.flag()`, `Assets.reads`, `Main.enter_floor`, `Main.enter_hub`, `Main.show_title`,
  `Main.open_rig_lab`, `main.post.value("blur")`.
- Produces (Task 3 relies on these names): two new event kinds, `title_enter` and `lab_enter`, each a line with
  the usual `t`; new tests `PLAY TEST own_stall`, `PLAY TEST menu_sharp`, `PLAY TEST two_writers`,
  `LOAD TEST lab`.

- [ ] **Step 1: Write the failing tests.**
  - `PLAY TEST own_stall`: `main.enter_floor(0)` writes no `stall` line. (Today 1: the frame in which the game
    builds a place is itself written as a stall.)
  - `PLAY TEST menu_sharp`: open the pause menu, wait until `main.post.value("blur")` is over 0.6, press "Flag
    this moment"; when the `flag` line appears, `main.post.value("blur") < 0.05`. (Today about 0.62.)
  - `PLAY TEST two_writers`: a line appended to the log file through a second file handle survives the next
    `PlayLog.event`. (Today it is overwritten: the write position is set once.)
  - `LOAD TEST lab`: three characters shown in the Rig Lab write 0 `model_read` lines. (Today one each.)
- [ ] **Step 2: Run the two runners and see the four say `FAILED`.**
- [ ] **Step 3: Fix.**
  - After the game builds a place or wakes the companion, the stall watch skips that frame.
  - `title_enter` when the title is shown and `lab_enter` when a lab is opened, so the time spent there is not
    counted as the last floor's.
  - A read from disk is written as `model_read` only in play (a floor, the town, the Dive), not on the title or
    in a lab.
  - "Flag this moment" from the pause menu takes its picture with no pause blur: stay paused, hide the menus,
    drop the blur at once, take the picture, then put things back.
  - Every line is appended at the end of the file as it is now (`seek_end()` before each write), and a log that
    is appended to and does not end with a newline gets one first (a torn last line must not swallow the next
    `launch`).
  - When the log cannot be opened or written, F9 does not say "It is in the play log".
- [ ] **Step 4: `tools/ci/playlog_test.sh` exits non-zero when the run had script errors.**
- [ ] **Step 5: Mutants** for the four new tests.
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/playlog_test.sh` ends
  `PLAY TEST all: 12 run, 0 failed -> ok`; `/home/claude/audit/lock_run.sh tools/ci/load_test.sh quick` ends
  `LOAD TEST all: 16 run, 0 failed -> ok`; both `mutants` modes kill every line.
- [ ] **Step 7: Documents, then commit.**

### Task 3: The play-log report reads what happened

Answers `phase2.md` I1 and I3 and the report's side of `bughunt.md` 3 and 8. Python only: no Godot.

**Files:**
- Modify: `tools/playlog_report.py`
- Modify: `tools/ci/report_test.py`
- Modify: `README.md` and `AI_HANDOFF.md` where they describe the report or count its tests

**Interfaces:**
- Consumes: the play log's lines (one JSON object a line, with `t` and `kind`), among them `launch` (`when`,
  `version`), `quit`, `flag`, `floor_enter`, `town_enter`, `dive_enter`, `stall`, `model_read`, and from Task 2
  `title_enter` and `lab_enter`.
- Produces: five new tests named `flag_place`, `sessions`, `title`, `build_frame`, `cut_then_launch`.

- [ ] **Step 1: Write the five failing tests in `tools/ci/report_test.py`,** each on a small log written by the
  test itself.
  - `flag_place`: a flag in the town followed by `dive_enter`, and a flag in the Dive followed by
    `floor_enter 3`: the two flag rows say "town" and "the Dive".
  - `sessions`: two sessions, the first without `quit`: the output has a line for each session (when, version,
    minutes) and names the first as ended without `quit`; each flag row names its session.
  - `title`: floor 0 entered at 62 s, `title_enter` at 122 s, `quit` at 722 s: the report prints `floor 0` with
    1.0 minutes, not 11.0.
  - `build_frame`: a `stall` with the same `t` as a `floor_enter` is not counted as a stall in play.
  - `cut_then_launch`: a first session cut off in the middle of its last line, then a second `launch`: two
    sessions are reported, not one.
- [ ] **Step 2: Run `python3 tools/ci/report_test.py`** and see the five fail.
- [ ] **Step 3: Fix `tools/playlog_report.py`.** The place of a flag is stored when the flag is read. A `launch`
  inside a torn line still starts a session. Time on the title or in a lab belongs to no floor. Unknown kinds
  are listed with their counts instead of dropped silently.
- [ ] **Step 4: Verify.** `python3 tools/ci/report_test.py` ends `REPORT TEST all: 12 run, 0 failed -> ok`.
- [ ] **Step 5: Documents, then commit.**

### Task 4: Leaving the game the way players leave it

Answers `bughunt.md` finding 4.

**Files:**
- Modify: `src/core/AutoBot.gd` (a new scene `quitpaused`; the check that `Sfx` was hushed)
- Modify: `tools/ci/exit_test.sh`
- Modify: `src/autoload/Sfx.gd`, `src/core/Main.gd` only if a test shows a defect there
- Modify: `AI_HANDOFF.md` tests table (the row "Leaving the game")

**Interfaces:**
- Consumes: `Main.quit_game()`, `Sfx.hush()`, `Sfx._hushed`, `Sfx.HUSH_S`, `Screens.pause(main)`,
  `main.push(modal)`, `AutoBot._quit()`, the scenes `quit`, `quitclose`, `quitbot`, `hush`.
- Produces: the scene `quitpaused`; a test line `EXIT TEST hushed`.

- [ ] **Step 1: Write the failing checks.**
  - Scene `quitpaused`: as the scene `quit`, but the pause menu is pushed (`Screens.pause(main)`), so the tree
    is paused, before `quit_game()` is called. If the game is still running three seconds later it prints a
    line with `STILL RUNNING`, which `exit_test.sh` counts as a failure.
  - `EXIT TEST hushed`: on every way out, `Sfx._hushed` is true at the moment `Sfx` leaves the tree.
- [ ] **Step 2: Add the mutants the finding names** to `exit_test.sh` and see each one killed:
  `create_timer(HUSH_S, false, false, true)` in `Sfx.gd` (Quit then does nothing while paused), and deleting
  `await Sfx.hush()` from `Main.quit_game` and from `AutoBot._quit`.
- [ ] **Step 3: If the unmutated game fails either check, fix the game** (root cause first; say in the report
  what it was).
- [ ] **Step 4: Verify.** `/home/claude/audit/lock_run.sh tools/ci/exit_test.sh` ends ok with the new scene and
  test in its count; `/home/claude/audit/lock_run.sh tools/ci/exit_test.sh mutants` kills every line.
- [ ] **Step 5: Documents, then commit.**

### Task 5: Gates that cannot say ok on nothing

Answers `phase1.md` findings 5, 6 and 1.

**Files:**
- Modify: `src/core/ShadowRules.gd`, `tools/ci/shadow_rules.sh`
- Modify: `tools/tex_modes.py`, `tools/ci/tex_quality.gd`; Create: `tools/ci/tex_modes_test.py`
- Modify: `src/autoload/Assets.gd`, `src/core/PerfProbe.gd`, `tools/ci/perf_shots.sh`, `src/core/AutoBot.gd`
  (a headless scene `perfrules`)
- Modify: `README.md`, `AI_HANDOFF.md` tests table

**Interfaces:**
- Consumes: `ShadowRules.all(bot)`, `Level.shadow_plan(quality)`, `Assets.character`, `Assets.prop`,
  `Assets.creature` (each puts a placeholder where a model is missing), `PerfProbe.run(bot)`,
  `PerfProbe.BUDGET`.
- Produces: `Assets.placeholders` (a count of placeholders made since the game started); a probe line
  `PERF TEST models: <n> placeholders -> ok|FAILED` that is part of the gate; the scene `perfrules`; the Python
  test `tools/ci/tex_modes_test.py` printing `TEX TEST ...` lines; `PerfProbe.BEING` (the being the probe
  measures as when no `--at-being=` is given) and the test `PERF TEST being` in the scene `perfrules`.

- [ ] **Step 1 (finding 5): the shadow suite.** Tests first: two new mutants in `shadow_rules.sh`, `[all]` (a
  rule made to stop with an error: the suite must then fail, today it says ok) and `[plans]` (High with the
  lantern "off": must fail, today ok). Then: `ShadowRules.all` requires that all nine ran; `plans()` asserts
  what High casts and a least reach; `shadow_rules.sh` and `perf_shots.sh` exit non-zero on script errors.
- [ ] **Step 2 (finding 6): the texture check.** Test first, in `tools/ci/tex_modes_test.py`, on files it
  fabricates in a temporary folder: after `apply` and before a second import, `check` must say `FAILED` (today
  ok); a texture with `process/size_limit=1024` must say `FAILED` (today ok). Then fix `tools/tex_modes.py` as
  the finding says, and assert the formats in `tools/ci/tex_quality.gd`.
- [ ] **Step 3 (finding 1): the probe and placeholders.** Test first, in the headless scene `perfrules`:
  `PERF TEST models` says `FAILED` when a placeholder was made (ask `Assets.character` for an id that is not in
  the registry) and ok when none was. Then: `Assets` counts placeholders; `PerfProbe.run` prints the line and
  fails the gate on any; after each entry it asserts that the level and the hero it asked for are there.
- [ ] **Step 3b (found on 6 December, after the Knight's body changed): the probe measures the heaviest
  being.** The scene `perf` begins its life as the self-test's default being, the Knight. As drawn in play he
  is now 79 thousand triangles (his own model, the sword and the shield); the Nightfox is 840 thousand and the
  Unwritten 848 thousand (the body and six pieces), and every shadow pass draws the hero again. Measured on
  6 December at High: as the Knight the seven places ask for 5.8 to 11.5 million triangles a frame, as the
  Unwritten for 10.6 to 17.4 million. So the gate, as `tools/ci/perf_shots.sh` and `perf_test.bat` run it,
  reads the lightest case. Test first, in the scene `perfrules`: `PERF TEST being` counts the triangles of
  each being of `G.BEING_ORDER` as drawn in play (the body's model, and every row of `GearRig.fits(being)`,
  a cut row as the part it keeps) and says ok only when the being the probe begins as, with no `--at-being=`
  given, is the one with the most. On the code as it is that being is the Knight: `FAILED`. Then:
  `PerfProbe.BEING` names the being the probe measures as; the scene `perf` uses it unless `--at-being=`
  names another; the `PERF setup` line says which being it is. `AI_HANDOFF.md` "Next up" 13 and the note
  about the probe under the log of 6 December then stop being true: change them.
- [ ] **Step 4: Verify.** `/home/claude/audit/lock_run.sh tools/ci/shadow_rules.sh` ok and its `mutants` mode
  kills all 12; `python3 tools/ci/tex_modes_test.py` ok; the scene `perfrules` ok
  (`/home/claude/audit/lock_run.sh /home/claude/tools/godot_bin --headless --path /home/claude/fix_tree --
  --autotest --at-scene=perfrules --at-time=300 --at-speed=5 --at-seed=77`); `python3 tools/tex_modes.py check`
  still ok on the real project.
- [ ] **Step 5: Documents, then commit.**

### Task 6: A load probe that reads the same twice and judges the right frames

Answers `phase1.md` findings 2 and 4. Finding 3 (the triangle cap is tighter than the scatter) is NOT decided
here: report the new readings so the controller can rule.

**Amended on 7 December (the controller's ruling, after this task's report).** The third run of step 3 did not
agree: the Mines read alone gives other triangles and other video memory than the Mines read after the town and
the Fall. Every history repeats exactly; the cause of the video memory was found (caches that outlive a place),
the cause of the triangles was not, within this task and one more bounded look. What this task delivers is
therefore: the frame rate judged on the views (finding 2), the same readings with and without stills (the part
of finding 4 that was diagnosed), and V-Sync off. "A place read alone reads what it reads in a full run" is
Task 9. The code and the documents must claim only what holds.

**Files:**
- Modify: `src/core/PerfProbe.gd`, `src/core/AutoBot.gd` (scene `perfrules` from Task 5), `tools/ci/perf_shots.sh`
- Modify: `perf_test.bat` only to add `--disable-vsync` (finding M4 of `phase2.md`)
- Modify: `README.md`, `docs/DESIGN.md`, `AI_HANDOFF.md` where they give the probe's numbers or its method

**Interfaces:**
- Consumes: `PerfProbe.run(bot)`, its `PERF` lines, `--at-shots`, `--at-only`, the scene `perfrules`.
- Produces: `PERF TEST fps_views`; a probe whose lines for a place do not depend on stills or on which other
  places were visited.

- [ ] **Step 1 (finding 2): test first,** in `perfrules`: `PERF TEST fps_views`: given arrival frames at 30 fps
  and view frames at 60 fps, the judged rate is 60. Then judge the view frames only.
- [ ] **Step 2 (finding 4):** in `PerfProbe.run`, clear the place before, wait until the old level is freed
  (`while is_instance_valid(old)`), wait one frame, and only then set the seed and enter the next place.
- [ ] **Step 3: Verify repeatability with software-rendered runs** (each takes several minutes; one at a time):
  `/home/claude/audit/lock_run.sh tools/ci/perf_shots.sh 2 6 "" town,fall,mines` and the same with a folder
  for stills as the third argument: the `PERF` lines for the three places are the same in both; then
  `... perf_shots.sh 2 6 "" mines` alone gives the same Mines line. Put all the lines in the report.
- [ ] **Step 4: Documents (the method; the numbers only if you ran all seven places), then commit.**

### Task 7: The two .bat files check what happened

Answers `phase2.md` I5, I6 and M2. They cannot be run here: this task is careful reading and writing only.

**Files:**
- Modify: `play.bat`, `perf_test.bat`
- Create: `tools/ci/bat_test.bat` (for whoever has Windows: runs the four cases the review names and prints
  `BAT TEST <name>: ... -> ok|FAILED` lines) and `tools/ci/bat_check.py` (what can be checked here: both files
  have CRLF line endings on disk; no line is longer than cmd.exe allows)
- Modify: `README.md`, `AI_HANDOFF.md` where they describe the two files

**Interfaces:**
- Consumes: Godot's command line as `play.bat` and `perf_test.bat` use it today; the gate line `PERF TEST all`.
- Produces: `python3 tools/ci/bat_check.py` printing `BAT TEST crlf: ... -> ok|FAILED`.

- [ ] **Step 1:** `tools/ci/bat_check.py`, run it: see what it says today (the review expects the files to be
  CRLF only after a git checkout).
- [ ] **Step 2:** `play.bat` and `perf_test.bat`: a folder named like the Godot exe is not taken for Godot
  (look inside it for the exe); a project that was never imported (no `.godot\global_script_class_cache.cfg`)
  is said so, with what to do; `errorlevel` is read after Godot ends; when no log or report was produced, say
  so instead of the success text; `perf_test.bat` requires the line `PERF TEST all` in the report.
- [ ] **Step 3:** `tools/ci/bat_test.bat` with the cases `godot_folder`, `not_imported`, `no_log`, `perf_cut`.
- [ ] **Step 4:** make sure both `.bat` files are CRLF on disk in this working tree and stay so
  (`.gitattributes`); `python3 tools/ci/bat_check.py` ok.
- [ ] **Step 5: Documents (say plainly that the .bat files and `bat_test.bat` have still never run on
  Windows), then commit.**

### Task 8: The silence lasts its moment after a long frame

Not from the three reviews: found on 6 December while Task 5 was built and reviewed. Every way out of the game
silences the sounds first (`Sfx.hush()`), so that the engine has nothing to report as left behind at exit. The
silence is meant to last `Sfx.HUSH_S` (0.2 s), kept by a scene-tree timer. A timer made right after a long frame
spends all of its time on its first tick: measured in the scene `perfrules`, whose rules read three beings'
models in one frame and then quit, the silence lasted 1 frame and 1 ms where it otherwise lasts 28 frames and
192 ms, the music was left behind, and the engine's log ended with "ObjectDB instances were leaked at exit" and
"resources still in use at exit". A player who quits in the moment after a hitch gets the same. Task 5 hid it in
that one scene by waiting three frames before the bot quits.

**Files:**
- Modify: `src/autoload/Sfx.gd` (only `hush()`)
- Modify: `src/core/AutoBot.gd` (a new scene `quitlong` beside the other `quit` scenes; in the arm `perfrules`,
  take out the frames that are waited before the bot quits)
- Modify: `tools/ci/exit_test.sh`
- Modify: `AI_HANDOFF.md` tests table (the row "Leaving the game"); `README.md` only if it counts this suite

**Interfaces:**
- Consumes: `Sfx.hush()`, `Sfx.HUSH_S`, `Sfx._hushed`, `AutoBot._quit()`, the scenes `quit`, `quitclose`,
  `quitbot`, `quitpaused`, `hush`, the line `EXIT TEST hushed`, the scene `perfrules`.
- Produces: the scene `quitlong`; a test line `EXIT TEST after_long_frame`.

- [ ] **Step 1: Write the failing check.** Scene `quitlong`: as `quitbot`, but the bot first makes one frame
  long on purpose (`OS.delay_msec(400)`), and in the frame after it measures its own `await Sfx.hush()` with the
  real clock (`Time.get_ticks_msec()`) and the frame counter (`Engine.get_process_frames()`), prints
  `EXIT TEST after_long_frame: ...` and then leaves by `_quit()`. The line says ok only when the await returned
  no sooner than `HUSH_S` of real time and no sooner than two frames after it began. `exit_test.sh` runs the
  scene, counts the line, and also requires that this run's log ends without the engine's two leak lines.
- [ ] **Step 2: Run `/home/claude/audit/lock_run.sh tools/ci/exit_test.sh`** and see the new line say `FAILED`
  on the game as it is (about 1 ms and 1 frame), with the leak lines in that log.
- [ ] **Step 3: Fix `Sfx.hush()`.** The silence lasts `HUSH_S` of real time and at least two frames, whatever
  the frame before it took. It must still end while the tree is paused (the scene `quitpaused` of Task 4 stays
  ok) and still be for good (the scene `hush` stays ok).
- [ ] **Step 4: Take the waited frames out of the arm `perfrules`** and see its log still end clean
  (`/home/claude/audit/lock_run.sh /home/claude/tools/godot_bin --headless --path /home/claude/fix_tree --
  --autotest --at-scene=perfrules --at-time=300 --at-speed=5 --at-seed=77`): no line with "leaked at exit" or
  "still in use at exit".
- [ ] **Step 5: A mutant** in `exit_test.sh` for the new check: the timer line of today put back in `hush()`;
  `EXIT TEST after_long_frame` must then say `FAILED`.
- [ ] **Step 6: Verify.** `/home/claude/audit/lock_run.sh tools/ci/exit_test.sh` ends ok with the new scene and
  line in its count, and its `mutants` mode kills every line; then, because every way out of every run goes
  through `hush()`: `/home/claude/audit/lock_run.sh tools/ci/save_test.sh` (it starts the game twice in a row)
  and `/home/claude/audit/lock_run.sh tools/ci/playlog_test.sh` still end ok.
- [ ] **Step 7: Documents, then commit.**

### Task 9: What the place before leaves behind

From Task 6 (7 December), not from the three reviews. After Task 6 every history of the load probe repeats
exactly, with and without stills, but a place's reading depends on the places visited before it. Measured at
High, software-rendered, as the Unwritten, seed 11:

- **The Mines' view measurement** (the same camera spot; at the end of measuring the same 36 foes at the same
  positions and the same groups of meshes with the same triangle totals): alone, and after the town only,
  5,359,625 view / 10,424,187 shadow / 215 draws; after the Fall only 5,362,253 / 10,424,175 / 222; after the
  town and the Fall 5,051,861 / 10,424,175 / 216. The Mines' arrival measurement is the same in triangles in
  every history (2,680,106 / 7,764,844) and differs in draws (164 alone, 162 after the Fall).
- **Video memory:** 1104 MB alone, 1223 MB after the town and the Fall. `Assets._tex_cache` is never emptied,
  and the GearRig, Fx and FxParts statics outlive a place; with all of them emptied between places the Mines
  reads 1099 MB.
- Ruled out for the triangles, each by a run: the hero's carried health and flasks, elapsed time before the
  entry, those caches, and where the camera and the hero stand and look on arrival.

Task 6's report (`task-6-report.md` in the plan's workspace) has every reading and the runs behind them.

**Part A: find the cause (a scratch working tree, temporary code, no commit).** What makes the Mines' view pass
draw other triangles after the Fall than alone, and other again after the town and the Fall. One hypothesis at
a time, each run chosen to split what is left (the readings of each measured frame instead of the heaviest
only; the same histories as the Knight, who wears no set piece; kinds of things hidden one at a time). At most
ten probe runs. The product is the cause with the run that proves it, or the list of what was ruled out and
what is left.

**Part A's finding (7 December; `task-9a-report.md` in the plan's workspace; nothing committed).** Two causes,
both in how the probe measures, neither a fault of the game:

1. The engine's occlusion culling (on in `project.godot`; every floor gives it its walls as an occluder, the
   town has none) shifts its test by one of nine offsets chosen by `Engine.get_frames_drawn() % 9`, and goes
   on drawing for nine frames whatever passed the test once. The probe entered a place at whatever frame count
   the places before had left, so the same scene, frame for frame, was drawn with a room behind walls (seven
   objects, 310,380 triangles) in other measured frames. With the frame count brought to a fixed value modulo
   9 before each entry (tried as a switch), the Mines after the Fall, and after the town and the Fall, read
   what the Mines read alone: 5,359,625 / 10,424,187 / 215.
2. The HUD's line of controls (`main.hud.show_help`) is on screen in the arrival frames of whatever floor is
   visited first and off afterwards (the bot's `_goto` turns it off at the first view): two canvas draws.

Found on the way: the size of the engine's occlusion buffer comes from the machine's number of threads, so the
triangles read here are those of a two-thread machine (with the buffer of eight threads, set by hand, the
Mines' view read 1.02 million triangles fewer).

**Part B: the fix (in the fix tree).**

**Files:**
- Modify: `src/core/PerfProbe.gd` (`run`, two constants, one pure function, two rules; its header),
  `tools/ci/perf_shots.sh` (modes `compare` and `repeat`; its header)
- Modify: `README.md`, `docs/DESIGN.md`, `AI_HANDOFF.md` (the tests table; the probe's method and its numbers)

**Interfaces:**
- Consumes: `PerfProbe.run`, `rules`, `RULES` (4 today), the scene `perfrules`, `main.hud.show_help`,
  `Engine.get_frames_drawn()`, the lines `PERF <place> q=... view=... shadow=... draws=... vmem=... tex=...`.
- Produces: `const JITTER_CYCLE := 9`, `const ENTRY_PHASE := 6`, `static func frames_to_phase(drawn: int) -> int`;
  `PERF TEST phase` and `PERF TEST hint` (`RULES := 6`); `tools/ci/perf_shots.sh compare <log a> <log b>
  <fields>` and `tools/ci/perf_shots.sh repeat [places] [place alone]`, each ending in one line
  `PERF TEST repeat: ... -> ok|FAILED`.

- [ ] **Step 1: test first, headless, in `perfrules`: `PERF TEST phase`.** For every frame count n from 0 to
  26: n plus `frames_to_phase(n)` is `ENTRY_PHASE` modulo `JITTER_CYCLE`, and the wait is 0 to 8. Written
  against a function that returns 0, which is what the probe does today, it says FAILED.
- [ ] **Step 2: test first, headless: `PERF TEST hint`.** With `main.hud.show_help` set to 12.0: what the probe
  does before an entry, then the Fall entered as the rule `arrival` enters it, then the 20 frames the probe
  waits: `main.hud.show_help` is 0. Today it is above 10: FAILED.
- [ ] **Step 3: the fix in `run`,** between freeing the place before and setting the seed:
  `main.hud.show_help = 0.0`, then wait `frames_to_phase(Engine.get_frames_drawn())` frames, counted (never a
  `while` on the engine's counter: without a renderer it stands at 0). `ENTRY_PHASE := 6` puts every seed at
  a count of 7 modulo 9, which keeps today's reading of whatever is visited first. The comment there says why
  (the engine's nine offsets and its nine frames of grace), and that the 9 is the engine's (4.7.2) and no
  interface gives it.
- [ ] **Step 4: `tools/ci/perf_shots.sh compare <log a> <log b> <fields>`.** For every place whose
  `PERF <place> q=` line is in both logs, the named fields (of `view shadow draws vmem tex`) are equal; it
  prints each difference and one line `PERF TEST repeat: ... -> ok|FAILED`, and it fails when the two logs
  share no place. See it FAILED on Task 6's saved logs (`/home/claude/tmp/fix_6/run1_plain.log` against
  `run3_mines.log`, fields `view shadow draws`: the Mines' view 5051861 against 5359625) and ok on
  `run1_plain.log` against `run2_stills.log` with all five fields.
- [ ] **Step 5: `tools/ci/perf_shots.sh repeat [places] [place alone]`** (default: all seven places, and
  `mines`). Three probe runs one after another: the places without stills; the same with stills, into a
  scratch folder it empties afterwards; the one place alone. Then `compare` twice: with against without
  stills on all five fields; the place alone against the places on `view shadow draws` (video memory is left
  out there and the mode says why: the game's caches outlive a place, so a full run reads the long session).
  It ends with one `PERF TEST repeat` line and exits 0 only on ok. It never runs two Godots at once.
- [ ] **Step 6: verify, software-rendered** (about 80 minutes; in the background; nothing else with Godot
  meanwhile): `/home/claude/audit/lock_run.sh tools/ci/perf_shots.sh repeat`. It must end
  `PERF TEST repeat: ... -> ok`, and in each of its three runs every place's `PERF TEST` line and the last
  line (`PERF TEST all`, or `PERF TEST part` for the place alone) must say ok. All lines go into the report.
- [ ] **Step 7: documents, then commit.** The method (the frame count brought to a fixed phase before each
  place, and why; what `repeat` checks and how long it takes; that the triangles read here are those of this
  machine's two threads, by the engine's sizing of its occlusion buffer, shown by setting the buffer by hand
  and not on another machine; that the owner's card measures 120 frames a view, more than the engine's cycle
  of nine). The seven places' numbers from step 6's run without stills, wherever the documents give the
  probe's numbers as current (entries under a date stay as they are). The tests table: six rules, and the
  `repeat` mode.
