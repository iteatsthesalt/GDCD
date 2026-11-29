#!/bin/bash
# Audit step 2: what the project holds (light on CPU: the test battery is running).
cd /home/claude/ashroot || exit 1
echo "--- cores: $(nproc)  load: $(cut -d' ' -f1-3 /proc/loadavg)"
echo "--- top level"
ls -la --time-style='+%m-%d' | awk 'NR>1 {print $6, $7}' | head -40
echo "--- docs (lines, last change)"
for f in README.md CREDITS.md docs/*.md tools/README.md; do
  printf '%6d  %s  %s\n' "$(wc -l < "$f")" "$(date -r "$f" '+%m-%d %H:%M')" "$f"
done
echo "--- GDScript: files and lines by folder"
for d in src/*/; do
  printf '%4d files %6d lines  %s\n' "$(ls "$d"*.gd 2>/dev/null | wc -l)" "$(cat "$d"*.gd 2>/dev/null | wc -l)" "$d"
done
echo "total: $(find src -name '*.gd' | wc -l) files, $(find src -name '*.gd' -print0 | xargs -0 cat | wc -l) lines"
echo "--- fifteen largest scripts"
find src -name '*.gd' -print0 | xargs -0 wc -l | sort -rn | sed -n '2,16p'
echo "--- other project file kinds"
find . -path ./.godot -prune -o -type f -print | sed 's/.*\.//' | sort | uniq -c | sort -rn | head -14
echo "--- scenes, shaders, export presets, git"
echo "tscn: $(find . -path ./.godot -prune -o -name '*.tscn' -print | wc -l)  gdshader: $(find . -path ./.godot -prune -o -name '*.gdshader' -print | wc -l)"
ls export_presets.cfg .git .gitignore .gitattributes 2>&1 | sed 's/^/  /'
