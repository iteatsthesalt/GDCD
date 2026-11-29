#!/usr/bin/env python3
"""Second batch of one-off edits (Ember Art upkeep, input, HUD hooks). Each must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/actors/Hero.gd": [
        ("\t\tif to.length() > 2.0 + foe.radius:\n\t\t\tout[\"move\"] = _steer(foe.global_position)\n",
         "\t\tif art >= 100.0 and to.length() < 6.0:\n\t\t\tout[\"art\"] = true\n"
         "\t\tif to.length() > 2.0 + foe.radius:\n\t\t\tout[\"move\"] = _steer(foe.global_position)\n"),
        ("\tpost.hold(\"desat\", 0.7 if statuses.has(\"timestop\") else 0.0)\n",
         "\tpost.hold(\"desat\", 0.7 if statuses.has(\"timestop\") or (being == \"unwritten\" and art_t > 0.0) else 0.0)\n"),
        ("\t\t\t_save_t = 0.0\n\t\t\tlife[\"hp\"] = hp\n\t\t\tlife[\"flasks\"] = flasks\n",
         "\t\t\t_save_t = 0.0\n\t\t\tlife[\"hp\"] = hp\n\t\t\tlife[\"flasks\"] = flasks\n\t\t\tlife[\"art\"] = art\n"),
        ("\tstamina = max_stamina\n\tlantern = OmniLight3D.new()\n",
         "\tstamina = max_stamina\n\tart = clampf(float(life.get(\"art\", 0.0)), 0.0, 100.0)\n\tlantern = OmniLight3D.new()\n"),
    ],
    "src/actors/Projectile.gd": [
        ("func _end(wall: bool) -> void:\n",
         "## Ended from outside (the Unwritten's Unmaking takes shots out of the air).\n"
         "func pop() -> void:\n\t_end(false)\n\n\nfunc _end(wall: bool) -> void:\n"),
    ],
    "src/actors/Enemy.gd": [
        ("func _pick_target() -> Actor:\n\tvar list := level.targets_for(team)\n",
         "func _pick_target() -> Actor:\n"
         "\t# someone unseen is lost to it unless they are close enough to touch\n"
         "\tvar here := global_position\n"
         "\tvar list := level.targets_for(team).filter(func(t): return is_instance_valid(t) and (not t.has_status(\"stealth\") or G.flat_dist(t.global_position, here) < 2.6))\n"),
    ],
    "src/autoload/G.gd": [
        ("\t\t\"flask\": [KEY_Q, KEY_R], \"swap\": [KEY_TAB],",
         "\t\t\"flask\": [KEY_Q], \"art\": [KEY_R, KEY_V], \"swap\": [KEY_TAB],"),
        ("\t_add_joy_button(\"flask\", JOY_BUTTON_LEFT_SHOULDER)\n",
         "\t_add_joy_button(\"flask\", JOY_BUTTON_LEFT_SHOULDER)\n\t_add_joy_axis(\"art\", JOY_AXIS_TRIGGER_RIGHT, 1.0)\n"),
    ],
    "src/ui/Touch.gd": [
        ("\t[\"swap\", Vector2(-460, -80), 46.0, \"SWAP\", Color(0.8, 0.6, 1.0)],\n",
         "\t[\"swap\", Vector2(-460, -80), 46.0, \"SWAP\", Color(0.8, 0.6, 1.0)],\n"
         "\t[\"art\", Vector2(-430, -350), 50.0, \"ART\", Color(1.0, 0.75, 0.3)],\n"),
    ],
    "src/core/Main.gd": [
        ("\t\treturn {\"interact\": \"USE\", \"swap\": \"SWAP\", \"lock\": \"LOCK\"}.get(action, \"\")",
         "\t\treturn {\"interact\": \"USE\", \"swap\": \"SWAP\", \"lock\": \"LOCK\", \"art\": \"ART\"}.get(action, \"\")"),
        ("\"dodge\": \"(B)\", \"flask\": \"(LB)\", \"lock\": \"(R3)\"}",
         "\"dodge\": \"(B)\", \"flask\": \"(LB)\", \"lock\": \"(R3)\", \"art\": \"(RT)\"}"),
        ("\"dodge\": \"[Space]\", \"flask\": \"[Q]\", \"lock\": \"[F]\"}",
         "\"dodge\": \"[Space]\", \"flask\": \"[Q]\", \"lock\": \"[F]\", \"art\": \"[R]\"}"),
        ("R3 lock on · LB flask · A use", "R3 lock on · LB flask · RT Ember Art · A use"),
        ("F / middle mouse lock on · Q flask · E use", "F / middle mouse lock on · Q flask · R Ember Art · E use"),
    ],
    "README.md": [
        ("| Flask | Q or R | LB |\n", "| Flask | Q | LB |\n| Ember Art (when its bar is full) | R or V | RT |\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:70]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
