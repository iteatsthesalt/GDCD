#!/usr/bin/env python3
"""UI hooks for the effects pass: Effects Lab entry points, effects settings screen, the mix. Each must match once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/core/Main.gd": [
        ("func open_rig_lab() -> void:\n\tif _busy:\n\t\treturn\n",
         "func open_rig_lab(effects: bool = false) -> void:\n\tif _busy:\n\t\treturn\n"),
        ("\tstate = \"lab\"\n\tvar panel := RigLabPanel.new()\n\tpanel.lab = lab\n\tpush(panel)\n",
         "\tstate = \"lab\"\n"
         "\tif effects:\n"
         "\t\tlab.set_fx_mode(true)\n"
         "\t\tvar fx_panel := FxLabPanel.new()\n"
         "\t\tfx_panel.lab = lab\n"
         "\t\tpush(fx_panel)\n"
         "\telse:\n"
         "\t\tvar panel := RigLabPanel.new()\n"
         "\t\tpanel.lab = lab\n"
         "\t\tpush(panel)\n"),
        ("# --- input ---------------------------------------------------------------------------------------\n",
         "## In the lab: change between the Rig Lab's panel and the Effects Lab's.\n"
         "func swap_lab_panel(to_effects: bool) -> void:\n"
         "\tif state != \"lab\" or not (level is RigLab):\n"
         "\t\treturn\n"
         "\tclose_all()\n"
         "\tvar lab: RigLab = level\n"
         "\tlab.set_fx_mode(to_effects)\n"
         "\tif to_effects:\n"
         "\t\tvar fx_panel := FxLabPanel.new()\n"
         "\t\tfx_panel.lab = lab\n"
         "\t\tpush(fx_panel)\n"
         "\telse:\n"
         "\t\tvar panel := RigLabPanel.new()\n"
         "\t\tpanel.lab = lab\n"
         "\t\tpush(panel)\n"
         "\n\n# --- input ---------------------------------------------------------------------------------------\n"),
        ("\t\t\t\tif top is RigLabPanel:\n", "\t\t\t\tif top is RigLabPanel or top is FxLabPanel:\n"),
        ("\t_fade_tween = create_tween()\n\t_fade_tween.tween_property(hud, \"fade\", to, time)\n",
         "\tif post:\n\t\tpost.wipe_to(to, time)          # the dark closes in from the edges as the picture fades\n"
         "\t_fade_tween = create_tween()\n\t_fade_tween.tween_property(hud, \"fade\", to, time)\n"),
        ("func _process(_delta: float) -> void:\n\tmouse_look = _mouse_should_look()\n",
         "## What the state of the game does to the sound and the picture: a hero near death hears the\n"
         "## world as if through water, a fight opens the music up, a menu softens the game behind it.\n"
         "func _mix() -> void:\n"
         "\tvar low := 0.0\n"
         "\tvar fight := 0.0\n"
         "\tif in_play() and hero != null and is_instance_valid(hero):\n"
         "\t\tif not hero.alive:\n"
         "\t\t\tlow = 1.0\n"
         "\t\telif hero.hp < hero.max_hp * 0.25:\n"
         "\t\t\tlow = 0.4\n"
         "\t\tif level != null and is_instance_valid(level) and level.cam != null:\n"
         "\t\t\tfight = level.cam.crowd\n"
         "\t\tif hud.boss_ref != null and is_instance_valid(hud.boss_ref):\n"
         "\t\t\tfight = 1.0\n"
         "\tif state == \"dead\":\n"
         "\t\tlow = 1.0\n"
         "\tvar veiled: bool = modals.size() > 0 and in_play()\n"
         "\tSfx.muffle = maxf(low, 0.55 if veiled and get_tree().paused else 0.0)\n"
         "\tSfx.tension = fight\n"
         "\tif post:\n"
         "\t\tpost.hold(\"blur\", 0.7 if veiled and get_tree().paused else 0.0)\n"
         "\n\nfunc _process(_delta: float) -> void:\n\t_mix()\n\tmouse_look = _mouse_should_look()\n"),
    ],
    "src/ui/RigLabPanel.gd": [
        ("\tlv.add_child(UI.button(\"Back to title\", func(): G.main.to_title(), 22, 380))\n",
         "\tlv.add_child(UI.button(\"Effects Lab  ·  every effect in the game\", func(): G.main.swap_lab_panel(true), 20, 380))\n"
         "\tlv.add_child(UI.button(\"Back to title\", func(): G.main.to_title(), 22, 380))\n"),
    ],
    "src/world/RigLab.gd": [
        ("\tbiome = \"lab\"\n\tdanger = false\n", "\tbiome = \"lab\"\n\tdanger = false\n\tSfx.set_space(\"lab\")\n"),
    ],
    "src/ui/Screens.gd": [
        ("\tcol.add_child(UI.button(\"Rig Lab  ·  characters, clips and effects\", func(): main.open_rig_lab(), 28, 520))\n",
         "\tcol.add_child(UI.button(\"Rig Lab  ·  characters, clips and rig effects\", func(): main.open_rig_lab(), 28, 520))\n"
         "\tcol.add_child(UI.button(\"Effects Lab  ·  every effect in the game\", func(): main.open_rig_lab(true), 28, 520))\n"),
        ("\tm.add(UI.spacer(8))\n\tm.add(UI.button(\"Burn the save (everything, forever)\"",
         "\tm.add(UI.button(\"Effects and accessibility …\", func(): main.push(Screens.effects_settings(main)), 24, 700))\n"
         "\tm.add(UI.spacer(8))\n\tm.add(UI.button(\"Burn the save (everything, forever)\""),
        ("static func confirm(title_text: String, text: String, yes: String, cb: Callable, no: String = \"Cancel\") -> Modal:\n",
         "## How much the screen and the controller do. Nothing here changes the rules of the game.\n"
         "static func effects_settings(main) -> Modal:\n"
         "\tvar m := Modal.make(\"EFFECTS\", 760.0, 0.74, \"How much the screen, the speakers and the controller do. None of this changes the rules of the game.\")\n"
         "\tvar toggles := [[\"Screen effects (distortion, colour, blur, speed lines)\", \"post\"], [\"Flashes at full strength\", \"flash\"], [\"Screen shake\", \"shake\"],\n"
         "\t\t[\"Controller rumble\", \"rumble\"], [\"Blood\", \"blood\"], [\"Damage numbers\", \"numbers\"]]\n"
         "\tfor tg in toggles:\n"
         "\t\tvar key: String = tg[1]\n"
         "\t\tvar holder: Array = [null]\n"
         "\t\tvar b := UI.button(\"\", func():\n"
         "\t\t\tSave.settings[key] = not bool(Save.settings.get(key, true))\n"
         "\t\t\tSave.mark()\n"
         "\t\t\tmain.apply_settings()\n"
         "\t\t\tholder[0].text = \"%s:  %s\" % [tg[0], \"on\" if bool(Save.settings[key]) else \"off\"], 24, 700)\n"
         "\t\tb.text = \"%s:  %s\" % [tg[0], \"on\" if bool(Save.settings.get(key, true)) else \"off\"]\n"
         "\t\tholder[0] = b\n"
         "\t\tm.add(b)\n"
         "\tvar grain_row := UI.hbox(20)\n"
         "\tvar grain_label := UI.label(\"Film grain  %d%%\" % int(round(float(Save.settings.get(\"grain\", 0.0)) * 100.0)), 24)\n"
         "\tgrain_label.custom_minimum_size.x = 260\n"
         "\tgrain_row.add_child(grain_label)\n"
         "\tvar on_grain := func(v: float) -> void:\n"
         "\t\tSave.settings[\"grain\"] = v\n"
         "\t\tSave.mark()\n"
         "\t\tgrain_label.text = \"Film grain  %d%%\" % int(round(v * 100.0))\n"
         "\t\tmain.apply_settings()\n"
         "\tgrain_row.add_child(UI.slider(float(Save.settings.get(\"grain\", 0.0)), on_grain, 0.0, 1.0, 0.05))\n"
         "\tm.add(grain_row)\n"
         "\tvar fh: Array = [null]\n"
         "\tvar fb := UI.button(\"\", func():\n"
         "\t\tSave.settings[\"filter\"] = (int(Save.settings.get(\"filter\", 0)) + 1) % PostFx.FILTERS.size()\n"
         "\t\tSave.mark()\n"
         "\t\tmain.apply_settings()\n"
         "\t\tfh[0].text = \"Screen filter:  %s\" % String(PostFx.FILTERS[int(Save.settings[\"filter\"])]), 24, 700)\n"
         "\tfb.text = \"Screen filter:  %s\" % String(PostFx.FILTERS[clampi(int(Save.settings.get(\"filter\", 0)), 0, PostFx.FILTERS.size() - 1)])\n"
         "\tfh[0] = fb\n"
         "\tm.add(fb)\n"
         "\tm.add(UI.wrapped(\"With flashes off, bright bursts are dimmed and slowed. With screen effects off the picture is never bent, blurred or tinted; a plain red edge still shows when you are hurt.\", 18, G.C_DIM, 700))\n"
         "\tm.add_close(\"Back\")\n"
         "\tm.focus_first()\n"
         "\treturn m\n"
         "\n\n"
         "static func confirm(title_text: String, text: String, yes: String, cb: Callable, no: String = \"Cancel\") -> Modal:\n"),
        ("\tvar toggles := [[\"Invert look up / down\", \"invert_y\"], [\"Camera swings round behind you as you run\", \"follow\"], [\"Screen shake\", \"shake\"],\n\t\t[\"Fullscreen\", \"fullscreen\"], [\"Touch controls\", \"touch\"]]\n",
         "\tvar toggles := [[\"Invert look up / down\", \"invert_y\"], [\"Camera swings round behind you as you run\", \"follow\"],\n\t\t[\"Fullscreen\", \"fullscreen\"], [\"Touch controls\", \"touch\"]]\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:80]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
