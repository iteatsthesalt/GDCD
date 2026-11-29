#!/usr/bin/env python3
"""gear_docs_shots.sh: new still folders, the owner's characters on Meshy's rigs, and the three further foes."""
PATH = "/home/claude/scripts/gear_docs_shots.sh"
src = open(PATH).read()
pairs = [
    ("N=${N:-/home/claude/shots/i/gearlab_unwritten}", "N=${N:-/home/claude/shots/k/gearlab_unwritten}"),
    ("T=${T:-/home/claude/shots/i/geartown_knight}", "T=${T:-/home/claude/shots/n/geartown_knight}"),
    ("PK=${PK:-/home/claude/shots/i/gearplay_knight}", "PK=${PK:-/home/claude/shots/k/gearplay_knight}"),
    ("PN=${PN:-/home/claude/shots/h/gearplay_unwritten}", "PN=${PN:-/home/claude/shots/p/gearplay_unwritten}"),
    ("G=${G:-/home/claude/shots/h/gearguests_knight}", "G=${G:-/home/claude/shots/n/gearguests_knight}"),
    ('convert "$W/guests.png" -quality 88 "$D/23_owners_models_on_borrowed_bones.jpg"\n',
     'rm -f "$D/23_owners_models_on_borrowed_bones.jpg"\n'
     'convert "$W/guests.png" -quality 88 "$D/23_owners_samurai_and_demon.jpg"\n'
     'montage "$G"/*_user_drixelax_idle_quarter.png "$G"/*_user_drixelax_close.png "$G"/*_user_barkhulk_idle_quarter.png "$G"/*_user_barkhulk_close.png \\\n'
     '  "$G"/*_user_imp_idle_quarter.png "$G"/*_user_imp_close.png -tile 6x1 -geometry 480x270+4+4 -background "#101014" "$W/cast.png"\n'
     'convert "$W/cast.png" -quality 88 "$D/24_owners_three_more.jpg"\n'
     'convert "$T/05_town_collection_blades.png" -quality 90 "$D/25_armourer_in_her_armour.jpg"\n'),
    ("| tail -12", "| tail -14"),
]
for old, new in pairs:
    if src.count(old) != 1:
        raise SystemExit(f"found {src.count(old)} times: {old[:60]!r}")
    src = src.replace(old, new)
open(PATH, "w").write(src)
print("edited gear_docs_shots.sh")
