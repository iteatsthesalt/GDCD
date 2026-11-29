#!/usr/bin/env python3
"""Fixes to tools/make_effects_doc.py after reading its first output (each must match exactly once)."""
import sys

PATH = "/home/claude/ashroot/tools/make_effects_doc.py"
FIX = [
    # parameters in a fixed, sensible order (the JSON sorts its keys)
    ('PARAM_WORDS = {"color": "colour",',
     'PARAM_ORDER = ["color", "scale", "dir", "to", "height", "tilt", "reverse", "screen_dir", "quiet"]\nPARAM_WORDS = {"color": "colour",'),
    ('", ".join(PARAM_WORDS[k] for k in e["parameters"]) or "nothing"',
     '", ".join(PARAM_WORDS[k] for k in PARAM_ORDER if k in e["parameters"]) or "nothing"'),
    ('"; ".join("*%s* %s" % (PARAM_WORDS[k], v) for k, v in lib["parameter_help"].items())',
     '"; ".join("*%s* %s" % (PARAM_WORDS[k], lib["parameter_help"][k]) for k in PARAM_ORDER)'),
    # sounds are ids, not words
    ('            names = [("`%s`" % v) if k in ("effects",) else words(v) for v in dep[k]]\n',
     '            names = [("`%s`" % v) if k in ("effects", "sounds") else words(v) for v in dep[k]]\n'),
    # golems: what falls, and how it lands
    ('    w("| Golem | Element | The slam throws up | The call brings down | The call leaves |")\n    w("|---|---|---|---|---|")\n',
     '    w("| Golem | Element | The slam throws up | What the call brings down | It lands as | And leaves |")\n    w("|---|---|---|---|---|---|")\n'),
    ('    drops = {"glob": "a thrown glob", "rock": "rock from the roof", "icicle": "icicles", "none": "nothing you can see coming but the mark on the floor"}\n',
     '    drops = {"glob": "a thrown glob", "rock": "rock from the roof", "icicle": "icicles", "none": "nothing to see in the air: only the ring on the floor warns you"}\n'),
    ('        w("| %s | %s | `%s` | %s, landing as `%s` | %s |" % (names[tid], ELEMENT_NAMES[el], e["slam"], drops[e["drop"]], e["land"],\n',
     '        w("| %s | %s | `%s` | %s | `%s` | %s |" % (names[tid], ELEMENT_NAMES[el], e["slam"], drops[e["drop"]], e["land"],\n'),
    ('("a patch for %.1f s" % e["linger"]) if e["linger"] > 0 else "nothing"))',
     '("a patch of it for %.1f s" % e["linger"]) if e["linger"] > 0 else "nothing"))'),
    # breakables
    ('    w("| Thing | Blows to break | Breaks as | And |")', '    w("| Thing | Health | Breaks as | And |")'),
    ('"one touch" if d.get("volatile") else ("%.0f health" % d["hp"])', '"any touch" if d.get("volatile") else ("%.0f" % d["hp"])'),
    ('    w("Anyone\'s blow will do: yours, a golem\'s slam, a stray bolt, an explosion.")',
     '    w("Anyone\'s blow will do: yours, a golem\'s slam, a stray bolt, an explosion. (For scale: a Goblin Scout has %s health.)" % re.search(r\'"goblin": \\{[^}]*?"hp": (\\d+)\', open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()).group(1))'),
    # places
    ('"lab": "The labs"', '"lab": "The Lab stage (title screen)"'),
    # elites
    ('    w("Any of ten affixes can sit on any ordinary creature. An elite brought down is a triumph (`triumph`).")',
     '    w("Any of %d affixes can sit on any ordinary creature. An elite, a champion or a Chaos Lord brought down is a triumph (`triumph`)." % len(affix_order))'),
]
src = open(PATH, encoding="utf-8").read()
for old, new in FIX:
    n = src.count(old)
    if n != 1:
        sys.exit("matches %d times: %s" % (n, old[:90]))
    src = src.replace(old, new)
open(PATH, "w", encoding="utf-8").write(src)
print("%d fixes" % len(FIX))
