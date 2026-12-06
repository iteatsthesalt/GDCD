# ASHROOT: the 3D models

This branch holds only the game's 3D models: `assets/chars/*.glb` and `assets/props/*.glb`.
The game itself (code, tests, documents, textures, sounds) is on the branch `main`.

To put the models into a checkout of `main`, run `tools/get_models.sh` there (Linux, macOS) or
`tools\get_models.bat` (Windows). By hand, from the project folder:

    git fetch --depth 1 origin models
    git archive FETCH_HEAD assets | tar -xf -

Then let Godot import them once: `godot --headless --path . --import`.

The models were generated with Meshy in the project owner's account. See `CREDITS.md` on `main`.
