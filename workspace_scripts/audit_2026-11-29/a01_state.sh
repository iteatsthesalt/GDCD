#!/bin/bash
# Audit step 1: is the project where it was left, and is the source unchanged since the last full test run?
cd /home/claude/ashroot || exit 1
L=/home/claude/logs
echo "--- last full battery (16 Nov)"
cat $L/battery4_progress.txt
echo "--- source, data or project files changed after that battery finished:"
find src data project.godot -type f -newer $L/battery4_progress.txt 2>/dev/null | head -20
echo "(end of list)"
echo "--- newest source files"
ls -lt --time-style='+%m-%d %H:%M' src/*/*.gd | head -6 | awk '{print $6, $7, $8}'
echo "--- mutants in that battery: killed=$(grep -c 'MUTANT KILLED' $L/battery4_mutants.txt) restored=$(grep -c 'restored: yes' $L/battery4_mutants.txt)"
echo "--- engine"
/home/claude/tools/godot_bin --version 2>/dev/null | head -1
echo "--- workspace sizes"
du -sh /home/claude/ashroot /home/claude/ashroot/.godot /home/claude/accept /home/claude/dist /home/claude/dl /home/claude/pipeline /home/claude/shots /home/claude/logs 2>/dev/null
df -h /home/claude | tail -1
