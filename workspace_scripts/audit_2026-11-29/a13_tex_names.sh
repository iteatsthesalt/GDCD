#!/bin/bash
# Audit step 13: naming patterns of the textures Godot extracts beside the models (in the test copy).
cd /home/claude/accept/ASHROOT/assets || exit 1
echo "--- by ending"
ls chars props | grep -E '\.(jpg|png)$' | sed -E 's/.*_(Image_[0-9]+|normal|base|orm|mr|emissive|[a-z]+)\.(jpg|png)$/\1.\2/' | sort | uniq -c | sort -rn | head -12
echo "--- one built character"
ls chars | grep -E '^user_codex.*\.(jpg|png)$'
echo "--- extracted files: chars $(ls chars | grep -c -E '\.(jpg|png)$'), props $(ls props | grep -c -E '\.(jpg|png)$')"
echo "--- battery"
cat /home/claude/logs/battery5_progress.txt
