#!/bin/bash
# Everything that can be checked without running the game: parse on 4.4.1, then the static
# audits against the Godot 4.7.2 class reference.
A=/home/claude/godotengine/apidocs
echo "### parse check on Godot 4.4.1"
bash /home/claude/scripts/check.sh 2>&1 | tail -3
echo "### overrides without a return type (4.7 rule)"
python3 /home/claude/scripts/audit_overrides.py /home/claude/ashroot/src | tail -1
echo "### names and overrides against the 4.7.2 class reference"
python3 /home/claude/scripts/audit_api.py $A/4.7.2-stable $A/4.4.1-stable | tail -6
echo "### engine names, calls and argument counts"
python3 /home/claude/scripts/audit_usage.py $A/4.7.2-stable $A/4.4.1-stable | tail -9
echo "### return and parameter types"
python3 /home/claude/scripts/audit_types.py $A/4.7.2-stable $A/4.4.1-stable | tail -5
