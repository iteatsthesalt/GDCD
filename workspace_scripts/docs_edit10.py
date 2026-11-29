#!/usr/bin/env python3
"""tools/README.md: the tools that put the owner's characters on Meshy's own rigs."""
PATH = "/home/claude/ashroot/tools/README.md"
src = open(PATH).read()
old_head = "## The user's own models (made with the Meshy Agent)\n\n| Script | What it does |\n|---|---|\n"
if src.count(old_head) != 1:
    raise SystemExit("heading not found")
new_head = (
    "## The user's own models (made on the Meshy website)\n\n| Script | What it does |\n|---|---|\n"
    "| `meshy_rig_get.py` | Fetches a rig the website made, by its task id (such tasks are in none of the command line's lists): the rigged character, and the walk and run that come with a humanoid rig. |\n"
    "| `meshy_names.py` | Names and dates a list of task ids, one `get` each. |\n"
    "| `rig_bones.py` | Lists a rigged GLB's bones: name, parent, rest position, how many vertices each mostly carries. Tells a humanoid rig (mixamorig names) from a Smart Rig (`Bone_001` ...). |\n"
    "| `retarget.py` | `build`: puts the clips of one of the game's Meshy-rigged characters onto another Meshy humanoid rig, bone by bone, and can carry the rig's skin weights onto a denser model of the same character. `check`: does the same between two of the game's own characters and compares with the clip Meshy itself made. |\n"
    "| `retarget_checks.sh` | Runs `check` on four pairs of the game's characters. The numbers in `docs/MESHY_NOTES.md` come from it. |\n"
    "| `build_cast.py` | Builds each of the owner's five characters for the game: rig, donor of clips, denser model if there is one, textures to 2K. |\n"
    "| `fit_poke.py` | Measures where a body shows through a piece laid over it, by height and by direction round the body. |\n"
    "| `piece_slab.py` | The box of one slab of a piece model (to find a boot's sole, shaft and heel, or the gap between a pair). |\n"
)
src = src.replace(old_head, new_head)
old_fit = "| `rig_fit.py` + `rig_samurai.json`, `rig_demon.json` | Gives a model that has no bones"
if src.count(old_fit) != 1:
    raise SystemExit("rig_fit row not found")
src = src.replace(old_fit, "| `rig_fit.py` + `rig_samurai.json`, `rig_demon.json` | The earlier way, kept for a model with no rig at all (the game no longer ships its results; its `pose` command still draws any built character at moments of its clips). Gives a model that has no bones")
open(PATH, "w").write(src)
print("edited tools/README.md")
