#!/bin/bash
# Experiment 1c (sandbox, not the project): NO texture .import file is shipped at all. Instead the project
# carries import defaults for the texture importer. Does a fresh import then put the textures Godot extracts
# from the model straight into a GPU format?
# usage: exp1c_run.sh [with_normal]   with_normal = also ship the normal map's .import (md5 blanked, marked as a normal map)
set -u
SRC=/home/claude/ashroot
E=/home/claude/audit/exp1
LOG=/home/claude/audit/exp1c_import.log
while pgrep -x godot_bin > /dev/null; do sleep 3; done     # never two Godots at once
rm -rf "$E/.godot"
rm -f "$E"/assets/props/*.jpg "$E"/assets/props/*.png "$E"/assets/props/*.jpg.import "$E"/assets/props/*.png.import
cat > "$E/project.godot" <<'EOF'
config_version=5

[application]

config/name="exp1"
config/features=PackedStringArray("4.7", "Forward Plus")

[importer_defaults]

texture={
"compress/mode": 2,
"detect_3d/compress_to": 0,
"mipmaps/generate": true
}
EOF
if [ "${1:-}" = "with_normal" ]; then
  f=$SRC/assets/props/item_knight_sword_normal.jpg.import
  sed -e 's/^compress\/mode=.*/compress\/mode=2/' -e 's/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' \
      -e 's/^compress\/normal_map=.*/compress\/normal_map=1/' -e 's/"md5": "[0-9a-f]*"/"md5": "0"/' "$f" > "$E/assets/props/$(basename "$f")"
fi
echo "--- shipped beside the model before import"
ls "$E/assets/props" | grep -v '\.glb$' | grep -v '\.glb\.import$'
cd "$E" || exit 1
START=$(date +%s)
timeout 600 /home/claude/tools/godot_bin --headless --path . --import > "$LOG" 2>&1
echo "import exit=$? secs=$(( $(date +%s) - START ))"
echo "--- settings after import"
grep -H -e '^compress/mode' -e '^compress/normal_map' -e '^mipmaps/generate' -e '^detect_3d/compress_to' assets/props/*.jpg.import assets/props/*.png.import 2>/dev/null | sed 's|assets/props/||' | cut -c1-150
echo "--- imported files"
ls -l .godot/imported 2>/dev/null | awk 'NR>1 {printf "%8.2f MB  %s\n", $5/1048576, $NF}' | grep -v md5
echo "errors: $(grep -c 'ERROR' "$LOG")  warnings: $(grep -c 'WARNING' "$LOG")"
grep -e 'WARNING' -e 'ERROR' "$LOG" | cut -c1-200 | head -6
