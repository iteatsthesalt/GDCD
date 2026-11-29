#!/bin/bash
# Point every helper script at one Godot version: use_godot.sh 4.7.2
set -u
V="$1"
B=$(ls /home/claude/tools/godot/$V/Godot_v*-stable_linux.x86_64 2>/dev/null | head -1)
if [ -z "$B" ]; then echo "no binary for $V"; exit 1; fi
ln -sfn "$B" /home/claude/tools/godot_bin
echo "godot_bin -> $(readlink /home/claude/tools/godot_bin)"
/home/claude/tools/godot_bin --version
