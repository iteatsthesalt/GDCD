# What the plan of 7 December left

The six tasks of `docs/plans_2026-12-07/after_reviews.md` were each read by a second agent, and the branch
as a whole by a third. This file holds every point those reviews set aside as minor, word for word from the
plan's ledger, numbered by task in the order they were found, and what became of each. None of them was
judged to stand in the way of the merge. Line numbers are those of the day a point was found. The list of
the plan before is `docs/reviews_2026-12-06/deferred.md`; `AI_HANDOFF.md`, "Next up" 14, says what to take
first from both.

## Task 1

- **1.1** coverage: no test for no save, no .bak and a whole .launch (Save.gd:132-133), for Main.gd:338 and :348-349, for a whole .launch beside a whole .bak or .tmp  
  *Settled: in part, in the wave after the final review (`ca36fd1`): the tests `launch_copy_only` (no save, no `.bak`, a whole `.launch`) and `notice_from_launch` (the title's words). A whole `.launch` beside a whole `.bak` or `.tmp` is still not tested.*
- **1.2** a scene that dies in launch_copy_kept or burn_after_failed_write leaves a directory that _clean() does not remove (SaveRules.gd:419-421, :449-451; as deferred 1.8)  
  *Settled: made on 8 December in the plan `lists_game_side`, task 1 (`f58cd83`): `_clean()` also removes the directories that begin with the self-test save's stem.*
- **1.3** the two new steps are logged with "status": "not_written" as "a step of a save", which they are not (Save.gd:303, PlayLog.gd:19-20; as deferred 1.11)
- **1.4** launch_made rests on the file's modified time and the system clock; its comment should say so (AutoBot.gd:701-708)
- **1.5** when the burn's write fails, wipe() removes .bak at once without reading it; that can remove a torn .bak that read_from could not set aside and that the title promised to keep (Save.gd:347-348 with :355; the ruling's design, and the code before the task did the same)  
  *Settled: closed as meant by the final review: a `.bak` left in place may be whole and only held, so sparing it could keep the burned world.*
- **1.6** the waiting play-log lines are tried again every frame for the whole session, not only at launch; a line told late carries the time it was written, not the time of the failure; on a full disk a later try could be glued onto a partly written line (Save.gd:42-44, :321-335)
- **1.7** told_later makes a directory at .launch.tmp that _clean() does not remove if the scene dies there (SaveRules.gd:467-469; as deferred 1.8); it stands in for a launch by setting PlayLog._file to null, and the re-review file names the real launch that could stand behind it  
  *Settled: made on 8 December in the plan `lists_game_side`, task 1 (`f58cd83`): the same `_clean()`.*
- **1.8** "the save as it lay when the game last started and read it whole" is still not quite true when that start's copy failed at reading, opening or writing: the copy is then older than the sentence says (Main.gd:335, :350, Save.gd:18-19, README.md:389)

## Task 2

- **2.1** no test covers the guard for an affix the game does not know (Dungeon.gd:1213-1214): an `if false:` there would survive, and without the guard Enemy.gd:490 ends in a script error  
  *Settled: made in the wave after the final review (`ca36fd1`): the test `unknown_affix` with its mutant.*
- **2.2** the test's _level_of turns Enemy.setup's experience formula round (SaveRules.gd:172-180); a change to the formula fails the test loudly
- **2.3** the fixture's pit and monument lie where floor 2 of seed 20261207 has open floor (SaveRules.gd:154, :160-161); a change to how floors are made fails world_memory for a reason that is not the save's
- **2.4** the second launch's first line prints seed=91.0, the seed read from the file being a float (AutoBot.gd:616); cosmetic, new with this task

## Task 3

- **3.1** when the game quits inside the two frames, the one frame already measured is dropped: no first_draw and no stall line (PlayLog.gd:75-77, :173-179)
- **3.2** no test prints the flag mark on the report's session line: floor 0's flagged frames are never a session's longest in FIRST_DRAW (playlog_report.py:265-266)  
  *Settled: made on 8 December in the plan `lists_game_side`, task 3 (`d356534`): the report's test `flag_shown`.*
- **3.3** deleting `_drawing_flag = false` (PlayLog.gd:92) survives the suite: a second line of BUILT after a flagged first one is not tested for the mark  
  *Settled: made on 8 December in the plan `lists_game_side`, task 3 (`d356534`): the test `flag_once` with its mutant.*

## Task 4

- **4.1** nothing pins that later_ids goes through with_brought (Level.gd:486): the mutant `for k in kinds:` would survive; it cannot be pinned without changing const data
- **4.2** loosed_ready no longer requires that there are loosed kinds, it only prints them (LoadRules.gd:385); harmless today: the test `tables` checks what breakables loose
- **4.3** docs/DESIGN.md:205 still says "since a piece broken now can be mended there" of every hero in a place; for the partner in Chaos it is as untrue as the sentence the round corrected (the clause is from before the task)  
  *Settled: fell away: the sentence is true. After a swap (Tab) the Armourer mends the partner's piece; the ruling it rested on was wrong and was taken back (the log of 7 December, later, "Decisions made" 9).*
- **4.4** the printed line of town_quiet (from the plan before) does not say that the test does the mending  
  *Settled: fell away: the game can do that mending itself after a swap; the tests `partner_ready` and `stand_ready` now go the game's way (`8bdc979`).*

## Task 5

- **5.1** the xcopy of the flagged pictures is still not checked, so the success text can follow a picture copy that failed (play.bat:56, :69; there before this task, outside its four findings)
- **5.2** no case of bat_test.bat runs either file down its ok path through the changed lines (play.bat:55 falling through to the success text; perf_test.bat:26-29 with old reports that can be deleted): on the PC, "Next up" 6 steps 3 and 4 are their first run
- **5.3** the text checks of bat_check.py still say ok for `if exist "%REPORT%" type "%REPORT%"` inside :old_report, for `erase` in place of `del` before the copy, and for `exit /b 0` at :end or `set "RESULT=0"` in :not_copied (bat_check.py:148, :94, :160-161)
- **5.4** README.md:77-79 and :362, play.bat:9 and perf_test.bat:9 still describe bat_check.py as line ends, line lengths and bytes only: not false, no longer the whole of it  
  *Settled: in part, in the wave after the final review (`c817181`): `README.md` names the three text checks. The comments at `play.bat:9` and `perf_test.bat:9` stand as they were.*
- **5.5** "del does not say when it fails" (perf_test.bat:24-25, bat_check.py:28): it prints "Access is denied." in the window; what it does not do is end with an errorlevel other than 0

## Task 6

- **6.1** no mutant makes a guard of the rules fire ("did not take its shape", "nothing shown", "did not open"); the reviewer's own probe made each say FAILED (ScreenRules.gd:97-102, :147-150)
- **6.2** under `expand` the canvas only grows, so a 4:3 or 21:9 line can hardly fail alone (in all nine mutant logs the 16:9 line fails whenever another shape's does); the one thing a shape changes, the height of text in window pixels, has no rule: the owner's question  
  *Settled: the height of small text is put to the owner (`AI_HANDOFF.md`, "Decisions waiting" 13); no rule was written.*
- **6.3** the report's table has nine rows for 27 pictures; "the lock-on brackets on the goblin" is not what pictures 25 to 27 show (the mark lies over the Knight's back, the foe behind him); the boss's title is hard to read at every shape, not at 4:3 only  
  *Settled: the boss's title is put to the owner (`AI_HANDOFF.md`, "Decisions waiting" 13); the report's table stands as it was.*
- **6.4** the death screen's entry and fate are copied from AutoBot.gd:566-568 into ScreenRules.gd:167-171 (data, not logic)
- **6.5** there is no src/core/ScreenRules.gd.uid (every other script under src/ has one); it cannot be made here without the editor; the owner's editor will write it as a file git does not know: for the handoff's "must know"  
  *Settled: told in `AI_HANDOFF.md` (the log of 7 December, later, "What the next AI must know" 4).*
- **6.6** states the scene does not set up: the HUD's banner and help line are switched off by _goto before the HUD is judged; the boss's bar has a short name and title only; the forge has four whole pieces only
- **6.7** the comments of screens_mutants.txt:8, :18, :22 say the 21:9 line "must stay ok" under the 4:3 mutants, but the runner never checks that
- **6.8** the runner's own header still says "what can be read or pressed lies wholly inside the window" (screens_test.sh:2-3), in a file the fix edited
- **6.9** the test scene reaches into the HUD's private _toasts (ScreenRules.gd:233)

## The final review and its wave

- **Final.1** the old copy made at launch is removed in the same moment its unflushed replacement is written (Save.gd:188-202); narrow window, cannot be made here
- **Final.2** stand_ready counts the models read at the forge's stand, not its textures (the wave's concern 3; the final review's "declined to judge" 6)  
  *Settled: made on 8 December in the plan `lists_game_side`, task 2 (`e2a8490`): the town reads the stand's textures ahead (`GearRig.stand_textures`, `Main.read_later`), and `stand_ready` looks for them in the texture cache.*
- **Final.3** when the burn's write stops after the old save has given up its name, wipe() removes the burn's own new world and the settings it kept from .tmp; if every retry fails until the game ends, the next launch has default settings (Save.gd:347, :358). The fix the re-review names: remove .tmp in wipe() before its write(), when it can only hold the burned world, and not after  
  *Settled: made on 8 December in the plan `lists_game_side`, task 1 (`f58cd83`): `Save.wipe()` removes `.tmp` before the burn's write; the test `burn_after_failed_write` keeps the settings through a failed last rename.*
- **Final.4** town_named's printed words say "carried by" of a count that now includes the stand's set (LoadRules.gd:232-234 with :252)  
  *Settled: made on 8 December in the plan `lists_game_side`, task 2 (`e2a8490`): the line says "carried by, or shown on the forge's stand for".*
- **Final.5** stand_ready may begin a life in the scene's save and leaves Save.meta["last_life"] on the town's life; it puts back main.life only (LoadRules.gd:486, :508-511)  
  *Settled: made on 8 December in the plan `lists_game_side`, task 2 (`e2a8490`): `stand_ready` puts `Save.meta["last_life"]` back (or erases it) at its end.*
- **Final.6** docs/DESIGN.md:15-16 gives a lord's strength as x2.6 to x4.6; the lord made in the session has x1.5 on what the foe was (x3.3 for an elite) until its floor is built again (Dungeon.gd:1550-1561); older than the branch
