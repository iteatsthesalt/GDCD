# What the plan of 10 December left

The tasks of `docs/plans_2026-12-10/balance_and_fixes.md` (thirteen, plus 5b and 12b) were each read by a second agent, and the branch
as a whole by a third. This file holds every point those reviews set aside as minor, word for word from the
plan's ledger, numbered by task in the order they were found, and what became of each. None of them was
judged to stand in the way of the merge. Line numbers are those of the day a point was found. The list of
the plan before is `docs/reviews_2026-12-07/deferred.md`; `AI_HANDOFF.md`, "Next up" 14, says what to take
first from both.

## Task 1

- **1.1** fight_test.sh:15 and AI_HANDOFF.md:85 give different run times
- **1.2** the report's concern 1 overstates the play log's effect: PlayLog.gd:168 adds back overkill, so a saved blow is logged as the health the hero had (1 more than before)
- **1.3** a nonlethal blow now wears armour on the whole blow (Hero.gd:1020, :1029), as the plan's order requires and DESIGN.md:60 says
- **1.4** keg_dodged moves the hero out of the burning ground one frame after the blast; on another floor or seed it could fail with nothing wrong, never pass with something wrong (FightRules.gd about :234-245)

## Task 2

- **2.1** enter_floor does not check that it is still wanted after its wait; on the old code that gave a script error at Main.gd:564; the sinkhole way no longer reaches it, another way into enter_floor could
- **2.2** boss_slowmo_heavy passes blind if G.gd:187 goes back to `if autotest`; a precondition that slowmo moves the clock with time_fx on, and a mutant on that line, would close it
- **2.3** the held tween is not killed when a place is left (Main.gd _clear_level); hit-stop and slow motion ignored up to 1.4 s in the next place
- **2.4** both slow-motion tests set G.time_fx = false at the end instead of restoring the saved value (FightRules.gd)
- **2.5** lines past the wrap width: FightRules.gd header, README.md runner line, fight_test.sh header

## Task 3

- **3.1** fall_ends does not check `visible`; deleting `visible = false` (Hero.gd:427) passes every test (FightRules.gd:484-486)
- **3.2** the _pit_check() call in the fear branch (Hero.gd:458) has no mutant (fight_mutants.txt:28)
- **3.3** deleting Save.mark() (Enemy.gd:1728) passes every test; the hero marks the save every 6 s anyway (Hero.gd:435-437)
- **3.4** the new header line is 157 columns (FightRules.gd:7)
- **3.5** no test writes the save after a corpse's drain and reads the pit record back

## Task 4

- **4.1** DESIGN.md:11-12 names two of the four ways an expedition ends (also a Rise from the beings screen, Main.gd:465-466, and a Continue of a life outside the party, :497-498)
- **4.2** an old save taken mid-Chaos after a swap has no lead, so its first Continue makes the partner lead (I3 once per such save; cannot be avoided without guessing) (Main.gd:497)
- **4.3** no mutant covers the status tick calling pose_check_due() (AutoBot.gd:1423)
- **4.4** partner_keeps_next was seen FAILED only in its first form; the later setup is covered by two killed mutants; the test leaves an extra living Nightfox (FightRules.gd:612)
- **4.5** DESIGN.md:8-9 short hand-wrapped first line
- **4.6** the header of fight_test.sh does not name the new test

## Task 5

- **5.1** embers_lost counts embers that can still be taken back, which embers_gained counts again later; the PlayLog.gd header does not say this, nor what kills counts
- **5.2** floor_exit checks only that dealt, healed, game_s, level_in, level_out and the ember fields exist, not their values; tune_foe proves only hp_per_level is read (Heat and Chaos keys used at 0)
- **5.3** DESIGN.md:247, :252 (Heat, Chaos rows) still name only Enemy.setup, their numbers now in Tune.FOE_SCALE
- **5.4** the report's v_*.out files for report_test, docs_check, selfcheck and bat_check are missing (the controller runs them on the fixed head)
- **5.5** Main.dive_visits is never cleared when a Dive begins (Main.gd:677); no path reaches the late write today
- **5.6** heal_counted leaves a Dive begun for dive_exit, so three play-log tests depend on their order
- **5.7** a self-played run's camera check ("camera in a wall", seed 71) failed once and passed twice after: a flaky check

## Task 5b

- **Task 5b.1** the world still moves under a pause through Main: the sinkhole's tween and timer keep running, and enter_floor's close_all() then shuts a pause menu opened in the 0.55 s drop; the rise's tween sets the hero to IDLE while paused (Main.gd:569-578, :552-556)
- **Task 5b.2** the Dive summary does not wait for a fall; the margin (1.6 s real against 1.5 s game) is lost under slow motion, and no test covers it (Main.gd:776-778)
- **Task 5b.3** the death screen's wait for a fall has no time limit; a broken fall rule would softlock in state "dead" (Main.gd:841-843); fall_ends and a Hero state_t mutant guard against it
- **Task 5b.4** slow motion and hit-stop run on real time under a pause, so a boss's held slow motion runs out while a menu is open; not stated as a choice (G.gd:200-210)
- **Task 5b.5** README.md:380 says fight_test.sh has eleven tests (it has 23)

## Task 6

- **6.1** the no-foe share is said to be of damage "in blows", but the code sums every hit_taken line, damage over time included (playlog_report.py:110, report_test.py:237)
- **6.2** nightfox_knight_deaths and f2_f1_damage give "no data" and fail if the Knight runs never die or F2 takes no damage, a fail on a much easier game
- **6.3** balance_runs.sh's .run_began mark stays behind if the script is killed (harmless)
- **6.4** gate_zero_runs' ok line reads "not no data and FAILED: none" (wording)
- **6.5** DESIGN.md's claims about the bot (never rests, patches, forges, spends, never walks round a lord) are checked only for the 40% flask rule (AutoBot.gd:1530)

## Task 7

- **7.1** the Dungeon side of feed (a standing lord's held_embers update) has no test, nor writing lord_crowned only for a real crowning
- **7.2** a lord crowned in the session gets no map mark or toast until its floor is built again
- **7.3** the red map dot is not tested (a drawing)
- **7.4** feed_words drops the "Kill it and they are yours again" hint the other fates give (Dungeon.gd:1620-1622)
- **7.5** remove_chaos_lord removes by id, so two copies of one record in an old save both go when that lord dies (Save.gd:593)

## Task 8

- **8.1** whether the Warden is weak is decided only when he is made and when he wakes; a hero who draws the sword mid-fight still fights a weak Warden, and in Chaos an unarmed partner may meet a full one if the armed hero dies first (one visit only; DESIGN.md says so) (Enemy.gd:629-636)
- **8.2** docs_check does not check the Warden's x0.75 and 35% in DESIGN.md against warden_hp and warden_phase (docs_check.py:838-855)
- **8.3** the Warden's line at y+78 can cross the long controls hint at (40, sz.y-34) shown for the first 12-14 s of a floor; no test (Hud.gd:531, :187-189, Main.gd:562)
- **8.4** at 4:3 about 1280 wide the line's right end reaches the minimap frame, as the old spot and the bar did (Hud.gd:531, :559-560)
- **8.5** bar_note_clear repeats the HUD's layout numbers; the margin is 3 px
- **8.6** the new Hub.gd line is over 120 columns, like those around it

## Task 9

- **9.1** floor_follows_plan copies _spawn_all's room selection as its oracle; the two must change together (BalanceRules.gd:864-885)
- **9.2** the Dive's plan seed comes from a later draw of its rng (randomized in play, so no effect) (Dungeon.gd:1285)
- **9.3** DESIGN.md's "late cycles' deep floors" sentence is narrow: the cap case also reaches shallow floors, e.g. floor 0 of cycle 3 at Chaos 3
- **9.4** DESIGN.md's rewritten "comes from the floor's own seed" sentence runs on into the next on one long line

## Task 10

- **Task 10.1** tools/make_armour_doc.py:13 writes a machine path (GAME = "/home/claude/ashroot"), so run from any tree it writes into the main tree (existed before)

## Task 11

- **Task 11.1** spoken_of gives "the Drixelax", and a living foe is still named with no article (Actor.gd:604)
- **Task 11.2** in Chaos a partner's death gives the living lead Mercy mid-life at its next recompute, and a double fall counts two steps (Save.gd:482)
- **Task 11.3** a Volatile corpse's blow has foe false and named true, so the no-foe share counts Volatile blasts with the world's damage (by design, as DESIGN.md says)
- **Task 11.4** no report test of a death with named true beside an unnamed word such as "the dark" (the field wins by ordering)

## Task 12

- **Task 12.1** the Rimebound ice burst (Enemy.gd:1829), boss beams (:1571) and the Volatile blast (:1987) skip dmg_out_mult, so they ignore Withered as they already ignore Cursed (older than this task)
- **Task 12.2** on a partial copy without assets the effects generator reports 10 "not an effect, a texture or a script" problems (the full tree is clean)

## Task 12b

- **Task 12b.1** the "smallest change" rests on 24-duel probes where damage x0.75 alone (17 of 24) and the pair (21 of 24) are within noise; a single damage cut was not ruled out
- **Task 12b.2** balance_mutants.txt 1.0/1.0 comment "6 to 9 of 24" but round 2 saw 5. 11:25
- **Task 12b.3** crimson_duel comment 0.08-0.7% vs report 0.07-0.7%. 11:25
- **Task 12b.4** AI_HANDOFF Balance rules row "about a minute and a half" unverified after 24 duels. 11:25

## Task 13

- **Task 13.1** limits.txt/DESIGN say "rounded up" but shallow used 0.33 (fixed by 12b round to 0.44). 10:33
- **Task 13.2** death_streak limit 2 has zero margin across three passes (pass 3 = 2); docs don't say so. 10:33
- **Task 13.3** DESIGN.md:335 "Audit's target" column holds provisional limits; "Game of 10 December" is task 6's rerun. 10:33
- **Task 13.4** DESIGN.md:349 "falls into F2's pits" not shown in logs; :350 is advice. 10:33
- **Task 13.5** task-13 report opening "BLOCKED" stale. 10:33

## Task 13b

- **Task 13b.1** pass 5 never repeated the F0 fall, so only the test shows the fix. 14:14
- **Task 13b.2** death_streak 2 and first_life_deepest 3 sit exactly at their limits in pass 5; a Warden first-life death can fail the gate by chance. 14:14
- **Task 13b.3** floor 0's one pit room sits on the path from the entry; a capped corpse there is still a real fight at level 1. 14:14
- **Task 13b.4** corpse_duel hero carries 0 embers and 0 Chaos, level fixed at 1 (cycle 1+ not covered); 60% start stands in for the room's other foes. 14:56
- **Task 13b.5** a corpse that drinks a rich hero's embers still grows past the fed-lord cap until the floor is rebuilt (documented, unchanged). 14:56

## The final review

- **Final.1** FightRules.gd:375-395 title_wins_sinkhole time check passes blind (no slowmo running in self-test). 11:35
- **Final.2** Crimson Ascendant cut applies on four floors (Ossuary, Red Nave, Rootdeep, Root Throne wells); DESIGN.md:212 argues Ossuary only. 11:35
- **Final.3** boss held slow motion cuts the death slow motion short if hero dies within 1.4 s of the boss (cosmetic). 11:35
- **Final.4** Ashen Mercy off in Dive only by side effect of wear_gear(true) recompute; no test. 11:35
- **Final.5** stale docs — ARMOUR.md:150, MESHY_NOTES.md:143 (new foes can come on F1), README.md:439 "eleven scripts", AI_HANDOFF.md:65-67 battery note. 11:35
