#!/bin/bash
# Quick survey of the effect-related code, to plan the effects pass.
# usage: survey_fx.sh <part>
cd /home/claude/ashroot || exit 1
case "$1" in
funcs)
	grep -n "^func \|^static func \|^const \|^class " src/fx/RigFx.gd src/fx/BoneAura.gd src/fx/Trail.gd src/ui/Hud.gd src/world/Pickup.gd src/world/SpikeTrap.gd | cut -c1-140
	;;
assets)
	python3 /home/claude/scripts/asset_keys.py
	;;
enemy)
	grep -n "^func \|^static func \|^const \|^var " src/actors/Enemy.gd | cut -c1-150
	;;
settings)
	grep -n "settings\b.*=\|\"[a-z_]*\": " src/autoload/Save.gd | head -60 | cut -c1-200
	;;
uses)
	grep -n "Fx\.\(burst\|ring\|light_flash\|emitter\)\|Sfx\.play\|shake(\|time_scale\|hitstop\|hit_stop" src/actors/Hero.gd src/core/Main.gd src/world/Level.gd | cut -c1-190
	;;
*)
	echo "parts: funcs assets enemy settings uses"
	;;
esac
