# ASHROOT: the 3D models

This branch holds only the game's 3D models: `assets/chars/*.glb` and `assets/props/*.glb`.
The game itself (code, tests, documents, textures, sounds) is on the branch `main`.
The two branches share no history: this one began empty.

## Putting the models into a checkout of `main`

Run `tools/get_models.sh` there (Linux, macOS) or `tools\get_models.bat` (Windows). By hand, from the
project folder:

    git fetch --depth 1 origin models
    git archive FETCH_HEAD assets | tar -xf -

Then let Godot import them once: `godot --headless --path . --import`. "Run it" in the README on `main` has
every step and says how much disk it takes.

## Changing a model

`main` names every model the game needs in `data/assets.json`, and keeps each model's import settings
(`<name>.glb.import`) beside where the model goes. So a model is added, replaced or removed on both branches:
its file here, its entry and its import settings on `main`.

To change the file here, work in a clone of this branch alone. Only its newest state is needed:

    git clone --depth 1 --branch models <the repository's address> ashroot-models
    cd ashroot-models
    cp /path/to/new_model.glb assets/chars/
    git add assets/chars/new_model.glb
    git commit -m "Models: add new_model"
    git push

Models are never reduced: no decimation, no smaller textures. That is the project owner's rule.

The models were generated with Meshy in the project owner's account. See `CREDITS.md` on `main`.
