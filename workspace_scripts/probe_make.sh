#!/bin/bash
# Make test pieces of the given sizes (in KiB) from the start of the archive, to find out
# how large a file the Drive connector will take by reference. Prints sha256 and path.
# usage: probe_make.sh <KiB> [<KiB> ...]
set -e
SRC=/home/claude/dist/ASHROOT_godot_project.zip
OUT=/home/claude/dist/probe
mkdir -p "$OUT"
for k in "$@"; do
	f="$OUT/probe_${k}k.bin"
	head -c $((k * 1024)) "$SRC" > "$f"
	sha256sum "$f"
done
