#!/bin/bash
# Copy the scripts that made the game's assets into the game's tools/ folder (a record; the game does not run them),
# then look through that folder for anything that must not ship (keys, signed links, e-mail addresses).
T=/home/claude/ashroot/tools
S=/home/claude/scripts
P=/home/claude/pipeline
for f in make_manifest.py orchestrate.py char_pipeline.py manifest.json; do cp "$P/$f" "$T/$f"; done
for f in package_assets.py glb_optimize.py glbmesh.py orthoview.py armour_fit.py armour_cards.py piece_profile.py \
         agent_prep.py rig_fit.py tex_card.py make_armour_doc.py anim_global.py rig_shapes.py gear_portraits.sh \
         retarget.py retarget_checks.sh build_cast.py fit_poke.py piece_slab.py rig_bones.py meshy_rig_get.py meshy_names.py \
         build_cast2.py cast_stats.py cast_bones.py width_profile.py glb_materials.py glb_metal_stats.py glb_set_metal.py \
         probe_foe.sh hooks_repeat.sh; do
  cp "$S/$f" "$T/$f"
done
cp "$P/user_assets/rig_samurai.json" "$P/user_assets/rig_demon.json" "$T/"
echo "tools: $(ls "$T" | wc -l) files"
echo "scan (should print nothing below):"
grep -rIl -e "msy_[A-Za-z0-9]" -e "Signature=" -e "Bearer [A-Za-z0-9]" -e "X-Amz-" "$T" /home/claude/ashroot/docs /home/claude/ashroot/data 2>/dev/null
grep -rIoh -e "[A-Za-z0-9._%+-]\+@[A-Za-z0-9.-]\+\.[a-z]\{2,\}" "$T" /home/claude/ashroot/docs /home/claude/ashroot/data 2>/dev/null | sort -u | head
echo "scan done"
