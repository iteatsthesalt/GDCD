# What the lists left, the tools' side: implementation plan (8 December 2026)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the tests travel with the project and say what they claim: the load gate's tools refuse what
they cannot do and can judge three seeds, the load probe's own rules get a runner with mutants, a mutant left
in the source by a run that was killed is put back, the parts of the battery that live only in the cloud
workspace move into `tools/ci/`, and one command runs it all.

**Architecture:** Bash runners in `tools/ci/`, one per area, each printing lines that end `-> ok` or
`-> FAILED` and exiting 0 only on ok, as the runners there do today. One small file sourced by every runner
holds what they share about keeping and putting back a file they break on purpose. `tools/ci/battery.sh`
calls the runners one after another and adds nothing of its own but the summary. No game code changes.

**Tech Stack:** bash, Python 3, Godot 4.7.2 without a window for the scenes; `xvfb-run` and Mesa's lavapipe
only for the load probe.

**Spec:** `AI_HANDOFF.md`, "Next up" 5 and 14; `docs/reviews_2026-12-06/phase1.md` (finding 3, and the minors
on `tex_modes.py`, `perf_shots.sh` and `shadow_rules.sh:47`); `docs/reviews_2026-12-06/bughunt.md` (minor
10); `docs/plans_2026-11-29/3_implementation_plan.txt` (task 1, for what the battery is). A task names the
findings it answers; the finding's own text is the requirement, and this plan adds only what it leaves open.

**Not in this plan.** The margin under the triangle cap (the owner's decision 11): this plan measures three
seeds and judges each against the cap as it is. The static audits against the engine's class reference: they
need the engine's documentation, which is not in the repository. The `.bat` files, until they have run once
on Windows. The restore drill and a fresh-copy check ("Next up" 4 and 5): they need room on the disk.

## Global Constraints

- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass.
- Every new test is seen `FAILED` before the change that makes it pass, for the reason its finding names. The
  report quotes that line and the passing line after. A test that pins what the code already does (the plan
  says so where it is one) is seen `FAILED` under a mutant or with the line it pins broken by hand.
- Godot is `/home/claude/tools/godot_bin` (4.7.2). Only one Godot may run on this machine, and other tasks run
  beside yours. Start every Godot and every `tools/ci/*.sh` runner that starts one through
  `/home/claude/audit/lock_run.sh <command> [arguments]`: it waits for its turn. Never start a second one
  beside it, and never call `lock_run.sh` from inside a command that is already under it. A runner in the
  repository takes no lock itself and names no path of this machine: `GODOT` names the binary (default
  `godot`), `ASHROOT` the project (default: two folders above the runner), `CI_OUT` where logs go (default
  `<project>/.ci`).
- No file under `tools/ci/` may contain `/home/claude`.
- Never run `--import`, and add no script with a `class_name`: `.godot` in your tree is a link into another
  working tree. A new script is loaded by its path.
- Work only in the working tree and on the branch your task names. `assets` and `.godot` there are links into
  another working tree: never write to them, never `git add` them. Never touch `/home/claude/ashroot` or a
  working tree that is not yours.
- A shell hook refuses commands over 500 characters or with more than 10 statement separators (`;`, `&&`, `||`,
  `|` and `\|` inside a grep pattern all count), heredocs and inline scripts (`python3 -c`). Write scripts with
  the Write tool into `/home/claude/tmp/tools_<task number>/` and run them from there.
- Commit with `git -C <your tree> add <the files you changed, by name>` and `git commit -F <message file>`.
  Never `git add -A` or `git add .`. Never push. Every commit message ends with the two attribution lines your
  own session's instructions give you: the `Co-Authored-By:` line that names the model you are, and
  `Claude-Session: https://claude.ai/code/session_01UxT4cyN7GE5cLs6tAUUruh`
- Follow the file you are in. A new runner follows `tools/ci/save_test.sh`: a header that says what it runs,
  what it prints and what it needs; `set -u`; `HERE`, `ASHROOT`, `OUT`, `GODOT` as there.
- Where a sentence in `README.md`, `docs/DESIGN.md` or the tests table of `AI_HANDOFF.md` stops being true,
  change that sentence; a new runner gets its row in that table and its line in `README.md` where the others
  have theirs. Touch no other part of `AI_HANDOFF.md`, and neither list of deferred points: the controller
  writes those when the plan closes. `python3 tools/ci/docs_check.py`, `python3 tools/ci/report_test.py` and
  `python3 tools/ci/bat_check.py` must stay ok.
- No API key and no e-mail address in any file or output.
- Change only what the task names. A defect you find outside it goes into your report, not into the diff.

## Review Focus

- A runner killed outright (`kill -9`, a machine that restarts) at any line between copying a file aside and
  putting it back: at every such point the next start of any runner must leave the source as it was committed,
  and must never copy a broken file over the kept one.
- A runner started on a machine that is not this one: no path of this machine, no tool beyond bash, the
  coreutils, grep, sed, awk and Python 3, and a clear line when Godot is not found.
- A Godot that hangs: every run has a time limit, and a run that hit it says so on a line that ends `-> FAILED`.
- A runner that says ok having run nothing (an empty list of mutants, a scene that printed no line, a log from
  an earlier run): every verdict counts what it ran and reads only what this run wrote.
- Windows paths in `tex_modes.py` (mixed separators): cannot be run here; the comparison must be shown to
  hold with `ntpath`.

---

### Task 1: The load gate's tools refuse what they cannot do, and can judge three seeds

Answers `docs/reviews_2026-12-06/phase1.md`: finding 3 (without the margin), and the minors on
`tex_modes.py:106`, `:101` and `perf_shots.sh:33`.

**Tree and branch:** `/home/claude/tools_tree`, `claude/lists-tools-side`.

**Files:**
- Modify: `tools/ci/perf_shots.sh`, `tools/tex_modes.py`, `tools/ci/tex_modes_test.py`
- Create: `tools/ci/perf_shots_test.sh`
- Modify: `README.md`, `AI_HANDOFF.md` (the rows "Load on a graphics card" and of the texture tool in the
  tests table; a new row for `perf_shots_test.sh`)

**Interfaces:**
- Consumes: `tools/ci/perf_shots.sh` as it is (`log_of`, `compare`, the modes `compare` and `repeat`, the
  plain run); the probe's lines `PERF <place> q=...`, `PERF TEST <place>: <n> triangles (cap <c>), <m> MB (cap
  <c>), ... -> ok|FAILED`, `PERF TEST all|part`; `tools/tex_modes.py` (`apply(prune)`, `cache_files`,
  `check()`); `tools/ci/tex_modes_test.py` (its cases and its line `TEX TEST all`).
- Produces:
  - `tools/ci/perf_shots.sh [quality] [frames] [stills] [places] [seed]`: a fifth argument, the probe's seed
    (default 11). The log of a run at another seed has `_seed<N>` in its name.
    `tools/ci/perf_shots.sh logname [quality] [stills] [places] [seed]` prints the path of the log such a run
    writes, and starts nothing.
  - A quality that is not `0`, `1` or `2` starts no run: `PERF TEST all: quality '<word>' is not 0, 1 or 2 ->
    FAILED`, exit 1.
  - Every Godot the runner starts has a time limit (70 minutes for a run of all seven places); a run that
    hits it prints `PERF TEST all: the run was stopped after <n> minutes -> FAILED` and exits 1.
  - `tools/ci/perf_shots.sh heaviest <log>...`: reads the probe's logs it is given and prints, for every place
    found, the largest triangle count and the largest video memory over the logs, with the log each came from
    and the room left under the cap in percent; then `PERF TEST heaviest: <n> places in <k> logs, <m> over
    budget -> ok|FAILED`. No Godot.
  - `tools/ci/perf_shots.sh seeds [seeds, default 11,12,13] [places, default all seven]`: one run without
    stills for each seed, one after another, then `heaviest` over their logs; the last line is
    `PERF TEST seeds: <seed> ok|FAILED, ... -> ok|FAILED`, and it exits 0 only on ok.
  - `python3 tools/tex_modes.py apply`: exit status 1 and a last line ending `-> FAILED` when a model's
    texture has no `.import` file (nothing was imported yet); `--prune-cache` removes the old imported files
    when the paths in an `.import` file use `/` and the project's path uses `\`. The decision whether a file
    may be pruned is a function of its own, `may_prune(path, root, pathmod=os.path) -> bool`.
  - `tools/ci/perf_shots_test.sh`: tests of the runner that need no Godot, on logs it writes itself into a
    scratch folder: `quality_word`, `heaviest_picks`, `heaviest_over`, `seed_in_name`, `compare_equal`,
    `compare_differs`; last line `PERFSHOTS TEST all: <n> run, <k> failed -> ok|FAILED`.

- [ ] **Step 1: Write `tools/ci/perf_shots_test.sh`** with the six cases. The test gives the runner a `GODOT`
  that is not Godot (`/bin/false`) and a `CI_OUT` in its scratch folder, so that nothing it does can start a
  probe run or write into the project's logs, whatever the runner does today. `quality_word` (`perf_shots.sh
  High` prints the line above, exits 1 and writes no log); `heaviest_picks` (three made-up logs of two places:
  the line of each place names the largest count and the log it is from); `heaviest_over` (one log with a
  place over the cap: the verdict is `FAILED`, exit 1); `seed_in_name` (the log name the runner would write
  for seed 12 has `_seed12`, for seed 11 it has none: ask the runner, start no Godot); `compare_equal` and
  `compare_differs` (the mode `compare` on made-up logs: ok and exit 0; `FAILED`, the differing field named,
  exit 1).
- [ ] **Step 2: Run it.** Expected: `quality_word`, `heaviest_picks`, `heaviest_over` and `seed_in_name` say
  `FAILED`; the two `compare` cases say ok (they pin what the mode does).
- [ ] **Step 3: Change `tools/ci/perf_shots.sh`**: the quality check before anything else, the seed argument
  and the log's name, the time limit, the modes `heaviest` and `seeds`. The header says each. Run the test:
  all six ok. See each `compare` case say `FAILED` once with the line it pins broken by hand, and put it back.
- [ ] **Step 4: `tools/ci/tex_modes_test.py`: two new cases first**: `apply_unimported` (a made-up project
  whose model textures have no `.import` file: `apply` exits 1 and says so) and `prune_mixed` (the function
  that decides whether a file may be pruned, called with `ntpath` in place of `os.path`, a root with `\` and
  an imported path with `/`: it says yes). Run: both `FAILED`.
- [ ] **Step 5: Change `tools/tex_modes.py`** until both say ok and the three cases from before still do.
- [ ] **Step 6: Documents, the three Python checks, commit.** The run of three seeds itself (about 70
  minutes of the one Godot) is the controller's, after this task.

### Task 2: A runner and mutants for the load probe's own rules

Answers `AI_HANDOFF.md`, "Next up" 14 (the scene `perfrules`: six rules that no exit status covers).

**Tree and branch:** `/home/claude/review_tree`, `claude/lists-tools-side-rules`.

**Files:**
- Create: `tools/ci/perf_rules.sh`, `tools/ci/perf_rules_mutants.txt`
- Modify: `README.md`, `AI_HANDOFF.md` (a new row in the tests table)

**Interfaces:**
- Consumes: the scene `perfrules` of `src/core/AutoBot.gd` (`PerfProbe.rules`): six lines `PERF TEST being`,
  `models`, `arrival`, `fps_views`, `phase`, `hint`, then `PERF TEST rules: 6 of 6 run, 0 failed -> ok`; it
  runs without a window (`--headless -- --autotest --at-scene=perfrules --at-time=300 --at-speed=5
  --at-seed=77`), in under a minute. `tools/ci/save_test.sh` and `tools/ci/save_mutants.txt` as the model for
  a runner with a list of mutants (`file|test|sed expression`).
- Produces: `tools/ci/perf_rules.sh` (the scene once; exit 0 only when the line `PERF TEST rules` says ok, the
  log holds no `SCRIPT ERROR`, no line of the engine about something leaked or still in use at exit, and
  Godot's own exit status is 0; a last line `PERF TEST everything: -> ok|FAILED`) and `perf_rules.sh mutants`
  (every line of `perf_rules_mutants.txt`; `PERF TEST mutants: <k> of <n> killed -> ok|FAILED`).

- [ ] **Step 1: Write the runner's plain mode** and run it through the lock. Expected: the six lines, the
  line `PERF TEST rules: 6 of 6 run, 0 failed -> ok`, `PERF TEST everything: -> ok`, exit 0.
- [ ] **Step 2: Write `perf_rules_mutants.txt`**: for each of the six rules at least one line that breaks one
  line of `src/core/PerfProbe.gd` (or of what the rule reads) and makes that rule say `FAILED`. A rule for
  which no such line can be found is a finding: stop and report it.
- [ ] **Step 3: Write the mode `mutants`** and run it. Expected: all killed, none `DID NOT APPLY`, and the
  source as committed afterwards (`git status` clean).
- [ ] **Step 4: See the runner itself fail**: with the scene's verdict line made to say `FAILED` by one of
  the mutants applied by hand, the plain mode exits 1 and ends `PERF TEST everything: -> FAILED`; put the
  file back. The report quotes it.
- [ ] **Step 5: Documents, the three Python checks, commit.**

### Task 3: A mutant left by a run that was killed is put back

Answers `docs/reviews_2026-12-06/bughunt.md` minor 10 and `phase1.md`, the minor on `shadow_rules.sh:47`.

**Tree and branch:** `/home/claude/review_tree`, `claude/lists-tools-side-rules`, after task 2 and after the
plan `docs/plans_2026-12-08/lists_game_side.md` is merged into `main` and `main` into this branch (that plan
changes mutant lines in four runners).

**Files:**
- Create: `tools/ci/mutant_guard.sh` (sourced, not run), `tools/ci/guard_test.sh`
- Modify: every runner with a mode `mutants`: `save_test.sh`, `load_test.sh`, `playlog_test.sh`,
  `exit_test.sh`, `shadow_rules.sh`, `knight_test.sh`, `screens_test.sh`, `perf_rules.sh`
- Modify: `README.md`, `AI_HANDOFF.md` (a new row for `guard_test.sh`; a sentence on what a runner does at
  its start)

**Interfaces:**
- Consumes: in each runner today `KEEP`, `BROKEN`, `put_back()`, the two `trap` lines and `mutant()`.
- Produces, in `tools/ci/mutant_guard.sh` (it expects `KEEP` to be set by the runner that sources it):
  - `guard_recover`: called at the start of every mode of every runner. When the mark of an unfinished break
    lies beside `KEEP` (`<KEEP>.of`, one line: the path of the broken file), it copies `KEEP` back over that
    file, removes the mark and prints `put back a file that an earlier run left broken: <file>`. When the mark
    is there and `KEEP` is not, it prints a line ending `-> FAILED` that names the file and returns 1: the
    runner stops. With no mark it does nothing and prints nothing.
  - `guard_break <file> <sed expression>`: copies the file to `KEEP`, writes the mark, then applies the
    expression; returns 1 (mark removed, nothing broken) when the expression changed nothing.
  - `guard_put_back`: copies `KEEP` back if a file is broken, then removes the mark.
  - `tools/ci/guard_test.sh`: tests on files in a scratch folder, no Godot: `killed_then_recovered` (a file
    broken, the shell that broke it killed with `kill -9`, then `guard_recover` in a new shell: the file is as
    it was, the mark is gone, the line names it), `nothing_to_do`, `mark_without_keep`, `did_not_apply`,
    `put_back_twice` (harmless), `kept_not_overwritten` (after a kill, a second `guard_break` of another file
    before any recovery must not destroy the first file's copy: it recovers first); last line
    `GUARD TEST all: <n> run, <k> failed -> ok|FAILED`.

- [ ] **Step 1: Write `tools/ci/guard_test.sh`** against the functions as named above. Run it. Expected:
  every case `FAILED` (the file to source does not exist).
- [ ] **Step 2: Write `tools/ci/mutant_guard.sh`.** The order inside `guard_break` and `guard_put_back` is
  what makes a kill at any line safe: say it in the comment, line by line. Run the test: all ok.
- [ ] **Step 3: Each runner sources the file**, calls `guard_recover` at its start in every mode, and its
  `mutant()` breaks and puts back through the guard; `KEEP`, the traps and what each runner prints for a
  mutant stay as they are. One runner at a time: after each, run its mode `mutants` through the lock and
  compare its count of killed mutants with the count before (the tests table of `AI_HANDOFF.md` has them).
- [ ] **Step 4: One real kill.** Start `save_test.sh mutants` through the lock, and when its first mutant is
  running, kill the runner and its Godot with `kill -9` (the report says how the two were found). `git status`
  shows the broken file. Start `save_test.sh` (the plain suite): its first line says the file was put back,
  `git status` is clean, and the suite is ok.
- [ ] **Step 5: Documents, the three Python checks, commit.**

### Task 4: The armour, the effects and the self-played runs travel with the project

Answers `AI_HANDOFF.md`, "Next up" 5 (the battery portable inside `tools/ci/`).

**Tree and branch:** `/home/claude/tools_tree`, `claude/lists-tools-side`, after task 1 and after the
controller has merged task 3 into that branch.

**Files:**
- Create: `tools/ci/gear_test.sh`, `tools/ci/gear_mutants.txt`, `tools/ci/fx_test.sh`,
  `tools/ci/selfplay_test.sh`
- Modify: `README.md`, `AI_HANDOFF.md` (three new rows in the tests table; the row "The cloud workspace's
  helper scripts")

**Interfaces:**
- Consumes: the scenes of `src/core/AutoBot.gd` that the workspace's scripts run today, as
  `/home/claude/scripts/gear_regress.sh`, `final_regression.sh`, `at_seeds.sh`, `mutants_gear.sh` and
  `mutate_gear.sh` show (read them: they are the specification of what is run, with which arguments, and what
  counts as failed; they are what the battery of 7 December ran. `workspace_scripts/` in the repository holds
  copies, and its `mutants_gear.sh` is older. Their paths are this machine's and must not be copied);
  `tools/ci/mutant_guard.sh`.
- Produces:
  - `tools/ci/gear_test.sh`: the armour rules as each of the three beings (`gearrules`: `GEAR TEST all: 12
    run, 0 failed -> ok`) and the town's (`gearhub`: `GEAR TEST hub: 5 run, 0 failed -> ok`), six runs; a last
    line `GEAR TEST everything: 6 runs, <k> failed -> ok|FAILED`; `gear_test.sh mutants` runs every line of
    `gear_mutants.txt` (`file|scene|test|extra arguments|sed expression`, the expression last because it may
    hold a `|`; a test written `only:test` runs only the first and judges the line of the second, as
    `mutate_gear.sh` has it), the 35 of the workspace's `mutants_gear.sh`, and ends `GEAR TEST mutants: <k> of
    <n> killed -> ok|FAILED`.
  - `tools/ci/fx_test.sh`: the effects' scenes as `gear_regress.sh` runs them (`fxcensus`, `fxrules` as the
    Knight in full and as the other two beings with `--at-only=hero,hooks`, `fxweather`, `fxlab`): each run
    must exit 0 with no `SCRIPT ERROR` and no line holding `FAILED`, and the census must print its `FX TEST
    census` line ending `-> ok`; last line `FX TEST everything: 6 runs, <k> failed -> ok|FAILED`.
  - `tools/ci/selfplay_test.sh`: the eight self-played runs of `final_regression.sh` (seed, seconds and
    arguments as there), one after another; a run is ok when Godot exits 0, the log holds no `SCRIPT ERROR`,
    no `ANIM CHECK FAILED`, no other line with `FAILED` or `button not found`, and its `done:` line is there;
    one line for each run (`SELFPLAY TEST seed <n>: ... -> ok|FAILED`) and `SELFPLAY TEST all: 8 run, <k>
    failed -> ok|FAILED`. `selfplay_test.sh <seed> <seconds> [arguments]` runs one.

- [ ] **Step 1: `gear_test.sh`, plain mode.** Run it through the lock. Expected: six runs ok,
  `GEAR TEST everything: 6 runs, 0 failed -> ok`. See it fail: one line of `gear_mutants.txt` applied by
  hand makes the plain mode exit 1; put the file back.
- [ ] **Step 2: `gear_mutants.txt` and the mode `mutants`.** Expected: `GEAR TEST mutants: 35 of 35 killed ->
  ok`, none `DID NOT APPLY`, the source as committed afterwards.
- [ ] **Step 3: `fx_test.sh`.** Expected: `FX TEST everything: 6 runs, 0 failed -> ok`. See it fail once with
  a line of game code broken by hand (say which), and put it back.
- [ ] **Step 4: `selfplay_test.sh`.** Expected: `SELFPLAY TEST all: 8 run, 0 failed -> ok`. See one run fail
  with a script error put into the game by hand (say where), and put it back.
- [ ] **Step 5: Documents, the three Python checks, commit.**

### Task 5: One command runs the battery

Answers `AI_HANDOFF.md`, "Next up" 5, and `docs/plans_2026-11-29/3_implementation_plan.txt`, task 1
(`battery.sh quick` and `full`, `selfcheck.sh`).

**Tree and branch:** `/home/claude/tools_tree`, `claude/lists-tools-side`, after task 4.

**Files:**
- Create: `tools/ci/battery.sh`, `tools/ci/selfcheck.sh`
- Modify: `README.md` (how to run the tests), `AI_HANDOFF.md` (the head of the tests table; the row "The
  cloud workspace's helper scripts"), `tools/ci/docs_check.py` only if a claim it checks moves

**Interfaces:**
- Consumes: every runner and check in `tools/ci/` as the tests table of `AI_HANDOFF.md` lists them, with the
  verdict line and the exit status of each.
- Produces:
  - `tools/ci/selfcheck.sh`: no Godot. `SELF TEST paths` (no file under `tools/ci/` holds `/home/claude`),
    `SELF TEST listed` (every `*.sh` and `*.py` under `tools/ci/` is run by `battery.sh` or named in its
    header as not part of it, with the reason), `SELF TEST modes` (every runner that has a list of mutants is
    run in its mode `mutants` by `battery.sh full`); `SELF TEST all: 3 run, <k> failed -> ok|FAILED`.
  - `tools/ci/battery.sh quick`: the checks that need no Godot (`selfcheck.sh`, `docs_check.py`,
    `report_test.py`, `bat_check.py`, `tex_modes_test.py`, `guard_test.sh`, `perf_shots_test.sh`) and the
    short suites without a window (`knight_test.sh`, `save_test.sh`, `load_test.sh quick`,
    `playlog_test.sh`, `exit_test.sh`, `shadow_rules.sh`, `screens_test.sh`, `perf_rules.sh`).
  - `tools/ci/battery.sh full`: `quick`, then `load_test.sh` in full, `gear_test.sh`, `fx_test.sh`,
    `selfplay_test.sh`, every mode `mutants`, and `python3 tools/tex_modes.py check`. Before the mutants it
    copies `src` aside, and after them it compares: `BATTERY source: identical to the copy taken before the
    mutants -> ok|FAILED`.
  - `tools/ci/battery.sh slow`: what needs a software renderer (`playlog_test.sh picture`, `perf_shots.sh
    2`), for a machine that has one.
  - Each part prints one line: its name, its exit status, how long it took and its own verdict line. The last
    line is `BATTERY ok` or `BATTERY FAILED: <the parts that failed>`, and the exit status says the same. A
    part that printed no verdict line has failed.

- [ ] **Step 1: Write `tools/ci/selfcheck.sh`** and run it. Expected: `SELF TEST listed` and `SELF TEST
  modes` say `FAILED` (there is no `battery.sh`), `SELF TEST paths` says ok or names the files that hold this
  machine's path (fix those that this plan made; report the others).
- [ ] **Step 2: Write `tools/ci/battery.sh`.** Run `battery.sh quick` through the lock (one lock for the
  whole run). Expected: `BATTERY ok`.
- [ ] **Step 3: See it fail.** With one line of game code broken by hand (say which), `battery.sh quick`
  ends `BATTERY FAILED:` naming the suite that caught it, exit 1. Put the file back.
- [ ] **Step 4: Documents**: `README.md` says how to run the battery in its three modes and how long each
  takes here; the tests table says it above its first row; the row on the workspace's helper scripts says
  what still lives only there (the static audits against the engine's class reference, the packing scripts,
  the model pipeline). The three Python checks. Commit. `battery.sh full` (about an hour) is the controller's,
  as the plan's closing run.

## After the review of the whole branch

All five tasks were built, each read by a second agent; the branch as a whole was read by a third (one
important finding: no plain line when Godot is missing; fixed in one wave with four false sentences of the
documents, and read again) and merged into `main` on 9 December. Where the work differs from the text above, a
ruling in the plan's ledger decided it; `AI_HANDOFF.md` (the log of 9 December, later) lists them. The ones
that change what this plan says: tasks 3, 4 and 5 were built in `/home/claude/tools_tree` on
`claude/lists-tools-side`, not in the review tree; a seed that is not a whole number is refused too
(`seed_word`), and `tex_modes.py apply` fails in a project without models (`apply_no_models`); the guard refuses
an empty copy (`empty_keep`); `battery.sh` ends `BATTERY FAILED: Godot not found (...)` when it has no Godot.
`battery.sh full` ran 29 parts in about 43 minutes, and `perf_shots.sh seeds` about 54.
