# Review of phase 2 (the play log), range 0c336e4..f8030b6, by a fresh reviewer, 6 December 2026

Paths are relative to the project; lines are 85abfa0's (the same tree as main cd7b50f). Every finding exists there;
only I1 is new since f8030b6. Godot was not run by the reviewer; `report_test.py` gave 7 of 7 ok. "Confirmed" means
the reviewer ran the report on a log written by hand; the rest is sure by reading unless marked.

## Strengths
- One flushed line per event and one clock read per frame; real play never truncates the log; self-tests and
  `perf_test.bat` use their own log and save.
- Nothing personal is written. F9 works paused, in menus and while loading; held down it makes one flag.
- Both .bat files quote every path and always end in `pause`. The report reads an empty log, a cut-off line and
  unknown kinds without failing.

## Important (Should Fix)

**I1. The report puts flags in the wrong place.** `tools/playlog_report.py:168` calls `where(e)` after the loop,
when `here` (72-75) is the log's last place. Confirmed: a town flag followed by `dive_enter` prints "on the Dive";
a Dive flag followed by `floor_enter 3` prints "on town". The next AI looks in the wrong place. Fix: store the
place when the flag is read. Test `REPORT TEST flag_place`: the rows say "town" and "the Dive".

**I2. The game's own long frames count as stalls in play.** `src/autoload/PlayLog.gd:144-148`; report 110. A place
is built in one frame, so every `*_enter` or `companion_wake` over 250 ms is followed by a `stall`
(`AI_HANDOFF.md:331`), which the report counts (confirmed). F9 probably adds one: `save_png` (line 80) runs on the
main thread (unconfirmed; on the PC, look for a `stall` right after a `flag`). Task 5 is triggered by "stall
events after a floor's banner". Fix: skip the watch for that frame (`_last_ms = -1`); save the PNG on a worker
thread. Test `PLAY TEST own_stall`: `enter_floor(0)` writes no `stall` (today 1).

**I3. The report hides how a session ended and which session a flag is from.** Report 80-85, 165-169. Confirmed:
two sessions, the first without `quit` (a crash), print only "sessions: 2"; both flags print "at 300 s"; `when`,
`version` and unknown kinds (`companion_wake`, `quit`) are never shown. Fix: a line per session (when, version,
minutes, "ended without quit") and the session on each flag. Test `REPORT TEST sessions`: the output names the
session without `quit`.

**I4. "Flag this moment" in the pause menu saves a blurred picture.** `PlayLog.gd:97-100`,
`src/ui/Screens.gd:118-120`. The pause blur (`src/core/Main.gd:866`, 0.7) eases out by `dt*7` a frame
(`src/fx/PostFx.gd:231`), and the picture is the first frame after the menu closes: 0.62 at 60 fps. A reader may
take the blur for the fault. Fix: stay paused, hide the menus, drop the blur at once, then take the picture.
Test `PLAY TEST menu_sharp`: wait until the blur is over 0.6, press; when the flag line appears,
`main.post.value("blur") < 0.05`.

**I5. A folder named like the exe is taken for Godot.** `play.bat:10-12`, `perf_test.bat:11-13`: `if exist` is
true for folders, and Windows' "Extract All" on `Godot_v4.7.2-stable_win64.exe.zip` makes a folder of exactly that
name. Put beside ASHROOT, as the message advises, it is "found", `start` opens it in Explorer (fairly sure), and
the success text follows. Fix: reject `"%GODOT%\"` and look inside it. Test on Windows, `BAT TEST godot_folder`:
the exe inside runs.

**I6. Neither .bat checks what happened.** `play.bat:22-31` always ends "The play log ... are in", even when Godot
crashed (`errorlevel` is never read) or nothing was copied. `perf_test.bat:27-36` prints a log without
`PERF TEST all` as a result. On a copy not yet imported (archives ship no `.godot`:
`workspace_scripts/make_dist.py:20`) the game cannot find its classes (`AI_HANDOFF.md:46`): probably a dead window
that never closes, and the "first import" message cannot show, since Godot creates the log file anyway
(unconfirmed; run a copy without `.godot`). Fix: check for `.godot\global_script_class_cache.cfg`, read
`errorlevel`, say when no log was found, require `PERF TEST all`. Tests on Windows, `BAT TEST not_imported`,
`no_log`, `perf_cut`: each prints a failure, not the success text.

## Minor (Nice to Have)
- **M1.** `PlayLog.gd:42-44, 62`: the write position is set once, so two games at once overwrite each other's
  lines, and a torn last line swallows the next `launch` (confirmed: two sessions read as one). Fix: `seek_end()`
  before each line. Test `PLAY TEST two_writers`: a line appended through a second handle survives the next
  `event`. Also, a log that cannot be opened is silent, and F9 still says "It is in the play log" (58-59, 91-92).
- **M2.** CRLF holds only for a git checkout, but archives are zipped from the working tree
  (`make_dist.py:29, 45`), where git has not rewritten the two files since they were made (reflog). Unconfirmed:
  `git ls-files --eol play.bat perf_test.bat` there must say `w/crlf`.
- **M3.** No test or mutant covers the `boss_dead` hook (`src/world/Dungeon.gd:1492`), `quit` (`PlayLog.gd:52`),
  the stall wiring (146-147; the test calls `frame_took` itself) or the picture. `tools/ci/playlog_test.sh:34-37`
  exits 0 with script errors.
- **M4.** `perf_test.bat:25`: V-Sync caps the frames a second at the screen's refresh rate, so a 30 Hz screen
  fails every place. Add `--disable-vsync`.

**Rulings.** Task 4's are sound, at two costs: `.gitattributes` alone does not keep CRLF (M2), and `life_begin` in
`Save.begin_life` counts a companion's life in "lives begun". The bug hunt's ruling that the play log gives the
stalls verdict leans on I2's count.

## Declined to judge
- No frame-rate samples, so a steady 20 fps leaves no trace: the plan asks for `stall` only.
- `launch` has no quality, resolution or graphics card; pause time counts as play: not in the plan.
- The PC line's game shares the user folder, so `play.bat` rewrites its save: `Save.gd` is outside the range.
  Back it up first.
- `make_dist.py` would also zip `.git`, `.ci` and `.superpowers`: outside the range.
- `perf_test.bat` waits for ever if the probe stops on an error, and measures High only: the probe is an earlier
  commit.
- Not judgeable by reading, or rare: Godot printing into the batch window; a self-contained Godot's user folder;
  `xcopy` re-copying every picture; a PC asleep mid-game; the log's missing off switch.

## Assessment
**With fixes.** The game-side log is sound. Fix the report (I1 to I3) before anyone reads an owner's log, and the
.bat files (I5, I6) before the owner's first double-click. Only the .bat tests need Windows.
