#!/usr/bin/env python3
"""One-off edits to Hero.gd for the Ember Art, fear and stealth. Each replacement must match exactly once."""
import sys

path = "/home/claude/ashroot/src/actors/Hero.gd"
src = open(path, encoding="utf-8").read()
edits = [
    ("enum St { IDLE, ATTACK, HEAVY, DODGE, HURT, DRINK, DEAD, CINEMATIC, FALLING }",
     "enum St { IDLE, ATTACK, HEAVY, DODGE, HURT, DRINK, DEAD, CINEMATIC, FALLING, ART }"),
    ("\nvar being := \"knight\"\n",
     "\n## The Ember Art: each being's great working. It fills as you land blows and dodge well, and is\n"
     "## spent all at once (R, or the right trigger).\n"
     "const ARTS := {\n"
     "\t\"knight\": {\"name\": \"Cinderstorm\", \"says\": \"A whirl of fire turns round you for a few seconds and burns what it touches.\", \"time\": 4.5, \"color\": Color(1.0, 0.5, 0.12)},\n"
     "\t\"nightfox\": {\"name\": \"Gloamstep\", \"says\": \"Unseen, quick and furious for a while. The first blow from hiding always crits.\", \"time\": 6.0, \"color\": Color(0.55, 0.6, 1.0)},\n"
     "\t\"unwritten\": {\"name\": \"Unmaking\", \"says\": \"Time stops for everything near you. When it starts again, they pay for it.\", \"time\": 3.2, \"color\": Color(0.5, 0.95, 0.9)},\n"
     "}\n"
     "const ART_REACH := 13.0\n"
     "\nvar being := \"knight\"\n"),
    ("var _from_hiding := false        # this swing began unseen: it crits\n",
     "var _from_hiding := false        # this swing began unseen: it crits\n"
     "var art := 0.0                   # the Ember Art: 0..100, spent all at once\n"
     "var art_t := 0.0                 # seconds left of the art that is burning now\n"
     "var arts_used := 0\n"
     "var _art_tick := 0.0\n"
     "var _art_n := 0\n"
     "var _art_held: Array = []\n"),
    ("\"flask\": false, \"interact\": false, \"interact_held\": false}",
     "\"flask\": false, \"interact\": false, \"interact_held\": false, \"art\": false}"),
    ("\tout[\"flask\"] = Input.is_action_just_pressed(\"flask\")\n",
     "\tout[\"flask\"] = Input.is_action_just_pressed(\"flask\")\n"
     "\tout[\"art\"] = Input.is_action_just_pressed(\"art\")\n"),
    ("\t_feel(delta)\n\tif is_held():\n",
     "\t_feel(delta)\n\t_art_run(delta)\n\tif is_held():\n"),
    ("\tvar intent := _read_human() if human else _read_ai(delta)\n",
     "\tif statuses.has(\"fear\"):\n"
     "\t\t_run_scared(delta)\n"
     "\t\treturn\n"
     "\tvar intent := _read_human() if human else _read_ai(delta)\n"),
    ("\tfor key in [\"attack\", \"heavy\", \"dodge\"]:\n",
     "\tfor key in [\"attack\", \"heavy\", \"dodge\", \"art\"]:\n"),
    ("\t\tSt.DRINK:\n\t\t\tvel = move_input * move_speed * 0.35\n\t\t\tif state_t > 0.75:\n\t\t\t\tset_state(St.IDLE)\n",
     "\t\tSt.DRINK:\n\t\t\tvel = move_input * move_speed * 0.35\n\t\t\tif state_t > 0.75:\n\t\t\t\tset_state(St.IDLE)\n"
     "\t\tSt.ART:\n\t\t\tif state_t > 0.55:\n\t\t\t\tset_state(St.IDLE)\n"),
    ("\tif _queued == \"dodge\" and _try_dodge():\n\t\treturn Vector3.ZERO\n",
     "\tif _queued == \"art\":\n\t\tif _try_art():\n\t\t\treturn Vector3.ZERO\n\t\t_queued = \"\"\n"
     "\tif _queued == \"dodge\" and _try_dodge():\n\t\treturn Vector3.ZERO\n"),
    ("\ttempo += 1\n\tcombat_t = 0.0\n\thits_run += 1\n\thits_t = 3.0\n",
     "\ttempo += 1\n\tcombat_t = 0.0\n\thits_run += 1\n\thits_t = 3.0\n"
     "\tcharge_art((7.0 if heavy else 3.5) + (4.0 if is_crit else 0.0))\n"),
    ("\tadd_status(\"might\", 2.5, 0.3, self)\n\tFxLib.play(level, \"dodge_perfect\"",
     "\tadd_status(\"might\", 2.5, 0.3, self)\n\tcharge_art(14.0)\n\tFxLib.play(level, \"dodge_perfect\""),
]
for old, new in edits:
    n = src.count(old)
    if n != 1:
        sys.exit("edit matches %d times: %r" % (n, old[:70]))
    src = src.replace(old, new)
open(path, "w", encoding="utf-8").write(src)
print("applied %d edits" % len(edits))
