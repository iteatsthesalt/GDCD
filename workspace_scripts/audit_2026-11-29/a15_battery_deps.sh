#!/bin/bash
# Audit step 15: which scripts the battery and the packaging need, and how many hard-coded workspace paths they hold.
cd /home/claude/scripts || exit 1
SET="gear_regress.sh gear_one.sh final_regression.sh at_seeds.sh memorial_dump.py static_audits.sh audit_overrides.py audit_api.py audit_usage.py audit_types.py fx_strict.py map_claims.py mutants_gear.sh mutate_gear.sh check.sh import_game.sh make_dist.py make_parts.py accept.sh play_shots.sh gear_chain.sh gear_docs_shots.sh"
echo "--- other scripts they call"
grep -o -h -E '/home/claude/scripts/[A-Za-z0-9_]+\.(sh|py)' $SET 2>/dev/null | sed 's|/home/claude/scripts/||' | sort | uniq -c | sort -rn
echo "--- hard-coded /home/claude paths per file"
grep -c '/home/claude' $SET 2>/dev/null | tr '\n' ' '
echo
echo "--- missing from the set"
for f in $SET; do [ -e "$f" ] || echo "  no such file: $f"; done
echo "--- gear_regress.sh in short"
grep -v '^#' gear_regress.sh | cut -c1-170 | head -30
