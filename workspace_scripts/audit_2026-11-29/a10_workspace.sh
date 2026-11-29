#!/bin/bash
# Audit step 10: what else lives in the workspace, and how big.
cd /home/claude || exit 1
echo "--- raw downloads (dl)"
du -sh dl/* 2>/dev/null | sort -rh | head -8
echo "--- pipeline (intermediate and built assets)"
du -sh pipeline/* 2>/dev/null | sort -rh | head -8
echo "--- other"
du -sh scripts tools godotengine tmp audit 2>/dev/null
echo "--- scripts outside the project: $(ls scripts | wc -l) files; mirrored into the project's tools/: $(ls ashroot/tools | wc -l)"
echo "--- battery scripts present in the project's tools/?"
for f in gear_regress.sh final_regression.sh at_seeds.sh static_audits.sh mutants_gear.sh mutate_gear.sh check.sh import_game.sh make_dist.py make_parts.py accept.sh fx_strict.py map_claims.py audit_api.py; do
  [ -e ashroot/tools/$f ] && echo "  in project: $f" || echo "  NOT in project: $f"
done
echo "--- where the Meshy key is kept (names only, nothing printed)"
ls -a ~ | grep -i -e meshy -e '^\.config$' | head
ls ~/.config 2>/dev/null | grep -i meshy
grep -l -r 'MESHY_API_KEY' ~/.bashrc ~/.profile ~/.config/meshy* 2>/dev/null | head -5
grep -rl 'msy_' /home/claude/ashroot --include='*' -s 2>/dev/null | grep -v '\.godot/' | head -3
echo "(end)"
