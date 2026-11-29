#!/bin/bash
# Experiment 1b (sandbox): the same fresh import, but each shipped .import has its recorded md5 blanked, so the
# importer believes the texture has changed and writes it out again. Do the VRAM settings survive that?
set -u
SRC=/home/claude/ashroot
E=/home/claude/audit/exp1
rm -rf "$E/.godot"
rm -f "$E"/assets/props/*.jpg "$E"/assets/props/*.png
for f in $SRC/assets/props/item_knight_sword_*.import; do
  sed -e 's/^compress\/mode=.*/compress\/mode=2/' -e 's/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' \
      -e 's/"md5": "[0-9a-f]*"/"md5": "0"/' "$f" > "$E/assets/props/$(basename "$f")"
done
sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' "$E/assets/props/item_knight_sword_normal.jpg.import"
grep -h 'generator_parameters' "$E"/assets/props/*.jpg.import | cut -c1-120
cd "$E" || exit 1
START=$(date +%s)
timeout 600 /home/claude/tools/godot_bin --headless --path . --import > /home/claude/audit/exp1b_import.log 2>&1
echo "import exit=$? secs=$(( $(date +%s) - START ))"
echo "--- files beside the model after import"
ls -la assets/props | awk 'NR>3 {print $5, $NF}' | grep -v '\.glb'
echo "--- settings after import"
grep -H -e '^compress/mode' -e '^compress/normal_map' -e 'generator_parameters' assets/props/*.jpg.import | sed 's|assets/props/||' | cut -c1-150
echo "--- imported files"
ls -l .godot/imported 2>/dev/null | awk 'NR>1 {printf "%8.2f MB  %s\n", $5/1048576, $NF}' | grep -v md5
echo "errors: $(grep -c 'ERROR' /home/claude/audit/exp1b_import.log)  warnings: $(grep -c 'WARNING' /home/claude/audit/exp1b_import.log)"
grep -e 'WARNING' -e 'ERROR' /home/claude/audit/exp1b_import.log | cut -c1-200 | head -6
