#!/bin/bash
# Audit step 8: which textures are stored lossless and which VRAM-compressed, by folder; and is the render kit present.
cd /home/claude/ashroot || exit 1
for d in assets/chars assets/props assets/tex assets/tex/fx assets/ui; do
  l=$(grep -l '^compress/mode=0' $d/*.import 2>/dev/null | wc -l)
  v=$(grep -l '^compress/mode=2' $d/*.import 2>/dev/null | wc -l)
  echo "$d: lossless=$l vram=$v"
done
echo "--- examples of VRAM-compressed ones"
grep -l '^compress/mode=2' assets/chars/*.import assets/props/*.import 2>/dev/null | head -6
echo "--- one of them: its settings"
f=$(grep -l '^compress/mode=2' assets/chars/*.import | head -1)
grep -e '^compress/' -e '^detect_3d' -e '^mipmaps' -e 'dest_files' -e 'vram_texture' "$f" | cut -c1-200
echo "--- a lossless one"
f=$(grep -l '^compress/mode=0' assets/chars/*.import | head -1); echo "$f"
grep -e '^compress/' -e '^detect_3d' -e '^mipmaps' -e 'vram_texture' "$f" | cut -c1-200
echo "--- cache size by texture kind: s3tc/bptc (VRAM) versus others"
ls -l .godot/imported | awk 'NR>1 {n=$NF; if (n ~ /\.s3tc\.ctex$|\.bptc\.ctex$/) {v+=$5; vc++} else if (n ~ /\.ctex$/) {l+=$5; lc++}} END {printf "VRAM-format files: %d, %.0f MB; other .ctex: %d, %.0f MB\n", vc, v/1048576, lc, l/1048576}'
echo "--- render kit"
which xvfb-run Xvfb; ls /usr/share/vulkan/icd.d/ 2>/dev/null
echo "--- is the zip shipping .import files and the extracted textures?"
python3 - <<'EOF'
import zipfile
z = zipfile.ZipFile('/home/claude/dist/ASHROOT_godot_project.zip')
names = z.namelist()
ext = {}
for n in names:
    e = n.rsplit('.', 1)[-1] if '.' in n.rsplit('/', 1)[-1] else '(none)'
    ext[e] = ext.get(e, 0) + 1
print(sorted(ext.items(), key=lambda kv: -kv[1])[:12])
print('top folder:', names[0].split('/')[0], '| entries:', len(names))
EOF
