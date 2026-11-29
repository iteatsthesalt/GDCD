#!/bin/bash
# The static audits against the Godot 4.7.2 class reference (no Godot process is started).
A=/home/claude/godotengine/apidocs
echo "### overrides without a return type (4.7 rule)"
python3 /home/claude/scripts/audit_overrides.py /home/claude/ashroot/src | tail -1
echo "### names and overrides against the 4.7.2 class reference"
python3 /home/claude/scripts/audit_api.py $A/4.7.2-stable $A/4.4.1-stable | tail -6
echo "### engine names, calls and argument counts"
python3 /home/claude/scripts/audit_usage.py $A/4.7.2-stable $A/4.4.1-stable | tail -9
echo "### return and parameter types"
python3 /home/claude/scripts/audit_types.py $A/4.7.2-stable $A/4.4.1-stable | tail -5
