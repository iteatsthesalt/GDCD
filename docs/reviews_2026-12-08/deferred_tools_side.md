# What the plan of 8 December left (the tools' side)

The five tasks of `docs/plans_2026-12-08/lists_tools_side.md` were each read by a second agent, and the branch
as a whole by a third, whose one important finding (no plain line when Godot is missing) and four false
sentences of the documents were fixed in one wave before the merge. This file holds every point those reviews
set aside as minor, word for word from the plan's ledger, numbered by task in the order they were found. None
of them was judged to stand in the way of the merge. Line numbers are those of the day a point was found. The
list of the game's side of the same day is `deferred.md` beside this file.

## Task 1

- **1.1** the time limit and the mode seeds are not in the runner's suite (both start a run); seen by hand on scratch copies with a made-up GODOT (limit_check.log and seeds_check.log in /home/claude/tmp/tools_1/); the controller's run of three seeds uses seeds for real
- **1.2** word() is defined twice, the same one-liner in seeds and in repeat (perf_shots.sh:250, :297)
- **1.3** seed_ok accepts leading zeros: 011 gets the log perf_q2_seed011.log while Godot likely runs seed 11 (perf_shots.sh:80-86)
- **1.4** the room-left percentages and the caps of heaviest are never asserted, and memory over its cap is never tested: a mutant in room() (:115) or one dropping `|| mb > mcap` (:113) survives (perf_shots_test.sh:90, :97-104)
- **1.5** tex_modes_test.py's docstring still describes a test of check only (tex_modes_test.py:2-9)
- **1.6** the usage text of apply says "Ends with TEX set: <n> changed... -> ok|FAILED"; the no-models line does not begin so (tex_modes.py:114)

## Task 2

- **2.1** three of the four plain-mode judgements (a SCRIPT ERROR, the leak lines, a non-zero Godot exit) were never seen making the run FAILED; only the summary line was (perf_rules.sh:40-42)
- **2.2** the mutant `rules` breaks the test harness (PerfProbe.gd:108 rule_phase(bot)), not game code; it checks only the summary's counting (perf_rules_mutants.txt:20)
- **2.3** the header says "well under a minute" and AI_HANDOFF.md:64 says "seconds" (perf_rules.sh:13)

## Task 3

- **3.1** the report's account of the kill is off: three mutants had finished, not one or two (kill_run.out), and the orphaned Godot inherited the lock's fd 9, so the lock most likely stayed held
- **3.2** recovery is per runner: a mutant left by a killed save_test.sh goes unnoticed by the other seven runners until save_test.sh runs again (mutant_guard.sh:22-29)
- **3.3** guard_recover cannot tell a dead run from a live one; only the lock keeps a plain run from putting the file back under a live mutants run (a pid in the mark would) (mutant_guard.sh:22-29)
- **3.4** a kill during sed -i can leave a sedXXXXXX file in src/; the guard neither removes nor names it (mutant_guard.sh:45)
- **3.5** the mark's path is not checked to lie under the project; a copied or moved tree would recover into the old one (mutant_guard.sh:23, :59)
- **3.6** guard_test kills only after a finished guard_break; kills between its steps and inside guard_put_back are argued, not tested (guard_test.sh:34-45, :56)
- **3.7** a comment lost a space: "# did_not_apply:an expression..." (guard_test.sh:102)

## Task 4

- **4.1** Godot runs inside the `while read ... < gear_mutants.txt` loop and inherits that file as its stdin; if it ever read stdin, later mutant lines would be lost without a word (save_test.sh has the same pattern); fix: < /dev/null (gear_test.sh:60, :81-85)
- **4.2** the one-run mode of selfplay_test.sh does not check that seed and seconds are whole numbers; a word stops the script under set -u without a FAILED line (selfplay_test.sh:45-50)
- **4.3** the plain gear mode never lists the SCRIPT ERROR lines, unlike fx_test.sh:41 and selfplay_test.sh:40 (gear_test.sh:31)
- **4.4** the run functions of fx_test.sh and gear_test.sh are near copies (the repository's one-file-per-runner convention) (fx_test.sh:24-43, gear_test.sh:22-36)
- **4.5** the row "The rest of the battery" says the armour mutants are what workspace_scripts/mutants_gear.sh ran; that copy is older, gear_mutants.txt follows the workspace's newer one (AI_HANDOFF.md)

## Task 5

- **5.1** README.md:411 and AI_HANDOFF.md:60, :106 say every runner or test in tools/ci/ runs from battery.sh; bat_test.bat and tex_quality.gd do not (battery.sh:27-28 says so)
- **5.2** `screens_test.sh pictures <dir>` is a software-renderer check that no mode runs and no document names as left out (screens_test.sh:43-70)
- **5.3** selfcheck.sh finds the runners with a mode `mutants` by one spelling only; another spelling would be missed and `modes` would fail open (selfcheck.sh:63)
- **5.4** at the next `full`, source_copy deletes the copy an earlier failed comparison kept (battery.sh:113-116)
- **5.5** the AI_HANDOFF.md row "The rest of the battery" may mislead next to battery.sh (also the implementer's concern)

## The final review and its wave

- **Final.1** in every mutant(), a file not put back is only printed as NOT PUT BACK and does not fail the verdict; full's src comparison would catch it (save_test.sh:92-93)
- **Final.2** battery.sh copies all of src/ into $CI_OUT inside the project (safe only because .ci starts with a dot), and keeps it after a failed comparison (battery.sh:111-115)
- **Final.3** battery.sh full with uncommitted changes in src/ fails under the name "knight_test.sh mutants" (knight_test.sh:36-39 refuses to start); a `git status --porcelain -- src` check at the start of full would say it plainly and would also keep a stray file from an earlier failed full out of the next baseline
- **Final.4** the scripts use cmp, diff, find and xargs, outside the plan's portability list (a note)
- **Final.5** battery.sh's title line still says "Every test in tools/ci/ in one command" above the header that lists what it does not run (battery.sh:2)
- **Final.6** the tests paragraph of AI_HANDOFF.md (about lines 60-66) is now one long sentence, true but hard to read
- **Final.7** the runners started alone still have no Godot check (exit=127 and no plain line); the review called it optional
