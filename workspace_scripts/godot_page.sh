#!/bin/bash
# What the saved godotengine.org download page says about versions and download links.
P=/home/claude/tools/godot_dl/download_page.html
echo "--- file names"
grep -o 'Godot_v[0-9.]*-stable[^"<> ]*' "$P" | sort -u | head
echo "--- version strings"
grep -o '[0-9]\.[0-9][0-9.]*-stable' "$P" | sort | uniq -c | head
echo "--- zip links"
grep -o 'https://[^"]*\.zip[^"]*' "$P" | head -5
echo "--- any 'Godot 4.x' mentions"
grep -o 'Godot 4\.[0-9][0-9.]*' "$P" | sort | uniq -c | head
