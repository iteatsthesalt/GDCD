#!/bin/bash
# Audit step 7: code facts (cheap greps).
cd /home/claude/ashroot/src || exit 1
echo "enemy kinds in Enemy.TYPES: $(grep -c -E '^	"[a-z_0-9]+": \{"name"' actors/Enemy.gd)"
echo "  of them on the owner's models: $(grep -c -E '"model": "user_' actors/Enemy.gd)   static creatures: $(grep -c '"static": ' actors/Enemy.gd)"
echo "attack tables (const A_*): $(grep -c -E '^const A_[A-Z_]+ ' actors/Enemy.gd)"
echo "statuses: $(grep -c -E '^	"[a-z_]+": \{' actors/Status.gd)"
echo "TODO/FIXME/HACK/XXX markers: $(grep -rn -E 'TODO|FIXME|HACK|XXX' --include=*.gd . | wc -l)"
echo "print( calls outside the test harness: $(grep -rn -E '^\s*print\(' --include=*.gd . | grep -v -e AutoBot -e Rules -e Shots -e FxTest | wc -l)"
echo "functions: $(grep -rn -E '^(static )?func ' --include=*.gd . | wc -l)"
echo "--- test harness inside the game (files in src that only tests use)"
wc -l core/AutoBot.gd core/FxRules.gd core/FxTest.gd core/FxShots.gd core/GearRules.gd core/GearShots.gd 2>/dev/null | tail -7
echo "--- autotest scenes (--at-scene=...)"
grep -o -E '"(gear|fx|smooth|rig|perf|shots|play|town)[a-z]*":' core/AutoBot.gd | sort -u | paste -sd' '
grep -n -E 'at-scene|at_scene' core/AutoBot.gd | head -12 | cut -c1-170
echo "--- longest functions (lines)"
awk 'FNR==1{if(name!="")print n, file":"name; name=""} /^(static )?func /{if(name!="")print n, file":"name; name=$0; sub(/\(.*/,"",name); sub(/^(static )?func /,"",name); n=0; file=FILENAME} {n++} END{if(name!="")print n, file":"name}' $(find . -name '*.gd') | sort -rn | head -8
echo "--- audio: files by folder"
find ../assets/audio -type f ! -name '*.import' | sed 's|.*/audio/||; s|/[^/]*$||' | sort | uniq -c | head
echo "--- input: actions defined in code"
grep -o -E 'InputMap.add_action\("[a-z_]+"|_act\("[a-z_]+"' autoload/G.gd | sort -u | wc -l
grep -n -i -E 'rebind|remap|deadzone|dead_zone' autoload/G.gd ui/Screens.gd | head -5 | cut -c1-140
