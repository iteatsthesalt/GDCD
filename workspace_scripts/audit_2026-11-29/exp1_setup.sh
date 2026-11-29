#!/bin/bash
# Experiment 1 (sandbox, not the project): if an extracted texture's .import file ships with the archive
# (set to VRAM compression) but the texture itself does not, does a fresh import keep that setting?
set -u
SRC=/home/claude/ashroot
E=/home/claude/audit/exp1
rm -rf "$E"; mkdir -p "$E/assets/props"
G=$(ls -S $SRC/assets/props/*.glb | tail -1)          # the smallest prop
B=$(basename "$G" .glb)
cp "$G" "$G.import" "$E/assets/props/"
for f in $SRC/assets/props/${B}_*.import; do
  sed -e 's/^compress\/mode=.*/compress\/mode=2/' -e 's/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f" > "$E/assets/props/$(basename "$f")"
done
# one of them marked as a normal map when its name says so
for f in "$E"/assets/props/*_normal.*.import; do [ -e "$f" ] && sed -i 's/^compress\/normal_map=.*/compress\/normal_map=1/' "$f"; done
cat > "$E/project.godot" <<'EOF'
config_version=5

[application]

config/name="exp1"
config/features=PackedStringArray("4.7", "Forward Plus")
EOF
echo "model: $B ($(du -h "$G" | cut -f1))"
ls -la "$E/assets/props" | awk 'NR>1 {print $5, $NF}'
grep -h -e '^compress/mode' -e '^compress/normal_map' "$E"/assets/props/*.jpg.import "$E"/assets/props/*.png.import 2>/dev/null | sort | uniq -c
