#!/usr/bin/env python3
"""Bring the armour mutant list up to date with the worn pieces and the three new enemies."""
PATH = "/home/claude/scripts/mutants_gear.sh"
src = open(PATH).read()
old = """bash $M src/world/Hub.gd 's/^\\tif Assets\\.has_prop("user_katana"):$/\\tif false:/' gearhub collection\n"""
if src.count(old) != 1:
    raise SystemExit("the katana mutant was not found")
new = (
    """bash $M src/world/Hub.gd 's/^\\tif Assets\\.has_prop("user_lava_sword"):$/\\tif false:/' gearhub collection\n"""
    "# the owner's pieces worn by the owner's characters, and the three further enemies\n"
    """bash $M src/world/Hub.gd 's/armourer_wears = GearRig\\.wear(armourer, "user_samurai")/armourer_wears = []/' gearhub armourer\n"""
    """bash $M src/actors/Enemy.gd 's/worn_pieces = GearRig\\.wear(m, String(def\\["wears"\\]))/worn_pieces = []/' gearrules demon\n"""
    """bash $M src/actors/GearRig.gd 's/holder\\.transform = (skel_in \\* m\\.skel\\.get_bone_global_rest(bone))\\.affine_inverse() \\* placement(row, inst)/holder.transform = placement(row, inst)/' gearhub armourer\n"""
    """bash $M src/world/Dungeon.gd 's/^\\t\\t\\["barkhulk", "sporepod", "sporepod"\\],$//' gearrules cast\n"""
    """bash $M src/actors/Enemy.gd 's/"imp": {"name": "Cinder Imp", "model": "user_imp"/"imp": {"name": "Cinder Imp", "model": "goblin"/' gearrules cast\n"""
)
open(PATH, "w").write(src.replace(old, new))
print("mutants:", open(PATH).read().count("bash $M "))
