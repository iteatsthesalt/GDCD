#!/bin/bash
# Regenerate the effect textures and get them into the project (import, mipmap patch, import).
cd /home/claude || exit 1
python3 ashroot/tools/make_fx_textures.py | head -1
bash scripts/import_game.sh import_retex | head -1
python3 ashroot/tools/patch_fx_imports.py
bash scripts/import_game.sh import_retex2 | tail -3
