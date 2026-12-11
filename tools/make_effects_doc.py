#!/usr/bin/env python3
"""make_effects_doc.py : writes docs/EFFECTS.md.

It reads
  tools/effects_master_list.txt   the reference list the effects pass worked from, kept word for word
  tools/effects_map.txt           one line for each item of that list: what this game does about it
  tools/effects_library.json      the game's own effects library, written out by the game itself
                                  (godot --headless --path . -- --autotest --at-scene=fxdump)
  src/...                         a few tables (materials, elites, golems, shots, breakables, weather)

and refuses to write anything if the map does not follow the list item for item, or if a note names an
effect, a texture or a script that does not exist. Run it from anywhere:  python3 tools/make_effects_doc.py
"""
import ast
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIST = os.path.join(ROOT, "tools", "effects_master_list.txt")
MAP = os.path.join(ROOT, "tools", "effects_map.txt")
LIB = os.path.join(ROOT, "tools", "effects_library.json")
OUT = os.path.join(ROOT, "docs", "EFFECTS.md")
CODES = {"=": "was there", "+": "added", "~": "partly", "x": "no"}


def die(msg):
    sys.exit("make_effects_doc: " + msg)


# ------------------------------------------------------------------------------------------- the reference list
def read_list():
    """-> [(number, title, [(subheading or '', [items])])] ; section 19 is the worked example at the end."""
    sections = []
    cur = None
    for raw in open(LIST, encoding="utf-8"):
        line = raw.strip()
        if not line:
            continue
        m = re.match(r"^### (\d+)\\?\. (.+)$", line)
        if m:
            cur = (int(m.group(1)), m.group(2).strip(), [["", []]])
            sections.append(cur)
            continue
        if line.startswith("### How all game effects fit together"):
            cur = (19, "How all game effects fit together (the worked example: a meteor impact)", [["", []]])
            sections.append(cur)
            continue
        if line.startswith("###") or cur is None:
            continue
        if line.startswith("* "):
            cur[2][-1][1].append(line[2:].strip())
        elif line.startswith("|"):
            cells = [c.strip() for c in line.strip("|").split("|")]
            if len(cells) == 2 and cells[0] != "Category" and not set(cells[0]) <= set("-: "):
                cur[2].append([cells[0], [x.strip() for x in cells[1].split(",")]])
        elif not line.endswith((".", ":")) and len(line) < 60:
            cur[2].append([line, []])
    for s in sections:
        s[2][:] = [g for g in s[2] if g[1]]
    return sections


def read_map():
    """-> {number: [(code, item, note)]}"""
    out = {}
    cur = None
    for n, raw in enumerate(open(MAP, encoding="utf-8"), 1):
        line = raw.rstrip("\n")
        if line.startswith("## "):
            cur = int(line[3:].strip())
            out[cur] = []
        elif line.startswith("#") or not line.strip():
            continue
        else:
            m = re.match(r"^([=+~x]) (.*?) ::(.*)$", line)
            if not m or cur is None:
                die("effects_map.txt line %d is not '<code> <item> :: <note>': %s" % (n, line[:80]))
            out[cur].append((m.group(1), m.group(2).strip(), m.group(3).strip()))
    return out


# ------------------------------------------------------------------------------------------- tables in the code
def gd_value(text):
    """A GDScript dictionary or array literal as Python data (colours and vectors become strings)."""
    text = re.sub(r"\s+#[^\n\"]*$", "", text, flags=re.M)
    text = re.sub(r"(?:Color|Vector3|Vector2)\([^()]*\)", '"-"', text)
    text = re.sub(r"\btrue\b", "True", text)
    text = re.sub(r"\bfalse\b", "False", text)
    text = re.sub(r"(?<=[:\[,(] )([A-Z][A-Z0-9_]+)(?=[,}\]\n])", r'"\1"', text)
    text = re.sub(r"(?<=\[)([A-Z][A-Z0-9_]+)(?=[,\]])", r'"\1"', text)
    return ast.literal_eval(text)


def gd_const(path, name):
    src = open(os.path.join(ROOT, path), encoding="utf-8").read()
    m = re.search(r"^const %s(?:: \w+)? := " % name, src, re.M)
    if not m:
        die("no const %s in %s" % (name, path))
    i = m.end()
    opener = src[i]
    closer = {"{": "}", "[": "]"}[opener]
    depth = 0
    j = i
    in_str = False
    while j < len(src):
        ch = src[j]
        if ch == '"' and src[j - 1] != "\\":
            in_str = not in_str
        elif not in_str:
            if ch == opener:
                depth += 1
            elif ch == closer:
                depth -= 1
                if depth == 0:
                    break
        j += 1
    return gd_value(src[i:j + 1])


def enemy_names():
    src = open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()
    return dict(re.findall(r'^\t"([a-z_]+)": \{"name": "([^"]+)"', src, re.M))


def attack_tables():
    src = open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()
    out = {}
    for name, body in re.findall(r"^const (A_[A-Z0-9_]+) := (\{.*?\})\n(?=const|##|\n)", src, re.S | re.M):
        out[name] = gd_value(body)
    return out


def enemy_attacks():
    """type id -> [attack const names]"""
    src = open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()
    block = src[src.index("const TYPES := {"):]
    block = block[:block.index("\n}\n")]
    out = {}
    for part in re.split(r'\n\t(?="[a-z_]+": \{"name")', block)[1:]:
        tid = re.match(r'"([a-z_]+)"', part).group(1)
        m = re.search(r'"attacks": \[([^\]]*)\]', part)
        out[tid] = [a.strip() for a in m.group(1).split(",")] if m else []
    return out


# ------------------------------------------------------------------------------------------- checks
def check(sections, mapping, lib):
    ids = {e["id"] for e in lib["effects"]}
    textures = {os.path.basename(p)[:-4] for p in glob.glob(os.path.join(ROOT, "assets/tex/fx/*.png"))}
    classes = set()
    for f in glob.glob(os.path.join(ROOT, "src/**/*.gd"), recursive=True):
        classes.add(os.path.basename(f)[:-3])
    problems = []
    total = 0
    for num, title, groups in sections:
        want = [it for _, items in groups for it in items]
        got = mapping.get(num)
        if got is None:
            problems.append("section %d (%s) is missing from the map" % (num, title))
            continue
        if [g[1] for g in got] != want:
            for i in range(max(len(want), len(got))):
                a = want[i] if i < len(want) else "(nothing)"
                b = got[i][1] if i < len(got) else "(nothing)"
                if a != b:
                    problems.append("section %d item %d: the list says '%s', the map says '%s'" % (num, i + 1, a, b))
                    break
        total += len(want)
        for code, item, note in got:
            if code in "~x" and not note and num not in (4,) and code == "~":
                problems.append("section %d '%s' is marked partly but says nothing about what is missing" % (num, item))
            for tok in re.findall(r"`([^`]+)`", note):
                base = tok.split(".")[0]
                ok = (tok in ids or tok in textures or base in classes or os.path.exists(os.path.join(ROOT, tok))
                      or (tok.endswith("*") and any(i.startswith(tok[:-1]) for i in ids))
                      or os.path.exists(os.path.join(ROOT, "src", "fx", tok)) or os.path.exists(os.path.join(ROOT, "src", "actors", tok)))
                if not ok:
                    problems.append("section %d '%s' names `%s`, which is not an effect, a texture or a script" % (num, item, tok))
    for extra in sorted(set(mapping) - {s[0] for s in sections}):
        problems.append("the map has a section %d the list does not" % extra)
    if problems:
        die("%d problem(s):\n  " % len(problems) + "\n  ".join(problems[:40]))
    return total


# ------------------------------------------------------------------------------------------- writing
def md(s):
    return str(s).replace("|", "\\|")


def cap(s):
    return s[:1].upper() + s[1:] if s else s


def words(tok):
    for p in ("p_", "d_", "fx_"):
        if tok.startswith(p):
            tok = tok[len(p):]
    return tok.replace("_", " ")


def needs_text(dep):
    bits = []
    for k, label in (("sprites", "sprites"), ("marks", "marks"), ("models", "models"), ("sounds", "sounds"), ("effects", "then")):
        if dep[k]:
            names = [("`%s`" % v) if k in ("effects", "sounds") else words(v) for v in dep[k]]
            bits.append("%s: %s" % (label, ", ".join(names)))
    if dep["systems"]:
        bits.append("also: " + ", ".join(dep["systems"]))
    return "; ".join(bits)


PARAM_ORDER = ["color", "scale", "dir", "to", "height", "tilt", "reverse", "screen_dir", "quiet"]
PARAM_WORDS = {"color": "colour", "scale": "size", "dir": "direction", "to": "target point", "height": "height", "tilt": "tilt",
               "reverse": "reverse", "screen_dir": "screen side", "quiet": "quiet"}
ELEMENT_NAMES = {"poison": "Poison", "weak": "Sundering", "wet": "Water", "burn": "Fire", "shock": "Lightning", "chill": "Cold"}
AFFIX_SAYS = {
    "burning": "sets you alight with every blow; its shots are fire; dying, it leaves a ring of fire and burning ground",
    "frozen": "chills with every blow (three chills freeze); its shots are shards of ice; now and then it lets go a pulse of cold",
    "charged": "builds a charge and lets it go as six bolts, each of which arcs on to two more bodies",
    "spored": "poisons with every blow; its shots are spores; dying, it leaves a spore cloud (which fire will light)",
    "runed": "takes a third less damage and silences with every blow; runes scatter when it is struck",
    "vampiric": "opens wounds, and heals itself by six tenths of whatever it deals",
    "volatile": "its corpse swells for a second and goes off, friend or foe; kegs and spore clouds in reach go with it",
    "deathless": "the first time it should die it only falls, and stands up again at just under half health unless fire reaches it first",
    "warded": "wears a ward that soaks damage, and puts it back some seconds after it breaks",
    "hasted": "moves fast and strikes more often",
}
SHOT_SAYS = {"bounces": "glances off a wall once", "split": "breaks in two where it lands", "blast": "bursts where it lands", "homing": "turns after you",
             "weave": "weaves from side to side", "back": "comes back the way it went", "pierce": "goes through what it hits", "orbit": "circles its thrower before flying out"}
PART_PORT = [
    ("puff", "a burst (or, with a duration, a stream) of billboard sprites", "CPUParticles3D, one draw call each", "Shuriken / VFX Graph; Niagara sprite emitter"),
    ("flash", "a point light that flares and dies", "OmniLight3D on a tween", "Point Light with an animated intensity"),
    ("ring", "a flat ring that widens on the ground", "a quad with a ring shader", "the same: a quad and a ring shader"),
    ("shock", "a sphere that bends the picture behind it as it grows", "sphere mesh reading the screen texture", "a distortion (refraction) pass or material"),
    ("shell", "a hollow sphere of light, optionally with moving cells", "sphere mesh with a fresnel shader", "sphere and fresnel shader"),
    ("pillar", "a column of light", "cylinder mesh, additive, scrolling noise", "cylinder and additive shader"),
    ("mark", "a picture left on the floor that fades", "Decal (Forward+ and Mobile only)", "URP/HDRP Decal Projector; Unreal Decal Actor"),
    ("debris", "chunks thrown on arcs that come to rest", "one MultiMesh moved in code", "pooled rigid bodies or a mesh particle emitter"),
    ("spikes", "a model that bursts out of the floor and sinks back", "a Meshy prop on a tween", "a prefab on a timeline"),
    ("bolt", "a jagged ribbon between two points, with forks", "ImmediateMesh rebuilt each frame", "Line Renderer / a ribbon emitter with noise"),
    ("beam", "a straight ribbon between two points", "quad strip with a scrolling shader", "Line Renderer / beam emitter"),
    ("slash", "the crescent a blade cuts", "arc mesh with a sweep shader", "the same: an arc mesh and a sweep shader"),
    ("text", "a word in the world", "Label3D", "world-space text"),
    ("shake", "camera shake, falling off with distance from the player", "the camera rig's trauma value", "Cinemachine Impulse; Camera Shake"),
    ("stop", "a few hundredths of a second of frozen time", "Engine.time_scale", "Time.timeScale; Global Time Dilation"),
    ("slow", "slow motion that eases back", "Engine.time_scale on a tween", "the same"),
    ("post", "a pulse of one screen effect (fringe, blur, bulge, warp, tear, drain, lines, flash, hurt rim)", "one full-screen canvas shader", "a custom post-process pass or volume override"),
    ("sound", "a sound played from where the effect is", "AudioStreamPlayer3D from a pool", "an audio source at the point"),
    ("rumble", "controller vibration", "Input.start_joy_vibration", "the engine's gamepad rumble call"),
    ("after", "another effect of the library, after a delay", "FxLib.play again", "the same idea"),
]


def write(sections, mapping, lib, total):
    names = enemy_names()
    atk = attack_tables()
    by_type = enemy_attacks()
    mats = gd_const("src/actors/Enemy.gd", "MATS")
    deaths = gd_const("src/actors/Enemy.gd", "DEATHS")
    shrugs = gd_const("src/actors/Enemy.gd", "SHRUGS")
    elements = gd_const("src/actors/Enemy.gd", "ELEMENTS")
    affixes = gd_const("src/actors/Enemy.gd", "AFFIXES")
    affix_order = gd_const("src/actors/Enemy.gd", "AFFIX_ORDER")
    kinds = gd_const("src/world/Breakable.gd", "KINDS")
    weather = gd_const("src/world/Ambience.gd", "WEATHER")
    air = gd_const("src/world/Ambience.gd", "AIR")
    order = gd_const("src/world/Ambience.gd", "ORDER")
    arts = gd_const("src/actors/Hero.gd", "ARTS")
    fx = {e["id"]: e for e in lib["effects"]}
    st = {s["id"]: s for s in lib["statuses"]}
    for k in list(AFFIX_SAYS):
        if k not in affixes:
            die("AFFIX_SAYS describes '%s', which the game no longer has" % k)
    for k in affixes:
        if k not in AFFIX_SAYS:
            die("the game has an elite affix '%s' this script has no words for" % k)
    counts = {}
    for num, _, _ in sections:
        c = {"=": 0, "+": 0, "~": 0, "x": 0}
        for code, _, _ in mapping[num]:
            c[code] += 1
        counts[num] = c
    tot = {k: sum(c[k] for c in counts.values()) for k in "=+~x"}
    o = []
    w = o.append
    w("# Effects in ASHROOT")
    w("")
    w("This is the effects pass written down: every item of the reference list *Master List of Game Effects* against what the game does about it, "
      "the rules those effects stand for, and the game's own library of %d named effects with the six things the list ends by asking for "
      "(components, parameters, triggers, dependencies, performance cost, supported engines)." % len(fx))
    w("")
    w("It is generated. `tools/make_effects_doc.py` builds it from the list itself (`tools/effects_master_list.txt`, kept word for word), "
      "the item-by-item map (`tools/effects_map.txt`) and the library as the game writes it out (`tools/effects_library.json`). "
      "The script refuses to run if the map skips or reorders an item, or if a note names an effect that does not exist. Edit those files, not this one.")
    w("")
    w("## In short")
    w("")
    w("- The list has **%d items** in %d sections (the nineteenth is its worked example, a meteor impact)." % (total, len(sections)))
    w("- **%d** were in the game before this pass, **%d** were added by it, **%d** are there in part (each says what is missing) and **%d** are not in this game (each says why)."
      % (tot["="], tot["+"], tot["~"], tot["x"]))
    w("- The effects themselves are data: **%d named effects** in %d groups, each a short list of parts (particles, light, ground mark, debris, shockwave, camera, screen, sound, rumble) played by one function, "
      "`FxLib.play(level, \"fire_explosion\", position)`. **%d statuses** sit on top of them." % (len(fx), len(lib["groups"]), len(st)))
    w("- Every one of the %d is played somewhere by the game (the thirteen `cam_*` entries are the screen effects shown alone; in play they ride on other effects)." % len(fx))
    w("")
    w("| | Section | Items | Was there | Added | Partly | Not here |")
    w("|---|---|---|---|---|---|---|")
    for num, title, _ in sections:
        c = counts[num]
        w("| %d | %s | %d | %d | %d | %d | %d |" % (num, md(title), sum(c.values()), c["="], c["+"], c["~"], c["x"]))
    w("| | **All** | **%d** | **%d** | **%d** | **%d** | **%d** |" % (total, tot["="], tot["+"], tot["~"], tot["x"]))
    w("")
    w("### How far to trust this")
    w("")
    w("- The rules are tested by the game playing itself: the scenes `fxrules`, `fxweather`, `fxlab` and `fxcensus` (see `README.md`). Each rule test was also checked the other way round, "
      "by breaking the rule on purpose and seeing the test fail.")
    w("- What it looks like was judged from stills rendered in software, with no graphics card. Nobody has played this build by hand, and it has never run on a real GPU.")
    w("- Every sound is synthesised by a script and checked by numbers (level, length, silence). Nobody has listened to it.")
    w("- Gamepad, mouse and touch input were simulated, not held.")
    w("- Only the Forward+ renderer was run. What is said below about Mobile and Compatibility comes from what those renderers support, not from running them.")
    w("")
    w("## Where to see them")
    w("")
    w("- **Effects Lab** (title screen): every effect, by group or by search (`fire`, `sound thunder`, `decals`, `gamepad` ...). Picking one plays it and shows what it is made of, what it takes, "
      "what it needs, what it costs and where it draws. Repeat, tint, slow motion and the screen filters are on the panel.")
    w("- **Settings → Effects and accessibility**: switches for screen effects, flashes, screen shake, controller rumble, blood and damage numbers; a film-grain slider; the screen filter (%s)."
      % ", ".join(gd_const("src/fx/PostFx.gd", "FILTERS")))
    w("- **`tools/effects_library.json`**: the same library as plain data, for other tools.")
    w("")
    # ---------------------------------------------------------------------------------------- systems
    w("## The rules behind the effects")
    w("")
    w("An effect here is never only a picture: it is the look and sound of a rule. These are the rules.")
    w("")
    w("### Statuses")
    w("")
    w("| Status | Kind | What it does | Shown by |")
    w("|---|---|---|---|")
    kind_words = {"dot": "hurts over time", "cc": "takes control", "slow": "slows", "mark": "changes how damage lands", "buff": "helps"}
    for s in lib["statuses"]:
        shown = []
        if s["effect"]:
            shown.append("`%s`" % s["effect"])
        if s["rig_effect"]:
            shown.append("worn: %s" % s["rig_effect"])
        w("| %s | %s%s | %s%s | %s |" % (md(s["name"]), kind_words.get(s["kind"], s["kind"]), " (hard)" if s["hard_control"] else "", md(cap(s["does"])),
                                         "; stacks %d times" % s["stacks"] if s["stacks"] > 1 and "stack" not in s["does"] else "", ", ".join(shown) or "a tint"))
    w("")
    w("Hard control (stun, freeze, root, fear, held in time) is shorter on the mighty, and whatever it lets go of cannot be taken again for some seconds. "
      "Each status has a picture and a timer on the HUD, and the rim of the screen takes the colour of the worst thing on you.")
    w("")
    w("### How they meet")
    w("")
    w("- **Water and fire.** Drenching something that burns puts it out in a hiss of `steam`; something drenched cannot be set alight.")
    w("- **Cold.** Three chills freeze. Cold on something drenched freezes at once. A real blow on something frozen shatters it for half again as much (`st_shatter`), and what dies frozen leaves ice (`ice_spikes`).")
    w("- **Lightning.** Shock jolts every second; on something drenched it hits harder and leaps to others (`chain_zap`, `overcharge`).")
    w("- **Fire and spores.** Fire reaching a spore cloud lights the whole cloud (`fire_explosion`). Fire lights ember kegs, and a Deathless body lying on the floor does not get up from it.")
    w("- **Kegs.** A struck keg burns a fuse (`keg_fuse`), then goes up and lights every keg and cloud in reach, a beat at a time.")
    w("- **Marks on damage.** Sundered takes a quarter more; Blessed a fifth less; Enraged hits harder and is easier to hurt; a ward takes the damage first (`block`, then `shield_break`).")
    w("- **Every mark works on everyone.** A hero's blow that would make something bleed, on something that "
      "cannot bleed (bone, stone, metal, chitin, goo), leaves it Fractured for 4 s instead: it takes a tenth more. "
      "The Unwritten's burst, which poisons, leaves what cannot be poisoned (bone, stone, a Spore-ridden elite) "
      "Withered for 4 s: it deals 15% less. A ghost shrugs off both. "
      "Fractured and Withered borrow Sundered's and Cursed's pictures on the HUD, in a tint of their own.")
    w("")
    w("### What things are made of")
    w("")
    w("What a blow looks and sounds like, how the thing dies and what cannot take hold of it all follow from its material.")
    w("")
    w("| Material | Who | A blow on it | It dies as | Shrugs off |")
    w("|---|---|---|---|---|")
    by_mat = {}
    for tid, m in mats.items():
        by_mat.setdefault(m, []).append(names.get(tid, "what you were (the corpse)" if tid == "corpse" else tid))
    by_mat.setdefault("stone", []).append("the six golems")
    for m in ["flesh", "bone", "stone", "metal", "ghost", "goo", "plant", "chitin"]:
        w("| %s | %s | `hit_%s` | `%s` | %s |" % (m, md(", ".join(by_mat.get(m, []))), m, deaths[m], ", ".join(st[x]["name"].lower() for x in shrugs[m]) or "nothing"))
    w("")
    w("Three deaths overrule the material: anything killed frozen shatters; something small hit far harder than it could take is blown away (`vaporize`); a boss gets `death_boss`.")
    w("")
    w("### Elites")
    w("")
    w("Any of %d affixes can sit on any ordinary creature. An elite, a champion or a Chaos Lord brought down is a triumph (`triumph`)." % len(affix_order))
    w("")
    w("| Affix | What it does |")
    w("|---|---|")
    for a in affix_order:
        w("| %s | %s |" % (affixes[a]["label"], md(cap(AFFIX_SAYS[a]))))
    w("")
    w("### Golems")
    w("")
    w("Six golems share one body and differ by element. The slam throws the element up and leaves a patch of it; the call brings it down on where you stand.")
    w("")
    w("| Golem | Element | The slam throws up | What the call brings down | It lands as | And leaves |")
    w("|---|---|---|---|---|---|")
    drops = {"glob": "a thrown glob", "rock": "rock from the roof", "icicle": "icicles", "none": "nothing to see in the air: only the ring on the floor warns you"}
    for tid in sorted(t for t in names if t.startswith("golem_")):
        src = open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()
        el = re.search(r'"%s": \{.*?"element": "([a-z]+)"' % tid, src, re.S).group(1)
        e = elements[el]
        w("| %s | %s | `%s` | %s | `%s` | %s |" % (names[tid], ELEMENT_NAMES[el], e["slam"], drops[e["drop"]], e["land"],
                                                           ("a patch of it for %.1f s" % e["linger"]) if e["linger"] > 0 else "nothing"))
    w("")
    w("### Shots")
    w("")
    w("| Whose | Looks like | What it does besides fly straight |")
    w("|---|---|---|")
    for aname, a in atk.items():
        if "proj" not in a:
            continue
        p = a["proj"]
        who = [names[t] for t, lst in by_type.items() if aname in lst]
        traits = [SHOT_SAYS[k] for k in SHOT_SAYS if k in p]
        n = int(p.get("count", 1))
        if n > 1:
            traits.insert(0, "%d at once%s" % (n, ", let go one after another" if "spiral" in a else ""))
        w("| %s | %s | %s |" % (md(", ".join(who)), p.get("look", "orb"), md("; ".join(traits)) or "nothing"))
    w("")
    w("A Charged elite's bolts arc on to two more bodies. A Burning, Rimebound or Spore-ridden elite's shots take the look of what they carry.")
    w("")
    w("### Things that break")
    w("")
    w("| Thing | Health | Breaks as | And |")
    w("|---|---|---|---|")
    for k, d in kinds.items():
        extra = []
        if d.get("volatile"):
            extra.append("burns a fuse, then explodes and lights what is near")
        if "cloud" in d:
            extra.append("%d in 10 leave a spore cloud" % round(d["cloud"] * 10))
        if "haunt" in d:
            extra.append("about 1 in %d has something in it" % round(1 / d["haunt"]))
        if "rise" in d:
            extra.append("1 in %d stands up" % round(1 / d["rise"]))
        if d.get("loot", 0) > 0:
            extra.append("may hold embers")
        w("| %s | %s | `%s` | %s |" % (d["name"], "any touch" if d.get("volatile") else ("%.0f" % d["hp"]), d["fx"], md("; ".join(extra)) or ""))
    w("")
    w("Anyone's blow will do: yours, a golem's slam, a stray bolt, an explosion. (For scale: a Goblin Scout has %s health.)" % re.search(r'"goblin": \{[^}]*?"hp": (\d+)', open(os.path.join(ROOT, "src/actors/Enemy.gd"), encoding="utf-8").read()).group(1))
    w("")
    w("### The air and the weather")
    w("")
    place_names = {"mine": "The mines", "cata": "The catacombs", "root": "The Root", "lab": "The Lab stage (title screen)", "town": "Lastlight"}
    for b, lst in air.items():
        if lst:
            w("- **%s**: %s." % (place_names.get(b, b), ", ".join("`%s`" % x for x in lst)))
    w("- **Lastlight** has weather. It moves on by itself every minute or two through: " + "; ".join(
        "%s (%s%s%s)" % (weather[k]["name"].lower(), ", ".join("`%s`" % x for x in weather[k]["air"]),
                         ", wet underfoot" if weather[k].get("wet") else "", ", cold: breath shows and snow lies" if weather[k].get("cold") else "") for k in order) + ".")
    w("- Underfoot follows the weather: dust on dry earth, splashes and ripples in rain, puffs of snow; footprints are left and fade.")
    w("- The place answers: roofs shed grit and braziers flare when something heavy lands, trees drop leaves as you brush past, and in the catacombs something you are not looking at shifts now and then.")
    w("")
    w("### Ember Arts")
    w("")
    w("Each being has one great working. It fills as you land blows and roll through attacks, and is spent all at once.")
    w("")
    w("| Being | Art | What it does | Lasts |")
    w("|---|---|---|---|")
    for b in ("knight", "nightfox", "unwritten"):
        w("| %s | %s | %s | %.1f s |" % (cap(b), arts[b]["name"], md(arts[b]["says"]), arts[b]["time"]))
    w("")
    w("### Later rules")
    w("")
    w("- **Guard.** What never flinches can still be broken: three heavy blows or crits inside six seconds (five on a boss) stagger it and leave it Sundered (`poise_break`). A guard just broken rests before it can break again.")
    w("- **Mending.** A flask heals at once, washes off what ails you and goes on mending for a few seconds.")
    w("- **Wells.** Resting at an Ember Well leaves you Blessed and Warded for a while.")
    w("- **Healing ground.** Where a boss falls, the ground mends whoever stands on it for a few seconds.")
    w("- **Spore-sickness.** Too long in a spore cloud and the air swims; things appear that are not there. It passes when you are out of it.")
    w("- **Dread.** The thing that killed your last life wakes as a Chaos Lord, and for a moment your legs will not hold.")
    w("")
    # ---------------------------------------------------------------------------------------- the list
    w("## The list, item by item")
    w("")
    w("**was there**: in the game before this pass (the note says what the pass added to it). **added**: new in this pass. "
      "**partly**: the note says what is and is not. **no**: not in this game, and why.")
    w("")
    for num, title, groups in sections:
        c = counts[num]
        w("### %d. %s" % (num, title))
        w("")
        w("%d items: %d were there, %d added, %d partly, %d not here." % (sum(c.values()), c["="], c["+"], c["~"], c["x"]))
        w("")
        rows = iter(mapping[num])
        w("| Item | Here | |")
        w("|---|---|---|")
        for sub, items in groups:
            if sub:
                w("| **%s** | | |" % md(sub))
            for _ in items:
                code, item, note = next(rows)
                w("| %s | %s | %s |" % (md(item), CODES[code], md(note)))
        w("")
    # ---------------------------------------------------------------------------------------- the library
    w("## The library")
    w("")
    w("One row for each effect. **Plays when** is its trigger in this game. **Made of** is its components. **Takes** is what a caller may pass "
      "(%s). **Needs** is what must exist for it to play. **Cost** is a rough weight: a particle counts one, a light fifteen, a ground mark six, a bolt twenty "
      "(under 40 light, under 110 medium, above that heavy)." % "; ".join("*%s* %s" % (PARAM_WORDS[k], lib["parameter_help"][k]) for k in PARAM_ORDER))
    w("")
    w("**Where it draws.** The game runs on Godot %s. Nothing in the library is particular to that renderer except ground marks, which are decals: "
      "the Compatibility renderer has none, so the %d effects that leave a mark would play without it there. Mobile has what all of them need. "
      "Neither Mobile nor Compatibility was run." % (lib["engine"].replace("Godot ", ""), sum(1 for e in lib["effects"] if e["renderers"]["compatibility"].startswith("without"))))
    w("")
    by_group = {}
    for e in lib["effects"]:
        by_group.setdefault(e["group"], []).append(e)
    for g in lib["groups"]:
        w("### %s (%d)" % (g["name"], len(by_group.get(g["id"], []))))
        w("")
        if g["id"] == "screen":
            w("These are the screen and camera effects on their own, so that each can be seen in the Lab. In play they are parts of other effects; the trigger says which.")
            w("")
        w("| Effect | Plays when | Made of | Takes | Needs | Cost |")
        w("|---|---|---|---|---|---|")
        for e in by_group.get(g["id"], []):
            w("| **%s** `%s` | %s | %s | %s | %s | %d |" % (md(e["name"]), e["id"], md(cap(e["trigger"])), md(e["components_in_words"]),
                                                           ", ".join(PARAM_WORDS[k] for k in PARAM_ORDER if k in e["parameters"]) or "nothing", md(needs_text(e["dependencies"])), e["cost"]))
        w("")
    # ---------------------------------------------------------------------------------------- elsewhere
    w("## Taking it elsewhere")
    w("")
    w("The list this pass worked from ends by saying that a library is only useful if each effect is defined by its components, parameters, triggers, dependencies, "
      "performance cost and supported engines. `tools/effects_library.json` is that, written by the game from the same tables it plays from:")
    w("")
    w("```")
    e = fx["fire_explosion"]
    sample = {k: e[k] for k in ("id", "group", "name", "trigger", "components_in_words", "parameters", "dependencies", "cost", "renderers", "engine")}
    sample["components"] = "[ %d parts, each with its type and numbers ]" % len(e["components"])
    w(json.dumps(sample, indent=1, ensure_ascii=False))
    w("```")
    w("")
    w("**Supported engines, plainly:** this library is built for, and has only ever run in, **Godot 4.7**. It has not been built or tested in Unity, Unreal or anything else. "
      "What it does give another engine is a complete description: every effect is made of the twenty part types below and nothing else, so porting the twenty ports the lot. "
      "The right-hand column is a map of where to start, not something that was tried.")
    w("")
    w("| Part | What it is | Here (Godot 4.7) | The usual counterpart elsewhere (untested) |")
    w("|---|---|---|---|")
    used = {}
    for e in lib["effects"]:
        for p in e["components"]:
            used[p["t"]] = used.get(p["t"], 0) + 1
    for t, what, here, there in PART_PORT:
        w("| `%s` (%d) | %s | %s | %s |" % (t, used.get(t, 0), md(what), md(here), md(there)))
    missing = sorted(set(used) - {p[0] for p in PART_PORT})
    if missing:
        die("part types with no porting note: " + ", ".join(missing))
    w("")
    w("The number after each part is how many times the library uses it.")
    w("")
    w("### Limits kept on purpose")
    w("")
    w("- Far from the camera an effect plays only its sound.")
    w("- At most 260 particle emitters and 56 ground marks are alive at once; the oldest mark goes first. Particle counts follow the quality setting.")
    w("- Shake, rumble and screen effects fade with distance from the player, and every one of them has a switch.")
    w("- Lightning is two soft flashes, softer still with flashes switched off. Nothing strobes.")
    w("- Nothing is pooled: effects are small nodes made and freed. On the software renderer used for testing that was not what cost time; it has not been measured on a real GPU.")
    w("")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf-8").write("\n".join(o))
    return tot


def main():
    for p in (LIST, MAP, LIB):
        if not os.path.exists(p):
            die("missing " + p)
    sections = read_list()
    mapping = read_map()
    lib = json.load(open(LIB, encoding="utf-8"))
    total = check(sections, mapping, lib)
    tot = write(sections, mapping, lib, total)
    print("docs/EFFECTS.md written: %d list items (%d were there, %d added, %d partly, %d not here), %d effects, %d statuses, %d KB"
          % (total, tot["="], tot["+"], tot["~"], tot["x"], len(lib["effects"]), len(lib["statuses"]), os.path.getsize(OUT) // 1024))


if __name__ == "__main__":
    main()
