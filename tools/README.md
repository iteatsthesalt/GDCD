# tools

The scripts that produced the game's assets. They are here as a record and a starting point; the game does not
need them to run. Paths inside them point at the build machine (`/home/claude/...`), so change those before reuse.
They call `meshy-cli`, which must be signed in (`meshy auth login`). No keys are stored in this folder.

| Script | What it does |
|---|---|
| `make_manifest.py` → `manifest.json` | The asset list: prompts, account task ids to reuse, polygon budgets. |
| `orchestrate.py` | Runs the static assets through Meshy in parallel: text-to-image, image-to-3D, remesh. |
| `char_pipeline.py` | Rigs each character on the Mixamo skeleton, requests one animation task per clip, merges and packs them. |
| `anim_merge.py` | Adds single-clip animation GLBs to a rig as named clips (reads only the animation data, via HTTP range requests). |
| `anim_timing.py` | Finds the active window and the swing peaks inside every clip (forward kinematics on the Mixamo bones). |
| `glb_optimize.py` | Re-encodes the textures embedded in a GLB (PNG to JPEG) without touching geometry, skins or animations. |
| `glb_info.py` | Prints what is inside a GLB. |
| `package_assets.py` | Copies finished assets into `assets/`, makes the ground textures seamless, derives their normal maps, writes `data/assets.json`. |
| `patch_tex_imports.py` | Gives the tiling textures mipmaps and VRAM compression in their `.import` files. |
| `make_portraits.py` | Cuts UI portraits from the Meshy preview renders. |
| `make_asset_table.py` | Writes `docs/ASSETS.md`. |
| `make_audio.py` | Synthesises every sound effect and music loop (numpy and scipy; no samples). |

## The separate armour

| Script | What it does |
|---|---|
| `glbmesh.py`, `orthoview.py` | Read meshes, skins and joints out of a GLB with numpy, and draw them from the front, side, back and top without a 3D program. |
| `armour_cards.py` | Draws each armour piece by itself, to learn which way it faces and where its edges are. |
| `piece_profile.py` | Prints how wide a piece is at every height: where a cuirass has its waist and can be cut in two. |
| `armour_fit.py` → `data/armour_fit.json` | Where every piece sits on its being in the rest pose: the carrying bone, scale, turn, and the point of the piece that goes on a point of the body. Draws the result; the game reads the JSON. |
| `make_armour_doc.py` | Writes `docs/ARMOUR.md` from the rules the game dumps (`tools/armour_rules.json`), and adds `armour_doc_tail.md`. |
| `gear_portraits.sh` | Cuts the three beings' menu portraits from stills of each in the first form of its armour. |

## The user's own models (made on the Meshy website)

| Script | What it does |
|---|---|
| `meshy_rig_get.py` | Fetches a rig the website made, by its task id (such tasks are in none of the command line's lists): the rigged character, and the walk and run that come with a humanoid rig. |
| `meshy_names.py` | Names and dates a list of task ids, one `get` each. |
| `rig_bones.py` | Lists a rigged GLB's bones: name, parent, rest position, how many vertices each mostly carries. Tells a humanoid rig (mixamorig names) from a Smart Rig (`Bone_001` ...). |
| `retarget.py` | `build`: puts the clips of one of the game's Meshy-rigged characters onto another Meshy humanoid rig, bone by bone, and can carry the rig's skin weights onto a denser model of the same character. `check`: does the same between two of the game's own characters and compares with the clip Meshy itself made. |
| `retarget_checks.sh` | Runs `check` on four pairs of the game's characters. The numbers in `docs/MESHY_NOTES.md` come from it. |
| `build_cast.py` | Builds each of the owner's first five characters for the game: rig, donor of clips, denser model if there is one, textures to 2K. |
| `build_cast2.py` | Builds the owner's twelve further characters the same way, from the humanoid rigs made for them on the website (by task id), their original models where the link was still live, and a donor of clips each. |
| `build_hero.py` | Builds the Knight's body: the owner's Claude Knight on the same website rig, the model and its textures as the owner made them (nothing made smaller), with the player kit's thirteen clips carried from the Knight's earlier body. |
| `get_models.sh`, `get_models.bat` | Fetch the 3D models from the branch `models` of the repository into `assets/` (they are not on `main`). Run before the project is first opened. The `.bat` has never run on Windows. |
| `cast_stats.py` | Reads the figures `docs/MESHY_NOTES.md` gives for those twelve (website and game triangles, bones, clips) from the files. |
| `cast_bones.py` | Bone count of each built character, and whether the bones the tests and fits name are there. |
| `fit_poke.py` | Measures where a body shows through a piece laid over it, by height and by direction round the body. |
| `piece_slab.py` | The box of one slab of a piece model (to find a boot's sole, shaft and heel, or the gap between a pair). |
| `width_profile.py` | How wide a piece is slice by slice along one axis: finds a blade's grip and guard, or the gap between two pieces in one model. |
| `glb_materials.py` | A GLB's materials: metallic and roughness factors and which texture maps each has. |
| `glb_metal_stats.py` | How much of a model's metal-and-roughness texture is metal, and how rough it is on average. |
| `glb_set_metal.py` | Sets the metallic factor of a GLB's materials (used for the Crimson Slime Behemoth, which Meshy textured as polished metal). |
| `probe_foe.sh` | One foe against a hero who stands still, its wind-ups sampled every 0.05 s: where it is and where it aims when it strikes, and every blow the hero takes (`GearRules.probe`). This is how the lunge that ran through its target was found. |
| `hooks_repeat.sh` | The effects tests several times with different seeds, the hero traced after each test (`--fx-hero-trace`): found a hero killed in one test spoiling the next. |
| `agent_prep.py` | Thins a very heavy model (0.2 to 3.5 million triangles) by quadric edge collapse that keeps the texture layout (pymeshlab), brings its textures to 2048 px, writes one GLB. |
| `tex_card.py` | Draws a model in the colours of its own texture, to check that the layout survived the thinning. |
| `rig_shapes.py` | Tabulates the build of every rigged character (height, shoulder and hip width, how the arms hang) to choose a donor. |
| `rig_fit.py` + `rig_samurai.json`, `rig_demon.json` | The earlier way, kept for a model with no rig at all (the game no longer ships its results; its `pose` command still draws any built character at moments of its clips). Gives a model that has no bones the skeleton, skin weights and clips of a rigged character of similar build: joints placed by hand over a drawing, weights taken from the donor's nearest surface and smoothed, clips copied. |
| `anim_global.py` | Compares how the bones of two rigs are turned in the world while they play the same clip. |
