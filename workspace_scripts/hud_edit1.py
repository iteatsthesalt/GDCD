#!/usr/bin/env python3
"""HUD: the Ember Art meter. Each replacement must match exactly once."""
import sys

path = "/home/claude/ashroot/src/ui/Hud.gd"
src = open(path, encoding="utf-8").read()
edits = [
    ("var counts: Dictionary = {}      # what the HUD has been asked to show (self-test)\n",
     "var counts: Dictionary = {}      # what the HUD has been asked to show (self-test)\n"
     "var _art_flash := 0.0            # the Ember Art has just filled\n"),
    ("func gained(n: int) -> void:\n",
     "## The Ember Art is full: its bar flashes and says which button spends it.\n"
     "func art_ready() -> void:\n"
     "\t_art_flash = 1.0\n"
     "\tcounts[\"art_ready\"] = int(counts.get(\"art_ready\", 0)) + 1\n"
     "\n\nfunc gained(n: int) -> void:\n"),
    ("\t_combo_punch = max(0.0, _combo_punch - delta * 5.0)\n",
     "\t_combo_punch = max(0.0, _combo_punch - delta * 5.0)\n"
     "\t_art_flash = max(0.0, _art_flash - delta * 0.8)\n"),
    ("\t_bar(Rect2(x, y + 66, sw, 12), hero.stamina / max(hero.max_stamina, 1.0), Color(0.35, 0.85, 0.45))\n",
     "\t_bar(Rect2(x, y + 66, sw, 12), hero.stamina / max(hero.max_stamina, 1.0), Color(0.35, 0.85, 0.45))\n"
     "\t_draw_art(hero, Vector2(x + sw + 18, y + 64))\n"),
    ("## The statuses on something, as a row of pictures. Returns the width drawn.\n",
     "## The Ember Art: a short bar beside the stamina. It fills as you fight, glows when it is ready\n"
     "## (with the button that spends it), and runs down while the art burns.\n"
     "func _draw_art(hero, at: Vector2) -> void:\n"
     "\tvar a: Dictionary = Hero.ARTS[hero.being]\n"
     "\tvar col: Color = a[\"color\"]\n"
     "\tvar r := Rect2(at, Vector2(132, 16))\n"
     "\tvar burning: bool = hero.art_t > 0.0\n"
     "\tvar k: float = hero.art_t / float(a[\"time\"]) if burning else hero.art / 100.0\n"
     "\tvar ready: bool = hero.art >= 100.0 and not burning\n"
     "\tdraw_rect(r, Color(0.04, 0.04, 0.06, 0.8))\n"
     "\tdraw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * clampf(k, 0.0, 1.0), r.size.y - 4)),\n"
     "\t\tcol.lightened(0.25) if burning or ready else Color(col.r, col.g, col.b, 0.75))\n"
     "\tvar pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)\n"
     "\tdraw_rect(r, Color(col.r, col.g, col.b, (0.55 + 0.45 * pulse) if ready else 0.5), false, 3.0 if ready else 2.0)\n"
     "\tif _art_flash > 0.0:\n"
     "\t\tvar g := 6.0 + 16.0 * (1.0 - _art_flash)\n"
     "\t\tdraw_rect(r.grow(g), Color(col.r, col.g, col.b, 0.8 * _art_flash), false, 3.0)\n"
     "\tvar label: String = String(a[\"name\"]).to_upper()\n"
     "\tif ready:\n"
     "\t\tlabel = \"%s %s\" % [main.key_hint(\"art\"), label]\n"
     "\t_text(r.position + Vector2(r.size.x + 10, 14), label, 15, col.lightened(0.35) if ready or burning else Color(0.8, 0.8, 0.8, 0.6))\n"
     "\n\n## The statuses on something, as a row of pictures. Returns the width drawn.\n"),
]
for old, new in edits:
    n = src.count(old)
    if n != 1:
        sys.exit("edit matches %d times: %r" % (n, old[:70]))
    src = src.replace(old, new)
open(path, "w", encoding="utf-8").write(src)
print("applied %d edits" % len(edits))
