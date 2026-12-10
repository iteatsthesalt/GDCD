# ASHROOT bug hunt, 10 December 2026 (main d4d7c77)

Read-only. Nothing in the project was changed (`git status` is clean after the hunt). Things already in
`AI_HANDOFF.md`, `docs/reviews_2026-12-0*/deferred*.md` and the earlier bug hunt are left out. Line numbers are
those of d4d7c77.

## What was run

All Godot runs went through `/home/claude/audit/lock_run.sh`. The self-played runs use the exact command line of
`tools/ci/selfplay_test.sh`'s `play()` (speed 5, `--at-debug`), but under a longer timeout (`runs.sh`): the
runner's `secs/5 + 180` is too short for 600 game seconds on this machine when another agent is using it too.

| Seed | Game s | Arguments | Script errors | ERROR / WARNING lines | Other |
|---|---|---|---|---|---|
| 101 | 600 | (mortal Knight) | 0 | 0 / 0 | 2 lives, 1 death; one `POSE CHECK FAILED` (see M8) |
| 102 | 600 | `--at-chaos` | 0 | 0 / 0 | 3 lives, 6 deaths: the Nightfox partner was Sable I to IV inside one Knight life (see I4) |
| 103 | 500 | `--at-dive` | 0 | 0 / 0 | three Dives, clean |
| 104 | 600 | `--at-being=nightfox --at-heat=2` | 0 | 0 / 0 | 6 deaths, all to the Pit Warden (already "Decisions waiting" 5) |
| 105 | 600 | `--at-floor=4 --at-god --at-chaos --at-being=unwritten` | 0 | 0 / 0 | reached the Root Throne, cycle 2, floors I to III again; clean |

Every run ended with `LOAD TEST play: 0 models read ... -> ok` and `EXIT TEST hushed ... -> ok`, 0 bad camera views,
no orphan nodes. Logs: `/home/claude/tmp/bughunt/logs/`.

Three probes (scenes outside the project, run as `godot --headless --path <project> <probe>.tscn -- --autotest` so
the autoloads exist; they change nothing in the project):

- `probe.tscn` / `probe.gd` (log `probe.log`): bare `Hero` objects, `take_damage` called directly. The script
  errors in that log are the probe's own (bare heroes have no model or lantern); the `PROBE` lines are the result.
- `probe_swap.tscn` / `probe_swap.gd` (log `probe_swap.log`): the real game, Chaos mode as the Unwritten.
- `probe_pad.tscn` / `probe_pad.gd` (log `probe_pad.log`): a controller's B button in play (no defect, see the end).

## Counts

Critical 0 · Important 5 · Minor 9

## Important

### I1. The two safety nets are judged before the damage multipliers: "never kills you" kills, and Kindled Heart is spent and the hero dies anyway
`src/actors/Hero.gd:1012-1013` and `:1018-1024` (in `modify_incoming`), against `src/actors/Actor.gd:531-541`.

- `Actor.take_damage` calls `modify_incoming` first and only then applies Sundered (×1.25), Enraged (×1.15) and the
  shatter of a frozen body (×1.5). Hero's `modify_incoming` caps a `nonlethal` blow at `hp - 1` and decides Kindled
  Heart on the damage before those multipliers.
- So (a) a spore cloud lit by your own fire (`Zone.detonate`, `src/world/Zone.gd:224-226`, "your own spark never
  kills you outright") kills a Sundered or frozen hero; (b) Kindled Heart ("once per life, a killing blow leaves you
  at 1 health") triggers, is used up, and the hero still dies when Sundered or frozen, because `(hp - 1) × 1.25 ≥ hp`
  for any hp ≥ 5; (c) a blow that is lethal only after the ×1.25 never asks Kindled Heart at all.
- Sundered is common on the hero: the hex bolts of the Gloam Cultist, the Spore Abbot and the Mycelial
  Warden carry `weak` (`Enemy.gd:27-28`, used at `:156`, `:205`, `:211`), and weak zones apply it; frozen comes from Rimebound elites and three chill stacks.
- Probe (`probe.log`): `nonlethal_sundered: alive=false` vs `nonlethal_plain: alive=true hp=1.00`;
  `kindled_sundered: alive=false kindled_used=true` vs `kindled_plain: alive=true hp=1.00`;
  `kindled_skipped_sundered: alive=false kindled_used=false`.
- Severity important: the player dies through a protection the game promises. Confidence: confirmed by the probe.

### I2. Embers a pit's corpse drains from you are not saved: leave the floor and they are gone
`src/actors/Enemy.gd:1713-1726` (`_affix_tick`, the `corpse` branch), against `src/world/Dungeon.gd:1541-1544`.

- "What was X" (the body left by a fall) pulls embers out of a hero within 7.5 m: `hero.life["embers"]` goes down
  and `held_embers` goes up, but the pit's record in `Save.world["pits"]` (the dict kept as the enemy's meta `pit`)
  is not updated. Only a hero killed by the corpse writes `held_embers` back (`Dungeon.gd:1544`).
- So walk near it carrying embers, then step back, take a Rootway, travel, fall, or quit: the drained embers are
  removed from the life and the pit still holds its old amount. Next visit the corpse is rebuilt from the save
  (`Dungeon._world_memory`, `:1218-1223`) without them. They exist nowhere.
- The fate text promises the opposite ("Go near it carrying more and it will pull those out of you too",
  `Dungeon.gd:1614`).
- Reproduce: fall into a pit on a floor carrying embers; next life, come to that floor carrying a few hundred, stand
  near the corpse a few seconds (it takes max(4, 5% of what you carry) a second), walk away and leave the floor;
  come back and kill it: it drops only the first life's embers.
- Severity important: progress (currency) lost silently. Confidence: by reading.

### I3. Chaos mode as the Unwritten: after a swap, the next place drops the Unwritten and begins a new Knight
`src/core/Main.gd:381-382` (`_partner_of`), with `:399-417` and `:852-865` (`_swap`).

- `_swap` sets `life = hero.life`, so after Tab the party's "own" life is the Nightfox's. The next place entry
  (`_spawn_party`) spawns the partner of the *Nightfox*, and `_partner_of("nightfox")` is always `"knight"`. The
  Unwritten's life is left alive in the save but out of the party, and with no living Knight, `Save.begin_life`
  makes a new level-one Knight.
- Probe (`probe_swap.log`): `town, after Tab: hero=Sable I companion=Nil I`, then after entering the town again:
  `hero=Sable I companion=Aldric I living=Nil I(unwritten), Sable I(nightfox), Aldric I(knight) lives_begun=3`.
- Any change of place does it: a Rootway down, the Old Well, the Ember Well's "Return to Lastlight", or
  Continue from the title (the title continues `Save.meta["last_life"]`, which `_swap` also sets). The Knight and
  Nightfox pair is not affected (each is the other's partner).
- Severity important: a living character silently leaves the party and a new life is started (that also eats the
  stored Chaos and Luck, see I4). Confidence: confirmed by the probe.

### I4. Chaos mode: a partner that has ended is reborn as a new life at every place, and takes the next life's Chaos and Luck
`src/core/Main.gd:399-407` (`_spawn_companion`), `src/autoload/Save.gd:429-432` (`begin_life`).

- When the partner dies the expedition goes on (correct), but at the next place `_spawn_companion` finds no living
  partner and calls `Save.begin_life(partner)`. Run 102: "Sable I has ended", then Sable II, III and IV, each in a
  later place of the same Aldric I life; run 105 the same (Sable I and II).
- Each such birth (a) consumes `meta.next_chaos` and `meta.next_luck` and zeroes `bank.spent_window`, which the
  Ordeal Board promises to "the next one" the player wakes (`Screens.gd:367-369`); the probe set `next_chaos` to 1.5
  and the partner woken with the party had taken it (`next_chaos=0.00` in the first `PROBE` line); (b) adds to
  `world.lives_begun`, which wears down every monument (`Dungeon._monument`, `:1287-1288`); (c) adds an
  incarnation. Waking Chaos at the Ordeal Board (`Main.mode_changed`) does (a) to (c) as well.
- The Board says "If both end, the expedition ends" (`Screens.gd:342`); in play the partner never stays ended.
- Every partner death also makes a Chaos Lord that carries 0 embers and stays in the save (runs 102 and 105:
  "CHAOS LORD SLAIN ... 0 embers"), so Chaos fills the floors with lords quickly.
- Severity important: an earned bonus (Chaos and Luck for the next life) is taken without a word. Confidence:
  confirmed by runs 102 and 105 and by the probe.

### I5. Armour wears, and can break, under a ward that takes the whole blow
`src/actors/Hero.gd:1017` (`_gear_soak` inside `modify_incoming`), against `src/actors/Actor.gd:543-553`.

- The armour's share is taken and its durability worn in `modify_incoming`; the ward (`shield`) soaks afterwards in
  `take_damage`. A blow the ward absorbs completely (no health lost) still wears a piece, and can break it, which
  takes its gifts away mid-fight and costs embers to mend.
- The Ember Well's Rest gives a ward of a quarter of your health for 45 s (`Hero.refill`), so this happens on every
  floor after resting.
- Probe (`probe.log`): `ward_soaks_all: hp=150.00 shield=26.50 chest_dur 130.00 -> 110.00`.
- Severity important (gameplay and economy, not a crash). Confidence: confirmed by the probe.

## Minor

**M1. Kindled Heart is once per place, not once per life.** `src/actors/Hero.gd:69`, `:1018-1019`.
`kindled_used` lives on the `Hero` node, and a new `Hero` is made at every place (`Main._spawn_hero`); nothing
puts it in `life`. The star says "Once per life" (`Stars.gd:39`). Favours the player. By reading.

**M2. The boss-death slow motion lasts 0.07 s when the boss dies to a swing.** `src/core/Main.gd:709-714`,
`src/actors/Hero.gd:719-721`, `src/autoload/G.gd:168-178`. The killing blow runs `on_boss_dead` (time scale 0.3 for
1.4 s) inside `_strike`; back in `_do_hit` the same swing calls `G.hitstop`, which sets 0.05 and restores 1.0 after
0.07 s. Most boss kills are swings. Hit-stop is off in self-test, so no run can show it. By reading.

**M3. A boss's killing blow can still change its phase.** `src/actors/Enemy.gd:1530-1531`, `:1619-1653`.
`on_damaged` runs before the death check and calls `_check_phase` with hp at or below 0: a blow from above the
Pit Warden's 50% to dead calls his three goblins (one Burning), enrages him and throws the heroes back, then he
dies. The reverse: damage over time returns before `_check_phase`, so a boss bled or burned under a threshold
does not change phase until the next blow. By reading.

**M4. Chaos: a hero who fell keeps falling for the rest of the visit.** `src/actors/Hero.gd:418-422`. When the
partner fights on (`Main.on_hero_death`, `:735-747`), nothing stops or frees the fallen hero: every physics tick
adds to `_fall_v` and lowers `y` without limit (about -13·t² m; -4.7 million after ten minutes), lantern and model
with it. Harmless so far; float precision at such distances is not. By reading.

**M5. "Leave to title" in the half second after stepping into the sinkhole is overridden.**
`src/core/Main.gd:523-525`. `fall_to_floor` waits on `get_tree().create_timer(0.55)`, which runs while paused, and
the pause menu can be opened in that window (`in_play()` is true, `_busy` false). If the player picks Leave to
title, `show_title` runs, then the timer fires `enter_floor(0)`, which closes the title and loads the floor.
By reading.

**M6. Screen effects of the last hero stay after death.** `src/actors/Hero.gd:569-584`. `low_health`,
`status_color` and the holds `warp`, `desat` and `lines` are set only by the living human hero's `_feel`; nothing
clears them when it dies or the place is left. They stay on the death screen and over the Rig Lab and the Effects
Lab (opened from the title after a death or after Leave to title while delirious, burning or near death) until a
new hero is spawned. By reading.

**M7. A keg sets you burning through a dodge.** `src/world/Breakable.gd:204-208`. `add_status("burn")` follows
`take_damage` whatever it dealt, so a perfect dodge through a blast still burns. Projectiles and attacks check
`dealt > 0` first (`Projectile.gd:221`, `Enemy.gd:1175`). By reading.

**M8. The bot's pose check can fail a run by chance (test harness, not play).** `src/core/AutoBot.gd:1408-1413`.
When the bot's 5 s status tick lands in the frame a place is built, every enemy is still in its rest pose
(`AnimationPlayer.play` poses on the next animation step), and it prints `POSE CHECK FAILED`. Seen in run 101 at
424.3 s (`hero_state=7`, `busy=true`, the frame Gloomvein Mines was built). `tools/ci/selfplay_test.sh` counts that
line, so a run fails at random (rarely). The player does not see it: a place is built behind the loading fade.
Confirmed by run 101.

**M9. Knocked onto a pit while frozen, stunned or frightened, the hero stands on the hole until it wears off.**
`src/actors/Hero.gd:442-452` return before the pit check at `:488`. Then the fall comes late, out of nowhere. By
reading.

## Looked at and not a defect

- The controller's B button (dodge) is not in `ui_cancel` in 4.7.2: `probe_pad.log` shows
  `B is_action_pressed dodge=true ui_cancel=false`, and a B press in the town dodged (`hero_state=3`) without opening
  the pause menu.
- Projectiles after their owner's death fly on, lobs land, spirals stop (`Enemy._shoot` checks `alive`); beams stop
  with the caster (`BeamSweep`). All by design and guarded against freed owners.
- `random_open_near` on floors avoids pits (`Dungeon.gd:197-203`); spawns, summons, splits and the partner's
  return to the floor use it.
- Rise, death, Dive summary and title screens are not closable by Escape: no softlock found in the menus.
- No division by zero found; `max_hp`, attack speeds, path steps and split counts are guarded.
- No signal left connected to a freed object, no orphan nodes in five runs (bot's `orphans=0` throughout).
