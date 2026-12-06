# Review of phase 1 (fit a graphics card), range c2e7a45..0c336e4, by a fresh reviewer, 6 December 2026

Read-only review; Godot not run. Every finding still exists at 85abfa0 (the reviewed code is unchanged there); line
numbers are 85abfa0's.

## Strengths
- The shadow change is small and clean: four call sites read `Level.shadow_plan`, no geometry `cast_shadow` was
  touched, no shadow cast before is turned off at any setting.
- Paths are quoted; the mutant restore is in EXIT/INT/TERM traps; all 10 seds still apply at 85abfa0. The probe
  cannot divide by zero and never touches the real save.

## Important (Should Fix)
1. **The perf gate passes with no models.** `PerfProbe.gd:135-148` has only ceilings; `Assets.gd:80,125` puts a
   placeholder where a model is missing or unimported; git holds no `.glb`. A fresh clone, or an import cut short
   on the PC, ends `PERF TEST all: 7 places, 0 over budget -> ok` on boxes. Nor does the probe check that it
   arrived: an error late in `Main.enter_floor` leaves `_busy` true and one place is measured under the remaining
   names. Fix: count placeholders in `Assets`; assert level and hero after each entry. Test:
   `PERF TEST models: 0 placeholders -> ok`; with `assets/props/*.glb` moved away the run must end FAILED. Read,
   not run.
2. **Frame rate is judged on the wrong frames** (`PerfProbe.gd:127`, `:67`, `:138`): the lowest of the views and of
   20 frames just after loading; the plan says the 120 view frames. Never judged yet: every run was software. At
   60 Hz one 100 ms frame among those 20 reads 48 fps: FAILED on a card that holds 60, in the owner's first
   report. Fix: judge the views only, vsync off. Test (new headless scene `perfrules`):
   `PERF TEST fps_views: arrival 30, view 60 -> judged 60`. How often a card hitches there is unknown.
3. **The triangle cap is tighter than the probe's scatter** (`PerfProbe.gd:24`): cap 19.0 million, on record 18.65;
   the same town read 17.98 in another run, the Mines 17.78 then 18.25 after a one-frame shift. Any change to the
   random sequence, fix 4 included, can flip the gate. Fix: make the reading repeatable, then judge three seeds
   with a stated margin (owner's word). Test: `PERF TEST all` ok at seeds 11, 12, 13.
4. **Open issue 10 (probe reads differently with stills): the diagnosis fits the code; the fix needs one
   addition.** `PerfProbe.gd:116-118` seeds, then `Main.gd:512-514` lets the old place run two more frames, drawing
   from `G.rng`: the grown town is always in rain (`Ambience.gd:72`), a splash every 0.11 s (`:216`). After a still
   the probe resumes after that frame's `_process`, not before it (`AutoBot.gd:570`). Traced for the town; what
   The Fall draws in that frame was not found. Addition: after clearing, wait until the old level is freed
   (`while is_instance_valid(old)`), then one frame: on a real card a frame can pass with no physics tick. Readings
   will move; record them again. Test: `PERF TEST repeat`: the same PERF lines with and without `--at-shots`;
   `--at-only=mines` equals the full run.
5. **The shadow suite can say ok having checked nothing** (`ShadowRules.gd:140`, `shadow_rules.sh:24-27`,
   `perf_shots.sh:35-37`). GDScript abandons only the function that erred, so a rule that errors prints no line;
   the summary asks only `failed == 0`; both scripts print `script_errors=` and ignore it. `plans()` (`:40-46`)
   pins no value: High with lantern and lamps "off", or a 0.5 m reach, passes all nine tests and the probe. Fix:
   require `ran == 9`; exit non-zero on script errors; assert what High casts and a least reach. Tests: two more
   mutants killed: `[all]` (`place` made to error), `[plans]` (High lantern "off").
6. **`tex_modes.py check` passes on a stale import** (`tex_modes.py:121-129`). After `apply`, before the second
   import, it says ok though the 90 listed textures are still plain and the normal maps still colour; README step
   3 takes that line as proof. `process/size_limit=1024` passes too; only `tex_quality.gd:47-49` catches a smaller
   texture, as "could not be read". Fix: `path.bptc` for listed names only; `size_limit=0`; formats asserted in
   `tex_quality.gd`. Test: `TEX TEST modes` on fabricated files says FAILED. Sure: the reviewer ran it. The
   `.import` pattern could not be sampled: those files are git-ignored, none is in the range; `apply` writes five
   keys, never a size; the 122 `.glb.import` files are unchanged.

## Minor (Nice to Have)
- `tex_modes.py:106`: `apply` with nothing imported prints `TEX set: 0 changed`, exit 0; `:101`: `--prune-cache`
  never prunes on Windows (mixed separators). Both run.
- `perf_shots.sh:33`: no `timeout`, though the scene sets `limit = 1.0e9`; `perf_shots.sh High` runs at Low and
  prints the same gate line.
- `shadow_rules.sh:47`: after SIGKILL the mutant stays, and the next run copies it over the only backup. Leave a
  marker; restore at start.
- `Level.gd:159-160`: Godot's default sets the first shadow split at 0.1 of the reach: 3 m, and the camera is 4 m
  behind the hero (`CameraRig.gd:7`), so his sun shadow is in the coarse pass. Set `directional_shadow_split_1`;
  test `SHADOW TEST hero_pass`; a close still confirms.
- `RigLab.gd:77`: the one leftover, a spot light casting at every setting; the rules count no `SpotLight3D`.
- `project.godot:38-44`: the defaults reach every future texture without an `.import` (new portraits, icons):
  lossy, mipmapped.

## Rulings
None is wrong outright. Two rest on claims that do not hold: "own seed per place, cost none seen" (4) and "`check`
says FAILED on a copy that skips step 3" (6). "Models held back, no manifest" understates its cost (1). The rest
are sound.

## Declined to judge
- Whether 30 m, 2 passes and half-sphere shadows look right in motion: needs pictures (owner's decision 2).
- `workspace_scripts/`, `docs/plans_2026-11-29/`: archival. The three barred scripts are absent; no address or key
  pattern found.
- `perf_test.bat`, play log, saves, loading: later commits.
- The town's weather count reads world keys nothing writes (`Ambience.gd:72`): older than the range.
- The 34 dB floor and 2,048 MB cap as numbers: the plan's choices.
- Normal maps told by file name only: textures not in the tree.

## Assessment
**With fixes.** The game-side change is sound and nothing blocks play, but the perf, shadow and texture gates can
each say ok when they should not, and the frame-rate verdict has never run. Fix 1, 2, 5 and 6, then 4 and 3,
before trusting a number from the owner's card.

Reviewer's experiments: `/home/claude/tmp/review_1/tex_probe.py`, `/home/claude/tmp/review_1/mutants_apply.sh`.
