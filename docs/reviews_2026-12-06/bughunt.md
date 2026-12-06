# Review of the bug hunt, range f8030b6..85abfa0, by a fresh reviewer, 6 December 2026

Lines are 85abfa0's (the same tree as main cd7b50f). Godot was not run by the reviewer. Ran:
`REPORT TEST all: 7 run, 0 failed -> ok`; `DOCS TEST numbers: 8 claims checked, 0 stale -> ok`.

## Strengths
- The write order is safe on both systems: the old save moves to `.bak` before the new one moves in, and no file
  handle is open across a rename or remove. (Replacing a file by rename takes two steps in Godot's Windows code,
  delete the target and then move; seen in an earlier 4.x commit, 4.7.2 not checked.)
- LoadRules judges by `Assets.loads`, which nothing resets. Load mutant 27 proves `LOAD TEST play` can fail.
  `*_named` takes effect models from `FxLib.deps`, not the `fx_` prefix.
- Sound by reading: leftover `.tmp`; both files unreadable; floats from a save (cast in the title,
  `continue_life`, `Dungeon._world_memory`, `Enemy.setup`); close during a write (one thread); `clear_cache`
  still in `_clear_level`; summons of summons, boss phase, second hero, the Dive; hush timer
  `(HUSH_S, true, false, true)` fires while paused; double close; quit while loading. The preload is small: 4
  `fx_` props, 2 pickups, at most 5 armour models a hero, the kinds brought.

## Important (Should Fix)

**1. A save that was not read can still be overwritten.** `src/autoload/Save.gd:105-106, 139-140, 171-173`;
`src/core/Main.gd:344`.
- When `_set_aside` fails (for example Windows refusing to rename a file another program holds open), the file
  stays at `path` and the game carries on with `.bak` or a new world. The notice still says it "was kept, with
  broken in its name".
- The next `write()` replaces it (173). If it reads by then, it is rotated to `.bak` and destroyed one write
  later. `quit_game` always writes, so launch then Quit is enough: the loss this change set out to end.
- Fix: `write()` sets aside any file at `path` that does not parse, and writes nothing if that fails; a status of
  its own; a truthful notice.
- Test `SAVE TEST never_overwritten`: `_put(path, "{ torn")`, `Save.write()`; some file under `user://` still
  holds exactly `{ torn`. Fails today.
- Sure by reading. How often the rename fails on the PC is unknown.

**2. The newest save can be stranded in `.tmp`, and a failed write is silent.** `Save.gd:99-113, 160-173`.
- Between the two renames `path` does not exist. If the process dies there, or the second rename fails (Windows,
  a scanner holding a file just written), the whole new save sits in `.tmp`, which nothing reads.
- Next launch: "restored" from the older `.bak`, a notice about a damaged file that does not exist
  (`last_set_aside == ""`), and the next write truncates `.tmp`. With no `.bak` the answer is "none": a new world.
- Separately, `_dirty` is cleared first (160) and every failure returns without a word (165, 169, 172-173). On a
  full disk a whole session goes unsaved.
- Fix: `read_from` uses a `.tmp` that parses when `path` is missing; `write()` checks each result, keeps
  `_dirty`, writes `save_trouble`.
- Test `SAVE TEST interrupted`: write 111, then 222; move the save onto `.bak`; put a whole save holding 333 at
  `.tmp`; `read_from` gives 333 and not "restored" (today 222, "restored").
- Test `SAVE TEST write_fails`: make `<path>.tmp` a directory, `mark()`, `write()`; `_dirty` is still true (today
  false).
- The kill case is sure. The Windows rename failure is likely but unconfirmed; a `save_trouble` line per failed
  rename on the PC would show it.

**3. The play log and its report call things hitches that are not.** `src/world/RigLab.gd:118-119`,
`src/autoload/PlayLog.gd:144-153`, `Main.gd:350-355, 741`, `tools/playlog_report.py:69-98`.
- (a) The Rig Lab, a button on the title, reads a model for every character shown; each becomes a `model_read`
  line.
- (b) Leaving to the title or a lab writes no line, so the report keeps counting the last floor's minutes.
- (c) The frame a place is built in is itself written as a `stall` on that place.
- The reviewer ran the report on small logs: ten minutes at the title after one on floor 0 printed
  `floor 0 11.0`; two lab reads printed as "in the middle of play: 2"; a stall at a `floor_enter`'s own time was
  counted.
- (c) on the game's side is by reading: the coroutine resumes on `process_frame`, before `PlayLog._process`. The
  ledger's "one frame of 0.6 to 18 s" agrees.
- Why: the next AI decides the rest of task 5 from this report.
- Fix: `title_enter` and `lab_enter` lines; no `model_read` unless `main.in_play()`; `_last_ms = -1` after a
  build.
- Tests: `LOAD TEST lab` (three characters shown, 0 `model_read` lines); `REPORT TEST title` (floor 62 s, title
  122 s, quit 722 s prints `floor 0 1.0`); `REPORT TEST build_frame` (that stall is not counted).

**4. The exit tests never take the way players take, and one ruling looks wrong.** `src/core/AutoBot.gd:182-213`,
`src/autoload/Sfx.gd:277`, `tools/ci/exit_test.sh:104-111`.
- Every menu pauses the tree (`Modal.pauses`, the title too), but all four scenes call `close_all()` first.
  `quit_game()` is never run paused.
- Change the timer's second argument and Quit does nothing; since `Main.gd:55` the window cannot be closed
  either. No test fails.
- The ruling that a way out cannot have a mutant is true only of the engine's exit lines. Whether `Sfx` was
  hushed before it left the tree is exact.
- Test: scene `quitpaused` (push `Screens.pause(main)`, then `quit_game()`; `STILL RUNNING` fails it; mutant
  `create_timer(HUSH_S, false, false, true)`).
- Test `EXIT TEST hushed`: `Sfx._hushed` is true as `Sfx` leaves the tree; mutants delete `await Sfx.hush()` in
  `Main.quit_game` and `AutoBot._quit`.
- Sure by reading.

## Minor (Nice to Have)
5. `src/core/SaveRules.gd:27`: `is_equal_approx` allows one part in 100,000. A world seed off by up to about
   17,000 passes `roundtrip`; a fresh seed from the same second differs by under 9,973. Compare whole numbers
   exactly. Mutant: `_merge` skips `"seed"`; `roundtrip` must fail (it survives today).
6. `SaveRules.gd:99-101`, `tools/ci/save_test.sh:35-39`, `AutoBot.gd:531-535`: `second_launch` continues on floor
   2, but its lord, pit and monument are on floors 1, 0 and 4 (the lord's key is `kind`; the game reads `type`).
   `_world_memory` never meets numbers from a file. Both launches run `--at-god` though the comment says mortal,
   and `--at-seed=92` replaces the saved seed. Test `SAVE TEST world_memory`: lord, corpse and monument stand on
   the continued floor.
7. `Save.gd:171-172`: `.bak` turns over at every write (about every 2 s in play) and nothing is flushed, so a
   power cut can take both files. Keep one copy made at launch. Test `SAVE TEST launch_copy`. Unconfirmed: cut a
   VM's power in play.
8. `PlayLog.gd:41-44` with the report: a session cut in its last line, then a new launch, glues the `launch` line
   to the torn one. Run: two sessions of 11.1 minutes printed as one of 1.1. Begin an appended log with a newline.
   Test `REPORT TEST cut_then_launch`.
9. Small gaps in what is read ahead:
   - `src/world/Level.gd:483-487`: kinds loosed by breakables are not followed through `Enemy.brings`;
     `LoadRules.gd:211-213` mirrors that. Harmless today.
   - `Main.gd:262` wakes the second hero without `read_later()`.
   - `src/actors/GearRig.gd:174-176`: a second-form skin's three textures are read when a broken piece is patched
     at a well; `Assets.texture` is not counted.
10. `save_test.sh:71`, `load_test.sh:82`, `exit_test.sh:82`: a runner killed outright leaves its mutant in `src/`,
    and the next run copies it over the keep file. Refuse to start when `git diff --quiet -- src` fails.
11. No mutant for `Save.gd:169-170`, the `EXIT_TREE` half of `:35`, `:89`, or `Main.gd:55`.

## Declined to judge
- Two copies of the game running at once: not a stated use.
- Float handling outside the paths named above: older code.
- Music and effect-texture reads in play (`Sfx.gd:244`, `FxParts.tex`): the range claims models only.
- First-draw cost of preloaded models on a real card, video memory with two heroes, cold-disk loading time, the
  cost of `write()` every 2 s: need a renderer or the PC.
- A save that is valid JSON of the wrong shape: hand-made files only.
- The report crashing on invalid UTF-8 or a non-numeric `t`: the game writes neither (names are ASCII).
- `save_trouble.kept` naming one of two files set aside: wording.
- `tools/ci` on Windows (CRLF checkouts): the handoff runs it in the cloud.
- The other rulings (`later_ids` instead of `ids_for`, no background loading, no stalls line in the probe, one
  commit): sound. One cost is missing from the second: Windows marks a window that stops answering "Not
  responding", and the ledger measured 4 to 18 s on a cold disk.

## Assessment
**With fixes.** Ordinary play is sound, no way was found to tear a save, and the loading fix covers every model
that could be traced. But two promises fail at the edges: an unread save can be overwritten, and the newest save
can be stranded and reported as damage. The report the next decisions rest on also over-counts hitches. Fix 1 to
4 test-first before the merge.
