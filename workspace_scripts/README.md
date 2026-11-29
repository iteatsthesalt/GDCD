# Workspace scripts

The helper scripts of the cloud workspace where ASHROOT was built, copied as they are on 29 November 2026.
They are the test battery, the packing scripts and the model pipeline. They are not part of the game.

**They are not portable yet.** They use fixed paths: the project at `/home/claude/ashroot`, Godot at
`/home/claude/tools/godot_bin`, logs in `/home/claude/logs`, these scripts in `/home/claude/scripts`.
Making the test battery portable inside `tools/ci/` is task 1 of the implementation plan.

The ones that matter most:

- `check.sh`, `gear_one.sh`, `gear_regress.sh`, `at_seeds.sh`, `final_regression.sh`: the test battery's stages.
- `static_audits.sh`, `audit_*.py`, `fx_strict.py`, `map_claims.py`: checks of the code against the Godot class reference and the docs.
- `mutate_gear.sh`, `mutants_gear.sh`: rules broken on purpose, to prove the tests catch them.
- `import_game.sh`, `make_dist.py`, `make_parts.py`, `accept.sh`: import, packing and the acceptance run.

`audit_2026-11-29/` holds the scripts and result files of the audit of that day, among them the whole battery in
one script (`battery_round5.sh`) and the load measurements (`probe_*.txt`).

Three scripts of the workspace are left out on purpose: they hold pieces of the owner's e-mail address as scan patterns.
