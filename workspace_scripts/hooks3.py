#!/usr/bin/env python3
"""Third hooks batch: guard counts every being's heavy blow and rests after a break; thin footprints;
a reclaimed memorial's flame goes cold. Each replacement must match exactly once."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/actors/Hero.gd": [
        ("\tvar opts := {\"kb\": 7.5 if heavy else 4.0, \"crit\": is_crit, \"stagger\": 0.0}\n",
         "\tvar opts := {\"kb\": 7.5 if heavy else 4.0, \"crit\": is_crit, \"stagger\": 0.0, \"heavy\": heavy}\n"),
    ],
    "src/actors/Enemy.gd": [
        ("var _guard_t := 0.0\n", "var _guard_t := 0.0\nvar _guard_cd := 0.0             # a guard just broken cannot be broken again at once\n"),
        ("\tif _guard_t > 0.0:\n\t\t_guard_t -= delta\n\t\tif _guard_t <= 0.0:\n\t\t\t_guard = 0\n",
         "\t_guard_tick(delta)\n"),
        ("\tif poise >= 1.0 and alive and state != St.COWED and (float(opts.get(\"stagger\", 0.0)) >= 0.5 or opts.get(\"crit\", false)):\n"
         "\t\t_guard += 1\n"
         "\t\t_guard_t = 6.0\n"
         "\t\tif _guard >= (5 if is_boss else 3):\n"
         "\t\t\t_guard = 0\n",
         "\tif poise >= 1.0 and alive and state != St.COWED and _guard_cd <= 0.0 and (opts.get(\"heavy\", false) or opts.get(\"crit\", false)\n"
         "\t\t\tor float(opts.get(\"stagger\", 0.0)) >= 0.5):\n"
         "\t\t_guard += 1\n"
         "\t\t_guard_t = GUARD_MEMORY\n"
         "\t\tif _guard >= guard_needs():\n"
         "\t\t\t_guard = 0\n"
         "\t\t\t_guard_cd = 8.0 if is_boss else 5.0\n"),
        ("## Deathless: the first time it should die it only falls, and gets up again — unless it is burning.\n",
         "## How many heavy blows or crits, close together, break the guard of something that never flinches.\n"
         "func guard_needs() -> int:\n"
         "\treturn 5 if is_boss else 3\n"
         "\n\n"
         "## The count is forgotten a few seconds after the last heavy blow, and a guard just broken rests.\n"
         "func _guard_tick(delta: float) -> void:\n"
         "\t_guard_cd = maxf(0.0, _guard_cd - delta)\n"
         "\tif _guard_t > 0.0:\n"
         "\t\t_guard_t -= delta\n"
         "\t\tif _guard_t <= 0.0:\n"
         "\t\t\t_guard = 0\n"
         "\n\n"
         "## Deathless: the first time it should die it only falls, and gets up again — unless it is burning.\n"),
        ("const AFFIX_ORDER", "const GUARD_MEMORY := 6.0        # seconds a heavy blow is remembered toward breaking a guard\nconst AFFIX_ORDER"),
    ],
    "src/fx/FxLib.gd": [
        ("\t\t\tif decal != null and part.has(\"long\"):\n\t\t\t\tdecal.size.z *= float(part[\"long\"])\n",
         "\t\t\tif decal != null and part.has(\"long\"):\n\t\t\t\tdecal.size.z *= float(part[\"long\"])\n"
         "\t\t\tif decal != null and part.has(\"deep\"):\n\t\t\t\tdecal.size.y = float(part[\"deep\"])     # a thin mark stays off the feet that made it\n"),
    ],
    "src/fx/defs/FxCombat.gd": [
        ("\"life\": 14.0, \"aim\": true, \"long\": 1.25}])\n", "\"life\": 14.0, \"aim\": true, \"long\": 1.25, \"deep\": 0.3}])\n"),
    ],
    "src/world/Dungeon.gd": [
        ("\t\t\tdrop_embers(pos + Vector3(0, 1, 0), int(m[\"embers\"]))\n\t\t\tm[\"embers\"] = 0\n",
         "\t\t\tdrop_embers(pos + Vector3(0, 1, 0), int(m[\"embers\"]))\n\t\t\tm[\"embers\"] = 0\n"
         "\t\t\t# its embers given back, the flame on it goes cold\n"
         "\t\t\tif is_instance_valid(cold_fire):\n"
         "\t\t\t\tcold_fire.queue_free()\n"
         "\t\t\tvar gone_cold := FxParts.flame(0.24, Color(0.3, 0.9, 0.85), 0.0, false)\n"
         "\t\t\tgone_cold.position.y = 2.2 * wear + 0.05\n"
         "\t\t\tit.add_child(gone_cold)\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:100]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
