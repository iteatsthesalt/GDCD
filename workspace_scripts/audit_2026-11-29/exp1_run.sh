#!/bin/bash
# Experiment 1, the run: fresh import of the sandbox project, then look at what the textures became.
E=/home/claude/audit/exp1
cd "$E" || exit 1
START=$(date +%s)
timeout 600 /home/claude/tools/godot_bin --headless --path . --import > /home/claude/audit/exp1_import.log 2>&1
echo "import exit=$? secs=$(( $(date +%s) - START ))"
echo "--- files beside the model after import"
ls assets/props | grep -v '\.glb'
echo "--- settings after import"
grep -H -e '^compress/mode' -e '^compress/normal_map' -e '^detect_3d' assets/props/*.jpg.import assets/props/*.png.import 2>/dev/null | sed 's|assets/props/||'
echo "--- imported files"
ls -l .godot/imported 2>/dev/null | awk 'NR>1 {printf "%8.2f MB  %s\n", $5/1048576, $NF}' | grep -v md5
grep -c -e 'ERROR' /home/claude/audit/exp1_import.log | sed 's/^/error lines in the import log: /'
