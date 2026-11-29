#!/bin/bash
# Mutation round for the rules of the fourth hooks batch.
M=/home/claude/scripts/mutate_fx.sh
bash $M src/actors/Enemy.gd 's/if affix != "" and AFFIXES\[affix\]\.has("shot") and not p\.has("effect"):/if affix != "" and AFFIXES[affix].has("shot") and not p.has("zzz"):/' fxrules hooks
bash $M src/actors/Actor.gd 's/FxLib\.play(level, "steam", center(), {"quiet": true})/FxLib.play(level, "snow_puff", center(), {"quiet": true})/' fxrules hooks
bash $M src/world/Dungeon.gd 's/^\tif enemy\.affix != "" or enemy\.is_champion or enemy\.is_lord:$/\tif true:/' fxrules hooks
bash $M src/actors/Hero.gd 's/^\t\tif under\.get("splash", false):$/\t\tif false:/' fxrules hooks
bash $M src/actors/Hero.gd 's/^\tif fast and ground\.get("snow", false):$/\tif false:/' fxweather weather
bash $M src/world/Ambience.gd 's/^\tif _gust_t <= 0\.0 and weather != "fog":$/\tif false:/' fxweather weather
echo "mutation round done"
bash $M src/actors/Enemy.gd 's/"linger": 2\.0, "dps": 0\.0, "effect": "root"/"linger": 0.0, "dps": 0.0, "effect": "root"/' fxrules hooks
