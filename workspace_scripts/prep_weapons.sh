#!/bin/sh
# The owner's two remeshed weapon models as game props (textures to 2K, geometry as it is), and where the
# sword-and-shield model splits into its two pieces.
U=/home/claude/pipeline/user_assets
A=/home/claude/dl/agent
cd /tmp || exit 1
python3 -I /home/claude/scripts/glb_optimize.py $A/01a1e6c4-3aed-763a-b3a5-2948aff5012d/model.glb $U/user_knight_sword.glb --max 2048 --q 90 2>&1 | cut -c1-200
python3 -I /home/claude/scripts/glb_optimize.py $A/01a1e6c5-8623-7590-9d59-c06264416cdb/model.glb $U/user_claude_kit.glb --max 2048 --q 90 2>&1 | cut -c1-200
python3 -I /home/claude/scripts/user_boxes.py $U/user_claude_kit.glb x 2>&1 | cut -c1-90
