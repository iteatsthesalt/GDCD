# Balance and fixes: implementation plan (10 December 2026)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The owner asked: "Implement more advanced balanced systems. Upgrade, improve, fix bugs, think of ways to
make it better." This plan fixes the five important defects and nine minors of the bug hunt of 10 December, then
builds eight balance systems from the balance audit of the same day, measured before and after by the game's own
play log and held by a gate of self-played runs.

**Architecture:** Bug fixes first (tasks 1 to 4), grouped by the code they touch, each pinned by a new suite of
rules, `src/core/FightRules.gd` (scene `fightrules`, runner `tools/ci/fight_test.sh`). Then the balance work, the
measuring first: new play-log lines (task 5), a Balance section of the report and a gate over self-played runs
(task 6), then one system a task (tasks 7 to 12), each pinned by `src/core/BalanceRules.gd` (scene
`balancerules`, runner `tools/ci/balance_test.sh`) and each moving the numbers it touches into one table,
`src/core/Tune.gd`, which task 5 begins. Task 13 runs the audit's campaign again and sets the gate's limits from
what it measures. One branch, tasks one after another: most of them touch `Hero.gd`, `Dungeon.gd` or `Main.gd`.

**Tech Stack:** Godot 4.7.2 (GDScript), bash runners in `tools/ci/`, Python 3 for the report, the gate's judge
and the checks.

**Spec:** the owner's words above; the bug hunt `docs/reviews_2026-12-10/bughunt.md` (I1 to I5, M1 to M9, with
file:line evidence; its probes and logs stayed in the cloud workspace, `/home/claude/tmp/bughunt/`); the balance
audit `docs/reviews_2026-12-10/balance.md` (sections 0 to 5; proposals P1 to P10; its data and `analyze.py` in
`/home/claude/tmp/balance/`). A task names the findings or proposals it
answers; their text is the requirement, and this plan adds what they leave open or changes, where it says so.

**Decisions made by this plan** (each with what it costs if wrong; the controller copies them into the log of
`AI_HANDOFF.md` when the plan closes):

1. **"Decisions waiting" 12 is settled: governed** (the audit's option d). A lord keeps the affix it killed with,
   for what it does in a fight; its strength is the lord's own, health ×(2.2 + 0.6 fed) and damage ×(1.3 + 0.1
   fed), fed = embers/500 up to 2; at most 2 lords a floor; champions and bosses are never crowned. If wrong:
   lords are weaker than the owner wants; every number is one row of `Tune.LORD`, and the stacked or affix-less
   options are each one line of `Enemy.setup`.
2. **"Decisions waiting" 5 (the Pit Warden) stays open.** Task 8 softens him only for a hero without the
   Emberbrand (health ×0.75, his second phase at 35%). If wrong: the owner wanted him left alone; two rows of
   `Tune.SWORD`.
3. **"Decisions waiting" 8 stays open.** Task 10 builds the gameplay of armour upkeep only; no shader, nothing
   drawn on the Knight.
4. **The audit's room budget is not taken as written:** with `3.0 + 1.2 × floor + 0.8 × dist` the Behemoth, the
   Obsidian Golem, the Lava Demon, the Claude Knight and the Drixelax pack could never be chosen, which its own
   test forbids. Task 9 budgets by the floor's level instead (see there). If wrong: rooms a little fuller or
   emptier than the audit meant; three rows of `Tune.ENCOUNTER`.
5. **`Tune.gd` holds the numbers of the rules** (scaling, lords, the sword, budgets, upkeep, mercy, marks, your
   own sparks). The tables of things stay where they are: the beings in `G.BEINGS`, the foes in `Enemy.TYPES`,
   the stars in `Stars`, the armour in `Gear.gd` (which has its own document and test). If wrong: two places to
   look for a number, not one.
6. **Chaos keeps its lead.** The being the player woke or continued leads the expedition; Tab changes who is
   played, not who leads. A partner that has ended stays ended until the expedition ends (both have ended, or
   the mode is switched to Normal). A partner woken beside the lead takes the lead life's Chaos and Luck and does
   not use up the next life's. If wrong: a player who wanted the partner reborn at once must switch the mode off
   and on.
7. **Forge spending still counts toward the town's tiers**, but no longer toward the next life's Chaos and Luck.
8. **Ashen Mercy keeps the hidden resist** (+0.25% a death): `docs/DESIGN.md` makes it a rule and the owner was
   not asked. "Cleared or passed" is read as passed: the streak ends when a hero enters a deeper floor.
9. **A champion's embers go to a hoard** that the champion drops when it dies, as a boss's do.
10. **The two new marks borrow icons** (Fractured the Sundered cell, Withered the Cursed cell, each in its own
    tint): `assets/ui/status_icons.png` has no free cell, and no art is made.
11. **The gate's limits:** task 6 writes provisional limits from the audit; task 13 sets each from two passes of
    the campaign, measured plus a margin, never looser than the provisional one. If the game after this plan
    misses a provisional limit, task 13 stops and reports; it does not loosen it.
12. **Thirteen tasks**, one more than asked: telemetry and the gate are two tasks, so that a reviewer can reject
    the report's numbers without the play log's lines.

**Not in this plan.** The audit's P9 (affix tiers, two-affix elites, a hand-set health row for bosses and a third
boss phase; the controller's brief calls it proposal 10): it needs the new play log's data from deep floors
first. The shader of decision 8. The hero's shadow (decision 14). The floor scaling formula (+25% health, +13%
damage a level): the audit says to leave it until after P1 to P4 and the owner's own play log. Folding the hidden
resist into Ashen Mercy. A JSON dump of `Tune.gd` (`tools/ci/docs_check.py` reads `Tune.gd` itself).

## Global Constraints

- A test is a printed line that ends `-> ok` or `-> FAILED`. Never weaken a test to make it pass. A test that
  pinned a number this plan changes on purpose (the sword's ×1.6, the Nightfox's 90 health, a wear figure) is
  changed to the new number in the task that changes it, and that task's report names it; nothing else in an
  existing test changes.
- Every new test is seen `FAILED` on the code as it is, for the reason its finding names, before the fix. The
  report quotes that line and the passing line after. A test that pins what the code already does (the plan says
  so where it is one) is seen `FAILED` under its mutant instead.
- Every new test in `FightRules` or `BalanceRules` gets at least one mutant in its runner's list
  (`tools/ci/fight_mutants.txt`, `tools/ci/balance_mutants.txt`, the format of `tools/ci/gear_mutants.txt`: file,
  scene, test, extra arguments, sed expression). New tests of `PlayLogRules` get their mutant in
  `tools/ci/playlog_test.sh`'s own lines. A runner's `mutants` mode must kill all, and none may say `DID NOT
  APPLY`. The plan names what each mutant breaks; the sed expression is the implementer's, written against the
  code as it then is.
- Godot 4.7.2 only (`GODOT=/home/claude/tools/godot_bin`). Only one Godot may run on this machine. Start every
  Godot and every `tools/ci/*.sh` runner through `/home/claude/audit/lock_run.sh <command> [arguments]`; never
  start a second one beside it, and never call `lock_run.sh` from inside a command already under it.
- No new `class_name`, and never run `--import`: the `.godot` cache is shared with other working trees. A new
  script is loaded by its path: `const Tune := preload("res://src/core/Tune.gd")` at the top of every script that
  reads it; the scenes load `FightRules.gd` and `BalanceRules.gd` with `load(...)` as AutoBot loads
  `ScreenRules.gd`.
- Models are never reduced and no texture is made smaller. No new model or texture is read: every foe a task adds
  to a room is of a kind its biome already reads ahead.
- Tree `/home/claude/balance_tree`, branch `claude/balance-and-fixes`, made from `main` at `d4d7c77` by the
  controller. Tasks follow one another. `assets` and `.godot` there are links: never write to them, never `git
  add` them. Never touch `/home/claude/ashroot`.
- A shell hook refuses commands over 500 characters or with more than 10 statement separators, heredocs and
  inline scripts (`python3 -c`). Write scripts with the Write tool into `/home/claude/tmp/bal_<task number>/` and
  run them from there.
- Commit with `git -C /home/claude/balance_tree add <files by name>` and `git commit -F <message file>`. Never
  `git add -A` or `git add .`. Never push. Every commit message ends with the two attribution lines your own
  session's instructions give you (`Co-Authored-By:` naming the model you are, and the `Claude-Session:` line).
- Follow the file you are in: tabs in `.gd`, typed variables, comments in plain words that say what and why.
- Documents: where a sentence in `README.md` or `docs/DESIGN.md` (and `docs/EFFECTS.md`, `docs/ARMOUR.md` where
  named) stops being true, change it; a task's new rule gets its sentence in `docs/DESIGN.md` beside the old
  ones. In `AI_HANDOFF.md` change only the tests table (rows, counts) and, in task 6, the paragraph above it that
  says what the battery runs; the controller writes the log, "Next up" and "Decisions waiting".
  `python3 tools/ci/docs_check.py`, `python3 tools/ci/report_test.py`, `python3 tools/ci/bat_check.py` and
  `bash tools/ci/selfcheck.sh` must stay ok after every task.
- An old save must load and play: every new key read from `Save.meta`, `Save.world` or a life is read with
  `.get(key, default)`.
- No API key and no e-mail address in any file or output. Change only what the task names; a defect found
  outside it goes into the report, not the diff.

## Review Focus

- **A save from before this plan:** four lords on one floor, no `party`, `mercy` or `kindled` keys, a lost sword
  without a `floor`. It must load, merge the lords to two, and play. Pinned by task 7's `old_lords_merged` and
  task 4's `party_old_save`.
- **Chaos with the Unwritten across every change of place** (a Rootway down, the Old Well, the Ember Well's
  return, Continue from the title) after a swap and after the partner's death: no new Knight, no lost Unwritten.
  Pinned by task 4's `party_keeps_lead` (it uses the title's Continue as well as the town).
- **Time that is not given back:** hit-stop, the boss's slow motion and the death's slow motion meeting the pause
  menu, the title or a new place. A game left at a time scale other than 1.0 plays wrong for the rest of the
  session. Pinned by task 2's `title_wins_sinkhole`, which also requires `Engine.time_scale == 1.0` at the title.
- **The room budget at its extremes:** Chaos mode with Chaos 3, Heat 4, the second cycle (floor levels up to 14)
  and the Dive at depth 10. Rooms must not come out empty or past a dozen foes. Pinned by task 9's
  `budget_extremes`.
- **The gate on another machine:** the bot is not exactly the same run twice and a slow machine can cut a run
  short. A run cut short must count as a failed run, not as data. Pinned by task 6's report case `gate_cut_run`.

---

### Task 1: The hero's damage, in the right order

Answers bug hunt I1, I5, M1 and M7.

**Files:**
- Create: `src/core/FightRules.gd` (no `class_name`), `tools/ci/fight_test.sh`, `tools/ci/fight_mutants.txt`
- Modify: `src/actors/Actor.gd` (`take_damage`, `cheat_death`, one new hook), `src/actors/Hero.gd`
  (`modify_incoming`, `cheat_death`, `setup`, the Kindled Heart), `src/actors/Enemy.gd` (only `cheat_death`'s
  signature), `src/world/Breakable.gd` (the keg's blast), `src/core/AutoBot.gd` (the scene `fightrules`)
- Modify: `tools/ci/battery.sh` (`quick_parts`: `part "FIGHT TEST everything" tools/ci/fight_test.sh`;
  `full_parts`: `part "FIGHT TEST mutants" tools/ci/fight_test.sh mutants`; its header), `README.md` and
  `AI_HANDOFF.md` (a row "Fights: the fixes of 10 December" in the tests table)

**Interfaces:**
- Consumes: `Actor.take_damage(amount, source, kb_dir, opts) -> float`, `Hero.modify_incoming`,
  `Hero._gear_soak(dmg, source, opts) -> float`, `Hero.kindled_used`, `Hero.life`, `Enemy.cheat_death`,
  `GearRules._new_set(bot) -> Hero` (a hero in a whole set at form 1), `Gear.dur(st, slot)`, `Breakable.light_fuse`,
  AutoBot's `say`, `_frames`, `_wait`, `scene_floor`, the `--at-only=` pattern of `GearRules.all`.
- Produces:
  - In `Actor.gd`: `func soak_after_ward(dmg: float, source, opts: Dictionary) -> float` (the base returns
    `dmg`), called in `take_damage` after the ward has taken its share and before health is lost; a blow the ward
    takes whole never reaches it. `cheat_death(source, opts: Dictionary, dealt: float) -> bool`: the blow's
    damage after every multiplier, the ward and the armour; `Enemy.cheat_death` takes the same three.
  - In `Hero.gd`: `modify_incoming` keeps resist, the Bulwark, the Cinematic and Nine Lives, and nothing else;
    the armour's share moves to `Hero.soak_after_ward`; the nonlethal cap and the Kindled Heart move to
    `Hero.cheat_death`, which puts back `minf(hp + dealt, 1.0)` for a nonlethal blow and 1.0 for the Kindled
    Heart (with the 2.5 s of untouchability, the effect and the words it has today). The heart is spent in the
    life: `life["kindled"] = true`, and `setup` reads `kindled_used = bool(life.get("kindled", false))`.
  - `FightRules.gd`: `static func all(bot) -> void` (honours `--at-only=`, prints `FIGHT TEST all: <n> run, <k>
    failed -> ok|FAILED`), `static func _ok(bot, test, good, detail)`, and `static func _fresh(bot, being: String
    = "knight") -> Hero` (closes every modal, begins a new life of that being at level 3 without the Emberbrand,
    enters floor 1 and waits 30 frames; tests that end a life call it afterwards).
  - Scene `fightrules` in `AutoBot._run_scene`: `await load("res://src/core/FightRules.gd").all(self)`.
  - `tools/ci/fight_test.sh`: no argument, one run of the scene as the Knight (`--at-time=600 --at-speed=5
    --at-seed=77`), ok when Godot exits 0, the log has no script error and no other line with FAILED, and
    `FIGHT TEST all: <n> run, 0 failed -> ok` is printed; it ends `FIGHT TEST everything: ... -> ok|FAILED`.
    `mutants`: the lines of `fight_mutants.txt`, ending `FIGHT TEST mutants: <k> of <n> killed -> ok|FAILED`.
    Copy the shape of `tools/ci/gear_test.sh`, guard included (`mutant_guard.sh`).

- [ ] **Step 1: The suite and its runner, with these five tests**, each on a fresh hero where it needs one:
  - `nonlethal_marked`: a nonlethal blow of three times the hero's health, once on a Sundered hero (`weak`) and
    once on a frozen one (`freeze`). Both alive at 1.0 health. Line: `FIGHT TEST nonlethal_marked: sundered
    alive=true hp=1.0, frozen alive=true hp=1.0 -> ok`.
  - `kindled_marked`: the Kindled Heart's flag set in `hero.bonus["flags"]` (as `Stars.bonuses` sets it). Three
    cases, each with the heart unspent: a Sundered hero takes three times its health; a Sundered hero takes 0.9
    of its health (lethal only after ×1.25); a frozen hero takes three times its health. Each time: alive, 1.0
    health, `kindled_used` true. The line names the three.
  - `ward_spares_armour`: a hero in a whole set (`GearRules._new_set`) with a ward of 40 (`add_status("shield",
    45.0, 40.0)`): a blow of 20 leaves every piece's durability as it was. A second blow of 60 (20 past the ward)
    wears exactly one piece. Line names both readings.
  - `kindled_once_per_life`: the heart spent on floor 1, then `main.enter_floor(2)` (a new `Hero` node): its
    `kindled_used` is true and `main.life["kindled"]` is true. A new life (`_fresh`) has `kindled_used` false.
  - `keg_dodged`: a keg (`level.breakables`, `volatile`) with the hero 1 m from it, invulnerable as in a roll
    (`invulnerable = 0.42`, state `DODGE`), and a goblin spawned 1 m on the other side. The keg goes up
    (`light_fuse(null, true)`, then 1 s). The hero has no `burn` and lost no health; the goblin burns (so the
    test is not empty). If the floor has no keg, the test spawns one the way `Level` places them and says so.
- [ ] **Step 2: Run `/home/claude/audit/lock_run.sh tools/ci/fight_test.sh`.** Expected: `nonlethal_marked`,
  `kindled_marked`, `ward_spares_armour`, `kindled_once_per_life` and `keg_dodged` each `-> FAILED` (alive=false;
  durability lower; kindled_used=false on floor 2; the hero burns), and `FIGHT TEST everything: ... -> FAILED`.
- [ ] **Step 3: Fix.** `Actor.gd`, `Hero.gd` and `Enemy.gd` as in Interfaces. `Breakable.gd`: the keg's status
  follows only a blow that dealt something (`var dealt := a.take_damage(...)`, then `if dealt > 0.0:`), for
  heroes and foes alike, as `Projectile.gd:221` does.
- [ ] **Step 4: Run the suite.** Expected: `FIGHT TEST all: 5 run, 0 failed -> ok`, `FIGHT TEST everything: 1
  runs, 0 failed -> ok`. Then `gear_test.sh` (the armour's own six runs): every run ok. The armour now soaks a
  share of the blow after Sundered and the ward, not before: if `GearRules soak` pinned the old order, change
  that expectation and say so.
- [ ] **Step 5: Mutants in `fight_mutants.txt`**: the nonlethal branch of `Hero.cheat_death` made `if false:`
  (`nonlethal_marked`); the line that spends the heart in the life deleted (`kindled_once_per_life`); the call of
  `soak_after_ward` in `take_damage` deleted (`ward_spares_armour`, its second blow); the guard of the ward's
  early return moved before the armour (`ward_spares_armour`, its first blow); the keg's `if dealt > 0.0:` made
  `if true:` (`keg_dodged`); `Hero.cheat_death` asking the heart only when not Sundered (`kindled_marked`). Run
  `fight_test.sh mutants`. Expected: `FIGHT TEST mutants: 6 of 6 killed -> ok`.
- [ ] **Step 6: `bash tools/ci/selfcheck.sh`** (the new runner is listed and its mutants are in `full`), the
  three Python checks, documents, commit.

### Task 2: Bosses, time and the screen

Answers bug hunt M2, M3, M5 and M6.

**Files:**
- Modify: `src/autoload/G.gd` (`hitstop`, one new function, one new variable), `src/core/Main.gd`
  (`on_boss_dead`, `fall_to_floor`, `_clear_level`, one new variable), `src/actors/Enemy.gd` (`on_damaged`),
  `src/fx/PostFx.gd` (one new function), `src/actors/Hero.gd` (`on_death`)
- Modify: `src/core/FightRules.gd`, `tools/ci/fight_mutants.txt`, `AI_HANDOFF.md` (the row's counts)

**Interfaces:**
- Consumes: `G.hitstop(duration, scale)`, `G.time_scale_tween`, `Main.on_boss_dead(e)` (reads only
  `e.display_name`), `Main.fall_to_floor(h, index)`, `Main.to_title()`, `Main.show_title()`, `Main._clear_level()`,
  `Enemy._check_phase()`, `Enemy.phase`, `Enemy.def["phases"]`, `G.FLOORS[0]["boss"]` (the Warden),
  `PostFx.hold(what, value)`, `PostFx.low_health`, `PostFx.status_color`, `PostFx._hold`, `FightRules._fresh`.
- Produces:
  - `G.time_fx: bool` (true unless `G.autotest`; a test may set it): `hitstop` does nothing when it is false (as
    in self-test today) and nothing while a held slow motion lasts. `func G.hold_slowmo(scale: float, secs: float)
    -> void`: sets the time scale, keeps it for `secs` of real time whatever `hitstop` is asked, then 1.0.
    `Main.on_boss_dead` uses it (0.3 for 1.4 s) when `G.time_fx` is true.
  - `Enemy.on_damaged`: a boss asks `_check_phase()` only while `hp > 0.0`, and asks it for damage over time too
    (before the early return for `dot`).
  - `Main.sinkhole_s: float` (0.55, 0.0 in self-test unless a test sets it): `fall_to_floor` waits that long and
    then enters the floor only if `level` is still the place it was called from.
  - `PostFx.calm() -> void`: `low_health` 0, `status_color` clear, the holds `warp`, `desat` and `lines` let go.
    Called by `Main._clear_level()` and by `Hero.on_death` for the human hero when no other hero lives.

- [ ] **Step 1: Five tests in `FightRules`:**
  - `boss_slowmo`: `G.time_fx = true`; `main.on_boss_dead({"display_name": "Test"})`, then `G.hitstop(0.07)`.
    After 0.3 s of real time (a timer that ignores the time scale) `Engine.time_scale` is 0.3 (within 0.01);
    after 1.5 s more it is 1.0. `G.time_fx` is put back. Line names both readings.
  - `phase_not_on_kill`: the Warden spawned awake beside the hero at full health; one blow of twice its health.
    Its `phase` is 0 when it dies, and no goblin was summoned (the goblins of `level.enemies` counted before and
    after).
  - `phase_on_dot`: a second Warden; damage over time of 0.51 of its health (`{"dot": true}`). Its `phase` is 1
    at once.
  - `title_wins_sinkhole`: `main.enter_hub(false)`, `main.sinkhole_s = 0.55`, `main.fall_to_floor(main.hero, 0)`
    not awaited, two frames, `main.to_title()`, then 1.2 s of real time: `main.state == "title"`, `main.level ==
    null`, `Engine.time_scale == 1.0`. `sinkhole_s` is put back and the test ends with `_fresh`.
  - `calm_after_death` (last in the scene): `post.hold` of `warp` 0.8, `desat` 0.7 and `lines` 0.45,
    `low_health` 0.8 and `status_color` alpha 0.5 set on `main.post`; the hero killed (a blow of ten times its
    health); two frames. All five are back to nothing. Then `_fresh`.
- [ ] **Step 2: Run `fight_test.sh`.** Expected: `boss_slowmo` FAILED (`time_scale=1.0` at 0.3 s), both phase
  tests FAILED (`phase=1`, goblins 3; `phase=0`), `title_wins_sinkhole` FAILED (`state` not `title`, a level),
  `calm_after_death` FAILED.
- [ ] **Step 3: Fix** as in Interfaces.
- [ ] **Step 4: Run the suite.** Expected: `FIGHT TEST all: 10 run, 0 failed -> ok`. Run `exit_test.sh` too (it
  leaves through the title): ok.
- [ ] **Step 5: Mutants**: the held-slow-motion guard in `hitstop` deleted (`boss_slowmo`); `and hp > 0.0` taken
  out of the boss's phase check (`phase_not_on_kill`); the phase check before the `dot` return deleted
  (`phase_on_dot`); the place check after the sinkhole's wait made `if false:` (`title_wins_sinkhole`); the call
  of `calm()` in `Hero.on_death` deleted (`calm_after_death`). Expected: 11 of 11 killed.
- [ ] **Step 6: Documents** (`docs/DESIGN.md` "Bosses": a killing blow does not change the phase; damage over
  time does), checks, commit.

### Task 3: Pits and falls

Answers bug hunt I2, M4 and M9.

**Files:**
- Modify: `src/actors/Enemy.gd` (`_affix_tick`, the corpse's drain), `src/actors/Hero.gd` (`_physics_process`:
  the pit check and the falling branch)
- Modify: `src/core/FightRules.gd`, `tools/ci/fight_mutants.txt`, `AI_HANDOFF.md` (counts)

**Interfaces:**
- Consumes: `Save.world["pits"]`, `Enemy.held_embers`, the meta `pit` of a corpse, `Save.mark()`,
  `Level.is_pit(pos)`, `Dungeon.cells`, `Dungeon.PIT`, `Dungeon.to_world(cell: Vector2i)`, `Hero.St.FALLING`,
  `Hero.state_t`, `FightRules._fresh`.
- Produces:
  - The corpse's drain writes what it took into its pit's record (`get_meta("pit")["embers"] = held_embers`,
    then `Save.mark()`) on every take.
  - `func Hero._pit_check() -> void` (the human falls, the companion steps back, as at `Hero.gd:488-494` today),
    called before the early returns of `is_held()` and of `fear`, and where it stands now.
  - A falling hero stops after 1.5 s: `set_physics_process(false)` and `visible = false`, its height left where
    it is.

- [ ] **Step 1: Three tests:**
  - `corpse_keeps_drain`: a pit record `{"floor": <this floor>, "x", "z", "being": "knight", "name": "Test I",
    "level": 1, "embers": 50}` added to `Save.world["pits"]`, and its corpse spawned as `_world_memory` does
    (`spawn_enemy("corpse", ..., {"corpse": pit})`, `set_meta("pit", pit)`). The hero carries 400 embers and
    stands 3 m from it for 3 s. Then: the record's `embers` equals the corpse's `held_embers`, both more than 50,
    and the record plus what the hero carries is 450. The corpse and the record are removed after.
  - `held_over_pit`: three cases, each on a fresh hero standing on the first `PIT` cell of `level.cells`
    (FAILED naming the floor if it has none): frozen (`add_status("freeze", 3.0)`), stunned, frightened. Within
    10 frames each is `FALLING`. Each case ends with `_fresh`.
  - `fall_ends`: in the first case of `held_over_pit`, 3 s of game time after the fall: the hero's height is
    above -40 m and `is_physics_processing()` is false.
- [ ] **Step 2: Run `fight_test.sh`.** Expected: `corpse_keeps_drain` FAILED (record 50), `held_over_pit` FAILED
  (not falling), `fall_ends` FAILED (height far below -40).
- [ ] **Step 3: Fix** as in Interfaces.
- [ ] **Step 4: Run the suite.** Expected: `FIGHT TEST all: 13 run, 0 failed -> ok`.
- [ ] **Step 5: Mutants**: the write into the pit's record deleted (`corpse_keeps_drain`); the call of
  `_pit_check()` before the `is_held()` return deleted (`held_over_pit`); the stop after 1.5 s deleted
  (`fall_ends`). Expected: 14 of 14 killed.
- [ ] **Step 6: Documents** (`docs/DESIGN.md` "Pits": a hero held over a pit falls), checks, commit.

### Task 4: The Chaos party, and the bot's pose check

Answers bug hunt I3, I4 and M8.

**Files:**
- Modify: `src/core/Main.gd` (`_partner_of`, `_spawn_companion`, `begin_life`, `continue_life`, `mode_changed`,
  `on_hero_death`), `src/autoload/Save.gd` (`begin_life`), `src/core/AutoBot.gd` (the status tick's pose check)
- Modify: `src/core/FightRules.gd`, `tools/ci/fight_mutants.txt`, `AI_HANDOFF.md` (counts), `docs/DESIGN.md` (a
  sentence on Chaos under "The loop" or "Numbers")

**Interfaces:**
- Consumes: `Save.living_of(being)`, `Save.living()`, `Save.world["lives_begun"]`, `Save.meta["next_chaos"]`,
  `Save.meta["next_luck"]`, `Save.bank["spent_window"]`, `Main._swap()`, `Main.enter_hub(rising)`,
  `Main.continue_life(l)`, `Main.last_life()`, `Main.mode_changed()`, `Main.on_hero_death(h, entry)`,
  `Main.companion`, `PlayLog._unwatched`, `Main._busy`, `AutoBot._pose_check(lvl) -> String`.
- Produces:
  - `Save.meta["party_lead"]: String` (the being that leads in Chaos) and `Save.meta["party_ended"]: Array` (the
    beings of this expedition that have ended). Old saves: `""` and `[]`.
  - `Main._partner_of(being: String) -> String`: the lead when `being` is not the lead and a lead is set;
    otherwise the old rule (`"knight"` for the Nightfox, else `"nightfox"`).
  - `Main.begin_life` and `Main.continue_life` set `party_lead` to the life's being and empty `party_ended`;
    `Main.mode_changed` sets the lead to the hero's being when Chaos is switched on and empties `party_ended`
    when it is switched off. `_swap` changes neither.
  - `Main.on_hero_death`, when the other hero fights on, adds the dead hero's being to `party_ended`.
    `_spawn_companion` makes no companion when the partner's being is in `party_ended`.
  - `Save.begin_life(being: String, beside: Dictionary = {}) -> Dictionary`: with `beside` (the lead's life) the
    new life takes `beside`'s `chaos` and `luck` and leaves `next_chaos`, `next_luck` and `spent_window` alone.
    `_spawn_companion` passes the lead's life.
  - `func AutoBot.pose_check_due() -> bool`: false while `main._busy` or `PlayLog._unwatched > 0` (the two
    frames after a place is built); the status tick runs `_pose_check` only when it is true.

- [ ] **Step 1: Five tests** (each sets the mode it needs and puts the mode back):
  - `party_keeps_lead`: Chaos; a new Unwritten life; `enter_hub(false)`: hero Unwritten, companion Nightfox.
    `_swap()`; `enter_hub(false)` again: the two beings are still the Unwritten and the Nightfox, and
    `lives_begun` and the count of living Knights did not change. Then `to_title()` and
    `continue_life(main.last_life())`: the same two again.
  - `partner_stays_ended`: Chaos; Knight leads, Nightfox beside; `next_chaos` set to 1.5. The companion is killed
    (a blow of ten times its health); `enter_floor(1)`: `companion == null`, `next_chaos` still 1.5,
    `lives_begun` unchanged.
  - `partner_keeps_next`: Normal, then Chaos switched on at the board (`Save.settings["mode"]`, then
    `main.mode_changed()`) with `next_chaos` 1.5 and `next_luck` 0.8: both unchanged, and the companion's life
    has the lead life's `chaos` and `luck`.
  - `party_old_save`: `party_lead` and `party_ended` erased from `Save.meta`; Chaos; `enter_hub(false)`: the
    party is the old pair (Knight and Nightfox) and no script error.
  - `pose_waits_for_build`: with `PlayLog._unwatched = 2` the bot's `pose_check_due()` is false; with 0 and
    `_busy` false it is true. Seen FAILED first with `pose_check_due()` written to return true (today's
    behaviour), then made right.
- [ ] **Step 2: Run `fight_test.sh`.** Expected: `party_keeps_lead` FAILED (a Knight appears: lives_begun +1),
  `partner_stays_ended` FAILED (a new Nightfox; next_chaos 0.0), `partner_keeps_next` FAILED, `party_old_save`
  ok (a pin: seen FAILED under its mutant), `pose_waits_for_build` FAILED.
- [ ] **Step 3: Fix** as in Interfaces.
- [ ] **Step 4: Run the suite, then `selfplay_test.sh`** (seed 72 and 86 play Chaos). Expected: `FIGHT TEST all:
  18 run, 0 failed -> ok`; `SELFPLAY TEST all: 8 run, 0 failed -> ok`.
- [ ] **Step 5: Mutants**: `_partner_of` back to the old rule (`party_keeps_lead`); the `party_ended` check in
  `_spawn_companion` made `if false:` (`partner_stays_ended`); `Save.begin_life` ignoring `beside`
  (`partner_keeps_next`); `.get("party_lead", "")` made `["party_lead"]` (`party_old_save`); `pose_check_due`
  returning true (`pose_waits_for_build`). Expected: 19 of 19 killed.
- [ ] **Step 6: Documents** (`docs/DESIGN.md`: who leads in Chaos, and that an ended partner stays ended until
  the expedition ends; the Ordeal Board's text already says so), checks, commit.

### Task 5: The play log measures balance; `Tune.gd` begins

Answers audit P5 part 1 and P6 (its first group). First of the balance tasks: no number of play changes here.

**Files:**
- Create: `src/core/Tune.gd`, `src/core/BalanceRules.gd` (no `class_name`), `tools/ci/balance_test.sh`,
  `tools/ci/balance_mutants.txt`
- Modify: `src/autoload/PlayLog.gd` (the new lines and their list at the top), `src/world/Dungeon.gd` (the
  visit's tally: `on_enemy_death`, `on_hero_death`, `hero_fell`, `_world_memory`), `src/actors/Hero.gd`
  (`_strike`, `on_damaged`, `_drink`, `collect`, `_gear_break`; healing counted where `Actor.heal` is called on a
  hero), `src/core/Main.gd` (the places that
  leave a floor: `enter_floor`, `enter_hub`, `show_title`, `_enter_dive_depth`, `end_dive`), `src/autoload/Save.gd` (`spend`,
  `deposit`), the four callers of `Save.spend` (`Stars.gd:245`, `Screens.gd:479`, `ArmourScreen.gd:106,119,127`),
  `src/actors/Enemy.gd` (`setup`: the scaling read from `Tune`), `src/core/AutoBot.gd` (the scene `balancerules`)
- Modify: `src/core/PlayLogRules.gd`, `tools/ci/playlog_test.sh` (its mutant lines), `tools/ci/battery.sh` (quick
  and full parts of `balance_test.sh`), `tools/ci/docs_check.py` (one claim), `README.md`, `docs/DESIGN.md`
  ("Numbers": the scaling row names `Tune.FOE_SCALE`), `AI_HANDOFF.md` (rows "The play log" and a new row "Balance
  rules")

**Interfaces:**
- Consumes: `PlayLog.event(kind, data)`, `PlayLog.hero_hit`, `PlayLog.current_floor()`, `Dungeon.floor_index`,
  `Dungeon.level_scale`, `Enemy.type_id`, `Enemy.affix`, `Enemy.is_lord`, `Hero.life`, `Gear.form(st, slot)`,
  `PlayLogRules._ok`, `_of(events, kind)`, `read_log()`, the shape of `FightRules`.
- Produces:
  - Play-log lines (written in the list at the top of `PlayLog.gd` as the others are):
    `floor_exit {floor, why, game_s, level_in, level_out, kills, kills_by, elites, dealt, taken, healed, flasks,
    embers_gained, embers_banked, embers_lost, gear_broke, lords_met}`, once a visit of a floor or a Dive depth,
    when it ends: `why` is `exit` (a deeper floor), `town`, `title`, `death`, `fell` or `dive_end`; `game_s` in
    game seconds; `kills_by` `{type_id: n}`; `gear_broke` a list of slots; amounts as whole numbers. A visit cut
    off by quitting writes none.
    `gear_break {slot, form, floor}`; `spend {what, cost, bank_after, next_chaos}`; `lord_crowned {type, affix,
    floor, embers}`; `rest {floor}`.
    `hit_taken` gains `"dot": true` for damage over time (absent otherwise). `death` gains `cause`,
    `had_weapon`, `killer_type` (the foe's `type_id`, `""` when no foe) and `lord` (bool).
  - `var Dungeon.tally: Dictionary` and `func Dungeon.close_visit(why: String) -> void` (writes `floor_exit`
    once; a second call does nothing). `Main` calls it on the level it leaves; `on_hero_death` and `hero_fell`
    call it when no hero is left alive.
  - `Save.spend(amount: int, what: String = "other") -> bool`; callers pass `"stars"`, `"apothecary"` or
    `"forge"`. Nothing else in `spend` changes in this task.
  - `src/core/Tune.gd`: `extends RefCounted`; a header saying what lives here and what does not (Decision 5);
    `const FOE_SCALE := {"hp_per_level": 0.25, "dmg_per_level": 0.13, "xp_per_level": 0.2, "embers_per_level":
    0.15, "heat_hp": 0.5, "heat_embers": 0.1, "chaos_dmg": 0.08}`. `Enemy.setup` reads these in place of its
    literals.
  - `BalanceRules.gd`: `all(bot)`, `_ok`, `_fresh` as in `FightRules`, lines `BALANCE TEST <name>: ... ->
    ok|FAILED`, summary `BALANCE TEST all: <n> run, <k> failed -> ok|FAILED`. Scene `balancerules` in AutoBot.
    `tools/ci/balance_test.sh` and `balance_mutants.txt` as `fight_test.sh` and its list (`BALANCE TEST
    everything`, `BALANCE TEST mutants`).

- [ ] **Step 1: Tests in `PlayLogRules` first:**
  - `floor_exit`: on the scene's floor, three goblins spawned beside the hero and killed by the hero (damage
    through their own `take_damage` with the hero as source), the hero takes two blows of 5 from a goblin, drinks
    one flask, then `enter_hub(false)`. The log gains exactly one `floor_exit` line: `why` `town`, `kills` 3,
    `kills_by` `{"goblin": 3}`, `flasks` 1, `taken` the health the hero lost to the two blows (rounded), and every
    field of the list present.
  - `dot_marked`: a burn on the hero; its first tick writes a `hit_taken` line with `"dot": true`; a blow writes
    one without it.
  - `spend_line`: `Save.spend(100, "stars")` with 300 banked writes `spend` with `what` `stars`, `cost` 100,
    `bank_after` 200.
  - `death_fields`: the `death` line of the scene's scripted life has `cause`, `had_weapon`, `killer_type` and
    `lord`.
- [ ] **Step 2: The first test of `BalanceRules`, `tune_foe`:** a goblin spawned at floor level 4, Heat 0, Chaos
  0 has `max_hp` 42.0 and `base_dmg` 9.73 (within 0.01) and `xp` and `ember_drop` by the same rule, and the line
  prints `Tune.FOE_SCALE`. A pin: seen FAILED under its mutant.
- [ ] **Step 3: Run `playlog_test.sh` and `balance_test.sh`.** Expected: the four play-log tests FAILED (no such
  line, no field); `BALANCE TEST tune_foe` FAILED at first only because `Tune.gd` does not exist yet (say so).
- [ ] **Step 4: Write it**: the lines, the tally, `close_visit`, `spend`'s `what`, `Tune.gd` and its read in
  `Enemy.setup`.
- [ ] **Step 5: Run** `playlog_test.sh`, `playlog_test.sh picture`, `balance_test.sh`, `python3
  tools/ci/report_test.py` (the report must still read a log with the new kinds: it counts them as unread until
  task 6), `selfplay_test.sh`. Expected: every one ok; the play log's count grows by 4.
- [ ] **Step 6: Mutants**: in `playlog_test.sh`, a kill counted twice in the tally (`floor_exit`), `flasks`
  dropped from the line (`floor_exit`), the `dot` field not written (`dot_marked`), `bank_after` taken before the
  spend (`spend_line`), `killer_type` not written (`death_fields`); in `balance_mutants.txt`, `hp_per_level` 0.25
  made 0.3 in `Tune.gd` (`tune_foe`). All killed.
- [ ] **Step 7: `docs_check.py`** gains one claim: `docs/DESIGN.md`'s scaling row says the health and damage per
  level that `Tune.gd`'s `FOE_SCALE` holds (read with a regular expression from `src/core/Tune.gd`). Seen FAILED
  with the row's number changed by hand, and put back. Documents, checks, commit.

### Task 6: The report's Balance section and the balance gate

Answers audit P5 parts 2 and 3. No number of play changes here.

**Files:**
- Create: `tools/ci/balance_runs.sh`, `tools/ci/balance_limits.txt`
- Modify: `tools/playlog_report.py` (a Balance section; the modes `--metrics` and `--gate`), `tools/ci/report_test.py`
  (cases), `tools/ci/selfcheck.sh` (a fourth test), `tools/ci/battery.sh` (`slow_parts`, header),
  `src/core/AutoBot.gd` (one line printed at the start of every self-played run)
- Modify: `README.md`, `docs/DESIGN.md` (a section "The balance gate"), `AI_HANDOFF.md` (the paragraph on
  `battery.sh slow`, a row "The balance gate", the rows "The play-log report" and the battery's selfcheck: counts)

**Interfaces:**
- Consumes: the lines of task 5; `life_begin`, `floor_enter`, `death`, `hit_taken`; `tools/ci/selfplay_test.sh`'s
  command line of one run; `report_test.py`'s `report(log)`, `section(text, heading)`, `ok(...)`.
- Produces:
  - `python3 tools/playlog_report.py <log>` prints, after its sections today, a section headed `Balance`: per
    floor the visits and the median of `game_s`, `kills`, `taken`, `flasks`, `embers_gained` and `embers_lost`
    of its `floor_exit` lines; damage taken per game minute; deaths by killer and by life (first life of the
    session, later lives); the share of damage taken with no foe behind it (`by` `the world`).
  - `python3 tools/playlog_report.py --metrics` lists the gate's metrics, one a line. `python3
    tools/playlog_report.py --gate <limits file> <log>...` reads one self-played run a log; the file's name tells
    its kind (`nat_`, `jump_` or `heat_` before the tag). It prints `BALANCE RUN <metric>: <measured> (limit <op>
    <value>, over <runs>) -> ok|FAILED` for each limit and `BALANCE RUN all: <n> limits, <k> failed ->
    ok|FAILED`; exit 0 only when all are ok. A log without a `quit` line is a cut run:
    `BALANCE RUN <file>: cut short, not counted -> FAILED`, which also fails `all`.
  - The metrics (lives in order of `life_begin` within one log; floors 1-based in the names, 0-based in the log):
    `first_life_deepest` (nat: median over runs of the deepest floor the first life entered, at least);
    `later_deaths_shallow` (nat and heat: share of the deaths of second and later lives that were on floor 0 or 1,
    at most); `later_deaths_to_lords` (all: share of later lives' deaths with `lord` true, at most);
    `top_killer_share` (all: the largest share of all deaths by one kind of killer, every `golem_*` counted as one
    kind, at most); `unnamed_deaths` (all: share of deaths whose killer is `the dark`, `poison, fire or folly` or
    empty, at most); `f2_f1_damage` (nat: damage taken per game minute on floor 1 over that on floor 0, from
    `floor_exit`, at most); `death_streak` (all: the longest row of deaths in one run to the same `killer_type`,
    at most); `nightfox_knight_deaths` (nat: mean deaths a Nightfox run over mean deaths a Knight run, at most).
  - `tools/ci/balance_limits.txt`: one limit a line, `<metric>|<op>|<value>|<source>` where op is `>=` or `<=`
    and source says where the value came from. The provisional values, from the audit's targets:
    `first_life_deepest >= 3`, `later_deaths_shallow <= 0.75`, `later_deaths_to_lords <= 0.20`,
    `top_killer_share <= 0.25`, `unnamed_deaths <= 0.10`, `f2_f1_damage <= 1.6`, `death_streak <= 2`,
    `nightfox_knight_deaths <= 1.5`, each with source `provisional: balance audit 10 December`.
  - `tools/ci/balance_runs.sh`: no argument plays the audit's ten runs one after another, each with
    `selfplay_test.sh`'s command line and a wall-clock limit of `secs/2 + 300`: `nat_k201 201 900`, `nat_n203 203
    900 --at-being=nightfox`, `nat_u205 205 900 --at-being=unwritten`, `nat_k202 202 900`, `nat_n204 204 900
    --at-being=nightfox`, `nat_u206 206 900 --at-being=unwritten`, `jump_k207 207 600 --at-floor=3`, `jump_n208
    208 600 --at-floor=4 --at-being=nightfox`, `jump_u209 209 600 --at-floor=5 --at-being=unwritten`, `heat_k210
    210 600 --at-heat=2`. After each it copies the play log, whose absolute path the bot prints at the start of
    the run (`[AT] play log: <path>`), to `<CI_OUT>/balance/<tag>.jsonl`, and prints `BALANCE RUN <tag>: exit
    <rc>, <secs> s -> ok|FAILED` (FAILED on a script error or no `done:` line). Then it runs the gate over the
    ten logs. `balance_runs.sh check <dir>` runs only the gate over the logs in a folder. About 35 minutes.
  - `battery.sh slow` gains `part "BALANCE RUN all" tools/ci/balance_runs.sh`.
  - `selfcheck.sh` test `limits`: every line of `balance_limits.txt` names a metric that `--metrics` lists, has an
    op of `>=` or `<=`, a number and a source. `SELF TEST all: 4 run`.

- [ ] **Step 1: Cases in `report_test.py` first**: `balance_section` (a made-up log of two floor visits: the
  section shows their medians and a damage per minute computed by hand in the case); `gate_metrics` (three
  made-up runs, one each of nat Knight, nat Nightfox, jump: each metric's measured value equals the case's own
  count); `gate_limit` (a limits file one of whose limits the runs miss: that line FAILED, `all` FAILED, exit 1;
  with that limit loosened, all ok, exit 0); `gate_cut_run` (a run without `quit`: named, not counted, `all`
  FAILED). And the selfcheck test `limits` with a limits file naming `no_such_metric`.
- [ ] **Step 2: Run** `python3 tools/ci/report_test.py` and `bash tools/ci/selfcheck.sh`. Expected: the four
  cases FAILED (no section, no mode) and `SELF TEST limits` FAILED.
- [ ] **Step 3: Write** the section, the two modes, the limits file, the runner, the bot's line, the selfcheck
  test, the battery's slow part.
- [ ] **Step 4: Run the Python checks and `selfcheck.sh`.** Expected: `REPORT TEST all: 22 run, 0 failed -> ok`
  (18 + 4), `SELF TEST all: 4 run, 0 failed -> ok`.
- [ ] **Step 5: The gate against the game as it is today.** `/home/claude/audit/lock_run.sh
  tools/ci/balance_runs.sh` on this task's commit (no balance has changed yet). Expected: ten runs ok, then
  `BALANCE RUN all: 8 limits, <k> failed -> FAILED` with at least `later_deaths_shallow` FAILED (the audit
  measured 0.96) and, by the audit, `later_deaths_to_lords`, `top_killer_share`, `unnamed_deaths`,
  `f2_f1_damage` and `death_streak` too. Keep the ten logs in `/home/claude/tmp/bal_6/before/`; the report quotes
  every `BALANCE RUN` line and sets each value beside the audit's.
- [ ] **Step 6: Documents** (`docs/DESIGN.md` "The balance gate": what each metric is, that the bot is a floor for
  difficulty and not a player, and that the limits are provisional until task 13), checks, commit. The logs are
  not committed.

### Task 7: The Chaos Lord governor

Answers audit P1 and settles "Decisions waiting" 12 (Decision 1 above).

**Files:**
- Modify: `src/core/Tune.gd` (`LORD`), `src/autoload/Save.gd` (`add_chaos_lord` becomes `crown_or_feed`; new
  `strongest_lord_on`, `govern_lords`; the load path), `src/actors/Enemy.gd` (`setup`'s lord branch; new
  `crown`), `src/world/Dungeon.gd` (`on_hero_death`, `on_enemy_death`'s champion branch, `_world_memory`),
  `src/core/Main.gd` (`enter_floor`: the toast), `src/ui/Hud.gd` (`_draw_map`: the mark)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `tools/ci/docs_check.py` (one claim),
  `docs/DESIGN.md` ("Hidden rules": Chaos Lords), `AI_HANDOFF.md` (counts)

**Interfaces:**
- Consumes: `Save.world["chaos_lords"]`, `Save.lords_on(floor)`, `Save.world["boss_hoard"]`, `Enemy.is_lord`,
  `Enemy.is_champion`, `Enemy.is_boss`, `Enemy.lord`, `Enemy.held_embers`, `Enemy.affix`, `Enemy.AFFIXES`,
  `G.chaos_lord_name`, `Main.toast`, `Dungeon.rooms`, `PlayLog.event("lord_crowned", ...)` (task 5).
- Produces:
  - `const LORD := {"max_per_floor": 2, "hp_base": 2.2, "hp_fed": 0.6, "dmg_base": 1.3, "dmg_fed": 0.1,
    "fed_per": 500.0, "fed_cap": 2.0, "crown_hp": 1.5, "crown_hp_elite": 1.25, "scale": 1.25, "xp": 5.0}`.
  - `static func Dungeon.lord_fate(killer: Enemy, lords_here: int) -> String`: `"hoard"` for a boss or a
    champion, `"grow"` for a lord, `"corpse"` for a fallen body, `"feed"` when the floor holds `max_per_floor`
    lords, else `"crown"`. `on_hero_death` follows it. `"hoard"` adds the embers to `boss_hoard[boss_id]` for a
    boss and to `boss_hoard["champ_f<floor>_c<cycle>"]` for a champion, which the champion drops when it dies.
    `"feed"` adds the embers and one kill to `Save.strongest_lord_on(floor)` (and to its node if it stands on
    this floor), and the fate says so ("%s takes your %d embers to %s.").
  - `Save.crown_or_feed(lord: Dictionary) -> Dictionary` (the record that took the death: the new lord, or the
    strongest when the floor is full); `Save.strongest_lord_on(floor: int) -> Dictionary` (most embers, then most
    kills; `{}` when none); `Save.govern_lords() -> void` (a floor holding more than `max_per_floor` keeps its
    strongest two, which take the others' embers and kills; called when a save is read).
  - `Enemy.setup`'s lord: health ×(`hp_base` + `hp_fed` × fed), damage ×(`dmg_base` + `dmg_fed` × fed), fed =
    `min(embers / fed_per, fed_cap)`; an affix still takes none of the elite's multipliers.
    `func Enemy.crown(lord: Dictionary) -> void`: the crowning in the session where it kills (the code now in
    `on_hero_death`), health ×`crown_hp`, or ×`crown_hp_elite` for an elite.
  - A room a lord stands in gets `"lord": <its name>`; the map draws a red dot (radius 5 px) at that room's
    centre whether or not it was found; entering a floor with lords toasts `"<name> waits in <floor>."`, one
    toast for all, names joined by `", "`.

- [ ] **Step 1: Tests in `BalanceRules`:** `lords_capped` (three `crown_or_feed` on floor 1 by three kinds with
  100, 300 and 50 embers: two lords on floor 1, and the strongest holds 350 or 400 as the rule says, written
  out in the test); `no_champion_lord` (`lord_fate` of a spawned Gloom Champion is `hoard`, of the Warden
  `hoard`, of a goblin with two lords here `feed`, with one `crown`); `lord_strength` (goblin lords at the
  floor's level with 0, 500, 1,000 and 2,000 embers: health over a plain goblin's at that level 2.2, 2.8, 3.4,
  3.4 and damage 1.3, 1.4, 1.5, 1.5, within 0.01); `elite_lord_affix` (a lord with affix `burning`: its name
  carries the label, its `on_hit_effect` is the affix's, its health ratio 2.2); `crown_in_session` (`crown` on a
  plain goblin ×1.5, on an elite ×1.25); `old_lords_merged` (four lords on floor 1 in `Save.world`,
  `govern_lords()`: two left, embers and kills summed into them); `champ_hoard` (a champion that dies with 120
  in its hoard drops 120 more embers than its own).
- [ ] **Step 2: Run `balance_test.sh`.** Expected: all seven FAILED (no function; ratios 2.6 and 3.6).
- [ ] **Step 3: Write it.** `on_hero_death` writes `lord_crowned` only for a real crowning.
- [ ] **Step 4: Run `balance_test.sh`, `save_test.sh` (the save's own suite reads lords) and `selfplay_test.sh`.**
  Expected: `BALANCE TEST all: 8 run, 0 failed -> ok`; the others ok.
- [ ] **Step 5: Mutants**: `max_per_floor` 2 made 9 (`lords_capped`); the champion case taken out of `lord_fate`
  (`no_champion_lord`); `hp_base` 2.2 made 2.6 (`lord_strength`); `if not opts.has("lord"):` made `if true:` in
  `Enemy.setup` (`elite_lord_affix`); `crown_hp_elite` used for every foe (`crown_in_session`); the call of
  `govern_lords()` on load deleted (`old_lords_merged`); the champion's hoard not dropped (`champ_hoard`).
- [ ] **Step 6: `docs_check.py`**: "at most N lords a floor" and the ×2.2 in `docs/DESIGN.md` against `Tune.LORD`.
  `docs/DESIGN.md` gets the in-session ×1.5 / ×1.25 the audit found missing. Checks, commit.

### Task 8: The Emberbrand comes back; the Warden waits for it

Answers audit P2. Touches "Decisions waiting" 5 (Decision 2 above).

**Files:**
- Modify: `src/core/Tune.gd` (`SWORD`), `src/autoload/G.gd` (`BEINGS`: `dmg`), `src/actors/Hero.gd`
  (`recompute`), `src/world/Dungeon.gd` (`_world_memory`: the sword; new `sword_here`), `src/actors/Enemy.gd`
  (`setup` for the Warden; `_check_phase` reads the instance's thresholds; one new variable), `src/ui/Hud.gd` (the
  boss bar's line)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `tools/ci/docs_check.py`,
  `docs/DESIGN.md` ("Hidden rules": rediscovery; "Numbers": Emberbrand, Hero level; "Bosses"), `docs/EFFECTS.md`
  and `README.md` (every ×1.6 of the sword), any test that pins ×1.6 or a being's `dmg`, `AI_HANDOFF.md`

**Interfaces:**
- Consumes: `Save.world["weapon"]` (`state`, `floor`, `misses`), `Hero.has_weapon`, `Hero.base_dmg`,
  `Dungeon._weapon_shrine(p)`, `Enemy.def["phases"]`, `Level.heroes`.
- Produces:
  - `const SWORD := {"mult": 1.35, "chance": 0.35, "luck": 0.07, "sure_after": 2, "warden_hp": 0.75,
    "warden_phase": 0.35}`; `G.BEINGS` `dmg`: Knight 18.7, Nightfox 13.75, Unwritten 15.4.
  - `static func Dungeon.sword_here(weapon: Dictionary, floor_index: int, luck: float, roll: float) -> bool`:
    true on the floor where it was lost (`weapon.get("floor", -9)`), true after `sure_after` dry floors, else
    `roll < chance + luck × luck_per`. `_world_memory` uses it with `G.rng.randf()`.
  - `var Enemy.phases: Array` (copied from `def` at setup); the Warden, when no living hero has the Emberbrand
    at setup, has health ×`warden_hp`, `phases` `[warden_phase]` and `bar_note` "The Warden underestimates you.",
    which the boss bar draws under his title.

- [ ] **Step 1: Tests:** `sword_ratio` (one hero recomputed with and without the sword: `base_dmg` ratio 1.35
  within 0.001; the Knight's without it at level 1 is 18.7); `sword_here` (home floor with roll 0.99 true; misses
  2 on another floor true; misses 1, roll 0.5, luck 0 false; roll 0.3 true; a record without `floor` and misses 0,
  roll 0.99, false); `warden_gate` (the Warden spawned with the hero sword-less and with it: health ratio 0.75,
  `phases` `[0.35]` and `[0.5]`, `bar_note` set only without).
- [ ] **Step 2: Run `balance_test.sh`.** Expected: the three FAILED (ratio 1.6; no function; ratio 1.0).
- [ ] **Step 3: Write it.** Find every place a test or document says ×1.6 or a being's old `dmg`
  (`grep -rn "1\.6" src docs README.md` read by hand) and change those that mean the sword or the base.
- [ ] **Step 4: Run `balance_test.sh`, `gear_test.sh`, `fx_test.sh`, `knight_test.sh`, `selfplay_test.sh`.**
  Expected: `BALANCE TEST all: 11 run, 0 failed -> ok`; the others ok, any test changed for the new numbers
  named in the report.
- [ ] **Step 5: Mutants**: `mult` 1.35 made 1.6 (`sword_ratio`); the home-floor case taken out of `sword_here`
  (`sword_here`); `sure_after` 2 made 5 (`sword_here`); the Warden's gate made `if false:` (`warden_gate`).
- [ ] **Step 6: `docs_check.py`**: the sword's ×1.35, 35% and "two dry floors" in `docs/DESIGN.md` against
  `Tune.SWORD`. Documents, checks, commit.

### Task 9: Rooms by budget, foes by role

Answers audit P3, with the budget changed (Decision 4 above).

**Files:**
- Modify: `src/core/Tune.gd` (`ENCOUNTER`, `ROLES`), `src/world/Dungeon.gd` (`_spawn_all`; new static functions)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `docs/DESIGN.md` ("Encounter grammar"),
  `AI_HANDOFF.md`

**Interfaces:**
- Consumes: `Dungeon.ENCOUNTERS`, `Enemy.TYPES` (`hp`, `dmg`), `Dungeon.level_scale`, room `dist` and `kind`,
  `Dungeon.chaos()`, `Save.mode()`, `Save.world["seed"]`, `Save.world["cycle"]`.
- Produces:
  - `const ENCOUNTER := {"base": 3.0, "per_level": 1.0, "per_dist": 1.2, "dist_cap": 4, "over": 1.15,
    "floor_share": 0.6, "brute_from": 2, "brute_until": 4, "brute_dist": 3, "brute_chance": 0.5, "brute_over":
    1.25, "chaos_mode": 0.3, "chaos_point": 0.1, "fill": {"mine": "goblin", "cata": "imp", "root": "slime"}}`.
    `const ROLES := {<type_id>: "fodder" | "line" | "ranged" | "brute"}` for every type in `ENCOUNTERS` and
    every fill type: fodder goblin, slime, bat, imp, mosscap; ranged slinger, archer, cultist, skull, sporepod,
    wraith_archer, flame_warden, abbot; brute every `golem_*`, slime_behemoth, demon_lava, barkhulk,
    claude_knight, valkyrie; line every other.
  - `static func Dungeon.pack_threat(types: Array) -> float`: sum of base `hp` × sum of base `dmg` / 1000.
  - `static func Dungeon.room_budget(level_scale: int, dist: int, chaos_mode: bool, chaos_k: float) -> float`:
    `(base + per_level × (level_scale - 1) + per_dist × min(dist, dist_cap)) × (1 + chaos_mode × chaos_mode_k) ×
    (1 + chaos_point × chaos_k)`.
  - `static func Dungeon.plan_rooms(biome: String, level_scale: int, dists: Array, seed: int, chaos_mode: bool,
    chaos_k: float) -> Array`: one list of type ids for each entry of `dists`, from its own
    `RandomNumberGenerator` seeded with `seed`. For each room: the packs of the biome whose threat is at most
    `over` × budget are the candidates (none: the cheapest pack), drawn with weight equal to their threat; brute
    packs are not candidates while `brute_from <= level_scale < brute_until`, except that the first room with
    dist at least `brute_dist` rolls `brute_chance` once a floor and on success takes a brute pack whose threat
    is at most `brute_over` × its budget; below `brute_from` brutes are never candidates. Then the biome's fill
    foe is added while the threat with one more stays at most the budget.
  - `_spawn_all` calls it for the rooms it fills (seed: the world seed + floor × 7919 + cycle × 104729 + 31337;
    the Dive: its own rng's first draw) and keeps what it does today for the boss, the well's champion, the den,
    the elites, and the first rooms of floor 0 (`dist <= 1`: two goblins). The Chaos mode's copying of
    `list[0]`, `list[1]` and the random extra foes per Chaos point go: the budget carries both.

- [ ] **Step 1: Tests** (each over room dists `[1, 1, 2, 2, 3, 3, 4, 4]`, 200 seeds): `budget_rooms` (every floor
  of cycles 0 and 1, Normal: a room's threat is at most 1.15 × its budget, or 1.25 × for its brute room, and at
  least 0.6 × it; the line prints the highest and lowest ratio seen); `brute_once` (floors at levels 2 and 3: at
  most one brute room a floor, and at least one over the 200 seeds; floor level 1: none); `no_dead_packs` (over
  cycles 0 and 1, every pack of every biome chosen at least once on a floor of its biome); `roles_complete`
  (every type in `ENCOUNTERS` and every fill type has a role); `budget_extremes` (Chaos mode, Chaos 3, floor
  levels up to 14, and the Dive's level at depth 10: no room empty, none of more than 12 foes); `floor_follows_plan`
  (the floor the scene stands on: each room's foes, by `type_id`, are what `plan_rooms` gives for it).
- [ ] **Step 2: Run `balance_test.sh`.** Expected: the six FAILED (no such function).
- [ ] **Step 3: Write it.** If a room cannot reach 0.6 × its budget under these rules, stop and report the floor,
  the dist and the pack: that is a ruling, not a change of the test.
- [ ] **Step 4: Run `balance_test.sh`, `load_test.sh` in full (its eight self-played runs: 0 models read in the
  middle of play), `selfplay_test.sh`.** Expected: `BALANCE TEST all: 17 run, 0 failed -> ok`; the others ok.
- [ ] **Step 5: Mutants**: `over` 1.15 made 9.0 (`budget_rooms`); the brute rule taken out (`brute_once`); the
  fill loop deleted (`budget_rooms`, its lower bound); a role removed from `ROLES` (`roles_complete`);
  `_spawn_all` drawing from `G.rng` instead of the plan (`floor_follows_plan`).
- [ ] **Step 6: Documents** (`docs/DESIGN.md` "Encounter grammar": the budget, the roles, the fill and the one
  brute room on floors of level 2 and 3), checks, commit.

### Task 10: Armour that a player keeps up without being taught

Answers audit P4, items 1 to 4. Decision 8 stays waiting (Decision 3 above).

**Files:**
- Modify: `src/core/Tune.gd` (`UPKEEP`), `src/autoload/Save.gd` (`spend`, `begin_life`), `src/core/Gear.gd`
  (`take_blow`: one parameter; new `rise_patch`), `src/actors/Hero.gd` (`_gear_soak`; new `rest`),
  `src/ui/Screens.gd` (the well's Rest), `src/core/Main.gd` (`enter_hub`: the toast)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `docs/ARMOUR.md` (by `geardump` if it
  makes the changed rows, else by hand), `docs/DESIGN.md` ("Armour"), `AI_HANDOFF.md`

**Interfaces:**
- Consumes: `Save.spend(amount, what)` (task 5), `Gear.state(being)`, `Gear.dur_max(slot, form)`,
  `Gear.broken(st, slot)`, `Gear.take_blow(being, st, dmg, heavy, roll, aim)`, `Gear.PATCH`, `Gear.worn_name`,
  `Gear.gift_text`, `Hero.patch_gear() -> String`, `Hero.refill()`, `Dungeon.level_scale`.
- Produces:
  - `const UPKEEP := {"rise_patch": 0.3, "wear_depth": 0.13}`.
  - `Save.spend(amount, "forge")` adds to `spent_total` (the town's tiers) and nothing to `spent_window`,
    `next_chaos` or `next_luck`.
  - `Gear.take_blow(being, st, dmg, heavy, roll, aim: String = "", depth_k: float = 1.0) -> Dictionary`: the
    wear is multiplied by `depth_k`. `Hero._gear_soak` passes `1.0 / (1.0 + wear_depth × (level.level_scale -
    1))` (1.0 in the town).
  - `static func Gear.rise_patch(st: Dictionary) -> int`: every broken piece worn gets `rise_patch` of its
    durability; returns how many. `Save.begin_life` calls it for the being's set, a companion's too.
  - `func Hero.rest() -> void`: `refill()`, then `patch_gear()` when the hero wears armour and is not in the Dive;
    the well's Rest calls it for both heroes. The separate patch button stays.
  - Entering the town with a broken piece worn toasts `"<piece> is broken: <gift> is gone until the Armourer
    mends it."` for the first broken piece (`Gear.SLOTS` order).

- [ ] **Step 1: Tests:** `wear_by_depth` (the same blow and roll through `take_blow` with the `depth_k` of level 1
  and of level 10: wear ratio `1 / (1 + 0.13 × 9)` within 0.001; and a hero's real blow on a floor of level 4
  wears by the same rule); `forge_no_chaos` (`spend(200, "forge")` leaves `next_chaos` and `spent_window`; then
  `spend(200, "stars")` raises them; `spent_total` grew by 400); `rise_patched` (the chest broken, a new life of
  that being: chest durability 0.3 × its maximum, whole pieces untouched); `rest_patches` (the worst piece at
  10%: `hero.rest()` leaves it patched as `patch_gear` does, and health full); `broken_toast` (`enter_hub(false)`
  with the head broken: the HUD's toasts hold the head's name).
- [ ] **Step 2: Run `balance_test.sh`.** Expected: the five FAILED.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run `balance_test.sh` and `gear_test.sh`** (and its mutants: wear numbers moved). Expected:
  `BALANCE TEST all: 22 run, 0 failed -> ok`; the armour ok, any of its expectations changed by the depth rule
  named.
- [ ] **Step 5: Mutants**: `"forge"` no longer exempt (`forge_no_chaos`); `depth_k` ignored in `take_blow`
  (`wear_by_depth`); `rise_patch` 0.3 made 0.0 (`rise_patched`); the patch in `Hero.rest` deleted
  (`rest_patches`); the toast's call deleted (`broken_toast`).
- [ ] **Step 6: Documents, checks, commit.**

### Task 11: Deaths you can read, and mercy for a streak

Answers audit P10 and P7 (Decision 8 above).

**Files:**
- Modify: `src/core/Tune.gd` (`SELF_HARM`, `MERCY`), `src/actors/Actor.gd` (`add_status` keeps the source's
  name; new `blame`; `last_hit_opts`), `src/world/Level.gd` (`ignite`: one parameter), `src/world/Breakable.gd`
  (`light_fuse`, the blast), `src/world/Zone.gd` (`detonate`, the tick's opts), `src/actors/Hero.gd` (the two
  calls of `ignite`: the Emberbrand's hit and the Cinderstorm; `recompute`), `src/world/Dungeon.gd`
  (`on_hero_death`, `hero_fell`), `src/autoload/PlayLog.gd` (`hero_hit`: `by` from `blame`),
  `src/autoload/Save.gd` (the streak), `src/core/Main.gd` (`enter_floor`: passing ends the streak; the rise
  lines)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `docs/DESIGN.md` ("Hidden rules": the
  mercy beside the hidden resist), `AI_HANDOFF.md`

**Interfaces:**
- Consumes: `Status.DEFS[id]["name"]`, `Actor.statuses[id]["src"]`, `Breakable._lit_by`, `Zone.effect`,
  `Dungeon.on_hero_death` (task 7's form), `Save.end_life`, `Hero.max_flasks`, `Hero.resist`,
  `Main.begin_life` (its rise lines).
- Produces:
  - `const SELF_HARM := {"own_spark": 0.5}`; `const MERCY := {"resist": 0.05, "flasks": 1, "steps": 3}`.
  - `Level.ignite(pos, radius, by = null, auto: bool = false) -> int`; the Emberbrand's hit (`Hero.gd:752`) and
    the Cinderstorm (`Hero.gd:871`, `:888`) pass `auto = true`. A keg or a spore cloud so lit hurts the hero who lit it by `own_spark` of what it would,
    and never kills him (`nonlethal`). A keg struck on purpose is as before.
  - `Actor.add_status` keeps `"by"` (the source's `display_name`, or `""`) with the status. A tick passes
    `{"dot": true, "status": id, "by": ...}`; a zone's tick `{"dot": true, "zone": effect}`; a keg's blast
    `{"keg": true}`. `var Actor.last_hit_opts: Dictionary` is set before `damaged` is emitted.
  - `func Actor.blame(source, opts: Dictionary) -> String`: a foe's `display_name` (its summoner's, as
    `on_hero_death` does); `"your own spark"` when the source is this hero; `"<status name> (from <by>)"`, or the
    status name alone, for a tick; `"burning ground"`, `"a spore cloud"`, `"a chilling mist"` and so on by zone
    effect (a table beside it, every effect a zone can have); `"a keg"`; `"a spike trap"` for `cause` `spikes`.
    Never `"the dark"` or `"poison, fire or folly"`. `on_hero_death` and `PlayLog.hero_hit` use it; embers still go
    to a foe only when the killer is a living foe, as today.
  - `Save.meta["mercy"] = {"floor": int, "deaths": int}`: a death on the floor of the streak adds one, a death on
    another floor starts it at 1 there; entering a deeper floor (`Main.enter_floor`) ends it.
    `func Save.mercy_steps() -> int` (`min(deaths, steps)`, 0 without a streak). `Hero.recompute` adds `resist ×
    steps` to the resist (under the 80% cap) and `flasks × steps` to `max_flasks`, not in the Dive. The rise
    lines gain, when steps > 0: `"The ash remembers: +%d%% resist, +%d flask%s until you pass %s."`.

- [ ] **Step 1: Tests:** `own_spark` (a keg beside a hero at 10% health lit through `level.ignite(.., hero,
  true)`: alive, at least 1 health, and the health lost half (within 5%) of what a keg lit by
  `light_fuse(hero)` costs a second hero at full health at the same distance); `named_deaths` (on the hero:
  `blame` for a burn laid by a Horned Skull that has since been freed is `"Burning (from the Horned Skull)"`; for
  `{"cause": "spikes"}`, `{"dot": true, "zone": "burn"}`, `{"keg": true}` with the hero as source, and a burn
  laid by nothing: none is `the dark`, `poison, fire or folly` or empty); `mercy_streak` (three deaths noted on
  floor 1: steps 3; a recomputed hero's resist is 0.15 more and `max_flasks` 3 more than with none; a fourth
  death: still 3); `mercy_ends` (a streak on floor 1, then `enter_floor(2)`: steps 0; a streak on floor 1, then a
  death on floor 0: deaths 1, floor 0); `mercy_said` (with steps 2 on floor 1, the rise lines hold "+10% resist,
  +2 flasks until you pass Gloomvein Mines").
- [ ] **Step 2: Run `balance_test.sh`.** Expected: the five FAILED.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run `balance_test.sh`, `fight_test.sh`, `fx_test.sh`, `playlog_test.sh`, `save_test.sh`.**
  Expected: `BALANCE TEST all: 27 run, 0 failed -> ok`; the others ok.
- [ ] **Step 5: Mutants**: the `nonlethal` of the own spark dropped (`own_spark`); `"by"` not kept by `add_status`
  (`named_deaths`); `steps` 3 made 9 (`mercy_streak`); the end of the streak in `enter_floor` deleted
  (`mercy_ends`); the rise line's call deleted (`mercy_said`).
- [ ] **Step 6: Documents, checks, commit.**

### Task 12: Every mark works on everyone; the Nightfox's own tune

Answers audit P8 (Decision 10 above).

**Files:**
- Modify: `src/core/Tune.gd` (`MARKS`), `src/actors/Status.gd` (`fracture`, `wither`), `src/actors/Actor.gd`
  (`take_damage`: Fractured), `src/actors/Enemy.gd` (what it deals: Withered), `src/actors/Hero.gd` (`_strike`:
  the marks; `_try_dodge`: the Nightfox's roll), `src/autoload/G.gd` (`BEINGS` nightfox `hp`),
  `src/autoload/Stars.gd` (`MINOR_VALUE` `lifesteal`)
- Modify: `src/core/BalanceRules.gd`, `tools/ci/balance_mutants.txt`, `docs/EFFECTS.md` (two rows),
  `docs/DESIGN.md`, `README.md` (the Nightfox's numbers if stated), any test that pins the Nightfox's 90 health
  or the roll's 0.42 for her, `AI_HANDOFF.md`

**Interfaces:**
- Consumes: `Enemy.status_immune(id)`, `Status.DEFS`, `Hero._strike`, `Hero.being`, `Enemy.SHRUGS`/`MATS`.
- Produces:
  - `const MARKS := {"fracture_taken": 0.10, "fracture_s": 4.0, "wither_dealt": 0.15, "wither_s": 4.0,
    "nightfox_roll_s": 0.48}`.
  - `Status.DEFS["fracture"]`: name "Fractured", kind `mark`, bad, icon 11 (Sundered's cell), a bone-white
    colour, fx `st_weak`. `Status.DEFS["wither"]`: "Withered", kind `mark`, bad, icon 12 (Cursed's cell), an
    ash-green colour, fx `st_curse`. Neither stacks.
  - Where a hero's blow would bleed a foe that shrugs off bleed, it fractures it instead (if it does not shrug
    off `fracture`); where the Unwritten's burst would poison a foe that shrugs off poison, it withers it. Ghosts
    shrug off both (their `SHRUGS`). A Fractured actor takes ×1.10; a Withered foe deals ×0.85.
  - The Nightfox: `hp` 100; her roll is untouchable for 0.48 s (the others 0.42). `lifesteal` 2.0 a kill.

- [ ] **Step 1: Tests:** `fracture_mark` (a skeleton struck by a Nightfox crit: `fracture`, no `bleed`; a blow of
  100 on it then deals 110 within 0.5); `wither_mark` (a golem in the Unwritten's burst: `wither`, no `poison`;
  its next blow on a test dummy deals 0.85 of what it did before); `ghost_shrugs` (a ghost struck by both: neither
  mark); `flesh_still_bleeds` (a goblin struck by a Nightfox crit bleeds, no `fracture`: a pin, seen FAILED under
  its mutant); `nightfox_tune` (the Nightfox's level-1 `max_hp` 100; after `_try_dodge` her `invulnerable` 0.48,
  the Knight's 0.42; `Stars.MINOR_VALUE["lifesteal"]` 2.0).
- [ ] **Step 2: Run `balance_test.sh`.** Expected: four FAILED, `flesh_still_bleeds` ok.
- [ ] **Step 3: Write it.**
- [ ] **Step 4: Run `balance_test.sh`, `fx_test.sh` (the effects census sees the two new statuses' effects, which
  exist already), `screens_test.sh` (the HUD's status icons), `gear_test.sh`.** Expected: `BALANCE TEST all: 32
  run, 0 failed -> ok`; the others ok, any test changed for the Nightfox's numbers named.
- [ ] **Step 5: Mutants**: the fracture branch made `if false:` (`fracture_mark`); `fracture_taken` 0.10 made 0.0
  (`fracture_mark`); the wither branch made `if false:` (`wither_mark`); ghosts' shrug of `fracture` removed
  (`ghost_shrugs`); the fracture branch taken for every foe (`flesh_still_bleeds`); `nightfox_roll_s` used for
  every being (`nightfox_tune`).
- [ ] **Step 6: Documents, checks, commit.**

### Task 13: The campaign again, and the gate's limits from it

Answers the controller's scope item 4 and audit P5's "retune from measured runs".

**Files:**
- Modify: `tools/ci/balance_limits.txt`, `docs/DESIGN.md` ("The balance gate": the measured table),
  `AI_HANDOFF.md` (the row "The balance gate"), `README.md` if it states a limit

**Interfaces:**
- Consumes: `tools/ci/balance_runs.sh` and `check <dir>`, `python3 tools/playlog_report.py --gate`, the logs of
  task 6 in `/home/claude/tmp/bal_6/before/`.
- Produces: limits each with source `measured 2026-12-<day>, two passes, <measured worst> plus <margin>`.

- [ ] **Step 1: Two passes.** `/home/claude/audit/lock_run.sh tools/ci/balance_runs.sh` twice on the branch's
  head, the logs of each kept (`/home/claude/tmp/bal_13/pass1`, `pass2`). Expected: twenty runs ok. Note each
  metric's value in each pass.
- [ ] **Step 2: Set the limits.** For an "at most" limit: the worse of the two passes plus a margin (0.10 for a
  share, 0.15 for a ratio, 1 for `death_streak`), and never above the provisional value. For "at least": the
  worse pass less nothing, and never below the provisional value. A metric whose measured value is past its
  provisional limit: stop and report it with the two values; the controller decides.
- [ ] **Step 3: Run the gate on the new limits:** `balance_runs.sh check` over pass 1 and over pass 2 (each ok),
  then `balance_runs.sh check /home/claude/tmp/bal_6/before` (the game before this plan). Expected: `BALANCE RUN
  all: ... -> ok` twice, and `-> FAILED` on the old game with `later_deaths_shallow` among the failures.
- [ ] **Step 4: The whole battery** under one lock: `tools/ci/battery.sh full`, then `slow` (it plays the gate a
  third time). Expected: `BATTERY ok` both times.
- [ ] **Step 5: Documents.** `docs/DESIGN.md`, "The balance gate": a table of each metric, the audit's value, the
  two passes and the limit. `AI_HANDOFF.md`'s row. Checks, commit. The report sets the audit's section 2 numbers
  beside the new ones (deaths per run by being, later lives' deepest floor, deaths to lords, unnamed deaths,
  F2's damage per minute over F1's, every piece broken at the end).

## Self-review (done once, by the planner)

- **Coverage:** bug hunt I1 (task 1), I2 (3), I3 and I4 (4), I5 (1), M1 (1), M2 (2), M3 (2), M4 (3), M5 (2), M6
  (2), M7 (1), M8 (4), M9 (3). Audit P1 (7), P2 (8), P3 (9), P4 items 1 to 4 (10), P5 (5, 6, 13), P6 (5, then
  7 to 12), P7 (11), P8 (12), P10 (11); P9 out. Decision 12 settled (7); 5 and 8 left open with what changes.
  The gate seen FAILED on the game of today (task 6 step 5, and again task 13 step 3).
- **Names used across tasks:** `FightRules._fresh` (1, used by 2 to 4), `BalanceRules._fresh` (5), `Save.spend(amount,
  what)` (5, used by 10), `Dungeon.close_visit` and the tally (5), `Dungeon.on_hero_death` reshaped by 7 and read
  by 11, `Tune.FOE_SCALE`, `LORD`, `SWORD`, `ENCOUNTER`, `ROLES`, `UPKEEP`, `SELF_HARM`, `MERCY`, `MARKS`, each
  added by one task.
- **Counts:** `FIGHT TEST all` 5, 10, 13, 18; its mutants 6, 11, 14, 19. `BALANCE TEST all` 1, 8, 11, 17, 22,
  27, 32. `REPORT TEST all` 22. `SELF TEST all` 4. If a task's suite runs another number, its report says why.

## Closing note (11 December 2026)

Done: all thirteen tasks, and three added (5b the world stops under a pausing menu; 12b the Crimson Ascendant's
own tune; 13b a pit's corpse capped at a fed lord's strength). Final whole-branch review: nothing above minor.
`BATTERY full` ok on the merged head; the balance gate ok on four of five campaigns (the fifth found the corpse
loop, fixed by 13b). What was set aside: `docs/reviews_2026-12-10/deferred.md`. The log: `AI_HANDOFF.md`, 10–11
December.
