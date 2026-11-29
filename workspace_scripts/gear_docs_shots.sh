#!/bin/bash
# The armour pictures for docs/screenshots, from the software-rendered stills.
# usage: gear_docs_shots.sh   (paths of the still folders are below; change them when the stills are re-rendered)
D=/home/claude/ashroot/docs/screenshots
K=${K:-/home/claude/shots/e/gearlab_knight}
F=${F:-/home/claude/shots/g/gearlab_nightfox}
N=${N:-/home/claude/shots/k/gearlab_unwritten}
T=${T:-/home/claude/shots/n/geartown_knight}
PK=${PK:-/home/claude/shots/k/gearplay_knight}
PN=${PN:-/home/claude/shots/p/gearplay_unwritten}
PF=${PF:-/home/claude/shots/g/gearplay_nightfox}
G=${G:-/home/claude/shots/n/gearguests_knight}
Q=${Q:-/home/claude/shots/q/gearguests_knight}      # the owner's twelve further characters
TQ=${TQ:-/home/claude/shots/r/geartown_knight}      # Codex in the town
R=${R:-/home/claude/shots/r/gearguests_knight}      # the Slime Behemoth again, once it was no longer drawn as metal
W=/home/claude/tmp/gear_docs
rm -rf "$W"; mkdir -p "$W"
cell() { convert "$1" -crop 600x700+340+10 +repage -resize 420x490 "$W/$2.png"; }
i=0
row() {   # row <folder> <being> <label bare> <label I> <label II> <label III>
  local dir=$1 b=$2; shift 2
  cell "$dir"/01_${b}_0_bare.png r${i}a; cell "$dir"/03_${b}_1_quarter.png r${i}b
  cell "$dir"/06_${b}_2_quarter.png r${i}c; cell "$dir"/08_${b}_3_quarter.png r${i}d
  for k in a b c d; do LABELS+=("$1"); FILES+=("$W/r${i}$k.png"); shift; done
  i=$((i + 1))
}
LABELS=(); FILES=()
row "$K" knight "The Ashen Knight, no armour" "Ashen plate (I)" "Cinder plate (II)" "Dawn plate (III)"
row "$F" nightfox "The Nightfox, no armour" "Moonsteel (I)" "Eclipse (II)" "Starfall (III)"
row "$N" unwritten "The Unwritten, no armour" "Graftshell (I)" "Bloomshell (II)" "The Written (III)"
ARGS=()
for n in "${!FILES[@]}"; do ARGS+=(-label "${LABELS[$n]}" "${FILES[$n]}"); done
montage "${ARGS[@]}" -tile 4x3 -geometry +6+6 -background "#101014" -fill "#d8d2c4" -pointsize 17 "$W/sets.png"
convert "$W/sets.png" -quality 88 "$D/15_armour_three_sets_three_forms.jpg"
convert "$PN/04_play_unwritten_3_break_b.png" -quality 90 "$D/16_armour_breaking_ribs.jpg"
convert "$PK/04_play_knight_3_break_b.png" -quality 90 "$D/17_armour_breaking_cuirass.jpg"
convert "$PF/04_play_nightfox_3_break_b.png" -quality 90 "$D/18_armour_breaking_harness.jpg"
convert "$T/01_town_forge.png" -quality 90 "$D/19_armourers_forge.jpg"
convert "$T/06_town_forge_screen.png" -quality 90 "$D/20_forge_screen.jpg"
convert "$T/04_town_collection.png" -quality 90 "$D/21_armourer_and_collection.jpg"
convert "$PN/09_play_unwritten_7_demon.png" -quality 90 "$D/22_lava_scaled_demon.jpg"
montage "$G/02_user_samurai_idle_quarter.png" "$G/07_user_samurai_attack1.png" "$G/12_user_demon_idle_quarter.png" "$G/16_user_demon_walk.png" \
  -tile 4x1 -geometry 640x360+4+4 -background "#101014" "$W/guests.png"
rm -f "$D/23_owners_models_on_borrowed_bones.jpg"
convert "$W/guests.png" -quality 88 "$D/23_owners_samurai_and_demon.jpg"
montage "$G"/*_user_drixelax_idle_quarter.png "$G"/*_user_drixelax_close.png "$G"/*_user_barkhulk_idle_quarter.png "$G"/*_user_barkhulk_close.png \
  "$G"/*_user_imp_idle_quarter.png "$G"/*_user_imp_close.png -tile 6x1 -geometry 480x270+4+4 -background "#101014" "$W/cast.png"
convert "$W/cast.png" -quality 88 "$D/24_owners_three_more.jpg"
convert "$T/05_town_collection_blades.png" -quality 90 "$D/25_armourer_in_her_armour.jpg"
ARGS=()
for id in mosscap mossbound abbot wraith myc_warden flame_warden slime_behemoth claude_knight gearblade valkyrie codex sillaex; do
  if ls "$R"/*_user_${id}_idle_quarter.png > /dev/null 2>&1; then ARGS+=("$R"/*_user_${id}_idle_quarter.png)
  else ARGS+=("$Q"/*_user_${id}_idle_quarter.png); fi
done
montage "${ARGS[@]}" -tile 6x2 -geometry 400x225+4+4 -background "#101014" "$W/twelve.png"
convert "$W/twelve.png" -quality 88 "$D/26_owners_twelve_more.jpg"
montage "$Q"/*_user_mossbound_close.png "$Q"/*_user_mossbound_attack1.png "$Q"/*_user_claude_knight_close.png \
  "$Q"/*_user_claude_knight_attack1.png -tile 4x1 -geometry 640x360+4+4 -background "#101014" "$W/armed.png"
convert "$W/armed.png" -quality 88 "$D/27_two_knights_armed.jpg"
convert "$TQ"/*_town_codex.png -quality 90 "$D/28_codex_by_the_memorial.jpg"
ls -la "$D" | awk '{print $5, $9}' | tail -14
