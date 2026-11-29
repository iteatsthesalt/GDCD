#!/bin/bash
# What does the official Godot download page list as the current stable release today?
P=/home/claude/tools/godot_dl/download_page_today.html
curl -sS -L --max-time 60 -o "$P" https://godotengine.org/download/linux/
echo "curl exit=$? bytes=$(stat -c %s "$P")"
echo "--- stable versions named on the page:"
grep -o '[0-9]\.[0-9][0-9.]*-stable' "$P" | sort | uniq -c
echo "--- download slugs:"
grep -o 'version=[0-9.]*&flavor=stable&slug=[a-z0-9_.]*' "$P" | sort -u | head -8
echo "--- release date text:"
grep -o -i 'released[^<]\{0,80\}\|[0-9]\{1,2\} [A-Z][a-z]* 20[0-9][0-9]' "$P" | sort -u | head -6
