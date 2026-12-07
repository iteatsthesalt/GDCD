# What the review fixes left (7 December 2026)

The fixes for the three reviews of 6 December (`docs/plans_2026-12-06/review_fixes.md`) were each read by a
second reviewer, and the whole branch by a third. This file holds every point those reviewers set aside as
minor or out of scope, word for word from the plan's ledger, numbered by task in the order they were found
(the numbers the final review used), and what became of each. None of them was judged to stand in the way
of the merge. Line numbers are those of the day a point was found. `AI_HANDOFF.md`, "Next up" 14, says what
to take first.

## Task 1

- **1.1** the first step of write() (put a stranded .tmp in place) has no test and no mutant; one more write in `interrupted` and an `if false:` mutant would prove it  
  *Settled: made in the last wave (the test `stranded_kept` and its mutant).*
- **1.2** no check of the save_trouble line on a failed write, of the two new notice sentences; `interrupted` should ask for "stranded"; `never_overwritten` should also check that the save path holds a save afterwards
- **1.3** read_from looks at .tmp only when the save path is empty; with a damaged save and a whole .tmp it restores the older .bak, and the unread .tmp is lost two writes later (needs two faults at once)  
  *Settled: made in the last wave (a whole `.tmp` is read before `.bak` when the save gives no world).*
- **1.4** write() parses four times a write where it parsed twice, on the main thread
- **1.5** two comments in Save.gd say more than is known ("Windows refuses the others"; "Nothing that was not read is written over")  
  *Settled: settled earlier, by task 1's own fix round.*
- **1.6** the last write, at tree exit, cannot log a failure (PlayLog has left the tree before Save)
- **1.7** Save.gd:206 has a removal and a set-aside in the two arms of one conditional expression  
  *Settled: settled earlier, by task 1's own fix round.*
- **1.8** a scene that dies inside `write_fails` leaves its directory behind, and every later write of every later run then fails
- **1.9** `held` depends on the system clock and the time-zone bias agreeing with what `_set_aside` uses; a change of daylight saving time inside its ten seconds makes it fail
- **1.10** since the fix round a held save at `path` adds two save_trouble lines on every retry (Save.gd:221-227: "keep the save from before", then "make room for the new save"); at 4147093 it logged once  
  *Settled: made in the last wave (each failed step is told once since the last clean write).*
- **1.11** a write that landed without a rotation is logged with "status": "not_written" (Save.gd:223 through _write_failed)
- **1.12** `backup_held` covers only the arm where the rename path -> .bak fails; the arm where .bak cannot be removed or set aside (Save.gd:216-220) has no test and no mutant

## Task 2

- **2.1** the first drawing of a place (the second skipped frame) is now recorded nowhere; a later change should write that measure under a name of its own  
  *Settled: made on 7 December in the plan `after_reviews`, task 3: the play log's line `first_draw` holds the two frames.*
- **2.2** `own_stall` says ok on nothing where a floor builds in under 250 ms; only floor_enter of the five kinds has a test
- **2.3** `menu_sharp` waits by frames (240) for a blur that eases by the clock (0.28 s); a faster machine can say FAILED with no defect  
  *Settled: made in the last wave (`menu_sharp` waits on the real clock).*
- **2.4** tools/ci/load_mutants.txt:5-7 says breaking read_later() in Main.enter_hub changes nothing; since 9baaf3f the town's mend makes it noticed, so that mutant can very likely be added  
  *Settled: made on 7 December in the plan `after_reviews`, task 4: the mutant is in the list; it was killed by `town_quiet` since the town's mend.*
- **2.5** no test runs the newline for a cut log (PlayLog.gd:57-61) or the two "cannot be written" toasts (PlayLog.gd:116-119)
- **2.6** wording: README.md:39-40 ("the one in which the game builds a place": it is two frames, and the companion's waking); PlayLog.gd:27 ("both keep their lines": not if both write in the same instant; a game cut mid-line while another runs gets the other's next line glued to it)
- **2.7** flag_from_menu sits in PlayLog but drives Main's menu root, post effect and menu; Main._mix reads the hidden root back
- **2.8** AI_HANDOFF.md:62 still lists `playlog` among the scenes that can be run directly; run that way `unwritten` says FAILED by design (the runner's limit is missing) and so does PLAY TEST all: the row must say that `playlog` is run through tools/ci/playlog_test.sh (the controller changes it in the final handoff edit)  
  *Settled: made true in AI_HANDOFF.md at the merge.*
- **2.9** `unwritten` reads the last toast without checking that this press made it, nor that it says "cannot be written" (PlayLogRules.gd:86-93); a stale toast from `flag_frame` could "kill" its mutant

## Task 3

- **3.1** a model_read written while the player is on the title or in a lab is still counted "in the middle of play" (playlog_report.py:465, 532-535); stalls there are "not play"  
  *Settled: made on 7 December in the plan `after_reviews`, task 3 (the report's test `title_reads`).*
- **3.2** "ended without quit (the game was cut off or crashed)" is also printed for a session still running when the report is made (playlog_report.py:506)  
  *Settled: made on 7 December in the plan `after_reviews`, task 3 (the report's test `still_running`).*
- **3.3** older logs have no title_enter, so the title's time after a quit to it still counts on the last floor, with no remark
- **3.4** `cut_then_launch` checks only the second session's minutes; the first (11.1) and the line for 2026-12-03 14:00:00 are not checked
- **3.5** `flag_place`: the town flag's row is already right on the old code; only the Dive half fails before the fix (a gap in the plan's mandated log)
- **3.6** no test covers a hit_taken or boss_dead clearing dead_at (playlog_report.py:469, 478)
- **3.7** main() of the report is about 200 lines with a closure changing dead_at through nonlocal; parse, tally and print could be functions
- **3.8** the guess line also appears after an ordinary death followed by a new life (playlog_report.py:155 feeds after_death too); its "(a guess: ...)" tail and the docstring fit only the title/quit case
- **3.9** the new README bullet is one long unwrapped line (README.md:59)

## Task 4

- **4.1** AI_HANDOFF.md:424-426 (decision 7 of 2 December: the exit mutants "break the silence itself, not the ways out ... caught about 6 times in 10") and :234 ("no test proves the sounds were silenced") are no longer the state of things; the controller says so in the final handoff edit (dated entries stay as the record of their day)  
  *Settled: made true in AI_HANDOFF.md at the merge (the log of 7 December, "must know" 4).*
- **4.2** `hushed` reads a flag set at the very start of Sfx.hush(); a way out that calls hush() without `await` would still say ok (a limit of the brief)
- **4.3** two different lines are named `EXIT TEST hushed:` (the game's per run, the runner's total); the mutant extraction works only because way_out never prints the total
- **4.4** the hush scene's own `hushed` line is printed but not counted; the NOT PAUSED guard has no mutant of its own

## Task 5

- **5.1** Medium's shadow plan is not pinned: with Medium made equal to Low every test still says ok, while README says Medium keeps the sun's shadows (ShadowRules.gd:52-54)
- **5.2** `tex_modes.py check` still says ok on three kinds of stale import (a size limit just reset, a normal map newly marked, mipmaps newly asked for) until the next import; tex_quality.gd sees all three; README.md:26 and tex_modes.py:16-19 name only the normal map
- **5.3** perfrules has no runner: its verdict is its printed line, Godot exits 0 whatever it says
- **5.4** a perf log says `being=knight` (the bot's own default, AutoBot.gd:590) and one line on `as the unwritten`
- **5.5** untested corners: the explicit --at-being= branch (PerfProbe.gd:45-47); four of the five placeholder counting sites (Assets.gd:134, 152, 172)
- **5.6** a place that did not arrive is reported as "over budget" in the probe's last line (PerfProbe.gd:239, 266)
- **5.7** PerfProbe._tris_of is a copy of GearRules._tris_of, and PerfProbe.gd carries its own tests (about 100 of 291 lines) where other suites have a *Rules.gd (a new class_name would have needed an import the tree forbids)
- **5.8** a piece whose model AND its .import are both missing is still not counted by the gate (GearRig.piece returns before Assets.scene when has_prop is false); PERF TEST being fails on it for the three beings' own sets only
- **5.9** the count "models that could not be read" overlaps "placeholders" (a missing prop or character raises both) and the same missing path counts again at each place because clear_cache() runs between places; the verdict is right (any nonzero fails), only the two numbers on the line can overstate (Assets.gd:125-126)
- **5.10** ShadowRules.gd:123 prints the reach with %d, so a 0.5 m reach reads "to 0 m" in the plans/town_high lines; cosmetic, the fault text itself uses %.1f

## Task 8

- **8.1** the scene quitlong returns early and so skips the common ending's Save.write() that quitbot and every other scene go through before _quit() (AutoBot.gd:229-248); the write would come before the hush either way
- **8.2** the new line measures `await _quit()`, not Sfx.hush() itself; an await added to _quit() later could let the line pass on a broken hush; a one-line comment at _quit() would guard it (AutoBot.gd:241-247)
- **8.3** AI_HANDOFF.md:455 ("A SceneTreeTimer counts whole frames...") is true but incomplete: that a timer made after a long frame is spent in that same frame is not recorded there - for the controller's final handoff edit  
  *Settled: made true in AI_HANDOFF.md at the merge (the log of 7 December, "must know" 1).*

## Task 6

- **6.1** the scene `perf` never ends when a script fails to compile (AutoBot sets limit = 1.0e9 before the probe call fails): on the owner's PC perf_test.bat's window would then stay open for good
- **6.2** tools/ci/perf_shots.sh:13-14 says a place's PERF lines are the same with and without stills, but fps= and worst_ms= are wall-clock and differ; say "the same triangles, draws and video memory" (README:38 and AI_HANDOFF:73 softer)  
  *Settled: made in task 9 (the runner's header says which fields are the same).*
- **6.3** PerfProbe.gd:329, an unchanged comment is no longer true ("an error late in an entry leaves the old place standing": the probe now frees the old place itself)  
  *Settled: made in task 9 (the comment above the arrival check).*
- **6.4** `PERF TEST fps_views` covers one view only (a judged() that took the highest rate of several views, or only the first, would pass) and not the case of no view (PerfProbe.gd:185-195)
- **6.5** a place with no view fails on a real card as "0 fps (floor 50)", which reads like a slow card; say "no view measured" (PerfProbe.gd:256, :349-353)
- **6.6** AI_HANDOFF.md:140-143 (Next up 10) says "Done on 6 December" (the commit is of 7 December) and does not say that the other half, a place read alone against the full run, is open as Task 9 - for the controller's final handoff edit  
  *Settled: made true in AI_HANDOFF.md at the merge ("Next up" 10).*

## Task 7

- **7.1** play.bat:24-27 and perf_test.bat:31-34: a project path that holds % or ^ is expanded a second time by `call :try`, so Godot in or beside the folder is "not found" (a regression against the old file; rare)
- **7.2** play.bat:53-56: "the copy exists afterwards" passes when the old copy could not be deleted, and the success text follows over a stale copy; drop the del and test errorlevel after copy  
  *Settled: made on 7 December in the plan `after_reviews`, task 5 (`play.bat` tests the copy's result; the check `copy_checked`, the case `stale_copy`).*
- **7.3** perf_test.bat:25-26: the earlier run's reports are deleted before it is known that anything will run, and a del that fails is not noticed, so an old report (with an old "ok" line) could be typed at the end  
  *Settled: made on 7 December in the plan `after_reviews`, task 5 (`perf_test.bat` stops on a report it cannot delete; the check `old_report_checked`, the case `stale_report`).*
- **7.4** play.bat:81-83 and perf_test.bat:122-124: the import command the owner is told to type returns at once at a prompt (Godot is a windowed program), so the import has no clear end; put `start "" /wait` in front or keep only the editor route  
  *Settled: made in the last wave (the message follows the README's first-run steps).*
- **7.5** tools/ci/bat_check.py:49-56 does not look for a UTF-8 BOM or a non-ASCII byte, which would break the files in cmd.exe as surely as LF  
  *Settled: made in the last wave (`bat_check.py` fails on a byte-order mark and on non-ASCII bytes).*
- **7.6** tools/ci/bat_test.bat:2 and :84: the C# source it writes holds `!=`; on a PC where delayed expansion is on by default cmd eats it, the source does not compile and five cases say "did not compile"; `setlocal DisableDelayedExpansion` at the top closes it  
  *Settled: made on 7 December in the plan `after_reviews`, task 5 (delayed expansion is turned off; the check `delayed_off`).*
- **7.7** tools/ci/bat_test.bat:105: the folder premise needs %SystemRoot%\notepad.exe; where it is missing the premise says FAILED with a clear reason instead of testing; explorer.exe would be sturdier  
  *Settled: made on 7 December in the plan `after_reviews`, task 5 (the folder premise uses `%ComSpec%`).*

## The final review and its wave

- **Final.1** no test pins that a readable save plus a whole .tmp reads the save and says "ok" (the ruling of Task 1): one test in SaveRules  
  *Settled: made on 7 December in the plan `after_reviews`, task 1 (the test `tmp_beside_save` and its mutant).*
- **Final.2** the title's words when a whole .tmp is read over a damaged save do not say the save itself was damaged (Main.gd notice)

## Task 9 Part B

- **Task 9 Part B.1** the counted wait in PerfProbe._before_entry is covered by no headless rule (`phase` tests the pure function only); `hint` could count the frames
- **Task 9 Part B.2** `repeat` goes on with its second and third run after the first has failed (up to an hour more for a verdict that is already FAILED)
- **Task 9 Part B.3** the comment of rule_hint (PerfProbe.gd:228) runs to 155 characters and its last two clauses run together
- **Task 9 Part B.4** "23 minutes" for the seven places without stills (docs/DESIGN.md:186, tools/ci/perf_shots.sh:13) has no start time in any log; the timestamps prove 23 to 27 minutes; the rounded "about 25" beside it is safe
- **Task 9 Part B.5** `repeat` refuses a place alone only when it equals the list of places as written; two arguments that give the same log name (repeat town,mines town_mines) would write two runs to one file and compare it with itself (contrived)
- **Task 9 Part B.6** the plan's own text (docs/plans_2026-12-06/review_fixes.md:430, :446) still says `compare` prints `PERF TEST repeat`; the ruling of 7 December renamed that line `PERF TEST compare`

## Out of scope for the task in which it was seen

- **O1** (Task 1) wipe() removes .bak whether or not its write() succeeded; if that write fails, the retry rotates the old world into .bak and the burned world survives as the copy from before (Save.gd:243-251)  
  *Settled: made on 7 December in the plan `after_reviews`, task 1 (a burn removes its copies again when a later write goes through; the test `burn_after_failed_write`).*
- **O2** (Task 1) a save that cannot be read at launch plus a whole .tmp from an unfinished write: the next write puts that .tmp in place, rotates it to .bak and writes the world read from the older .bak over it; nothing is destroyed but the newest save does not win
- **O3** (Task 2) by the implementer's reading only: if the partner wakes in the town after it was built (Chaos chosen at the Ordeal Board), mending one of its pieces at the Armourer would read that piece's model from disk in the middle of play  
  *Settled: the note's premise holds through the swap: Tab swaps the heroes (`Main._swap` makes the woken one's life `main.life`), the Armourer opens on `main.life`'s being (src/ui/ArmourScreen.gd:24-26), and its Mend then mends the woken partner's broken piece. The read-ahead at the wake was made in task 4 of docs/plans_2026-12-07/after_reviews.md (`Main.mode_changed` calls `read_later()`); the test `partner_ready` swaps and mends as the forge does, and nothing is read from disk.*
- **O4** (Task 3) two games writing one log interleave their lines, and the report's one-session-per-launch model breaks (PlayLog.gd:26); true before this change too
- **O5** (Task 5) perf_test.bat:32 keeps only the `PERF ` lines, so on the owner's card a script error is not shown; shadow_rules.sh and perf_shots.sh print Godot's exit status and do not judge it
- **O6** (Task 8) AI_HANDOFF.md:365, the findings row "Leaving the game" lists the ways out as menu, window and self-test and leaves out Quit from the pause menu (Task 4)
- **O7** (Task 6) a killed software-rendered run leaves its Xvfb holding /tmp/godot.lock; check for a stale Xvfb before waiting on the lock
- **O8** (Task 6) AI_HANDOFF.md:461, the log of 2 December says "and so does a place probed alone"; run 3 contradicts it; the new log entry must say so
- **O9** (Task 6) `lvl == before` in _not_arrived compares against a freed object; in Godot 4 the comparison of two objects goes by their validated objects, and a freed one validates to null, so it cannot match a new level at the same address; the rule `arrival` covers the standing case
- **O10** (Task 7) a godot.bat or godot.cmd found by `where godot` cannot be started by the start line either (the old file had the same line); the import check's file says "an import was begun", not "finished"; AI_HANDOFF.md:128-129 says the two .bat files are "built and tested in the cloud" (they cannot be tested there); workspace_scripts/make_dist.py zips from the working tree without running bat_check.py
