#!/bin/bash
# Fetch an official Godot editor build into tools/godot/<version>/ (used only to test the project
# against the version a new user would install today). Usage: get_godot.sh 4.7.2
set -u
V="$1"
D=/home/claude/tools/godot/$V
Z=/home/claude/tools/godot_dl/godot_$V.zip
mkdir -p "$D"
URL="https://downloads.godotengine.org/?version=$V&flavor=stable&slug=linux.x86_64.zip&platform=linux.64"
curl -sS -L --fail --max-time 600 -o "$Z" "$URL"
echo "curl exit=$? size=$(stat -c %s "$Z" 2>/dev/null)"
file "$Z" | cut -c1-160
unzip -o -q "$Z" -d "$D"
echo "unzip exit=$?"
ls -la "$D"
