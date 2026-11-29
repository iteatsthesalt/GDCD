#!/bin/bash
# How many helper scripts are there, how big, and does any hold a key, a signed link or an e-mail address?
# Prints counts and file names only, never the matching text.
cd /home/claude/scripts || exit 1
echo "files: $(ls | wc -l), size: $(du -sk . | cut -f1) KB"
echo "with a key or signed-link pattern: $(grep -lE 'msy_[A-Za-z0-9]{8,}|Signature=|X-Amz-|Bearer [A-Za-z0-9]' * 2>/dev/null | wc -l)"
grep -lE 'msy_[A-Za-z0-9]{8,}|Signature=|X-Amz-|Bearer [A-Za-z0-9]' * 2>/dev/null | head -20
echo "with an e-mail address: $(grep -lE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}' * 2>/dev/null | wc -l)"
grep -lE '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}' * 2>/dev/null | head -20
echo "mirrored into the project's tools/: $(for f in *; do [ -f "/home/claude/ashroot/tools/$f" ] && echo "$f"; done | wc -l)"
