#!/usr/bin/env python3
"""README, CREDITS and DESIGN after the owner's characters moved to Meshy's own rigs, put on the owner's own pieces,
and were joined by three more."""
ROOT = "/home/claude/ashroot/"


def edit(path, pairs):
    src = open(ROOT + path).read()
    for old, new in pairs:
        if src.count(old) != 1:
            raise SystemExit(f"{path}: found {src.count(old)} times: {old[:80]!r}")
        src = src.replace(old, new)
    open(ROOT + path, "w").write(src)
    print("edited", path)


edit("CREDITS.md", [
    ("""**The Armourer, the Lava-Scaled Demon and the Armourer's collection** (seven models: Female Samurai, Samurai Modular
Armor Set, Samurai Greaves Boots, Samurai Serrated Katana, Demon Warrior, Demon Lava Sword, Demon Lava Shield) were
made by the project owner with the Meshy 3D Agent. For the game they were thinned with
[PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab) (a tool; none of it ships) and the two characters were
given the bones and clips of Meshy-rigged characters already in the game (`tools/rig_fit.py`).""",
     """**The Armourer and what she wears, the Lava-Scaled Demon and what he carries** (seven models: Female Samurai, Samurai
Modular Armor Set, Samurai Greaves Boots, Samurai Serrated Katana, Demon Warrior, Demon Lava Sword, Demon Lava
Shield) were made by the project owner with the Meshy 3D Agent, and **Drixelax, the Sporebark Hulk and the Cinder
Imp** are three more of the owner's own Meshy characters. The Agent's models were thinned with
[PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab) (a tool; none of it ships). All five characters stand on
humanoid rigs made by Meshy's website; the game's clips, which Meshy made for other characters, were carried onto
those rigs by `tools/retarget.py`."""),
])
edit("README.md", [
    ("""**The Armourer** who stands at the forge, the black-and-red armour, greaves, katana, burning sword and shield in
her collection beside it, and the **Lava-Scaled Demon** you meet in the Crimson Ossuary are the owner's own models,
made with the Meshy Agent (`docs/MESHY_NOTES.md` says how they were brought in).""",
     """**The Armourer** who stands at the forge is the owner's own Samurai, wearing the owner's own black-and-red
armour and greaves with the serrated katana at her hip. The **Lava-Scaled Demon** you meet in the Crimson Ossuary is
the owner's Demon Warrior, with the owner's burning sword in his hand and shield on his arm (a second sword and
shield stand on the rack beside the forge). **Drixelax**, the **Sporebark Hulk** and the **Cinder Imp** are three
more of the owner's characters, met deeper down. All were made on the Meshy website and stand on Meshy's own rigs
(`docs/MESHY_NOTES.md` says how they were brought in)."""),
    ("Any of the 23 characters,", "Any of the 26 characters,"),
    ("the rules, blows, breaking, what is drawn, the Demon (ten tests)", "the rules, blows, breaking, what is drawn, the Demon, the owner's cast (eleven tests)"),
    ("the forge, its screen, the Armourer, her collection (four tests)", "the forge, its screen, the Armourer in her armour, her collection (four tests)"),
])
edit("docs/DESIGN.md", [
    ("""have the **Lava-Scaled Demon** with two Horned Skulls: the owner's own Demon Warrior, moving on the Obsidian Golem's
bones and striking with its three blows (punch, slam, fists). It is stone and fire: it does not burn or bleed.""",
     """have the **Lava-Scaled Demon** with two Horned Skulls: the owner's own Demon Warrior on Meshy's own rig, carrying
the owner's lava sword and shield, striking with the Obsidian Golem's three blows (swing, slam, both fists) at the
golem's timing. It is stone and fire: it does not burn or bleed. Three more of the owner's characters come with the
last packs of a biome's list, so only on deeper floors: **Drixelax** (fights like a Crimsontaken, sets you
burning) with two **Cinder Imps** (quick and weak, like Goblin Scouts) or a second Drixelax and a Crimsontaken, and
the **Sporebark Hulk** (a golem's blows, poison instead of fire, and it burns: it is wood) with two Spore Pods."""),
])
