#!/usr/bin/env python3
"""Write docs/ARMOUR.md from the game's own data, so the document cannot drift from the rules.

Reads:
  tools/armour_rules.json   written by the game (scene "geardump") from src/core/Gear.gd
  data/armour_fit.json      where each piece sits (tools/armour_fit.py)
  data/assets.json          what was packaged
Usage: make_armour_doc.py
"""
import json
import os

GAME = "/home/claude/ashroot"
RULES = json.load(open(os.path.join(GAME, "tools", "armour_rules.json")))
FIT = json.load(open(os.path.join(GAME, "data", "armour_fit.json")))
ASSETS = json.load(open(os.path.join(GAME, "data", "assets.json")))
BEINGS = [("knight", "The Ashen Knight (Aldric)"), ("nightfox", "The Nightfox (Sable)"), ("unwritten", "The Unwritten (Nil)")]
PLACE = {"head": "Head", "shoulders": "Shoulders", "chest": "Chest", "limbs": "Limbs"}
ROMAN = ["I", "II", "III"]


def num(v):
    return str(int(v)) if float(v) == int(v) else ("%.2f" % v).rstrip("0").rstrip(".")


def pct(v):
    return "%d%%" % round(float(v) * 100)


def main():
    r = RULES
    out = []
    w = out.append
    w("# Armour and equipment")
    w("")
    w("*Made by `tools/make_armour_doc.py` from `tools/armour_rules.json`, which the game writes from its own rules "
      "(`src/core/Gear.gd`, scene `geardump`). Do not edit the numbers here by hand: change the rules and run the two again.*")
    w("")
    w("Every playable being wears its own set of four separate pieces of armour. Each piece is its own Meshy model, "
      "carried on the rig by a bone, with its own durability. Blows wear a piece down; at nothing it breaks apart, comes off "
      "the body and flies, and what it gave is gone. It stays broken, across floors and across lives, until it is mended, "
      "or changed for another form of the piece that you have forged. Every piece has three forms, unique to its being.")
    w("")
    w("The Knight is the exception in how it looks, not in how it works. His body is one of the owner's own knights "
      "(the Claude Knight, as the owner made him), a model that is in plate already. His four pieces are that plate: "
      "every rule below holds for them, the forge mends and reforges them, the HUD shows them, but they are not drawn as "
      "separate models, so on him nothing hangs loose, flies off, or changes its look with its form.")
    w("")
    w("## The rules in one place")
    w("")
    struck = ", ".join("%s %d" % (PLACE[s].lower(), n) for s, n in r["struck"])
    w("- **Where a blow lands.** One of four places, out of 100: %s." % struck)
    w("- **What a piece does with it.** If a whole piece is worn where the blow lands, it takes a share of the blow on itself "
      "(the tables below) and the hero is spared that much. A place with nothing whole on it takes the whole blow.")
    w("- **Wear.** A piece loses %s durability for every point it takes on itself, and %s more for every blow it takes at all. "
      "A heavy blow (one worth a fifth of the hero's health or more) wears it %s times as fast. "
      "Deeper foes hit harder, so on a floor of level n each blow wears it 1 / (1 + %s × (n - 1)) as much "
      "(the town and the first floor are level 1): a piece lasts about as many blows on every floor."
      % (num(r["wear_per_point"]), num(r["wear_per_blow"]), num(r["heavy_wear"]), num(r["wear_depth"])))
    w("- **What goes past it.** Poison, burning, bleeding and falls do not touch armour and are not reduced by it.")
    w("- **Failing.** Under %s of its durability a piece hangs loose on the body, its square on the HUD pulses red, and you are told."
      % pct(r["low"]))
    w("- **Breaking.** At nothing the piece comes off as a flying model, with a burst, a sound and its name over it. "
      "It gives nothing and takes nothing until it is mended. If it would have taken more than it had left, it takes only what it had.")
    w("- **Temper.** A kill tempers every piece that is worn and whole: %d for an ordinary foe, %d for an elite or a champion, "
      "%d for a boss or a Chaos Lord. A piece needs %d to be reforged into its second form and %d more into its third."
      % (r["temper"]["kill"], r["temper"]["elite"], r["temper"]["boss"], r["temper"]["need"][0], r["temper"]["need"][1]))
    w("- **The Armourer's Forge** (Lastlight, west of the plaza). Paid from the bank. The forge is upkeep: "
      "what is spent there counts toward the town's growth but not toward the next life's Chaos or Luck.")
    w("  - *Mend*: %s, %s or %s embers for each point of durability missing on a first, second or third form, never less than %d."
      % (num(r["repair_rate"][0]), num(r["repair_rate"][1]), num(r["repair_rate"][2]), r["repair_min"]))
    w("  - *Reforge*: %d embers into the second form, %d into the third. The new form is made whole and put on; "
      "the old one stays yours as it was." % (r["reforge_cost"][0], r["reforge_cost"][1]))
    w("  - *Change*: wear any form you have forged. Free. Each form keeps its own wear, so a broken second form can be changed for the first.")
    w("- **Ember Wells.** Once a visit a well patches the worst worn piece: it gets back %s of its durability "
      "(a broken piece is put back on at that). Resting at the well does it too, and the well's own Patch then does "
      "the next worst piece. In the Dive a rest patches nothing." % pct(r["patch"]))
    w("- **Whose it is.** The gear belongs to the being, not to the life. A new incarnation finds it as the last one left it, "
      "but for a broken piece it wears: its rising puts that back together at %s of its durability. Coming into the "
      "town with a piece broken, you are told which, and what it gave. The Dive wears a copy: nothing that happens to "
      "armour there is kept." % pct(r["rise_patch"]))
    w("")
    for being, title in BEINGS:
        s = r["sets"][being]
        w("## %s: %s" % (title, s["set"]))
        w("")
        w("Forms: **%s**, **%s**, **%s**. While all four pieces are worn and whole, *%s*: %s."
          % (s["forms"][0], s["forms"][1], s["forms"][2], s["whole_name"], s["whole_text"]))
        w("")
        w("| Place | Piece | Form | Gives | Durability | Share of a blow | Mend from broken |")
        w("|---|---|---|---|---|---|---|")
        for slot in r["slots"]:
            p = s["pieces"][slot]
            for i in range(r["forms"]):
                w("| %s | %s | %s | %s | %s | %s | %d embers |" % (
                    PLACE[slot] if i == 0 else "", p["names"][i], ROMAN[i], p["gives"][i], num(p["durability"][i]),
                    pct(p["soak"][i]), p["mend_from_broken"][i]))
        w("")
    w("## How the pieces were made (Meshy)")
    w("")
    w("| What | How | Meshy credits |")
    w("|---|---|---|")
    w("| Twelve piece models (four for each being) | text to image, then image to 3D with textures, 80,000 to 100,000 triangles each | 12 x 39 = 468 |")
    w("| Twelve second forms | Meshy retexture of each piece: same mesh, same UVs, new base colour, metal/roughness and normal maps | 12 x 10 = 120 |")
    w("| Three third-form materials | text to image, one tiling material for each being | 3 x 9 = 27 |")
    w("| The Knight's body without plate (no longer in the game) | image to image from his concept, image to 3D (about 300,000 triangles), rig, 13 clips | 12 + 30 + 5 + 39 = 86 |")
    w("| The Knight's sword (no longer in the game) | text to image, image to 3D | 39 |")
    w("| The Armourer's sign | text to image | 9 |")
    w("| **Total** | | **749** |")
    w("")
    w("The first and second forms are full Meshy skins. A third form is the same piece clad by the game in its being's "
      "Meshy-made material: the material is laid over the piece from three sides, the piece's own first skin still shades it, "
      "its own normal map still shapes it, and the bright parts of the material glow. Twelve more re-skins would have cost 120 "
      "credits; 77 were left when the second forms were done.")
    w("")
    w("The Knight has had three bodies. The first had his plate and his sword modelled into it, so armour could not come off "
      "it. The second (`knight_body`, a man in arming clothes, made by an image-to-image edit of his concept) wore the plate "
      "as pieces and held a sword that was a model of its own. Since 6 December 2026 he is one of the owner's own knights: "
      "`user_claude_hero`, the owner's Claude Knight as the owner made him (40,318 triangles, no texture made smaller), on "
      "the humanoid rig Meshy's website made for him, with the Knight's thirteen clips carried onto that rig "
      "(`tools/build_hero.py`). That model is in plate already, so his set is not drawn on him. He carries the owner's sword "
      "and shield, two parts of one model. Neither older body is shipped, nor the second one's sword. The four "
      "pieces made for his set are still his set: on the Armourer's stand and in the forge's pictures.")
    w("")
    w("## Where each piece sits")
    w("")
    w("`data/armour_fit.json` says, for every piece, which bone carries it and where it sits on the body in the rest pose. "
      "It is written by `tools/armour_fit.py`, which reads the bodies' and pieces' GLB files, measures the body from its joints, "
      "and draws the result from five sides so that the numbers can be chosen by looking.")
    w("")
    w("- **Twins.** Shoulder and limb pieces are one model worn twice. The second is the mirror image of the mesh (made once, "
      "when it is first worn), laid on the other side's own joints: a rig is rarely quite symmetric, and the Nightfox's is not "
      "even centred. It is a mirrored mesh on an ordinary placement, not an ordinary mesh on a mirroring placement, because "
      "these skins are seen from both sides and the engine lights a two-sided skin on a mirrored model from the wrong side.")
    w("- **A piece on two bones.** A cuirass with a skirt of plates is one model. Worn whole on the chest, the skirt swings "
      "out of the body whenever its wearer leans. So the model is cut at its waist (`tools/piece_profile.py` finds it): the "
      "breastplate hangs from the chest bone and the skirt from the hips. The Armourer's own cuirass is worn that way, and "
      "the Knight's is cut that way on the stand.")
    w("- **One model, two things.** The owner's sword and shield are one model. A row of the table names which side of a "
      "cut it keeps, so the Knight (and the Claude Knight he meets in the Ossuary) has the sword in his right hand and "
      "the shield on his left forearm. The sword's row also names two points along its blade: the ribbon of light a "
      "swing draws runs between them.")
    w("")
    w("| Being | Place | Model | Carried by |")
    w("|---|---|---|---|")
    names = {"knight": "Knight", "nightfox": "Nightfox", "unwritten": "Unwritten"}
    carried = {"weapon": "Right hand (sword)", "shield": "Left forearm (shield)"}

    def rows_of(label, rows):
        seen = {}
        for row in rows:
            seen.setdefault((row["slot"], row["asset"]), []).append(row["bone"])
        for (slot, asset), bones in seen.items():
            tris = ASSETS["props"].get(asset, {}).get("tris", 0)
            w("| %s | %s | `%s` (%s triangles) | %s |" % (label, PLACE.get(slot, carried.get(slot, slot)), asset,
                                                          format(tris, ","), " and ".join(bones)))

    for being, _title in BEINGS:
        rows_of(names[being], FIT["beings"][being])
        if being in FIT.get("stands", {}):
            rows_of(names[being] + " (on the Armourer's stand only)", FIT["stands"][being])
    w("")
    return "\n".join(out)


if __name__ == "__main__":
    text = main()
    tail_path = os.path.join(GAME, "tools", "armour_doc_tail.md")
    if os.path.exists(tail_path):
        text += open(tail_path).read()
    path = os.path.join(GAME, "docs", "ARMOUR.md")
    open(path, "w").write(text)
    print("wrote", path, len(text.split("\n")), "lines")
