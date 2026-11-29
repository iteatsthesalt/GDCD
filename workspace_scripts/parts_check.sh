#!/bin/bash
# Unpack every ASHROOT_part*.zip into one empty folder, the way the user will, and compare the
# result with the working project (file list and contents).
set -u
T=/home/claude/tmp/parts_check
mkdir -p "$T"
find "$T" -mindepth 1 -delete
cd "$T" || exit 1
for z in /home/claude/dist/ASHROOT_part*_of_*.zip; do
  unzip -q "$z" || echo "unzip failed: $z"
done
echo "top level: $(ls "$T")"
echo "files: $(find "$T/ASHROOT" -type f | wc -l), size $(du -sh "$T/ASHROOT" | cut -f1)"
bad=0
while IFS= read -r f; do
  rel=${f#"$T/ASHROOT/"}
  if ! cmp -s "$f" "/home/claude/ashroot/$rel"; then echo "DIFFERS: $rel"; bad=$((bad+1)); fi
done < <(find "$T/ASHROOT" -type f)
echo "files that differ from the working project: $bad"
echo "project.godot present: $(test -f "$T/ASHROOT/project.godot" && echo yes || echo no); models: $(find "$T/ASHROOT/assets" -name '*.glb' | wc -l)"
find "$T" -mindepth 1 -delete
