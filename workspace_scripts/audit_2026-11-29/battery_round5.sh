#!/bin/bash
# Audit battery, 29 Nov: everything the 16 Nov battery ran, one Godot at a time, on the unchanged source.
# A copy of src is taken first; after the mutant round the source is compared with it (a mutant run that is
# cut off can leave a broken line behind).
L=/home/claude/logs
S=/home/claude/scripts
P=$L/battery5_progress.txt
SNAP=/home/claude/tmp/src_snapshot_1129
rm -rf "$SNAP"
mkdir -p "$SNAP"
cp -a /home/claude/ashroot/src "$SNAP/src"
echo "battery5 start $(date +%H:%M:%S)" > $P
bash $S/gear_regress.sh > $L/battery5_gear.txt 2>&1
echo "gear_regress done $(date +%H:%M:%S)" >> $P
bash $S/final_regression.sh > $L/battery5_selfplay.txt 2>&1
echo "self-play done $(date +%H:%M:%S)" >> $P
bash $S/static_audits.sh > $L/battery5_static.txt 2>&1
python3 $S/fx_strict.py > $L/battery5_fxstrict.txt 2>&1
python3 $S/map_claims.py > $L/battery5_claims.txt 2>&1
echo "audits done $(date +%H:%M:%S)" >> $P
bash $S/mutants_gear.sh > $L/battery5_mutants.txt 2>&1
echo "mutants done $(date +%H:%M:%S)" >> $P
if diff -r "$SNAP/src" /home/claude/ashroot/src > $L/battery5_srcdiff.txt 2>&1; then
  echo "source identical to the copy taken before the battery" >> $P
else
  echo "SOURCE DIFFERS from the copy taken before the battery (see battery5_srcdiff.txt)" >> $P
fi
echo "battery5 done $(date +%H:%M:%S)" >> $P
