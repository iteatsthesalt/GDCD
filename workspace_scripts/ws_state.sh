#!/bin/bash
# Is everything still here after a pause? Folders, deliverables, tools, disk, memory.
date
echo "--- home: $(ls /home/claude/ | tr '\n' ' ')"
echo "--- dist:"
ls -la /home/claude/dist/ | awk 'NR>3 {printf "   %s  %.1f MiB\n", $9, $5/1048576}'
echo "--- tools: $(ls /home/claude/tools/ | tr '\n' ' ')"
echo "--- godot binaries: $(ls /home/claude/tools/godot 2>/dev/null | tr '\n' ' ')"
ls -la /home/claude/tools/godot_bin 2>&1 | cut -c1-120
echo "--- project scripts: $(find /home/claude/ashroot/src -name '*.gd' | wc -l), import cache: $(du -sh /home/claude/ashroot/.godot 2>/dev/null | cut -f1)"
echo "--- accept copy: $(du -sh /home/claude/accept 2>/dev/null | cut -f1)"
echo "--- engine source checkout: $(git -C /home/claude/godotengine/godot describe --tags 2>/dev/null)"
df -h /home/claude | tail -1
free -m | sed -n 2p
echo "cpus: $(nproc)"
pgrep -af godot | cut -c1-100
