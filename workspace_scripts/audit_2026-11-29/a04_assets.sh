#!/bin/bash
# Audit step 4: assets as shipped and as Godot imported them (light on CPU).
cd /home/claude/ashroot || exit 1
echo "--- asset folders (files, size)"
for d in assets/*/ assets/tex/*/ ; do printf '%5d files %8s  %s\n' "$(find "$d" -type f ! -name '*.import' | wc -l)" "$(du -sh "$d" | cut -f1)" "$d"; done
echo "--- shipped project without the import cache: $(du -sh --exclude=.godot . | cut -f1)"
echo "--- import cache by kind (count, MB)"
ls -l .godot/imported | awk 'NR>1 {n=$NF; sub(/^.*\./,"",n); c[n]++; s[n]+=$5} END {for (k in c) printf "%6d  %8.1f MB  .%s\n", c[k], s[k]/1048576, k}' | sort -k2 -rn
echo "--- ten largest imported files"
ls -lS .godot/imported | awk 'NR>1 && NR<12 {printf "%8.1f MB  %s\n", $5/1048576, $NF}'
echo "--- how a character GLB is imported (its .import)"
f=$(ls assets/chars/*.glb.import | head -1); echo "$f"
grep -e 'importer=' -e 'generate_lods' -e 'embedded_image' -e 'ensure_tangents' -e 'create_shadow' -e 'light_baking' -e 'force_disable_compression' -e 'import_script' -e 'fps=' "$f"
echo "--- texture import modes across the project (compress/mode: 0 lossless, 1 lossy, 2 VRAM, 3 uncompressed, 4 basis)"
grep -h -e '^compress/mode=' $(find assets -name '*.import') 2>/dev/null | sort | uniq -c
grep -h -e '^mipmaps/generate=' $(find assets -name '*.import') 2>/dev/null | sort | uniq -c
grep -h -e '^detect_3d/compress_to=' $(find assets -name '*.import') 2>/dev/null | sort | uniq -c
echo "--- project texture settings"
grep -n -e 'vram_compression' -e 'lossless_compression' -e 'gltf' -e 'default_filters' project.godot
