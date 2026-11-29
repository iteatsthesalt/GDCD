#!/bin/bash
# split_zip.sh <chunk-size-in-MiB>
# Cut the single project archive into numbered pieces (.001, .002, ...) for upload, check that
# the pieces put back together are the archive bit for bit, and print each piece's checksum.
SIZE="$1"
D=/home/claude/dist/chunks
mkdir -p "$D"
find "$D" -type f -delete
cd "$D" || exit 1
split -b "${SIZE}M" --numeric-suffixes=1 -a 3 /home/claude/dist/ASHROOT_godot_project.zip ASHROOT_godot_project.zip.
echo "pieces: $(ls | wc -l), each up to ${SIZE} MiB"
A=$(cat ASHROOT_godot_project.zip.* | sha256sum | cut -d' ' -f1)
B=$(sha256sum /home/claude/dist/ASHROOT_godot_project.zip | cut -d' ' -f1)
echo "joined pieces: $A"
echo "the archive:   $B"
[ "$A" == "$B" ] && echo "IDENTICAL" || echo "DIFFERENT"
sha256sum ASHROOT_godot_project.zip.* > /home/claude/dist/chunks.sha256
cat /home/claude/dist/chunks.sha256
ls -la | cut -c25-100 | tail -n +2 | head -80
