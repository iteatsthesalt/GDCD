# ASHROOT: AI handoff log

One file that every AI working on ASHROOT reads first and writes last. It says what was done, where it
stopped, what comes next, and who is working on what right now, so the owner can switch between AIs, or
run two at once, without anything being done twice or undone.

## How every AI uses this file

1. **Read it first.** Then `README.md`. The plans are in `docs/plans_2026-11-29/`, `docs/plans_2026-12-06/`,
   `docs/plans_2026-12-07/` and `docs/plans_2026-12-08/`.
2. **Claim before you change anything.** Add an entry under "In progress": which AI you are, the date, your
   branch, and the files or areas you will touch.
3. **Work on your own branch**, named `<ai>/<short-task>`, for example `claude/phase-1-fit-graphics-card`.
   `main` only moves by merging a branch that is finished and tested.
4. **Stay out of claimed files.** If an "In progress" entry lists a file, do not edit it. Leave a note under
   that entry instead.
5. **Write when you stop, finished or not.** Move your entry to the top of "Log" with: what changed (commits),
   what was tested and the result, what is left, and anything the next AI must know. If you stopped half-way,
   say exactly where.
6. **Keep "Next up" true.** Strike what is done, add what you found.
7. **Decide what is yours to decide, and write it down.** Put it in your log entry under "Decisions made",
   with what it costs if it is wrong. "Decisions waiting for the owner" is only for what the owner alone can
   decide.
8. Short and factual. Newest first. No secrets: never an API key, a signed link or an e-mail address.

## The owner's rules for this project

- Models are never reduced: no decimation, no smaller textures. Textures may be stored in a GPU format.
- Change only what was asked for.
- The engine stays Godot 4.7.2 until a build has shipped.
- Never print or copy an API key.
- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.

## State of the project

**Two lines of work exist.** Know which one you are in.

| Line | Where | State |
|---|---|---|
| Cloud line | the repository `github.com/iteatsthesalt/GDCD` (public), branch `main`; the cloud workspace at `/home/claude/ashroot` | Since 6 December 2026 **`main` carries all of the cloud line's work**: phase 1, the play log, the bug hunt of 2 December, the Knight's new body and, since 7 December, the fixes for the three reviews of 6 December and what those fixes left for a player and for the first run on the PC, and since 9 December what the lists of the reviews left on the game's side (see "Log"). The owner asked for the repository to hold all of it. The phase 1 pictures are still unanswered ("Decisions waiting for the owner" 2). The baseline, the game exactly as packed on 16 November 2026, is commit `c2e7a45`; the tag `v1.1.0-baseline` exists only in the cloud workspace, because the session was not allowed to push tags. No branch is open. |
| PC line | the owner's PC, under its own git | Began from the same archive. Its HANDOFF document of 17 November 2026 reports 479 audit findings, 333 fixed and committed ("Baseline", then "Parallel fix round"), and an integration pass under way. Not in this repository yet. Nothing here has been checked against it. |

The PC line's "Baseline" commit holds the same files as commit `c2e7a45` here, so the two lines can
be merged: push the PC history into this repository as its own branch, then merge.

- Engine: Godot 4.7.2 standard build, Forward+ renderer, GDScript. One scene, everything else built in code.
- After adding a script with a `class_name`, run an import once (`godot --headless --path . --import`) or the
  game cannot find the new class.
- **A clone of `main` has no 3D models.** They are on the branch `models` of the same repository (121 files,
  1.5 GB), which holds nothing else. `tools/get_models.sh` (Linux, macOS) or `tools\get_models.bat` (Windows)
  fetches them into `assets/`. Do that before the project is opened for the first time; "Run it" in `README.md`
  has the steps.
- The repository's first commit (`163c92a`, made on GitHub's site) and the project's history are joined by the
  merge commit `cd7b50f`. Nothing the repository held was overwritten and no push was forced. Two branches that
  were on GitHub before (`copilot/add-game-features` and `ccr-bdd43033-547kxo`, pull requests 1 and 2) were
  left as they are.

### Tests, and how to run them

Every runner and check in `tools/ci/` below runs from one command except those `battery.sh`'s header names as not
run (`tex_quality.gd`, which Godot starts with `-s`, and `bat_test.bat`, Windows only) and three modes it does not
start (`screens_test.sh pictures`, and `perf_shots.sh seeds` and `repeat`): `tools/ci/battery.sh quick` (the checks without
Godot and the short suites without a window; about 3 minutes, 6 from a cold disk), `full` (quick, then loading in full, the armour,
the effects, the self-played runs, every mode `mutants` with `src/` compared before and after them, and
`tools/tex_modes.py check`; about an hour, not yet run as one command) or `slow` (`playlog_test.sh picture` and
`perf_shots.sh 2`, which need xvfb and Mesa's software Vulkan, then the balance gate `balance_runs.sh`, ten
self-played runs of about 35 minutes; not yet run as one command). It ends `BATTERY ok` or `BATTERY FAILED: <the
parts>`, or, when `GODOT` is not an executable file or a name on PATH, stops before the first part that needs
Godot with `BATTERY FAILED: Godot not found (<what GODOT was>)`; it takes no lock itself, so start it whole under the one-Godot lock. `tools/ci/selfcheck.sh` (`SELF TEST
all`, 4 tests, no Godot, the battery's first part) fails when a script in `tools/ci/` is left out of it without a
reason in its header, when a mode `mutants` is missing from `full`, when a file there holds a path of this
workspace, or when a line of `tools/ci/balance_limits.txt` names no metric that `python3 tools/playlog_report.py
--metrics` lists or lacks an op (`>=` or `<=`), a number or a source.

| What | Command | Needs |
|---|---|---|
| Self-play | `godot --headless --path . -- --autotest --at-time=240 --at-speed=5 --at-seed=71`. It must end with `LOAD TEST play: 0 models read from disk in the middle of play -> ok` and without a script error | nothing |
| One test scene | `godot --headless --path . -- --autotest --at-scene=<name> --at-time=300 --at-speed=5 --at-seed=77`; names: `gearrules`, `gearhub`, `fxrules`, `fxcensus`, `shadowrules`, `playlog` (only through `tools/ci/playlog_test.sh`: run alone, its test `unwritten` says FAILED by design), `saverules`, `loadrules`, `hush`, `knightrules`, `screens`, `fightrules`, `balancerules`, `perfrules` (judged by `tools/ci/perf_rules.sh`: its verdict is its printed line `PERF TEST rules`, not Godot's exit status, which is 0 when a rule fails) | nothing |
| The load probe's own rules | `tools/ci/perf_rules.sh` (the scene `perfrules`, 6 tests; ok only when `PERF TEST rules` says ok, the log holds no script error and no line about something leaked or still in use at exit, and Godot's exit status is 0; it ends with `PERF TEST everything`), and `tools/ci/perf_rules.sh mutants` (11 of 11, every one of the six rules and the summary seen FAILED) | nothing; seconds, the mutants about a minute |
| What casts shadows | `tools/ci/shadow_rules.sh` (9 tests; the tests of a place count its spot lights too, none of which may cast; ok only when all nine gave their line and the run had no script error), and `tools/ci/shadow_rules.sh mutants` (breaks each rule on purpose; 14 of 14 must be killed) | nothing |
| The play log | `tools/ci/playlog_test.sh` (27 tests in the scene `playlog`, among them the lines that measure balance: `spend_line`, `dot_marked`, `death_fields`, `floor_exit`, `game_s_paused`, `heal_counted`, `dive_exit`, `dive_title`; and the runner's own `quit`), and `tools/ci/playlog_test.sh mutants` (39 of 39 must be killed) | nothing (for `PLAY TEST unwritten` it runs Godot with a 32 MB file size limit, `ulimit -f`, which needs no privilege); `tools/ci/playlog_test.sh picture` also checks the flag's picture and needs xvfb and Mesa's software Vulkan; it leaves `unwritten` out (the renderer cannot run under the limit) and its summary says so |
| The saved world | `tools/ci/save_test.sh` (33 tests, then the game started twice in a row, both with `--at-god`, the second start checking the copy it keeps at launch and, at its end, that its world still has the seed of the save it read), and `tools/ci/save_test.sh mutants` (49 of 49) | nothing; 2 minutes, the mutants 6 |
| Loading | `tools/ci/load_test.sh` (20 tests, then 8 self-played runs; `quick` leaves the runs out), and `tools/ci/load_test.sh mutants` (32 of 32) | nothing; 9 minutes, the mutants 6 |
| Leaving the game | `tools/ci/exit_test.sh` (11 tests), and `tools/ci/exit_test.sh mutants` (13 of 13) | nothing; 1 minute, the mutants 1 |
| The Knight's body and what he carries | `tools/ci/knight_test.sh` (7 tests), and `tools/ci/knight_test.sh mutants` (9 of 9) | nothing; seconds, the mutants half a minute |
| Windows of other shapes | `tools/ci/screens_test.sh` (27 tests: the pause menu, the settings, the beings, the Memorial, the stars, the forge, the death screen, the HUD in the town and the HUD in a fight with a foe locked on and a boss's bar, each in a 4:3, a 16:9 and a 21:9 window; every label, button and slider, and every string the HUD draws, lies inside the window, no two things to press overlap, and the HUD holds the prompt, the toast and the boss's name the scene set up; not seen: the Orrery's map, which draws its own strings and takes presses on its stars itself, and the Memorial's scroll bar; the scene gives the window each shape itself, because a run without a window ignores `--resolution`; ok only with all 27 lines), and `tools/ci/screens_test.sh mutants` (14 of 14, every one of the 27 tests seen FAILED); `tools/ci/screens_test.sh pictures <dir>` makes one picture a screen and shape for a person to look at, and fails if this run made fewer than 27 | nothing; 5 seconds, the mutants under 2 minutes; `pictures` needs xvfb and Mesa's software Vulkan, about 15 minutes |
| The armour | `tools/ci/gear_test.sh` (six runs: the scene `gearrules`, 12 tests, and the scene `gearhub`, 5 tests, each as the knight, the nightfox and the unwritten; a run is ok when Godot exits 0, the log holds no script error and no line with FAILED, and `GEAR TEST all: 12 run, 0 failed -> ok` or `GEAR TEST hub: 5 run, 0 failed -> ok` is printed; it ends with `GEAR TEST everything`), and `tools/ci/gear_test.sh mutants` (35 of 35, the lines of `tools/ci/gear_mutants.txt`) | the models; 2 minutes, the mutants 3 |
| Fights: the fixes of 10 December | `tools/ci/fight_test.sh` (one run of the scene `fightrules`, 24 tests, as the knight: `nonlethal_marked`, `kindled_marked`, `ward_spares_armour`, `kindled_once_per_life`, `keg_dodged`, `boss_slowmo`, `boss_slowmo_heavy`, `phase_not_on_kill`, `phase_on_dot`, `title_wins_sinkhole`, `calm_after_death`, `corpse_keeps_drain`, `corpse_bounded`, `fall_ends`, `held_over_pit`, `party_keeps_lead`, `partner_stays_ended`, `partner_keeps_next`, `party_old_save`, `party_lead_through_board`, `pose_waits_for_build`, `pause_stops_world`, `pause_stops_town`, `menu_list`; ok when Godot exits 0, the log holds no script error and no other line with FAILED, and `FIGHT TEST all: 24 run, 0 failed -> ok` is printed; it ends with `FIGHT TEST everything`), and `tools/ci/fight_test.sh mutants` (31 of 31, the lines of `tools/ci/fight_mutants.txt`) | the models; under a minute, the mutants about 3 |
| Balance rules | `tools/ci/balance_test.sh` (one run of the scene `balancerules`, 49 tests, as the knight: `tune_foe`, a goblin of floor level 4 at Heat 0 and Chaos 0 has the health, damage, experience and embers that `Tune.FOE_SCALE` in `src/core/Tune.gd` gives it; the Chaos Lord governor, `Tune.LORD`: `lords_capped`, `no_champion_lord`, `lord_strength`, `elite_lord_affix`, `crown_in_session`, `old_lords_merged`, `champ_hoard`, `no_empty_lord`, `lord_marked`, `lords_apart`, `feed_named`, `twin_lords_merged`; and the Emberbrand, `Tune.SWORD`: `sword_ratio`, `sword_here`, `warden_gate`, `warden_wakes_armed`, `warden_floor_built`, `warden_wakes_hurt`, `bar_note_clear`; and the rooms' budgets, `Tune.ENCOUNTER` and `Tune.ROLES`: `budget_rooms`, `brute_once`, `no_dead_packs`, `roles_complete`, `budget_extremes`, `foe_cap`, `floor_follows_plan`; and armour upkeep, `Tune.UPKEEP`: `wear_by_depth`, `forge_no_chaos`, `rise_patched`, `rest_patches`, `broken_toast`, `pair_toast`, `well_words`, `partner_rest`, `chaos_toast`; and deaths you can read and Ashen Mercy, `Tune.SELF_HARM` and `Tune.MERCY`: `own_spark`, `named_deaths`, `mercy_streak`, `mercy_ends`, `mercy_said`; and every mark works on everyone and the Nightfox's own tune, `Tune.MARKS`: `fracture_mark`, `wither_mark`, `ghost_shrugs`, `flesh_still_bleeds`, `nightfox_tune`; and the wells' champions, `Tune.CHAMPION`: `crimson_tune`, `crimson_duel` (twenty-four duels the bot fights against the Crimson Ascendant, 14 or more won), `corpse_duel` (twenty-four duels at level 1 against the capped body of a level-20 life with 2,218 embers, 18 or more won); ok when Godot exits 0, the log holds no script error and no other line with FAILED, and `BALANCE TEST all: 49 run, 0 failed -> ok` is printed; it ends with `BALANCE TEST everything`), and `tools/ci/balance_test.sh mutants` (100 of 100, the lines of `tools/ci/balance_mutants.txt`) | the models; about two and a half minutes, most of it the duels; the mutants under a minute each, a duel's as long as the whole run |
| The effects | `tools/ci/fx_test.sh` (six runs: `fxcensus`, which must also print `FX TEST census` ending `-> ok`; `fxrules` as the knight in full and as the nightfox and the unwritten with `--at-only=hero,hooks`; `fxweather`; `fxlab`; a run is ok when Godot exits 0 and the log holds no script error and no line with FAILED; it ends with `FX TEST everything`) | the models; a minute |
| Self-played runs | `tools/ci/selfplay_test.sh` (eight runs at speed 5 with `--at-debug`: seeds 71, 72, 73, 75, 76, 77, 85 and 86, over the floors, the Dive, two heroes, a hotter game and the three beings; a run is ok when Godot exits 0, the log holds no script error, no `ANIM CHECK FAILED`, no other line with FAILED or `button not found`, and its `done:` line is there; it ends with `SELFPLAY TEST all`); `tools/ci/selfplay_test.sh <seed> <seconds> [arguments]` plays one | the models; 7 minutes |
| The guard of the mutant runners | `tools/ci/guard_test.sh` (7 tests on files in a scratch folder, `GUARD TEST all` the summary: `killed_then_recovered`, `nothing_to_do`, `mark_without_keep`, `empty_keep`, `did_not_apply`, `put_back_twice`, `kept_not_overwritten`). Every runner with a mode `mutants` sources `tools/ci/mutant_guard.sh` and, in every mode, first puts back a file that its own earlier run, killed outright, left broken (`put back a file that an earlier run left broken: <file>`), or stops with a line ending `-> FAILED` when the copy is gone or empty | bash only; a second |
| The play-log report | `python3 tools/ci/report_test.py` (28 tests, among them the Balance section, the gate and its runner: `balance_section`, `balance_no_foe`, `gate_metrics`, `gate_unnamed_named`, `gate_limit`, `gate_cut_run`, `gate_no_data`, `gate_zero_runs`, `check_missing_kind`, and `runner_stale_log` with a stand-in for Godot) | Python only |
| The balance gate | `tools/ci/balance_runs.sh` (the balance audit's ten self-played runs at speed 5 with `--at-debug`, tags `nat_k201`, `nat_n203`, `nat_u205`, `nat_k202`, `nat_n204`, `nat_u206`, `jump_k207`, `jump_n208`, `jump_u209`, `heat_k210`, each `BALANCE RUN <tag>` ok when its log holds no script error, its `done:` line is there and its play log was written since the run began and copied; each run's play log is kept as `<CI_OUT>/balance/<tag>.jsonl`; then `python3 tools/playlog_report.py --gate tools/ci/balance_limits.txt` over them: one `BALANCE RUN <metric>` line a limit and `BALANCE RUN all`); `tools/ci/balance_runs.sh check <dir>` only judges the logs in a folder; a metric with a kind of run missing among the logs (or no log at all) is `no data` and fails. The limits were measured on 11 December from two passes of the campaign, and `later_deaths_shallow` from three (the third pass, the battery's, measured 0.33 against the two passes' 0.27: one death in nine); all three passes are `BALANCE RUN all: 8 limits, 0 failed -> ok` on them; the game of 10 December fails five of them (see docs/DESIGN.md "The balance gate") | the models; about 35 minutes |
| Numbers in the documents | `python3 tools/ci/docs_check.py` | Python only |
| The .bat files, without Windows | `python3 tools/ci/bat_check.py` (`BAT TEST crlf`, `BAT TEST line_length` and `BAT TEST ascii` for `play.bat`, `perf_test.bat`, `tools/ci/bat_test.bat` and `tools/get_models.bat`: every line ends in CR LF, which a copy zipped from a working tree may not have, so run it there too; none is longer than cmd.exe's 8191 characters; no UTF-8 byte-order mark and no byte that is not ASCII), and three lines that read one file each: `BAT TEST copy_checked` (`play.bat` tests `errorlevel` right after copying the play log and deletes no old copy first), `BAT TEST old_report_checked` (`perf_test.bat` stops, says so and ends with 1 when an earlier run's report is still there after its `del`, before Godot starts) and `BAT TEST delayed_off` (`bat_test.bat` begins with `setlocal DisableDelayedExpansion`). It reads the files only | Python only |
| The .bat files, on Windows | `tools\ci\bat_test.bat` (10 cases: first the premises `premise_folder_test`, `premise_start_exit_code`, `premise_find_hyphen`, what cmd.exe must do for the two files to be right; then `godot_folder`, `not_imported`, `no_log`, `perf_cut`, `script_error`, `stale_copy` (a read-only old copy of the play log: `play.bat` must say the copy failed) and `stale_report` (a read-only old `perf_report.txt`: `perf_test.bat` must say so and end with 1), with a stand-in for Godot, `fake_godot.exe`, compiled from a few lines of C# by `%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe`; without that compiler those seven fail. It starts no game; best run from a Command Prompt). **Never run**: neither it nor `play.bat` and `perf_test.bat` has run on Windows | Windows |
| Textures in GPU formats | `python3 tools/tex_modes.py check` (reads what was imported: FAILED between `apply` and the second import); `python3 tools/tex_modes.py apply` exits 1 with a line ending `-> FAILED` when a model texture has no `.import` file (nothing imported yet) and when there is no model texture at all (the models are not there); its own test `python3 tools/ci/tex_modes_test.py` (6 tests, on textures it makes up: `check` on stale imports and a size limit, `apply` on a project never imported and on one without models, and `--prune-cache` on Windows paths) | an imported project; the test Python only |
| Texture formats and quality | `godot --headless --path . -s tools/ci/tex_quality.gd` (2 minutes): `TEX TEST formats` (each texture in the format it asks for, normal maps included) and `TEX TEST quality` | an imported project |
| Load on a graphics card | `tools/ci/perf_shots.sh 2` (all seven places at High; the line `PERF TEST all` is the gate; it fails on a placeholder or a model that could not be read, `PERF TEST models`, on a place that did not come up as asked, and on a script error). A quality other than 0, 1 or 2 starts no run (`PERF TEST all: quality '<word>' is not 0, 1 or 2 -> FAILED`); a fifth argument is the probe's seed, a whole number or no run (default 11; another seed puts `_seed<N>` in the log's name, which `perf_shots.sh logname [quality] [stills] [places] [seed]` prints); every run is stopped after 10 minutes a place, 70 for all seven (`PERF TEST all: the run was stopped after <n> minutes -> FAILED`). `tools/ci/perf_shots.sh seeds [seeds] [places]` (default 11,12,13 and all seven) runs the places once a seed without stills, then `heaviest` over the logs, and ends with `PERF TEST seeds` (with its defaults about 54 minutes, run on 9 December on a62ff0a: `PERF TEST seeds: 11 ok, 12 ok, 13 ok; heaviest ok -> ok`; it takes no lock itself); `tools/ci/perf_shots.sh heaviest <log>...` starts no Godot and prints each place's largest triangle count and video memory over the logs, the log each came from and the room left under the cap, then `PERF TEST heaviest`. It measures as the heaviest being, the Unwritten, unless `--at-being=` is given. A place reads the same triangles, draws and video memory with and without stills (`--at-shots`), and the same triangles and draws alone as after other places (shown on 7 December for every floor: the Fall and the Mines by `repeat`, the other four floors by runs of each alone against the run of all seven): `tools/ci/perf_shots.sh repeat [places] [place alone]` (default all seven and `mines`) runs the places without and with stills and one chosen place alone, compares them and ends with `PERF TEST repeat` (with its defaults about 65 minutes by the sum of its parts; it has not yet been run as one command with them; it takes no lock itself, so start it whole under the one-Godot lock); `tools/ci/perf_shots.sh compare <log a> <log b> <fields>` compares two logs and ends with `PERF TEST compare` (it fails on a place found twice in a log, and names the places found in one log only). The triangles are those of the measuring machine's thread count (the engine sizes its occlusion buffer by it). The frame rate is judged on a real card only, over the views' frames. Its own tests: the scene `perfrules` (6 tests, `PERF TEST rules` the summary), and the runner's `tools/ci/perf_shots_test.sh` (below) | xvfb and Mesa's software Vulkan; about 25 minutes without stills, about 10 to 15 more with them. On a real card, run the scene `perf` instead. `perfrules` needs nothing |
| The load probe's runner, without Godot | `tools/ci/perf_shots_test.sh` (7 tests on logs it makes up, `PERFSHOTS TEST all` the summary: `quality_word`, a quality other than 0, 1 or 2 starts no run; `seed_word`, nor does a seed that is not a whole number; `heaviest_picks` and `heaviest_over`; `seed_in_name`; `compare_equal` and `compare_differs`, which pin what `compare` does) | bash only; seconds |
| Checks that live only in the cloud workspace | the static audits against the engine's class reference (`static_audits.sh`, `fx_strict.py`, `map_claims.py`), the packing scripts and the model pipeline. `workspace_scripts/` holds older copies of the workspace's scripts: the armour, the effects, the self-played runs and the armour mutants that its `gear_regress.sh`, `final_regression.sh` and `mutants_gear.sh` ran are `tools/ci/gear_test.sh`, `fx_test.sh` and `selfplay_test.sh` (above) now, and `tools/ci/gear_mutants.txt` follows the workspace's newer list of armour mutants, not that older `mutants_gear.sh` | the cloud workspace: they use paths under `/home/claude/` |

Set `GODOT` to the Godot 4.7.2 binary for the scripts in `tools/ci/`. In the cloud workspace run one Godot at a
time: two ran it out of memory.

## Where everything is

| What | Where |
|---|---|
| The game | this repository, branch `main`. The 121 models in `assets/chars` and `assets/props` (1.5 GB, the largest 67 MB) are on the branch `models` instead; `.gitignore` keeps them out of `main`, and `tools/get_models.sh` or `.bat` fetches them. They are also in the cloud workspace. The four archive parts hold the baseline's 122. |
| Plans | `docs/plans_2026-11-29/`: the audit of 29 November and the continuation, implementation and improvement plans. Each begins with a correction about the PC line. `docs/plans_2026-12-06/review_fixes.md`: the plan that answers the three reviews. `docs/plans_2026-12-07/after_reviews.md`: the plan for what those fixes left, in six tasks. `docs/plans_2026-12-08/lists_game_side.md`: the plan for what the two lists of deferred points left on the game's side, in five tasks; `lists_tools_side.md` beside it: the tools' side, in five tasks. |
| Reviews | `docs/reviews_2026-12-06/`: three reviews of the cloud line's three branches by second readers, word for word, and `deferred.md`, what the reviewers of the fixes set aside. `docs/reviews_2026-12-07/deferred.md`: what the reviewers of the plan after it set aside. Both lists say what became of each point. |
| Tests that travel with the project | `tools/ci/` and `tools/tex_modes.py` (see the table above). |
| The cloud workspace's helper scripts | `workspace_scripts/`, as they are, not portable yet. What still lives only there: the static audits against the engine's class reference (`static_audits.sh` and `audit_*.py`, with the stricter look at which effects the game plays, `fx_strict.py`, and the claims of the effects map, `map_claims.py`), the packing scripts and the model pipeline. Every test in `tools/ci/`, the armour, the effects and the self-played runs among them, runs from one command, `tools/ci/battery.sh`, except `tex_quality.gd`, `bat_test.bat` (Windows only), `screens_test.sh pictures` and `perf_shots.sh seeds` and `repeat` (see "Tests, and how to run them"). |
| Google Drive folder (owner's account, private) | "ASHROOT - Godot 4.7.2 third-person build": `START_HERE.md`, this file, the baseline's code and documents, the plans, and a zip of the files added or changed since the baseline: no 3D models, and since 7 December without the 16 changed pictures under `docs/screenshots/`, which make it larger than one upload to that folder can be. |
| PC line | Drive folder "Claude handoff - ASHROOT and Lumen Rig" holds its HANDOFF document. |
| Raw Meshy downloads | cloud workspace only, `/home/claude/dl` (3.6 GB). Their download links have lapsed. Not backed up anywhere yet. |
| Full-game archives of the baseline | four zip parts, 1.24 GB. Sent to the owner in chat on 16 November; on the PC according to its HANDOFF document. They do not hold phase 1. |

## In progress

Nothing is claimed. The balance plan of 10 December was merged into `main` on 11 December (see the log).

- The two plans of 8 December (`claude/lists-game-side`, `claude/lists-tools-side`) were finished,
  tested and merged into `main` on 9 December 2026 (see the log). The branch `claude/lists-game-side-shadow`
  stays, unmerged: "Decisions waiting" 14.

## Next up

In order. The plans in `docs/plans_2026-11-29/` give the detail; where this list and the plans differ, this
list is newer.

1. ~~The owner looks at the phase 1 pictures. Then merge `claude/bug-hunt` into `main`.~~ Merged on 6 December:
   the owner asked for the repository to carry all of the work. The pictures are still the owner's to judge
   ("Decisions waiting for the owner" 2); `git revert cafd4d9` brings the old shadows back.
2. **Join the two lines.** Push the PC line's git history into this repository as a branch. Merge the cloud
   line's work into it (or the other way round), run both lines' tests, and make the result `main`. Phase 1
   touches few lines of the game itself (`Level.gd`, `Hub.gd`, `Hero.gd`, `AutoBot.gd`), so it should carry
   over; measure again afterwards.
3. ~~Get this repository onto GitHub.~~ Done on 6 December: `github.com/iteatsthesalt/GDCD`, `main` and the
   branch `models`. Tags could not be pushed (see "State of the project").
4. **Phase 1, what is left** (implementation plan, task 3): check a fresh copy (import,
   `python3 tools/tex_modes.py apply`, import again, `check`, then the load probe); change the packing scripts
   `make_dist.py` and `accept.sh` to do that, and to run `python3 tools/ci/bat_check.py` before they zip (the
   `.bat` files must have Windows line endings in an archive); build the new archive. Needs about 6 GB of free
   disk. Since 6 December a fresh copy is a clone of `main` plus `tools/get_models.sh`. **That has never been
   done with the real repository and the full set of models**: `get_models.sh` was tried against a small
   stand-in repository only, and `get_models.bat` has never run on Windows.
5. **Phase 0, what is left** (task 1): ~~commit the 122 models~~ (on the branch `models` since 6 December);
   ~~make the battery portable inside `tools/ci/`~~ (done on 9 December: `tools/ci/battery.sh quick|full|slow`
   runs every suite, its mutants, the armour, the effects and the self-played runs, with no path of this
   machine in it); run the restore drill; back up the raw Meshy downloads.
6. **Phase 2** (task 4), the part on the owner's PC. Nothing of it has run on Windows: the play log, the F9
   key and the load probe are tested in the cloud, the three `.bat` files were only read (twice, line by line).
   On the PC, in this order:
   1. Copy the folder `%APPDATA%\Godot\app_userdata\ASHROOT` somewhere safe. The PC line's game keeps its save
      there under the same name, and this line's game reads and rewrites it.
   2. From a Command Prompt in the project folder: `tools\ci\bat_test.bat`. Ten cases, each one line ending
      `-> ok` or `-> FAILED`. The first three test what the two files rest on in `cmd.exe`; the other seven run
      copies of the two files against a small stand-in for Godot, which the file compiles with the C# compiler
      that Windows carries (without it those seven say so); the last two, `stale_copy` and `stale_report`, leave
      an old read-only copy of the play log or of `perf_report.txt` that the files cannot replace.
   3. Double-click `play.bat` from a folder whose path holds a space and brackets; play 20 minutes; close the
      game. The last text must be the line about the play log, with no "Godot ended with code".
   4. `perf_test.bat`, then read `perf_report.txt`: frames a second on the real card (120 frames a view), and
      `PERF TEST all` at the end.
   5. Read `playlogs\` with `tools/playlog_report.py`. Its "Loading" section says how long each place took to
      appear on that PC; a `save_trouble` line says a step of a write failed, that the copy of the save kept at
      launch could not be made, or that a copy of a burned world could not be removed; at launch, one says how
      the world was found when it was not read whole from the save (`restored`, `stranded`, `unreadable` or
      `from_launch`) (see the log of 7 December, "must know" 8).
   6. After the first import, `.godot\global_script_class_cache.cfg` must exist: the two files take it as the
      sign that the project was imported.
   7. The screens with the PC's own letters: the game takes the system's fonts, and the suite's 27 lines were
      proved with this machine's. From a prompt in the project folder:
      `godot --headless --path . -- --autotest --at-scene=screens --at-time=900 --at-seed=77` (what
      `tools/ci/screens_test.sh` runs). It must print `SCREEN TEST all: 27 run, 0 failed -> ok`.
7. **Phase 3** (tasks 5 to 7). Loading (task 5): the hitches in the middle of play are gone since 2 December
   (see "Log"). What is left of it is reading in the background so that the loading screen keeps moving, and
   only if the owner's play log shows a place taking over ten seconds to appear. Then the Beastfolk and three
   creatures (task 6), and documents that cannot drift (task 7; a first check exists, `tools/ci/docs_check.py`).
8. **Phase 4** (task 8): a Windows build that starts with a double-click.
9. ~~Windows of other shapes, the rest.~~ Done on 7 December: `tools/ci/screens_test.sh` holds nine screens (the
   pause menu, the settings, the beings, the Memorial, the stars, the forge, the death screen, the HUD in the
   town and in a fight) to rules in 4:3 (960 x 720), 16:9 (1280 x 720) and 21:9 (1680 x 720) windows, and all
   27 were ok as the game was: nothing needed fixing. The 27 pictures (`screens_test.sh pictures <dir>`) were
   looked at, one by one, and showed nothing cut off, out of its panel, over other text or stretched. Since the
   screens are laid out for 1920 x 1080 and the canvas only grows from there (1920 x 1440 in 4:3, 2520 x 1080
   in 21:9), a screen that fits 16:9 fits the other two; what changes is how small the text is in a small 4:3
   window.
10. ~~Make the load probe read the same with and without stills.~~ Done on 7 December (review fixes, tasks 6
    and 9): a place reads the same triangles and draws with and without stills, alone or after other places.
    `tools/ci/perf_shots.sh repeat` is the test (slow: it makes three software-rendered runs). Video memory
    still depends on the places before: the game's caches outlive a place.
11. ~~The fixes for the three reviews of 6 December.~~ Done and merged on 7 December: nine tasks, a review of
    the whole branch, one wave of fixes. See the log.
12. ~~The Knight in the documents' pictures.~~ Done on 6 December: the twelve pictures in `docs/screenshots/`
    that showed his old body (03 to 07, 09, 10, 12, 19, 21, 25, 28) were photographed again.
13. ~~Make the load probe measure the heaviest being.~~ Done on 6 December (review fixes, task 5): the scene
    `perf`, and so `tools/ci/perf_shots.sh` and `perf_test.bat`, measures as `PerfProbe.BEING`, the Unwritten,
    unless `--at-being=` names another, and its `PERF setup` line says which. `PERF TEST being` in the scene
    `perfrules` counts each being's triangles as drawn and fails if that is not the heaviest.
14. **What the two plans of 7 December left.** `docs/reviews_2026-12-06/deferred.md` and
    `docs/reviews_2026-12-07/deferred.md` have every point their reviewers set aside, by task, with what became
    of each. Done since: the copy of the save at launch (bug hunt 7), what Continue remembers (bug hunt 6), the
    first drawing of a place in the play log, the last reads in the middle of play (bug hunt 9). First in line
    now: in `Save.wipe()`, remove `<save>.tmp` before the burn's write and not after it (Final.3 of the second
    list: a burn whose last rename fails, and every write after it, costs the player's settings); a runner
    with a mutant list for the load probe's own rules (the scene `perfrules`: six rules that no exit status
    covers); the guard against uncommitted source in the runners that lack it (bug hunt 10) and the mutants
    bug hunt 11 names; the unchecked copy of the flagged pictures in `play.bat`; whether the forge's stand
    reads a texture at the press (Final.2). Then the findings of the three reviews that no task took up:
    phase 1 finding 3 beyond the cap, and its six minors; phase 2 M3, first sentence.
    **Since 9 December** the plan of the game's side has done: the burn and the settings (Final.3), the
    forge's stand and its textures (Final.2, Final.4, Final.5), the tests of the play log's three hooks
    (phase 2 M3, first sentence; 3.2 and 3.3), the spot-light rule of the shadows, and a mutant for each of
    the four spots of bug hunt 11. The plan of the tools' side, merged the same day, did the probe's rules
    runner, the guard (bug hunt 10), the runners of the battery and one command for it. What is left of the
    lists after both: `docs/reviews_2026-12-08/deferred.md` (first 1.2 and 4.1, both small) and
    `deferred_tools_side.md` beside it, the `.bat` files'
    points (5.1 to 5.5 of the list of 7 December, left until they have run on Windows), and phase 1's finding
    on the hero's shadow (`Level.gd:159-160`), which waits for the owner ("Decisions waiting" 14).

15. **What the balance plan of 10 December left.** `docs/reviews_2026-12-10/deferred.md` has every point its
    reviewers set aside. Game findings first: "the fall" still kills 2 or 3 heroes a bot campaign, mostly on
    F2's pits; armour still ends a long run fully broken; the Crimson Ascendant's cut applies on four floors
    though only the Ossuary was measured; `death_streak` and `first_life_deepest` sit on their limits, so a
    slow battery can fail on one unlucky campaign (rerun it before changing a limit).

## Decisions waiting for the owner

1. Delete the leftover test copy in the cloud workspace (`/home/claude/accept`, 7.8 GB). It blocks "Next up"
   4 and 5: the disk has 1.4 GB free.
2. The phase 1 pictures: do the cheaper shadows and the GPU-format textures look right? (Sent in chat on
   29 November; the same views before and after.) They are on `main` now; one revert takes the shadows back.
3. ~~Which repository on GitHub holds the project, and whether it is public.~~ Answered on 6 December:
   `iteatsthesalt/GDCD`. It is public, and so are the owner's models on its branch `models`. Whether it stays
   public is the owner's to say.
4. Which line is the real one, cloud or PC. Recommended: the PC line, with the cloud line's work merged in.
5. The Pit Warden: keep him or soften him. (Since 10 December he is softer while the hero has no Emberbrand; with it, he is as before.) Every death of the test bot since the lunge fix is to him.
6. Agent credits on Meshy are spent only on the owner's word.
7. Godot 4.8: stay on 4.7.2 until a build ships.
8. How the Knight shows what he forges. Since 6 December he is in plate of his own and none of his set's pieces
   is drawn on him, so a forged or a broken piece shows in the numbers, in the HUD and on the forge's stand,
   but not on his body. Four ways to show it are in the log of 6 December ("Decisions made" 2).
9. Which of the owner's two knights the Knight is. The Claude Knight was taken because he is a human knight in
   plate; the Mossbound Knight has no head. The other choice is the same work again (one model built, two rows
   of the fit table).
10. The foe called Claude Knight still stands in the Crimson Ossuary and now looks like the player's Knight.
    Keep him, rename him, or give that place another foe.
11. How much room the load gate must keep under its triangle cap. The cap is 19,000,000 triangles a frame; the
    heaviest place, the town as the heaviest being, reads 17,359,281 (8.6% under). The review of phase 1 asked
    for a stated margin; none is set. Say a number, or leave the gate as it is.
12. ~~How strong a Chaos Lord born of an elite should be.~~ Decided on 10 December in the balance work (task 7,
    the balance audit's P1, its option (d) "governed"): a lord born of an elite keeps the affix (what it does in a
    fight, and its label in the lord's name) and takes none of the elite's strength; a lord's own strength is now
    health ×2.2 to ×3.4 and damage ×1.3 to ×1.5 (was ×2.6 to ×4.6 and ×1.35 to ×1.75); at most 2 lords a floor
    (a death on a full floor feeds the strongest), no champion or boss lords (their hoard instead), no lord from a
    life that carried nothing; in the session of the crowning ×1.5 health, ×1.25 for an elite, now written in
    `docs/DESIGN.md`. The numbers are `Tune.LORD` in `src/core/Tune.gd`. What it costs if it is wrong: lords are
    weaker and fewer than the owner meant, so a death matters less; any of the numbers is one line of `Tune.LORD`
    to change (the stacked strength of option (a) is a change in `Enemy.setup`), and the balance gate of
    `tools/ci/balance_runs.sh` measures the result.
13. Small text, and the boss's title. In a 960 x 720 window everything is drawn at half size: the smallest
    text of the HUD and the menus is 7 to 9 pixels tall and hard to read. The boss's title under his name is
    dim grey and hard to read against a lit floor at every shape. A least size for text or a brighter title is
    a matter of look; `tools/ci/screens_test.sh pictures <dir>` makes the 27 pictures to judge it by.
14. A sharper shadow for the hero. Phase 1 put the sun's sharp first shadow pass at 3 m; the camera stands 4 m
    behind the hero, so the hero's own shadow falls in the softer second pass. A first pass of 8 m was built
    and measured on 8 December (branch `claude/lists-game-side-shadow`, `ab6bfc2`): the town then draws
    18,816,164 triangles a frame instead of 17,359,281, 1% under the cap of 19,000,000, and the pictures the
    software renderer made here showed no visible gain (the gain would be on a real card). It was not merged.
    Say whether to take it; the branch no longer merges in one step (it carries its own copy of the spot-light
    rule that `main` now has), so taking it means building it again on `main`, about an hour.

## Log

### 10–11 December 2026 · Claude, cloud session · `main` (balance and fixes)

The owner asked: "Implement more advanced balanced systems. Upgrade, improve, fix bugs, think of ways to make it
better". The plan is `docs/plans_2026-12-10/balance_and_fixes.md`, built on two audits written first,
`docs/reviews_2026-12-10/bughunt.md` and `balance.md`. Thirteen tasks, and three added on the way (5b, 12b and 13b).
Each task was built test-first by one agent and read by a second; then one review of the whole branch, which
found nothing above minor, so there was no wave of fixes. All of it on Opus 5.5 (re-reads of fix rounds on
Sonnet). Several restarts of the cloud machine lost nothing.

**Commits** on `main`, on top of `5eb55e8`, by task (`git log 5eb55e8..main --no-merges`):

1. *The hero's damage taken in the right order* (`cffa9e5`): bug hunt I1, I5, M1, M7. New
   `src/core/FightRules.gd` (scene `fightrules`) and `tools/ci/fight_test.sh` with its mutants.
2. *Bosses, time and the screen* (`f41646f`, `0d6dcf6`): a boss's death slow motion holds against hit-stop and
   other slow motion; the killing blow starts no new phase; leaving to the title during a sinkhole is safe;
   screen effects are cleared.
3. *Pits and falls* (`8a5351b`): a corpse's drain is saved, a held hero falls, a fall stops after 1.5 s.
4. *The Chaos party keeps its lead* (`b021235`, `2f97d69`): an ended partner stays ended; the pose check waits.
5. *The play log measures balance; `src/core/Tune.gd` begins* (`00f478c`, `291efe8`): floor exits (with depth in
   the Dive), broken gear, spending, lords crowned, rests, damage dealt and every heal. New `BalanceRules.gd`
   and `tools/ci/balance_test.sh`.
   5b (added). *The world stops under a menu that pauses the game* (`a19999a`): sixteen menus ran the world
   underneath; the death screen now waits for a fall.
6. *The balance gate* (`07d6b2d`, `ea02a2a`): `tools/playlog_report.py` has a Balance section and `--gate`;
   `tools/ci/balance_runs.sh` plays bot campaigns and judges them against `tools/ci/balance_limits.txt`.
7. *The Chaos Lord governor* (`4dd3d8c`, `5f41d27`): at most two lords a floor, no champion or boss lords, a
   lord's strength from `Tune.LORD`. "Decisions waiting" 12 is settled by it.
   (`a398cb1`: the load suite's wake mutant applies again; its line had been split.)
8. *The Emberbrand comes back* (`25d722e`, `76f167e`): a lost sword returns stronger after dry floors; the Pit
   Warden is softer (×0.75 health, phase at 35%) only while the hero has no sword. Touches "Decisions
   waiting" 5 without settling it.
9. *Rooms by budget, foes by role* (`dde889d`, `fac7451`): each room's foes are bought from a budget by level
   and distance, at most 12; `Tune.ENCOUNTER` and `Tune.ROLES`. Load probe after it: town 17,359,281 triangles,
   nave 1,482 MB at most.
10. *Armour a player keeps up* (`c1d22a1`, `9d8f9f9`): wear by depth, the well's rest patches a piece and says
    which, a new life starts at 30%, the forge's spending, toasts in plain words.
11. *Deaths you can read, and Ashen Mercy* (`564b7cb`, `2559ca9`): the hero's own hazards do half and cannot
    kill; every death names its cause ("burns from the Horned Skull"); a streak of early deaths earns a little
    help, which ends with the streak and never applies in the Dive.
12. *Every mark works on everyone; the Nightfox's own tune* (`779f3b8`, `acd6e3b`): Fractured and Withered on
    every being; Nightfox health 100, dodge 0.48, lifesteal 2.0. `docs/EFFECTS.md` regenerated.
    12b (added). *The Crimson Ascendant* (`2c6b788`, `de2eceb`, `5ae1517`): he killed 8 and 7 heroes a campaign
    and broke the gate's "top killer" limit; his own row in `Tune.CHAMPION` (×0.8 health, ×0.85 damage).
    Deaths to him after: 2, 3 and 1. The test `crimson_duel` fights 24 duels and wants 14 or more lived.
13. *The gate's limits, measured* (`75f48b1`, and the 0.44 in `de2eceb`): three bot campaigns on the finished
    game, every limit ok on all three; the game of 10 December fails 5 of 8. The table is in `docs/DESIGN.md`,
    "The balance gate".

    13b (added). *A pit's corpse is never stronger than a fed Chaos Lord* (`3cc7e4a`, `3eaec6a`): the closing
    campaign found a death loop. A level-20 hero who fell into floor 0's pit with 2,218 embers rose as a corpse
    at ×14 health and ×5 damage, and killed four fresh heroes in a row. The corpse's strength now stops at a
    fully fed lord's (×3.4, ×1.5) as it rises, and still holds every ember. New tests `corpse_bounded` and
    `corpse_duel` (a level-1 hero won 24 of 24 against the capped corpse; 8 to 16 against the old one).

**Tests at the close**, on `3eaec6a`: `BALANCE TEST all: 49 run, 0 failed -> ok`, `BALANCE TEST mutants: 100 of
100 killed -> ok`, `FIGHT TEST all: 24 run`, mutants 31 of 31; the gate ok on five campaigns (passes 1, 2, 3 and
5; pass 4, before 13b, failed on the corpse loop) and FAILED on the old game, `BATTERY full: 33 parts` -> `BATTERY ok`.

**Decisions made** (each with its cost if wrong):
- Tasks 5b, 12b and 13b were added: the pause bug was found during task 5, the Ascendant stopped task 13's
  first run, and the corpse loop failed the closing campaign. No limit was loosened to pass. Cost: three
  tasks the plan did not name.
- `death_streak` (2) and `first_life_deepest` (3) sat exactly on their limits in pass 5. Cost: an unlucky
  campaign (a Pit Warden death on a first life) fails the slow battery and needs a rerun.
- The gate's limits are the worse pass plus a margin, never above the audit's provisional limit;
  `later_deaths_shallow` is taken from all three passes (0.33 + 0.10, rounded up to 0.44). Cost: a game whose
  shallow deaths creep up to 0.44 passes.
- `crimson_duel` passes at 14 of 24. Cost: a rare false fail on an unlucky run.
- The Ascendant's cut applies wherever he guards a well (four floors), though only the Ossuary was argued for.
  Cost: he may be too soft deeper down; the gate did not see it.

**Left**: every point the reviews set aside is in `docs/reviews_2026-12-10/deferred.md`. Two are game
findings, not polish: "the fall" still kills 2–3 heroes a campaign, mostly on F2; and armour still ends a long
run fully broken.

### 9 December 2026, later · Claude, cloud session · `main` (the lists, the tools' side)

The second plan of 8 December, `docs/plans_2026-12-08/lists_tools_side.md`: five tasks on the tests' own
tools, from "Next up" 5 and 14. No game code changed. It ran beside the plan of the game's side, waited for it
to be merged before its third task (which edits every runner), and was merged the same evening. Each task was
built test-first by one agent and read by a second; then one review of the whole branch, one wave of fixes and
one reading of that wave. All of it on Opus 5.5. A restart of the cloud machine during task 4 lost nothing.

**Commits** on `main`, on top of `39dafe1`, by task (`git log 39dafe1..main --no-merges`):

1. *The load gate's tools refuse what they cannot do* (`85f1349`, `347c9bf`). `tools/ci/perf_shots.sh` refuses
   a quality that is not 0, 1 or 2 and a seed that is not a whole number before it starts anything, stops a
   run after 10 minutes a place, takes a seed (`_seed<N>` in the log's name), and has the modes `logname`,
   `heaviest <logs>` (each place's largest reading over several logs) and `seeds` (seeds 11, 12 and 13, then
   `heaviest`). `tools/tex_modes.py apply` fails when a model texture was never imported or there are no
   models, and `--prune-cache` reads Windows paths (`may_prune`). New: `tools/ci/perf_shots_test.sh`, seven
   cases, no Godot.
2. *A runner for the load probe's own rules* (`117f08e`): `tools/ci/perf_rules.sh` judges the scene
   `perfrules` by its line, its script errors, its leak lines and Godot's exit status (which is 0 even when a
   rule fails), and its mode `mutants` breaks each rule: 11 of 11.
3. *A mutant left by a run that was killed is put back* (`11146bb`, `e854a1a`). `tools/ci/mutant_guard.sh`,
   sourced by all eight runners that have a mode `mutants`: before a file is broken it is copied aside and a
   mark is written; the next start of that runner puts the copy back and says so. An empty copy is refused,
   not used. `tools/ci/guard_test.sh`, seven cases. Seen for real: `save_test.sh mutants` killed with
   `kill -9` left `Save.gd` broken; the next `save_test.sh` put it back as its first line.
4. *The armour, the effects and the self-played runs travel with the project* (`ad51a1b`):
   `tools/ci/gear_test.sh` (+ `gear_mutants.txt`, 35), `fx_test.sh`, `selfplay_test.sh`, from the workspace's
   helper scripts, with no path of this machine in them.
5. *One command runs the battery* (`5dfc696`, and in the wave `2b2ff1e`, `d384fc6`): `tools/ci/battery.sh
   quick` (15 parts, about 3 minutes here), `full` (29 parts, about 43 minutes) and `slow` (what needs a
   software renderer); `tools/ci/selfcheck.sh` checks that no script under `tools/ci/` is left out and none
   names this machine. The last line is `BATTERY ok` or `BATTERY FAILED: <parts>`, or `BATTERY FAILED: Godot
   not found (...)`.

**Tested**, 9 December: `bash tools/ci/battery.sh full` on `5dfc696`, 19:05 to 19:47 (2,557 s): 29 parts, every
one ok, among them every suite, all nine mutant modes (Knight 9, save 49, load 32, play log 26, exit 13,
shadows 14, screens 14, the probe's rules 11, armour 35), the armour as three beings, the effects, eight
self-played runs, the textures (363 in a GPU format), and `BATTERY source: identical to the copy taken before
the mutants -> ok`; `BATTERY ok`. The wave after it changed `battery.sh` and documents only, and `battery.sh
quick` was run on its last commit: 15 parts, 156 s, `BATTERY ok`. The load probe at three seeds
(`perf_shots.sh seeds` on `a62ff0a`, about 54 minutes): 11, 12 and 13 ok; the heaviest readings over all
three are the town's 17,359,291 triangles (seed 12, 8.6% under the cap) and Rootdeep's 1,582 MB (seed 11).

**Decisions made** (each with what it costs if wrong).

1. This plan ran beside the game's, in trees of its own. If wrong: conflicts in the tests table, three of
   them, settled by hand.
2. A seed that is not a whole number is refused like a bad quality, with its own test. If wrong: one case to
   take out.
3. `tex_modes.py apply` in a project with no models says FAILED. If wrong: someone who runs it on purpose in a
   tree without models sees FAILED where nothing was wrong.
4. A stopped run says `PERF TEST all` also for a run of some places, and the limit is 10 minutes a place. If
   wrong: wording, and one number on a slower machine.
5. The mutant machinery copied into `perf_rules.sh` in task 2 was left until task 3 put every runner on the
   guard. If wrong: nothing now; it is gone.
6. A reviewer's minor (an empty copy put over the source) was graded Important by its effect and fixed. If
   wrong: one check and one test more than needed.
7. Every review of this plan ran on Opus 5.5; the method asks for the most capable model for task 3's review
   and the final one. If wrong: reviews one tier lower.

**Not done, and why**

- **Nothing of this has run on Windows.** The runners are bash; `battery.sh` needs bash and Godot on the path
  or in `GODOT`. `tools\ci\bat_test.bat` stays the Windows check, and it has never run.
- **Not run by `battery.sh`**: `bat_test.bat`, `tex_quality.gd`, `screens_test.sh pictures`, and
  `perf_shots.sh seeds` and `repeat` (long); its header and `README.md` say so.
- **What the reviews set aside**: `docs/reviews_2026-12-08/deferred_tools_side.md`, 33 points; none was judged
  to stand in the way of the merge.

**What the next AI must know**

1. **Run the tests with one command**: `bash tools/ci/battery.sh quick` before a commit, `full` before a
   merge. On this machine wrap it in `/home/claude/audit/lock_run.sh` (one Godot at a time).
2. **A runner that finds a mark of an unfinished break puts the file back at its start** and says so; one
   that finds a mark with no copy, or an empty copy, stops with FAILED. The copy and the mark are
   `.ci/<runner>_mutant_backup.keep` and `.keep.of`: do not delete them by hand while a mark is there.
3. **Do not edit a script under `tools/ci/` in place while a battery runs**: bash reads a running script as it
   goes. Write a new file and rename it over the old one.

### 9 December 2026 · Claude, cloud session · `main` (the lists, the game's side)

The owner wrote "Continue" on 8 December, and on 9 December to continue where the session had stopped (its
Fable usage had run out; from then on the controller and every agent ran on Opus 5.5). This entry is the plan
`docs/plans_2026-12-08/lists_game_side.md`: five tasks from "Next up" 14, the points of the two lists of what
the reviews set aside that a player or the owner's first run can meet. A second plan, on the tests' own tools
(`docs/plans_2026-12-08/lists_tools_side.md`), ran beside it and is still under "In progress". Each task was
built test-first by one agent and read by a second; tasks 2, 3 and 5 were built in working trees of their own
while others were read; then one review of the whole branch. A pause of the session overnight lost nothing.

**Commits** on `main`, on top of `518402c`: `788f08a` (the plan, and the claim under "In progress"), the task
commits below, the merges of the task branches (`b37bfc1`, `a36dfa1`, `e1916ee`, `cab8441`), the merge of
`main` (`179c026`) and the commit that closes the plan with this entry.

1. *A burn keeps the settings when its write stops at the last step* (`f58cd83`). `Save.wipe()` removes
   `<save>.tmp` before the burn's write, when it can only hold the world being burned, and no longer after it:
   a burn whose last rename fails keeps its own new world, and the settings in it, for the next launch. The
   loss before the fix was narrower than this file said on 7 December: the game writes again at once after a
   burn (it goes back to the title), so only a run in which every later write failed lost the settings.
2. *No texture is read at the forge's press* (`e2a8490`). The stand beside the Armourer's anvil shows the next
   form of every piece; their textures were read from disk at the press. The town now reads them ahead for
   every hero in it (`GearRig.stand_textures`, `Level.later_textures`, `Main.read_later`): 2.8 to 44.7 MB of
   imported texture with one hero, 50.3 to 92.2 MB with two, and they stay in memory for the session.
3. *The play log's three hooks have tests* (`d356534`, `58b37d9`): a real 400 ms frame becomes a stall line
   (`wired`), the boss's death writes one `boss_dead` line (`boss_dead`), a place built again inside the two
   frames of a flagged one carries no flag (`flag_once`), the runner reads the line written at quit (`PLAY
   TEST quit`), and the report shows a flagged session (`flag_shown`).
4. *No spot light casts a shadow* (`6aebb1e`): the shadow tests of a place count its spot lights too. The
   other half of the task, a sharper shadow for the hero, was built and not merged: "Decisions made" 6.
5. *Four spots of saving and leaving get a test and a mutant* (`c70005f`): a write torn in the middle
   (`torn_write`), a start with no save left (`clean_start`), the save's handler as the game leaves
   (`leaving`), and the window's close: the way out `close` of the exit suite now asks for the close as a
   real window does in 4.7.2 (the nodes' notification, then the root window's `close_requested`, which the
   tree's auto-accept listens to).

**Tested**, 9 December: the whole battery on the last commit that changed code (`179c026`), 15:03 to 16:31
(it waited for the lock until 15:47). This commit differs from it only in documents (this file, the two lists
of what the reviews set aside, the plan), and the four checks of the documents were run again on it.

| What | Result |
|---|---|
| Every suite in `tools/ci/` | KNIGHT 7 of 7; SAVE 33 run, 0 failed, and the game started twice in a row; LOAD 20, and its 8 self-played runs with 0 models read in the middle of play; PLAY 19 (with pictures 18: `unwritten` is left out there); EXIT 11; SHADOW 9 of 9; SCREEN 27; REPORT 18; DOCS 8 claims; TEX 363 textures; BAT 4 files. All ok |
| Their mutants | the save 49 of 49, the play log 26 of 26, leaving 13 of 13, shadows 14 of 14, the Knight 9 of 9, loading 32 of 32, the screens 14 of 14 (each of the 27 lines seen FAILED). All killed, none failed to apply |
| The load probe's own rules (`perfrules`) | 6 of 6, and no leak line at exit |
| The whole battery (`workspace_scripts/`) | the armour rules as each of the three beings (12 run, 0 failed, each; the hub 5 of 5, each); the effects (their rules, the weather, the lab, the census of 202 effects); eight self-played runs with 0 script errors, 0 animation failures and no death; the static audits, 0 findings; 27 claims of the documents, 0 not true; the armour mutants, 35 killed and 35 restored |
| The source after the mutants | identical to the copy taken before them |

The load probe on `179c026`, High, software-rendered, as the Unwritten, seed 11 (16:32 to 16:51; `PERF TEST
all: 7 places, 0 over budget -> ok`): each place reads the same triangles as on 7 December, to the triangle
(the town 17,359,281, still the heaviest); video memory is 2 to 3 MB more in each place (the town 1,286 MB,
Rootdeep 1,585 MB, the most), which is the stand's textures read ahead. The plan of the tools' side measured
`main` at three seeds the same day (`tools/ci/perf_shots.sh seeds`: 11, 12 and 13 all ok; seed 12's town and
Rootdeep, 17,359,291 triangles and 15,704,398, are the heaviest readings of any seed).

**Decisions made** (each with what it costs if wrong). The plan ran without the owner.

1. "Next up" 14 was taken in two plans, the game's side first. If wrong: the tools' side reaches `main` later.
2. The `.bat` files were left alone until they have run once on Windows (points 5.1 to 5.5 of the list of 7
   December stay). If wrong: `play.bat`'s success text can still follow a picture copy that failed.
3. The texture defaults of `project.godot` (phase 1, last minor) were not taken: they touch no texture the
   game has. If wrong: a texture added later is stored lossy until someone notices.
4. Tasks 2, 3 and 5 were built at the same time as others, each in a working tree of its own. If wrong:
   merge conflicts; there were three, all in rows of the tests table, settled by hand.
5. The test `leaving` calls the save's handler with the notification of leaving the tree and does not leave a
   tree. If wrong: the engine not sending that notification at quit would go unseen.
6. **The sharper shadow for the hero was not merged.** An 8 m first pass costs the town 1.46 million triangles
   a frame (8.4%; 184 thousand left under the cap phase 1 was built to keep) and showed no gain in the
   software renderer's pictures. If wrong: the hero's own shadow is softer on a real card than it could be.
   "Decisions waiting" 14 puts it to the owner.
7. The scenario of `flag_once` is not the plan's, which could not fail under its mutant: a second place built
   inside the first one's two frames, after a flag saved in its first frame. If wrong: nothing; the test
   pins what the mutant breaks.
8. The plan's step for the window's close was wrong on one point (the way out existed and asked the nodes
   only): the scene was changed to ask as a real window does, and the suite keeps eleven tests. If wrong: the
   engine's order is read from its source and trial runs, not from a real window's button.
9. Two lines that remove `.tmp` and tell the play log stand twice in `Save.gd` (in `wipe()` and in
   `_remove_burned_copies()`); no function was made for them. If wrong: two places to keep in step.
10. Tests that pass at once (pins) were accepted where the plan asked for them, each seen FAILED under a
    mutant that breaks the one line it pins. If wrong: a pin that cannot fail.
11. The reviews after 9 December's start, the review of the whole branch included, ran on Opus 5.5, not the
    more capable model the method asks for (its usage had run out). If wrong: a review one tier lower.

**Not done, and why**

- **Nothing of this has run on Windows or on a real graphics card**, as before. New with this entry: the
  window's close is asked for by a scene, as 4.7.2's source says a window does; no real close button was
  pressed. `Save.gd`'s branch for a `.tmp` that cannot be removed has never run (an immutable file, `chattr
  +i` as root on ext4, is a stand-in for a file Windows holds; the test that uses it is not written).
- **What the reviews of this plan set aside** is in `docs/reviews_2026-12-08/deferred.md` (22 points), with
  what became of each; the review of the whole branch names 1.2 and 4.1 as small and worth doing first. The
  list of 7 December marks the eight points this plan settled.
- **The shadow** (above) waits for the owner.

**What the next AI must know**

1. **A burn writes at once twice**: `Save.wipe()`, then the title, which writes again. A test of what a burn
   leaves on disk must look before the second write or count it.
2. **The stand's textures stay in memory**: `Assets._tex_cache` is never emptied, so what the town reads ahead
   for two heroes (up to about 92 MB) stays for the session. By reasoning the worst place stays under the
   2,048 MB cap; the probe plays one hero and does not measure it.
3. **`SceneTree.process_frame` is sent before the nodes' `_process` in the same frame** (4.7.2,
   `scene_tree.cpp:713` and `:719`): a coroutine resumed by it runs first. The test `wired` rests on that.
4. **Five working trees exist in the cloud workspace** (`/home/claude/fix_tree`, `review_tree`,
   `screens_tree`, `leave_tree`, `tools_tree`), sparse, with `assets` and `.godot` linked into the main tree.
   They share one Godot lock (`/home/claude/audit/lock_run.sh`).

### 7 December 2026, later · Claude, cloud session · `main` (what the review fixes left)

The owner's words of 6 December still stood ("continue work with as many agents as you need"), and at 10:31 on
7 December the owner wrote to continue; from then on a short note went to the owner as each piece landed.
This entry is the plan `docs/plans_2026-12-07/after_reviews.md`: six tasks taken from "Next up" 9 and 14,
chosen for what a player or the owner's first run on the PC can meet. Each was built test-first by one agent
and read by a second; tasks 5 and 6 were built on branches of their own while task 4 was finished; then one
review of the whole branch, one wave of fixes, and one reading of that wave. Two restarts of the cloud machine
on the way lost nothing.

**Commits** on `main`, on top of `cf92f2f`: `03bf83d` (the plan, and the claim under "In progress"), the task
commits below, two commits that changed the plan after a review (`dcefbd2`, `54a58e5`), two merges of the
branches tasks 5 and 6 were built on (`6c54bb1`, `0bad455`), the wave after the review of the whole
(`ca36fd1`, `8bdc979`, `c817181`) and the commit that closes the plan with this entry. By task
(`git log cf92f2f..main --no-merges` lists them):

1. *A copy of the save made at launch; a burned world stays burned* (`bfa5972`, `615f0c5`). Every start that
   reads the save whole copies it to `<save>.launch`. When neither the save, nor a save left in `.tmp`, nor the
   copy from before (`.bak`) gives a world, that copy is read, and the title says so: a power cut can no longer
   take the save and its copy together, only the session it struck. A burn removes every copy, at once and
   again when a later write goes through. A step of a save that fails before the play log is open is told once
   the log can take it.
2. *What Continue remembers* (`4b4152b`, `da24ba6`). A test now starts the game twice and continues a life: the
   lord, the corpse over the pit and the monument stand on the continued floor, and the world keeps its seed.
   The game had kept all of that; the one thing it lost was **a Chaos Lord's affix**, written to the save and
   never read back, which it now keeps (see "Decisions made" 5 for how strong such a lord is).
3. *The first drawing of a place is in the play log* (`5f28816`, `f774627`, `1170f78`, `af33c67`). After each
   place is built the log holds a line `first_draw` with the two frames that used to pass unwritten, and the
   report shows them beside the time the place took to appear. A flag (F9) pressed inside those frames is
   marked on the line. With the software renderer here the frame after the build took 5.6 s on the first
   floor (5,600 and 5,609 ms in two runs): that is what a freeze right after a loading screen looks like in
   the log.
4. *The last reads from disk in the middle of play* (`a2fbba9`, `619b909`, `5ad5647`, and in the wave
   `8bdc979`). The second hero woken in the town reads ahead what its armour can need; a broken piece's
   second- and third-form textures are read before a well can patch it; what a loosed kind brings is followed;
   the forge's stand no longer reads four models when the heroes were swapped before a mend.
5. *The .bat files cannot say ok over something old* (`0179d15`). `play.bat` checks the copy of the play log
   by its result; `perf_test.bat` stops when an earlier report cannot be deleted; `tools/ci/bat_test.bat` has
   ten cases and no longer rests on delayed expansion being off or on Notepad being there.
6. *The screens in windows of other shapes* (`01b47c5`, `bc20e1d`). A new suite, `tools/ci/screens_test.sh`,
   holds nine screens to rules in 4:3, 16:9 and 21:9. All 27 lines were ok on the game as it was, and the 27
   pictures showed nothing to fix.

**Tested**, 7 December: the whole battery on the last commit that changed code (`c817181`), 13:16 to 14:20.
This commit differs from it only in documents (this file, the two lists of what the reviews set aside, the
plan), and the four checks of the documents were run again on it.

| What | Result |
|---|---|
| Every suite in `tools/ci/` | KNIGHT 7 of 7; SAVE 30 run, 0 failed, and the game started twice in a row; LOAD 20, and its 8 self-played runs with 0 models read in the middle of play; PLAY 16 (with pictures 15: `unwritten` is left out there); EXIT 11; SHADOW 9 of 9; SCREEN 27; REPORT 17; DOCS 8 claims; TEX 363 textures; BAT 4 files. All ok |
| Their mutants | the save 45 of 45, the play log 22 of 22, leaving 12 of 12, shadows 13 of 13, the Knight 9 of 9, loading 31 of 31, the screens 14 of 14 (each of the 27 lines seen FAILED). All killed, none failed to apply |
| The load probe's own rules (`perfrules`) | 6 of 6, and no leak line at exit |
| The whole battery (`workspace_scripts/`) | the armour rules as each of the three beings (12 run, 0 failed, each; the hub 5 of 5, each); the effects (their rules, the weather, the lab, the census of 202 effects); eight self-played runs with 0 script errors and 0 animation failures (four deaths: the Pit Warden three times, a Topaz Golem once); the static audits, 0 findings; 27 claims of the documents, 0 not true; the armour mutants, 35 killed and 35 restored |
| The source after the mutants | identical to the copy taken before them |
| The scene `screens`, started with the line "Tests, and how to run them" gives for one test scene (`--at-time=300 --at-speed=5`) | 27 run, 0 failed |

The load probe, High, software-rendered, as the Unwritten, seed 11 (13:27 to 13:47; `PERF TEST all: 7 places,
0 over budget -> ok`): each of the seven places reads, to the triangle and to the megabyte, what it read in
the morning (the table in the entry below; the heaviest are still the town with 17,359,281 triangles a frame
and Rootdeep with 1,582 MB). The probe plays one hero in whole armour: what this plan reads ahead for a second
hero in Chaos, for a broken piece and for the Knight's stand is not in those numbers.

**Decisions made** (each with what it costs if wrong). The plan ran without the owner; these are the calls
that were made on the owner's behalf.

1. Which six things to take up: what a player or the first run on the PC can meet. The runner for the load
   probe's own rules and the runners' guard against uncommitted source, which "Next up" 14 named first, were
   left. If wrong: the probe's six rules stay without a runner for another round.
2. The copy made at launch is written through `<save>.launch.tmp`, and a whole `.launch.tmp` is read before
   `.launch`: this code never renames onto a file that exists, so the old copy gives up its name before the
   new one takes it. If wrong: one more name the game reads and a burn must remove.
3. With no save and no copy from before, a whole copy made at launch is read. If wrong: a player who deletes
   the save and `.bak` by hand to start over gets the world of the last launch back; the game's own burn
   removes every copy.
4. A burn removes `.bak`, `.launch`, `.launch.tmp` and a `.tmp` from before it at once, whether or not its own
   write went through, and again when a later write goes through. If wrong: when the burn's write fails, the
   copies of a world that is still at the save path are gone.
5. **A Chaos Lord comes back with the affix of the foe that killed the life, and with a lord's own strength.**
   The affix was saved and never read back; it now returns for what it does in a fight (its effect on a hit,
   its behaviour). The elite's extra strength does not stack on the lord's: a lord stays at health ×2.6 to
   ×4.6 and damage ×1.35 to ×1.75, as `docs/DESIGN.md` says; stacked it would have been ×5.7 to ×10.1 and ×1.7
   to ×2.2. If wrong: lords that come back are harder than the owner wants (before, they came back without an
   affix), or weaker (the elite's extra strength is not added to the lord's). "Decisions waiting" 12.
6. A `first_draw` line is kept when a flag's picture was saved inside its two frames, and says so
   (`"flag": true`). If wrong: the line has a fifth field at times.
7. The wait of the older test `menu_sharp` was lengthened to 30 s (it failed a picture run under the software
   renderer); what it asserts is unchanged. If wrong: nothing; a fast machine waits no longer.
8. The third form of a broken piece is read ahead too, and the forge's stand for each hero in the town, though
   neither was among the findings' named points. If wrong: a little more is read behind a loading screen.
9. A ruling that was wrong and was taken back: in task 4 the controller ruled that no action of the game mends
   the woken partner's armour, on a reviewer's reading of the Armourer's code. Tab swaps the heroes, and the
   Armourer then serves the partner. The review of the whole branch caught it; the sentences were put right in
   the wave.
10. The three new checks of `tools/ci/bat_check.py` read the text of the `.bat` files, and the files' changes
    are accepted on reading alone, as before. If wrong: a file that misbehaves on the owner's PC;
    `tools\ci\bat_test.bat` is how to find out.
11. Tasks 5 and 6 were built at the same time as task 4, each in a working tree and on a branch of its own,
    against the method's rule of one implementer at a time. If wrong: nothing was; the three met only in rows
    of two documents, and both merges were clean.
12. The mutant loop of `tools/ci/screens_test.sh` is a copy of the one in `knight_test.sh`: every runner in
    `tools/ci` is one file that needs nothing beside it. If wrong: seven copies of one loop to keep in step.
13. The review of the whole branch ran over tasks 1 to 5 while task 6's fix round ran; task 6 was reviewed on
    its own by the most capable model and re-reviewed. If wrong: nobody read task 6's files against the rest.
14. The zip in the Drive folder leaves out the documents' 16 changed pictures (with them it is larger than
    one upload there can be). If wrong: an AI reading without git does not see them; they are on GitHub.
15. What the reading of the wave found was not fixed in a second wave: four small points, the first of them
    under "Not done" below (a burn whose last rename fails). If wrong: that case costs a player the settings
    until it is fixed; "Next up" 14 names it first.

**Not done, and why**

- **Nothing of this has run on Windows or on a real graphics card**, as before. New with this entry: where the
  first drawing falls on a real card (here, with the software renderer, in the frame after the build); whether
  the screens' 27 lines hold with the PC's fonts (the game takes the system's: "Next up" 6, step 7); the ten
  cases of `tools\ci\bat_test.bat`.
- **A burn whose last rename fails can cost the settings.** The reading of the wave found it; it is not
  fixed. When the burn's write stops after the old save has given up its name, the burn now removes its own
  new world from `<save>.tmp` with the other copies. The world is still in memory and is written again every
  two seconds; if every one of those writes fails until the game ends, the next launch begins a new world
  with default settings. No burned world comes back. The fix is small: in `Save.wipe()`, remove `.tmp` before
  the burn's write, when it can only hold the burned world, and not after.
- **What the reviews of this plan set aside** is in `docs/reviews_2026-12-07/deferred.md`, by task, with what
  became of each point. None was judged to stand in the way of the merge.
- **Two questions of look for the owner** ("Decisions waiting" 13): in a small 4:3 window the smallest text is
  7 to 9 pixels tall; the boss's title is hard to read against a lit floor at every shape.
- **A power cut and data not yet on disk**: the engine gives a script no way to force a flush. The copy made
  at launch is this plan's answer: it was written a session ago.
- **The findings of the three reviews of 6 December that no task took up**: phase 1 finding 3 beyond the cap
  that stands, and its six minors; phase 2 M3, first sentence; bug hunt 10 and 11. Bug hunt 6, 7 and 9 are
  done.

**What the next AI must know**

1. **The save's files**, all beside `ashroot_save.json` in the game's user folder: `.tmp` (a write in
   progress; a whole one is the newest save), `.bak` (the save from before the last write), `.launch` (the
   save as it lay when the game last started and read it whole), `.launch.tmp` (that copy in the making; a
   whole one is the newest copy), and `…broken_<date>_<time>.json` (a file that could not be read, set aside).
   `Save.read_from` tries the save, then `.tmp`, `.bak`, `.launch.tmp` and `.launch`, and says which it used
   (`Save.load_status`); the title shows it.
2. **The PC line's game does not know `.launch`.** A world burned there leaves this line's copy where it is,
   and this line would read it only if neither the save nor `.bak` gave a world at its next start.
3. **A run without a window ignores `--resolution`**: its root window starts at 64 x 64, which gives a square
   canvas of 1920 x 1920. Every windowless self-test of the game runs on that; the scene `screens` sets the
   root's size itself to get its three shapes.
4. **`src/core/ScreenRules.gd` has no `class_name` and no `.uid` file** (the trees here share one import
   cache). The editor will write `src/core/ScreenRules.gd.uid` at its first start: commit it.
5. **A screen effect eases by at most a tenth of a second a frame** (`PostFx` clamps the frame's time). A test
   that waits for one must wait in frames as well as in time; `menu_sharp` waited 3 s and failed when one
   frame took 5.
6. **Tab changes whose life `main.life` is.** Anything that acts on "the life's own being" (the Armourer, the
   forge's stand) acts on the partner after a swap. A reviewer and the controller both missed it once.
7. **On the owner's PC**, `tools\ci\bat_test.bat` compiles a small unsigned program; Smart App Control or an
   antivirus may stop it, and the cases that start it then say FAILED with a reason. That is not a fault of
   the two files it tests.
8. **Three working trees exist in the cloud workspace** (`/home/claude/fix_tree`, `review_tree`,
   `screens_tree`), each with the code checked out and `assets` and `.godot` linked into the main tree. They
   share one Godot lock (`/home/claude/audit/lock_run.sh`): a long picture run in one makes the others wait.

### 7 December 2026 · Claude, cloud session · `main` (the review fixes, merged)

The owner's words of 6 December stood: "continue work with as many agents as you need". This entry is the
second half of that work: the plan `docs/plans_2026-12-06/review_fixes.md` carried out to its end and merged.
Nine tasks (seven planned, two found on the way), each built test-first by one agent and read by a second
before the next began, then one review of the whole branch and one wave of fixes after it. Five restarts of
the cloud machine on the way lost nothing.

**Commits** on `main`, on top of `7510ec9`: `773b874` (the branch merged), `35369a2` (the last wave of fixes
merged), `5f98354` (the rest of task 9 merged) and `63d36e9`, which closed the merge with this entry. One
commit after it corrects documents only: two paths in this entry that were written with doubled backslashes,
the count of restarts above, the row about the Drive folder, and the size of the download in `README.md`
(measured again: 86.6 MB for the game alone). The branch's own commits, by
task (`git log 4923934..main --no-merges` lists them):

1. *A save cannot be lost at the edges* (`4147093`, `f2a0c83`, `ad2ef85`, and in the last wave `aeeb477`).
   A save that could not be read is never written over: it is set aside or left in place, and the title says
   which. A save left in `.tmp` by a write that was cut off is put in place by the next write, and read at the
   next launch when the save itself gives no world. A copy from before that another program holds no longer
   stops all saving. Every step of a write is checked, and a step that fails is written to the play log once.
2. *The play log tells play from what is not play* (`6bbf68b`, `9baaf3f`, `a3b85d3`, `1b62930`). A model read
   on the title or in a lab is no longer a hitch "in the middle of play"; F9 says the flag is in the log only
   when the line was written; the frame in which a flag saves its picture is not a stall; `title_enter` and
   `lab_enter` are new lines.
3. *The play-log report reads what happened* (`9e20e0d`, `377287b`): time after a death it had to guess is
   printed as a guess; a failed write is not called a failed read.
4. *Leaving the game the way players leave it* (`09f220b`): Quit from the pause menu, which pauses the game,
   is tested; every self-played run prints whether the sounds were silenced before the engine went down.
5. *Gates that cannot say ok on nothing* (`0b2f18f`, `d274b2a`, `e20bc05`, `72a05b2`, `01aa99d`, `e064525`):
   the shadow suite fails when a rule gave no line or the run had a script error; `tools/tex_modes.py check`
   reads what was imported; the load probe fails on a model that is missing or drawn as a placeholder, checks
   that each place came, and measures as the heaviest being (the Unwritten) unless told otherwise.
6. *A load probe that judges the right frames* (`3667cec`): the frame rate is judged on the views, not on the
   frames just after loading; V-Sync is off in `perf_test.bat`; a place reads the same with and without stills.
7. *The two .bat files check what happened* (`891aa36`, `9cf6704`, and in the last wave `d883793`): a
   folder named like the Godot .exe is not taken for Godot; a project that was never imported is said so;
   Godot's exit code is read; no log, a report without its last line, a FAILED gate and script errors are
   each said in plain words. `tools/ci/bat_test.bat` is their test for whoever has Windows.
8. *The silence lasts its moment after a long frame* (`ea9ac60`), found while task 5 was built: see "must know" 1.
9. *What the place before leaves behind* (`673a8ae`, `1f95b07`, `c55e009`), found by task 6: see "must know" 2.

**Tested**, 7 December: the whole battery on the two merges (`35369a2`), 05:09 to 05:45, and every suite of
`tools/ci/` once more, with the probe's rules and a self-played run, on the last merge (`5f98354`, 06:27 to
06:29), which differs from this commit only in this file and in `docs/reviews_2026-12-06/deferred.md`.

| What | Result |
|---|---|
| Every suite in `tools/ci/` | KNIGHT 7 of 7; SAVE 19 run, 0 failed, and the game started twice in a row; LOAD 16, and its 8 self-played runs with 0 models read in the middle of play; PLAY 15; EXIT 11; SHADOW 9 of 9; REPORT 14; DOCS 8 claims; TEX 363 textures; BAT 4 files. All ok |
| Their mutants | the save 23 of 23, the play log 17 of 17, leaving 12 of 12, shadows 13 of 13, the Knight 9 of 9, loading 25 of 25. All killed, none failed to apply |
| The load probe's own rules (`perfrules`) | 6 of 6, and no leak line at exit |
| The whole battery (`workspace_scripts/`) | the armour rules as each of the three beings (12 run, 0 failed, each; the hub 5 of 5, each); the effects (their rules, the weather, the lab, the census of 202 effects); eight self-played runs with 0 script errors and 0 animation failures (three deaths: the Pit Warden twice, a Horned Skull once); the static audits, 0 findings; 27 claims of the documents, 0 not true; the armour mutants, 35 killed and 35 restored |
| The source after the mutants | identical to the copy taken before them |

The load probe, High, software-rendered, as the Unwritten, seed 11, every place entered at the same phase of
the engine's occlusion cycle (the run without stills of 7 December, 04:06 to 04:29; `PERF TEST all: 7 places,
0 over budget -> ok`):

| Place | Triangles a frame (cap 19,000,000) | Video memory, MB (cap 2,048) |
|---|---|---|
| town | 17,359,281 | 1283 |
| fall | 10,995,402 | 1134 |
| mines | 15,783,812 | 1223 |
| ossuary | 12,274,225 | 1389 |
| nave | 14,638,394 | 1535 |
| rootdeep | 10,604,088 | 1582 |
| throne | 11,915,815 | 1382 |

`tools/ci/perf_shots.sh` in its new modes, on runs of the same morning: all seven places with stills against
without, on view, shadow, draws, video memory and texture memory: 0 differences. The Mines alone against the
Mines of the seven-place run, on view, shadow and draws: 0 differences. And `repeat fall,mines mines` from
end to end: `PERF TEST repeat: ... -> ok`. The other four floors, each read alone (05:51 to 06:05): 0
differences against the seven-place run, each. So every floor reads alone what it reads in a full run.

**Decisions made** (each with what it costs if wrong). The plan ran without the owner; these are the calls
that were made on the owner's behalf.

1. A whole save in `.tmp` is never preferred over a readable save. If wrong: while another program holds the
   save file, everything since lies only in `.tmp` and is dropped at the next start. (When the save itself
   gives no world, `.tmp` is read first: the final review's finding.)
2. A copy from before (`.bak`) that cannot be cleared is left where it is and saving goes on without
   rotating. If wrong: one generation of backup is older than it should be until the file is let go.
3. The frame in which F9 saves its picture is skipped by the stall watch; no worker thread was built for the
   picture. If wrong: a real stall in that one frame goes unrecorded.
4. The play-log suite needs no privilege: the test of a log that cannot grow runs Godot under a 32 MB file
   size limit. In picture mode that test is left out, and the runner says so with the true count.
5. The load probe counts every model that could not be read, a missing piece of armour included, and the gate
   asks for none. If wrong: one counter too many.
6. The least reach of High's sun shadow, 30 m, is pinned by a test. If wrong: the test must be changed when
   the reach is shortened on purpose (the owner has not yet judged the shadows).
7. The probe's own rules (the scene `perfrules`, six of them) have no runner and no mutant list: each was seen
   FAILED once, on record. If wrong: a rule that stops failing goes unnoticed. It is first on "Next up" 14.
8. The three `.bat` files are accepted on reading alone: two reviewers walked every case through them line by
   line. Nothing of them has run on Windows, and the stand-in for Godot that `bat_test.bat` compiles has never
   been compiled. If wrong: a `.bat` that misbehaves on the owner's PC; `tools\ci\bat_test.bat` is how to
   find out, and its first three cases test the three things about `cmd.exe` the files rest on.
9. `perf_test.bat` also counts script errors and tells in plain words whether the gate said ok or FAILED
   (beyond what the review asked). If wrong: a few lines of a file nobody here can run.
10. The load probe enters every place at the same phase of the engine's nine-frame occlusion cycle (a wait of
    0 to 8 frames) and with the HUD's line of controls off. If wrong: nothing for the owner's card, which
    measures 120 frames a view; the software numbers are those of one phase of nine.
11. The engine's occlusion jitter stays on (`project.godot` untouched). Turning it off would make the probe's
    readings simpler and change what players' cards draw: that is the owner's to decide, and nothing asks for it.
12. The triangle cap stays at 19,000,000 (phase 1, finding 3). The heaviest place, the town, reads 17,359,281
    (8.6% under) and has no occluder, so its reading does not move with the cycle; the Mines moves by 2% with
    it (15.48 to 15.79 million over the nine phases). The margin is the owner's word: "Decisions waiting" 11.
13. The whole-branch review ran over tasks 1 to 8 while task 9's fix was being measured; task 9's fix was
    read on its own. If wrong: nobody read task 9's fix against the rest; its diff is one function, a wait and
    two modes of a runner.
14. Of what the reviews deferred, the final review asked for five things before the merge and they were made;
    the rest waits in `docs/reviews_2026-12-06/deferred.md`, listed by task, with the final review's sorting.

**Not done, and why**

- **Nothing of this has run on Windows or on a real graphics card.** Frame rates, the first drawing of a place,
  what Windows does when a file is held open during a rename, and the three `.bat` files are all still
  unmeasured. "Next up" 6 says what to run first.
- **Findings of the three reviews that no task took up** (none was promised by the plan): phase 1 finding 3
  beyond decision 12 above, and its six minors; phase 2 M3, first sentence (no test covers the `boss_dead`
  hook, `quit`, or the stall wiring); bug hunt 6, 7 (a power cut can take the save and its copy together: the
  engine flushes nothing), 9, 10 and 11. They are in `docs/reviews_2026-12-06/` as written.
- **Video memory still depends on the places before.** The game's caches outlive a place
  (`Assets._tex_cache` is never emptied; the GearRig, Fx and FxParts statics), so a full run reads the long
  session (the Mines 1223 MB) and a place alone does not (1104 MB). Not a fault: a note for whoever reads a
  single place's number.
- **The first drawing of a place is recorded nowhere** since the play log stopped counting the two frames
  after a place is built as stalls. A freeze right after a loading screen leaves no line.
- **`tools/ci/perf_shots.sh repeat` with its defaults** (all seven places, about 65 minutes by the sum of its
  parts) has not been run as one command: the machine restarted five times that night. It ran end to end on
  two places, and all seven places ran with and without stills as two runs of their own.
- **The Drive folder and the models branch.** The Drive folder is refreshed right after the last commit of
  this entry (its `START_HERE.md` names the commit it holds). Its zip of changed files leaves out the 16
  changed pictures under `docs/screenshots/` (4.5 MB): with them it is larger than one upload to that folder
  can be. They are on GitHub. The branch `models` is as it was: no model changed.

**What the next AI must know**

1. **A `SceneTreeTimer` made after a long frame is spent in that same frame.** The tree serves its timers
   with the frame's step, and a frame's step is how long the frame before took. `Sfx.hush()` kept its 0.2 s by
   such a timer, so a quit right after a hitch gave the mixer 4 ms and the music was left behind at exit.
   It now waits on the real clock and for two frames. Do not time anything that must last by a timer made
   after heavy work.
2. **The engine's occlusion culling works on the count of frames drawn.** It shifts its test by one of nine
   offsets (`Engine.get_frames_drawn() % 9`) and goes on drawing for nine frames whatever passed once. So the
   same scene, frame for frame, is drawn with or without a room behind walls depending on how many frames the
   program has drawn. That, and nothing in the game, is why the probe read the Mines differently after other
   places (the log of 2 December says "and so does a place probed alone": that was wrong). The size of the
   occlusion buffer comes from the machine's thread count, so triangle counts taken here are those of a
   two-thread machine: with the buffer of eight threads, set by hand, the Mines' view read a million fewer.
3. **Run the scene `playlog` only through `tools/ci/playlog_test.sh`.** Alone, its test `unwritten` says
   FAILED by design (it needs the runner's file size limit).
4. **Two older sentences of this file are no longer the state of things**: decision 7 of 2 December (the exit
   suite's mutants "break the silence itself, not the ways out": two of them now break ways out), and "no
   test proves the sounds were silenced" (every self-played run prints `EXIT TEST hushed`).
5. **Before the first run of this line's game on the owner's PC, copy the folder
   `%APPDATA%\Godot\app_userdata\ASHROOT`.** The PC line's game keeps its save there under the same name, and
   this line's game reads and rewrites it.
6. **The scene `perf` never ends when a script fails to compile** (its time limit is lifted before the probe
   starts). On the PC the window then stays open; closing it by hand makes `perf_test.bat` say the run was
   cut short.
7. **A software-rendered run that is killed leaves its display server behind, and that goes on holding the
   lock that keeps two Godots apart** in this workspace (`pkill -f 'Xvfb .*1280x720x24'`).
8. **A scanner or a backup program on the PC may hold the save for a moment at a quit.** The play log then
   shows `save_trouble` with the step, and the next launch says "stranded" and reads the newest save. If that
   shows in the owner's first log, it is this, not a lost save.

### 6 December 2026 · Claude, cloud session · `main`, and the open branch `claude/review-fixes`

The owner named the repository and asked: "rewrite it with all this new work you did and continue work with as
many agents as you need. Fix the default knight should be one one the good ones not that junk". Three things
followed. The project went to GitHub. The Knight's body became one of the owner's own knights (branch
`claude/default-knight`, merged into `main`). Three second readers reviewed the cloud line's three branches, and
their findings are being fixed on `claude/review-fixes`, which was still open when this was written: "In
progress" says how far it is.

**Commits** on `main`, on top of `85abfa0`: "Move ASHROOT into the GDCD repository" (`cd7b50f`, the merge that
joins the two histories), "The Knight's body is the owner's Claude Knight" (`79da4ea`), "The Knight: a mutants
list, the documents, the pictures, and how to fetch the models" (`9c37e8f`), "Add the three reviews of
6 December and the plan that answers them" (`5390964`), and the commit that holds this entry.

**The repository**

- `github.com/iteatsthesalt/GDCD` held one commit, made on GitHub's site, and two older branches. The project's
  history was joined to that commit by a merge. Nothing there was rewritten.
- `main` is the cloud line's newest code. `claude/phase-1-fit-graphics-card`, `claude/phase-2-play-log`,
  `claude/bug-hunt` and `claude/default-knight` are on GitHub too; `main` contains each of them.
- The models are on the branch `models`. Once they were up, git's own checksum of every file on GitHub was
  compared with the file in the workspace.
- Before anything left the workspace it was scanned for keys, signed links and e-mail addresses: every commit
  (its files and its author line) and the readable part of every model. Nothing was found.
- Tags are refused by the session's proxy (HTTP 403). That was not worked around.

**The Knight**

- What the owner called junk: the Knight as he woke was the body `knight_body`, a man in arming clothes made by
  an image-to-image edit, with four separate plate pieces drawn on him and `item_knight_sword` in his hand.
- His body is now the owner's Claude Knight: the model `user_claude_hero`, built by `tools/build_hero.py` from
  the owner's model and its textures exactly as they were made (40,318 triangles; the colour map 8192 pixels
  square, the other two 4096), on the rig Meshy's site made for that model (76 joints), with the player's 13
  clips carried over from the old body. He is shown 1.85 m tall. He carries the owner's sword and lettered
  shield, the two halves of the owner's one model of both.
- He is in plate already, so none of his set's pieces is drawn on him. The rules of his armour, the HUD, the
  forge and its stand are as they were.
- `knight_body` and `item_knight_sword` left the game; nothing else used them. They are in the history of the
  branch `models` and in the baseline's archives.
- Documents and pictures: `README.md`, `docs/ARMOUR.md`, `docs/ASSETS.md`, `docs/MESHY_NOTES.md` and
  `CREDITS.md` say what is true now. In `docs/screenshots/`, 02 and 15 were made again, 29 and 30 are new, and 17
  (his cuirass breaking off) is gone. Later the same day the twelve other pictures that showed his old body
  were photographed again from the same scenes and seed (03, 04, 06, 07, 09, 10, 12, 19, 21, 25, 28, and 05,
  which is now `05_the_fall_a_fight.jpg`: the old pick has a wall across it in the new run).

**The three reviews**

Three second readers, none of whom wrote the code, each read one branch (`c2e7a45..0c336e4`,
`0c336e4..f8030b6`, `f8030b6..85abfa0`). Their reports are in `docs/reviews_2026-12-06/`, word for word: no
critical finding, 16 important ones and 17 minor ones. The important ones, in short:

- Saves: a save that could not be read can still be written over when setting it aside fails; the newest save
  can be left stranded in its `.tmp` file; a write that fails says nothing.
- The load gate: it passes while models are missing and stand-ins are drawn for them; the frame rate is judged
  on the wrong frames; the triangle cap is tighter than the probe's own scatter; the shadow suite and the
  texture check can say ok having checked nothing.
- The play log and its report: the game's own long frames count as stalls; the report puts flags in the wrong
  place, hides how a session ended, and counts a lab, the title and the frame a place is built in as play; the
  flag's picture from the pause menu is blurred.
- Leaving the game was never tested from the pause menu, and no test proves the sounds were silenced.
- The two `.bat` files take a folder named like the Godot binary for Godot, and never check what happened.

`docs/plans_2026-12-06/review_fixes.md` answers them in seven tasks. None of that is on `main` yet.

**Tested** on the tree of this commit, 6 December, 15:19 to 16:31

- The whole battery: armour 36 of 36, town 15 of 15, the effects scenes ok (`fxcensus` played all 202
  effects), 8 self-played runs with 0 script errors, 0 bad camera views and 0 models read in the middle of
  play, static audits 0 findings, 27 of 27 claims true, source identical afterwards.
- The battery's mutants: 30 of 35 at first. The five that survived break what is drawn on a body and what
  flies off it, and the battery had always run them as the Knight, who has nothing drawn on him now. Four of
  them now run as the Nightfox and the cut runs against the Armourer's samurai pieces: 35 of 35.
- `KNIGHT TEST all: 7 run, 0 failed -> ok`; its mutants 9 of 9. Four of the seven failed on the game as it
  was (`body`, `hero`, `plate`, `arms`).
- The suites in `tools/ci/`: `SAVE TEST all: 10 run, 0 failed -> ok` with the game started twice in a row,
  `LOAD TEST all: 15 run, 0 failed -> ok`, `PLAY TEST all: 9 run, 0 failed -> ok`, `EXIT TEST all: 7 run -> ok`,
  `SHADOW TEST all: 9 run, 0 failed -> ok`, `REPORT TEST all: 7 run, 0 failed -> ok`, `DOCS TEST numbers:
  8 claims checked, 0 stale -> ok`. Their mutants were not run again, except the Knight's.
- The load probe at High, twice: `PERF TEST all: 7 places, 0 over budget -> ok` both times.

  | Place (the probe's name) | As the Knight | As the Unwritten | As the Knight on 2 December (his old body) |
  |---|---|---|---|
  | `town` (fully grown) | 9.83 million triangles, 1,327 MB | 17.36 million, 1,283 MB | 17.98 million, 1,300 MB |
  | `fall` | 6.70 million, 1,141 MB | 11.49 million, 1,133 MB | 11.94 million, 1,150 MB |
  | `mines` | 11.46 million, 1,246 MB | 16.25 million, 1,237 MB | 18.25 million, 1,254 MB |
  | `ossuary` | 8.69 million, 1,378 MB | 12.27 million, 1,389 MB | 13.45 million, 1,406 MB |
  | `nave` | 10.28 million, 1,525 MB | 14.64 million, 1,535 MB | 15.29 million, 1,551 MB |
  | `rootdeep` | 5.81 million, 1,572 MB | 10.60 million, 1,582 MB | 11.06 million, 1,599 MB |
  | `throne` | 7.41 million, 1,377 MB | 12.21 million, 1,387 MB | 12.66 million, 1,404 MB |

  The caps are 19 million triangles and 2,048 MB. Video memory is no higher than with his old body, for all
  of his 8192-pixel colour map. See "must know" for why the probe was run as the Unwritten too.
- The import, `tex_modes.py apply`, and the import again: `TEX TEST modes: 363 model textures, 0 not in a GPU
  format -> ok`, `TEX TEST quality: 245 colour maps, 0 under 34 dB -> ok`.
- `tools/get_models.sh` against small stand-in repositories: it fetches every model of the branch and leaves
  the checkout's own files alone, in a clone of one branch and in a clone of all of them; with no such branch
  it fails. Changing a model from a clone of the branch's newest state alone, and pushing it, worked there too.
- The Knight's change was reviewed by its author only.

**Decisions made** (each with what it costs if wrong)

1. The Knight is the Claude Knight and not the owner's other knight. The Mossbound Knight has no head, and the
   Knight is "Aldric, Human". Cost: the same work once more (`tools/build_hero.py` with the other rig and model,
   two rows of the fit table).
2. None of his set's four pieces is drawn on him: over his own plate they would hide the model the owner asked
   for. Cost: a forged form or a broken piece is not seen on his body. It is the owner's to choose how to show
   it ("Decisions waiting for the owner" 8). Four ways, from the wildest to the plainest:
   trophies (each forged piece hangs something of its own on him, a plume, a tabard, a crest, and a broken one
   knocks it off); a map of his own plate (each piece's part of his model changes with its form and goes dark
   when it breaks); one look for the whole plate (it takes the colour of the set's lowest form: Ashen as made,
   Cinder with embers in the seams, Dawn pale gold); or leave it, numbers, HUD and stand only, as now.
3. `main` carries all of the cloud line's work, by the owner's word that the repository should hold it. Cost:
   if the owner dislikes the cheaper shadows, `git revert cafd4d9`.
4. No forced push: the repository's first commit and the project's history are joined by a merge. Cost: one
   extra commit in the history.
5. The models have a branch of their own (`models`) and are not on `main`. `main` stays small (a clone of it
   alone downloads 80 MB) and its history stays readable; putting 1.5 GB of models into it could not be undone
   without rewriting it. Cost: a clone needs one more step, and the two branches can drift apart: nothing checks
   yet that every model `data/assets.json` names is on `models` (the game draws a stand-in for a missing model;
   task 5 of the plan of 6 December makes the load gate fail on that).
6. Each commit an implementing agent makes carries the name of the model that wrote it in its
   `Co-Authored-By` line. Cost: none.

**Not done, and why**

- The other suites' mutants were not run again after the Knight's change, and one of them shows it: since his
  commit `tools/ci/load_test.sh mutants` kills 21 of 22 on `main`. The one left (the armour line of
  `Level.later_ids`, named for the test `floor_quiet`) is still noticed by the `_named` tests, but the
  mended-armour check it names mends a piece that is no longer drawn on the Knight. Found by the agent on task 2
  of the plan of 6 December and being put right on `claude/review-fixes`.
- A real clone from GitHub with the full set of models was not made: the workspace has 1.6 GB free and the
  set is 1.5 GB. `tools/get_models.bat` has never run on Windows.
- The tag `v1.1.0-baseline` is not on GitHub.
- The review fixes are not finished ("In progress").
- Everything that needs the owner's PC or more disk is where it was.

**What the next AI must know**

- `workspace_scripts/` is a copy of 29 November. Its `armour_fit.py`, `package_assets.py` and
  `gear_portraits.sh` are from before the Knight's new body: running that `armour_fit.py` would draw the four
  pieces on him again. The ones in `tools/` are current.
- `data/armour_fit.json` has three tables now: `beings` (what is drawn on a being; for the Knight his sword and
  shield only), `stands` (what the forge's stand shows when that differs; the Knight's set) and `wearers` (the
  owner's characters as foes). `GearRig.stand_rows` reads the second and falls back to the first.
- The armour tests know a being in plate of its own (`GearRules._own_plate`: no set piece in its `beings` rows).
  For such a being they check the rules, the HUD and the forge, and that nothing is drawn or thrown. Rules of
  what is drawn must therefore be proved on another being: a mutant for them runs with `--at-being=nightfox`.
- The Knight is the lightest being now: as drawn he is 79 thousand triangles (his model, the sword and the
  shield); the Nightfox is 840 thousand and the Unwritten 848 thousand (the body and six pieces), and every
  shadow draws the hero again. When this entry was written the load probe began its life as the Knight, so
  the scripts read the lightest case. Since task 5 of the review fixes it measures as the Unwritten
  (`PerfProbe.BEING`) unless `--at-being=` names another ("Next up" 13).
- In `data/assets.json` a character's `height` is the height its model was rigged at (1.7 for
  `user_claude_hero`). How tall a being is shown is `height` in `G.BEINGS` (1.85 for the Knight), which
  `Hero.setup` passes on.
- A model is changed on both branches: its file on `models`, its entry in `data/assets.json` and its
  `.glb.import` on `main`. The README of `models` says how to change one from a small clone.
- A plain `git clone` downloads the branch `models` as well (1.5 GB); `git clone --single-branch` does not.
  Either way the models are only in `assets/` after `tools/get_models.sh`. A clone that runs takes about 7 GB:
  the models, git's copy of them, and about 4 GB that Godot's import writes.
- The cloud session pushes through a second clone that only carries objects to GitHub; the scripts for that
  and for the models' branch are the workspace's (`/home/claude/audit/g02_push.sh`, `g03_models_push.sh`), not
  the project's. From an ordinary clone, ordinary git does all of it.

### 2 December 2026 · Claude, cloud session · branch `claude/bug-hunt`

The owner asked: "Test for bugs fix, polish, improve everything". This is not a task of the plan. Built on top of
`claude/phase-2-play-log`. Stopped with everything committed and the tree clean.

**Commits**, on top of `f8030b6`: "Bug hunt: saves, loading hitches, a clean exit, stale documents" (`636706c`),
then "Show the project's own version on the title screen".

**What was looked at**

- A sweep of 33 self-played runs without a window: each of the three beings on each of the six floors in god
  mode, six mortal runs from other seeds, and nine runs in the modes (Chaos, the Dive, heat, the bank, a fall,
  closing, a quick run). All 33 ended by themselves with 0 script errors and no other engine error or warning
  in play; the camera checks found 0 bad views.
- Every ERROR and WARNING line of the battery's logs, and one verbose run for what is left behind at exit.
- The saved world: missing, damaged, half written, and the game started twice in a row.
- Loading: how long each place takes to appear, which models are read from disk, and when.
- Nodes and objects alive over long runs, for leaks.
- The 425 pieces of prose the game can show, proof-read.
- The numbers in the documents against the project.
- Stills in windows of other shapes: the title, the screen of the three beings and the settings in 4:3, the
  first two in 21:9, and the HUD over the town in 4:3. Nothing was cut off or out of place.

**Found and fixed**

| What | What was wrong | What it does now | Its test |
|---|---|---|---|
| The saved world | A save that could not be read was replaced by a new world at the next write, without a word. The file was rewritten in place, so a crash in the middle of a write tore it. Closing the window wrote nothing. No test ever read a save back | Written to a new file and then put in place; the save from before is kept as `.bak`. A damaged save is set aside with "broken" in its name, the one before it is used, and the title screen says so. Written on closing too. "Burn the save" removes the kept copy as well | `tools/ci/save_test.sh` |
| Loading | The game stood still for a moment in the middle of play each time a model was needed for the first time on a floor: the ember token and the flask on every floor, a spike effect's model, a called ghost. 46 such reads in 15 floors of self-play (the token and the flask 15 times each, a spike model 10 times, a ghost 6 times). The sweep's three stalls in play (0.4 to 1.1 s, each in the first ten seconds on a floor, on a cold disk) fit this | A place reads what it can still need before it is shown (`Level.later_ids`, `Main.read_later`). The play log names every model read in play (`model_read`), and every self-played run ends with a count of them. Each place's line says how long it took to appear and how much of that was reading | `tools/ci/load_test.sh` |
| Leaving the game | In about 6 runs of 10 the log ended with "ObjectDB instances were leaked" and "resources still in use": sounds still being played. Harmless, but it reads like a fault and would hide a real leak | Every way out (Quit in the menu, the window's close button, the end of a self-test) silences every sound first (`Sfx.hush`) | `tools/ci/exit_test.sh` |
| Documents | README said 26 characters and 198 effects, MESHY_NOTES ten models | 38, 202 and 24, as in the project | `tools/ci/docs_check.py` |
| The title screen | It showed version 1.0.0 (a number of its own in `G.gd`); the project is 1.1.0 | It shows the project's own version, the one the play log writes at launch | `tools/ci/playlog_test.sh` (PLAY TEST version) |
| The play-log report | After a return to the town alive it went on counting the time as the floor's; it did not know the Dive; a death was taken to end the visit even when the second hero fought on | Counts by the lines `town_enter`, `dive_enter` and `life_begin`; new sections for loading times (a place over ten seconds is marked), for models read in play and for a save that could not be read | `tools/ci/report_test.py` |

**Looked for and not found**

- A leak in play: the nodes alive fall over a stay on a floor (the Mines: 1,878 on arriving, 1,454 on leaving),
  and over six lives the town began at 560 to 580 nodes and The Fall at 1,048 to 1,074 every time. No orphan
  node at any point.
- A misspelling in the game's prose.
- A script error, in any of the runs above.

**Tested** on the committed tree, in one pass on 2 December (14:44 to 15:39)

- `LOAD TEST all: 15 run, 0 failed -> ok`, then 8 self-played runs (each floor, the Dive, two heroes), each
  ending with 0 models read in the middle of play. Its mutants: 22 of 22 killed. Before the fix, against
  empty stubs, 13 of 14 tests failed.
- `SAVE TEST all: 10 run, 0 failed -> ok`, and the game started twice in a row: the second start read the
  first one's save and continued its life. Its mutants: 12 of 12.
- `EXIT TEST all: 7 run -> ok`; its mutants 8 of 8. Before the fix every way out ended with the leak lines.
- `PLAY TEST all: 8 run, 0 failed -> ok`; its mutants 10 of 10. `SHADOW TEST all: 9 run, 0 failed -> ok` (its
  mutants were not run again: no shadow code was touched).
- `REPORT TEST all: 7 run, 0 failed -> ok`. `DOCS TEST numbers: 8 claims checked, 0 stale -> ok`. `TEX TEST
  modes: 369 model textures, 0 not in a GPU format -> ok`.
- The whole battery: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors and 0 models read in play, static audits 0 findings, 27 of 27 claims true, 35 of 35 mutants killed,
  source identical afterwards.
- The load probe at High: `PERF TEST all: 7 places, 0 over budget -> ok`. Video memory 1,150 to 1,599 MB (it
  was 1,061 to 1,495: what a place now reads ahead costs about 100 MB; the cap is 2,048). Triangles as on
  29 November in five places. The Fall and the Mines read 11.94 and 18.25 million in this run, which saved no
  stills, and 11.45 and 17.78 million, the numbers of 29 November, in a run that did: see "must know".
- After the second commit (one line in `G.gd` and its test): `PLAY TEST all: 9 run, 0 failed -> ok`, its
  mutants 11 of 11; then the load suite with its 8 self-played runs, and the save, shadow and exit suites
  again, all ok. The battery and the load probe were not run again for that line.
- Reviewed by its author only. No second reviewer has read this branch.

**Decisions made** (each with what it costs if wrong)

1. Loading was fixed in the spirit of the plan's task 5, not to its letter. The plan reads every model a biome
   can spawn before the floor is built (11, 15 and 20 kinds of foe in the three biomes; a floor is built with
   only some of them). That would add 23
   to 174 MB of model files a floor against the 2,048 MB video memory cap, and what a floor is built with is
   read while it is built anyway. Instead the place, once built, reads what it can still need, from the tables
   the fights themselves use (`Enemy.brings`, `Enemy.model_ids`, `Breakable.looses`, `Pickup.MODELS`, the props
   named `fx_`). Cost: a new way of bringing a model into play that is not in those tables hitches again; it
   shows as a `model_read` line and fails `LOAD TEST play` in any self-played run that meets it.
2. Reading in the background (so the loading screen keeps moving) was not built. The plan makes it depend on a
   place taking over ten seconds on the owner's PC, which nobody has measured; the play log and its report
   now say it. Cost: on a slow disk a loading screen stands still for some seconds, as it always has.
3. The plan's "stalls" line in the load probe was not built: the probe stands still in each place, and under a
   software renderer every frame is over 250 ms. The count at the end of every self-played run does its work.
   Cost: `perf_test.bat` prints no verdict on stalls; the play log has them.
4. One commit for the whole hunt. `Main.gd`, `AutoBot.gd`, `PlayLog.gd`, `PlayLogRules.gd` and `README.md` each
   carry lines of several fixes, and only the final tree was tested. Cost: one fix cannot be undone alone
   without picking lines by hand.
5. The window's close button no longer ends the game at once: the game leaves by `Main.quit_game` (it saves,
   silences the sounds, waits 0.2 s, quits). Cost: if `quit_game` ever failed, the window would not close.
6. `Sfx.hush` is for good: after it nothing sounds again. It is only for the way out. Cost: none while nobody
   uses it for anything else.
7. The mutants of the exit test break the silence itself, not the ways out. Without the silence the engine
   reports something only in about 6 runs of 10, so a mutant there would pass or fail by chance. Cost: a way
   out that forgets the silence is caught about 6 times in 10 by one run of the test.
8. In the Dive the play log still says floor -1, as in the town; the report tells them apart by the
   `dive_enter` line. Cost: anyone reading the raw log must know it.
9. The saves' and the loading's self-tests are their own scenes (`saverules`, `loadrules`), not part of the old
   battery. Cost: the battery in `workspace_scripts/` does not run them; the scripts in `tools/ci/` do.

**Not done, and why**

- Most screens in windows of other shapes: only the title's menus and the HUD over the town were looked at.
  See "Next up" 9.
- Self-play that repeats exactly from a seed: frames are not of fixed length without a window, so two runs
  from one seed differ. Not needed for anything found.
- A typo checker could not be installed in the workspace (the install was refused), so the prose was read
  by its author's eye only.
- Everything that needs the owner's PC or more disk is where it was (see "Next up").

**What the next AI must know**

- A new foe that calls, splits or changes into another kind is covered if it does so through `Enemy.TYPES`
  (`summon` in an attack, `phase_summon`, `split`). Anything else that puts a model into play after a place is
  built has to be added to `Level.later_ids`, and `tools/ci/load_test.sh` will say so if it is forgotten and
  a run meets it.
- Chaos chosen at the Ordeal Board wakes the second hero in the town at once, and its five models are read at
  that moment: a pause at a menu. The play log writes it as `companion_wake`, not as a hitch.
- The self-play bot puts two foes of its own on a floor for its tests (a skeleton, a crab). They go through
  `AutoBot._own_foe` so that their models do not count as the game's hitches.
- The bot's status line now ends with `nodes=`, `objects=` and `orphans=`.
- What the engine reports at exit is partly chance. Twelve of the sweep's 33 runs ended clean before the fix.
- A `SceneTreeTimer` counts whole frames: one asked for 0.2 s fired after 0.19 s.
- `floor`, `hub_tier` and `level` come back from a save as decimal numbers; the game casts them where it reads.
- In the town the forge shows the hero's whole armour on a stand, so the town has read those models already;
  `read_later` there changes nothing today and is kept so that every place is entered the same way.
- The load probe reads The Fall and the Mines differently with and without stills: 11.45 and 17.78 million
  triangles when it saves stills, 11.94 and 18.25 million when it does not. The same code gave each pair
  twice, exactly; the other five places read the same either way, and so does a place probed alone. It is the
  probe, not the game: most likely because a place's seed is set before the fade-out, while the place before
  it is still running, and saving a still moves that by a frame (not checked further). Both pairs are under
  the cap of 19 million. See "Next up" 10.
- At 1920x1080 the Mines read 17.97 million triangles and 1,222 MB (17.78 and 1,120 at 1280x720): the picture
  size hardly moves the count. A 4K picture was not tried.

### 29 November 2026, evening · Claude, cloud session · branch `claude/phase-2-play-log`

Phase 2 of the plan, the part that needs no PC: implementation plan task 4, "Steps in the workspace". Built on
top of the phase 1 branch. Stopped with everything committed and the tree clean.

**Commit**: "Add the play log and the F9 flag key", on top of `0c336e4`.

**What it did to the game**

- The game writes down what happens while it is played, one JSON line an event: `launch`, `life_begin`,
  `floor_enter`, `hit_taken`, `death`, `boss_dead`, `stall` (a frame over 250 ms), `flag`, `quit`. The file is
  `ashroot_playlog.jsonl` in Godot's user folder. A self-test writes to its own file and never touches it.
- **F9**, or "Flag this moment (F9)" in the pause menu, saves a picture of the screen and marks the spot. From
  the menu, the menu closes first, so the picture shows the game.
- `tools/playlog_report.py <file>` prints deaths by floor, damage by source, minutes on each floor, stalls and
  flags. `play.bat` copies the log and the pictures into `playlogs\` when the game closes. `perf_test.bat` runs
  the load probe in a window and writes `perf_report.txt`.
- New files: `src/autoload/PlayLog.gd` (autoload), `src/core/PlayLogRules.gd` (scene `playlog`),
  `tools/ci/playlog_test.sh`, `tools/playlog_report.py`, `play.bat`, `perf_test.bat`, `.gitattributes`.
  Hooks, one line each: `Save.begin_life`, `Main._spawn_hero`, `Main.enter_floor`, `Main.on_hero_death`,
  `Dungeon.on_enemy_death`. The key is in `G.gd`, the button in `Screens.pause`.

**Tested** on the committed tree

- `PLAY TEST all: 7 run, 0 failed -> ok` without a window, and again under a software renderer, where the
  flag's picture is 1280x720. Before `PlayLog` existed the scene failed with "Identifier PlayLog not declared".
- Its mutants: 10 of 10 killed (each hook taken away in turn, the key, the button, the stall watch).
- The report on the test log: 1 death on floor 0 to the Goblin Scout, 136 damage in 2 hits, 3 flags.
- The whole battery again: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors, static audits 0 findings, 35 of 35 mutants killed, source identical afterwards. The shadow tests and
  the texture check still pass.
- Reviewed by its author only.

**Decisions made** (each with what it costs if wrong)

1. Task 4 was begun with the gates of tasks 1 and 3 still open: what is open there needs disk or the owner.
   Cost: as before, nothing yet proves a wiped workspace can be rebuilt.
2. `life_begin` is written in `Save.begin_life`, not in `Main.begin_life` as the plan said: every life passes
   through it, also the companion's and a self-test's. Cost: none known.
3. A `launch` line (version, date and time) was added. Without it two sessions cannot be told apart when the
   first ends without `quit`. Cost: none.
4. A hit is written as the health actually lost. The game's signal also fires for blows that did nothing and
   reports a killing blow at full strength; neither is damage taken. Cost: none known.
5. A flag's picture is named by date and time, not by seconds since launch as the plan said: a second session
   would have overwritten the first one's pictures. Cost: none.
6. F9 is caught in `PlayLog`, not in `Main`: it works in menus and on the title screen too, and `Main` carries
   one line less to merge. Cost: none known.
7. One `PLAY TEST` line a behaviour instead of the plan's single line, and the scene also runs without a
   window (all but the picture). Cost: none.
8. The .bat files take the game's output through Godot's `--log-file` (checked on Linux) and wait with
   `start /wait`. `play.bat` puts an empty `.gdignore` into `playlogs\` so Godot does not import the pictures.
   Cost: they have never run on Windows; a mistake there shows only on the owner's PC.

**Not done, and why**

- The steps on the owner's PC (see "Next up" 6): they need the owner.
- A new archive: about 6 GB of disk needed, 1.9 GB free.

**What the next AI must know**

- The log grows by about 100 KB an hour of play and is never trimmed.
- Under a software renderer every frame is a stall, so a rendered test log is full of `stall` lines. In a
  headless test the one real stall is the floor loading: about 1 second in one frame.
- A hero takes no damage while it falls into a floor (`Hero.St.CINEMATIC`). A test that hits the hero must
  wait for the landing first.
- An object freed in GDScript compares equal to `null`. Ask "was it found" before a call that may free it.

### 29 November 2026 · Claude, cloud session · branch `claude/phase-1-fit-graphics-card`

Phase 1 of the plan, "fit the graphics card", on the cloud line: implementation plan tasks 2 and 3, and the
git part of task 1. Stopped with everything committed and the tree clean.

**Commits** (on top of `c2e7a45`, the tag `v1.1.0-baseline`)

| Commit | What |
|---|---|
| `3417a37` | The plans of 29 November as text, and the workspace's 284 helper scripts as a record |
| `88f9e22` | The load probe: `src/core/PerfProbe.gd`, scene `perf`, `tools/ci/perf_shots.sh` |
| `0899e30` | Model textures in GPU formats: import defaults in `project.godot`, `tools/tex_modes.py`, `tools/ci/tex_quality.gd`, `data/tex_high_quality.json` |
| `cafd4d9` | Cheaper shadows through `Level.shadow_plan`; `src/core/ShadowRules.gd`, scene `shadowrules`, `tools/ci/shadow_rules.sh`; README and DESIGN |
| the next one | This file |

**What it did to the game.** No model, no source picture and no rule of play changed.

- Textures: all 369 model textures were stored lossless and went to the card uncompressed. They are in GPU
  formats now; the 90 colour maps that lost most in the plain format use the better one. Video memory: the
  small town of a new world took 3,653 MB before; the fully grown town takes 1,300 MB now.
- Shadows at High: the sun's in 2 passes out to 30 m (was 4 passes, 60 m); the lantern's and the lamps' on two
  half-spheres (was six sides). Medium: the sun's only. Low: none, as before.

**Measured** at High, 1280x720, software Vulkan. Triangles a frame, same views, only the shadows changed:

| Place | Before | After | Change |
|---|---|---|---|
| Lastlight, fully grown | 33,200,510 | 18,652,758 | -43.8% |
| Lastlight, new world | 27,309,133 | 14,287,284 | -47.7% |
| The Fall | 20,229,763 | 11,693,848 | -42.2% |
| Mines | 29,888,071 | 17,732,023 | -40.7% |
| Crimson Ossuary | 23,122,098 | 10,210,250 | -55.8% |
| Nave | 25,737,974 | 13,726,801 | -46.7% |
| Rootdeep | 26,723,768 | 10,796,446 | -59.6% |
| Root Throne | 19,528,577 | 13,075,181 | -33.0% |

Stills of those views before and after differ by 42.5 to 49.9 dB (PSNR). Looked at side by side: the town from
the gate, the Armourer's forge, the Rootdeep. No shadow ends early.

The gate run on the final code (each place from its own seed, so not the same foes as in the table above):
town 17,983,901 · fall 11,446,792 · mines 17,781,682 · ossuary 13,454,801 · nave 15,285,094 · rootdeep
11,055,478 · throne 12,659,671 triangles; video memory 1,061 to 1,495 MB. Budget: 19 million triangles and
2,048 MB. `PERF TEST all: 7 places, 0 over budget -> ok`.

**Tested** on the committed tree

- The whole battery: armour 36 of 36, town 15 of 15, the effects scenes ok, 8 self-play runs with 0 script
  errors, static audits 0 findings, 27 of 27 claims true, 35 of 35 mutants killed, source identical afterwards.
- `SHADOW TEST all: 9 run, 0 failed -> ok`; its mutants 10 of 10 killed.
- `TEX TEST modes: 369 model textures, 0 not in a GPU format -> ok`. `TEX TEST quality: 249 colour maps, 0 under
  34 dB -> ok` (it said 90 under 34 dB before the better format; lowest then 29.8 dB, now 34.0).
- The probe without a renderer says `PERF TEST all: no renderer -> FAILED`, as it should.
- Reviewed by its author only. No second reviewer has read this branch.

**Decisions made** (each with what it costs if wrong)

1. Tasks 2 and 3 were done before task 1 was finished. The owner said to continue on the game, and task 1's
   restore drill needs disk that is not free. Cost: until that drill runs, nothing proves a wiped workspace can
   be rebuilt.
2. The models are held back from git by `.git/info/exclude`, not by `.gitignore`, because the repository is
   meant to hold every project file once there is room. Cost: a clone has no models until they are committed or
   the archive parts are unzipped over it.
3. The battery was run from the workspace's scripts, not from a portable `tools/ci/battery.sh`. Cost: another
   AI cannot run the whole battery yet, only the tests in the table above.
4. The other workspace scripts went to `workspace_scripts/`, not `tools/attic/` as the plan said. Cost: a rename.
5. A fresh copy gets its GPU formats from import defaults in `project.godot`, not from packed `.import` files as
   the plan said. Tried on one model in a sandbox, not yet on a whole fresh copy. Cost: a copy that skips
   README step 3 has normal maps stored as colour and none of the 90 better-format textures; `tex_modes.py
   check` says FAILED on such a copy.
6. The 34 dB floor for colour maps is the plan's number. 90 textures fell under it and take twice the size
   now: the import cache grew from 2,632 to 2,952 MB and a place takes 5 to 10% more video memory. Cost: if the
   plain format would have been good enough, that memory is spent for nothing.
7. The probe measures the town fully grown (hub tier 3), not the small town of a new world. Cost: none known;
   it is the heavier state of the same place.
8. Every place in the probe starts from its own seed. Without that the foes of a floor moved by whatever was
   measured before, and the Ossuary read 10.2 and then 13.9 million triangles. Cost: none known.
9. Added `--at-only=<places>` to the probe. Such a run ends `PERF TEST part`, which is not the gate. Cost: a
   part run taken for the gate.
10. Added the shadow self-tests, which the plan did not name: the probe only has a ceiling, so a shadow that
    stopped being cast would pass it. Cost: one more test to keep.
11. The plan's step "first write `shadow_plan` with the old values and expect the same numbers" was skipped. The
    old values were put back for one run in the grown town instead (33.2 million), and the mutants cover the
    four places that read the plan. Cost: none found.
12. The triangle cap is 19 million: the heaviest reading of any place, 18,652,758 in the grown town, rounded
    up. The plan's first guess was 18 million. Nothing was cut further to get under it. Cost: if the owner's
    card needs less, phase 2 shows it, and the choices (Medium as the default, fewer shadow casters, coarser
    level of detail) go to the owner with pictures.
13. The sun's reach is 30 m in the town too. The plan allowed 60 m there if shadows ended visibly early; in the
    stills they do not. Cost: a view not photographed might show it.
14. The branch is not merged into `main`. Cost: the next AI has to check out the branch.

**Not done, and why**

- Phase 1 on a fresh copy made from a new archive, and the new archive itself: about 6 GB of disk needed,
  1.9 GB free.
- The close-up pictures of each being before and after: the lossless state no longer exists in the workspace.
  The owner got the town before and after instead.
- The 122 models are not in git: 1.4 GB, same disk.
- GitHub: this session cannot create a repository.

**What the next AI must know**

- On a fresh copy: import, then `python3 tools/tex_modes.py apply`, then import again. The second import
  stores 90 textures in the better format and took 20 minutes on two cores.
- In a run of all seven places, a place's video memory includes textures of the places before it. Alone, the
  Mines read 1,031 MB; in the full run, 1,150 MB.
- The grown town read 18.65 million triangles in one run and 17.98 million in another: what moves at random
  there differs. The cap has room for both.
- The workspace's test copy at `/home/claude/accept` is patched and stale. Do not test in it.
