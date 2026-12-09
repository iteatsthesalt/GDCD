# What the plan of 8 December left (the game's side)

The five tasks of `docs/plans_2026-12-08/lists_game_side.md` were each read by a second agent, and the branch
as a whole by a third. This file holds every point those reviews set aside as minor, word for word from the
plan's ledger, numbered by task in the order they were found, and what became of each. None of them was
judged to stand in the way of the merge; the review of the whole branch named two as cheap to do first, 1.2
(the comments at `Save.gd:342-344` and `:361-364`) and 4.1 (`ShadowRules.gd:129`). Line numbers are those of
the day a point was found. The lists before are `docs/reviews_2026-12-07/deferred.md` and
`docs/reviews_2026-12-06/deferred.md`; `AI_HANDOFF.md`, "Next up" 14, says what to take first.

## Task 1

- **1.1** the branch "a file at .tmp cannot be removed" (Save.gd:352-353) has never run: a directory is no file to file_exists, so the suite's stand-in walks past it; on this machine an immutable file (chattr +i, as root, ext4) is a real stand-in for a held file: rm, mv and a write are refused and it is still a file. The test the reviewer names: a whole .tmp of 111 made immutable, Save.wipe(): one more save_trouble line for the step, _dirty true, read_from says 'stranded' with 111; then the flag off, Save.write(), and no file holds 111
- **1.2** the comments at Save.gd:342-344 and :362-363 name one of two cases: a write that stops at "make room for the new save" leaves the same whole .tmp with the old save still at its path, and the next launch reads the old save, not .tmp
- **1.3** the last case of burn_after_failed_write no longer looks at the copies: with the new world read from .tmp first, a .bak or .launch left with 111 would pass; one more assertion (_burned_in(path, 111) empty right after Save.wipe()) would say it (SaveRules.gd:653, :661-663)
- **1.4** the report quotes the brief with words that are not in it ("unless the removal itself failed"); the state it describes is real

## Task 2

- **2.1** no test covers that waking the second hero in the town reads its stand's textures (Main.mode_changed -> read_later); the tests wake and partner_ready count models only
- **2.2** what is read ahead is given in megabytes but not set against the budget or against how long it stays: Assets._tex_cache is never emptied, so a partner's 47.5 MB stays for the session; by reasoning the worst case stays under the 2,048 MB cap, and it is not measured (the probe plays one hero)
- **2.3** stand_ready appends the clad id to its wanted list without a check for a duplicate (LoadRules.gd:506); harmless today
- **2.4** no mutant breaks the new loop in Main.read_later that reads the textures (Main.gd:328-329); the one mutant empties the town's list
- **2.5** outside the task: in the <place>_named test the town's count "carried by" takes the rows of a being whose stand is what it wears twice (LoadRules.gd:228-235): "21 of them" includes duplicates

## Task 3

- **3.1** the report's list of what boss_dead does not put back leaves out life["kills"], the gear's tempering (Hero.gd:1236-1237) and the boss's certain flask drop (Dungeon.gd:1462-1465); no later test reads them (the implementer was asked to correct the list in the fix round)  
  *Settled: done in the fix round of task 3: the report lists them (3.2 is that point now).*
- **3.2** the test boss_dead leaves four things changed that it does not put back: life["kills"], the gear's tempering (Hero.gd:1236-1237), the boss's certain flask drop (Dungeon.gd:1462-1465) and the fear on the room's foes; the report lists them now and no later test reads them
- **3.3** the report's table of first failures still shows the old passing line for wired (task-3-report.md:72); its section "Fix round 1" has the new one

## Task 4

- **4.1** the line of a place prints "N spot light(s) casting none" also when one casts, so a failing line would say both that none casts and that one does (ShadowRules.gd:136)
- **4.2** the rule on spot lights is exercised on floors only: the town has no spot light (ShadowRules.gd:98-99); as the brief has it
- **4.3** the new parenthesis in the tests-table row "What casts shadows" is long and nested (AI_HANDOFF.md)

## Task 5

- **5.1** torn_write never checks its premise, that JSON.stringify writes \v and the parser rejects it; a later engine parsing \v would make it fail with words that read like a Save defect (SaveRules.gd:383-404)
- **5.2** clean_start assumes the scene runs without --at-keep-save and does not check it (SaveRules.gd:258-268)
- **5.3** one `godot_bin --version` was run outside lock_run.sh (starts no project; harmless, but outside the one-Godot rule)

## The final review and its wave

- **Final.1** the parked branch ab6bfc2 (the 8 m first shadow pass, task 4) no longer comes back with one merge: it carries its own copy of the spot-light rule, and merging it conflicts in AI_HANDOFF.md and tools/ci/shadow_rules.sh (ShadowRules.gd may get the loop twice)
- **Final.2** quit_check reads the last line of a log that may also hold earlier sessions; the scene's own tests would fail first (playlog_test.sh:1095-1105)
- **Final.3** docs/DESIGN.md:201-202 does not say that the stand's textures read in the town stay in memory for the session (up to about 92 MB with two heroes; Assets._tex_cache is never emptied)
- **Final.4** the finding on Level.gd:159-160 (the hero's shadow in the sun's first pass) stays open while the 8 m pass waits for the owner
