#!/usr/bin/env python3
"""map_claims.py : checks the claims in tools/effects_map.txt that say an effect is built a particular way
(has a flare sprite, pulls its particles inward, swirls, has a column of light ...) against the library as
the game wrote it out."""
import json

lib = json.load(open("/home/claude/ashroot/tools/effects_library.json", encoding="utf-8"))
fx = {e["id"]: e for e in lib["effects"]}


def parts(eid, depth=0):
    out = []
    for p in fx[eid]["components"]:
        out.append(p)
        if p["t"] == "after" and depth < 3:
            out += parts(p["id"], depth + 1)
    return out


def has(eid, pred):
    return any(pred(p) for p in parts(eid))


def tex(name):
    return lambda p: p["t"] == "puff" and str(p.get("tex", "p_dot")).startswith(name)


def kind(t):
    return lambda p: p["t"] == t


pull_in = lambda p: p["t"] == "puff" and float(p.get("pull", 0)) > 0
push_out = lambda p: p["t"] == "puff" and float(p.get("pull", 0)) < 0
swirl = lambda p: p["t"] == "puff" and float(p.get("swirl", 0)) != 0
climbs = lambda p: p["t"] == "puff" and float(p.get("swirl", 0)) != 0 and float(p.get("grav", 0)) > 0
CLAIMS = [
    ("Sparks: stretched spark sprites", ["hit_metal", "parry", "ricochet"], tex("p_spark")),
    ("Lens flares: a flare sprite", ["hit_crit", "finisher"], tex("p_flare")),
    ("Particle attraction", ["charge_up", "implosion", "spawn_in"], pull_in),
    ("Particle repulsion", ["air_blast"], push_out),
    ("Particle swirls", ["cinderstorm", "cyclone"], swirl),
    ("Particle spirals: a swirl that climbs", ["fire_tornado"], climbs),
    ("Particle vortexes", ["cyclone", "void_portal"], swirl),
    ("Particle reconstruction: motes gathering", ["spawn_in", "necro_rise"], pull_in),
    ("Light shafts: columns of light", ["holy_beam", "loot_beam", "level_up", "fire_pillar"], kind("pillar")),
    ("Energy beams: the tether", ["soul_drain"], lambda p: p["t"] in ("beam", "bolt")),
    ("Shrapnel: shards", ["st_shatter", "crystal_burst"], lambda p: (p["t"] == "puff" and str(p.get("tex", "")).startswith("p_shard")) or (p["t"] == "debris" and p.get("kind") == "shard")),
    ("Shockwaves: a ring that bends the air", ["ground_slam", "fire_explosion"], kind("shock")),
    ("Scorch marks", ["fire_explosion", "fire_ground"], lambda p: p["t"] == "mark" and p.get("tex") == "d_scorch"),
    ("Cracks", ["ground_slam", "crater"], lambda p: p["t"] == "mark" and p.get("tex") == "d_cracks"),
    ("Glowing cracks under an Obsidian Golem's slam", ["lava_cracks"], lambda p: p["t"] == "mark" and float(p.get("glow", 0)) > 0),
    ("Blood decals", ["hit_flesh", "bleed_drip", "blood_rain"], lambda p: p["t"] == "mark" and p.get("tex") == "d_blood"),
    ("Lightning bolts: a jagged ribbon", ["lightning_strike", "chain_zap"], kind("bolt")),
    ("Magic circles / sigils", ["magic_circle", "summon"], lambda p: p["t"] == "mark" and str(p.get("tex", "")).startswith("d_circle")),
    ("Runes", ["rune_burst"], tex("p_rune")),
    ("Bubbles", ["bubbles", "st_poison"], tex("p_bubble")),
    ("Hit-stop is kept for your own blows (no effect carries one except the Lab's)", [e for e in fx if not e.startswith("cam_")], None),
    ("Slow motion on perfect dodges and finishers", ["dodge_perfect", "finisher"], kind("slow")),
    ("Colour fringe on crits and blasts", ["hit_crit", "fire_explosion"], lambda p: p["t"] == "post" and p.get("what") == "chroma"),
    ("Glitch at rifts", ["rift"], lambda p: p["t"] == "post" and p.get("what") == "glitch"),
    ("Dread drains the colour", ["dread"], lambda p: p["t"] == "post" and p.get("what") == "desat"),
    ("Radial blur on dodges and when a boss falls", ["dodge", "death_boss"], lambda p: p["t"] == "post" and p.get("what") == "radial"),
    ("Rumble", ["fire_explosion", "ground_slam"], kind("rumble")),
]
bad = 0
for claim, ids, pred in CLAIMS:
    if pred is None:
        wrong = [i for i in ids if has(i, kind("stop"))]
        ok = not wrong
        print("%s %s%s" % ("ok " if ok else "NO ", claim, "" if ok else "  -> has a stop part: " + ", ".join(wrong)))
    else:
        wrong = [i for i in ids if not has(i, pred)]
        ok = not wrong
        print("%s %s (%s)%s" % ("ok " if ok else "NO ", claim, ", ".join(ids), "" if ok else "  -> not true of: " + ", ".join(wrong)))
    bad += 0 if ok else 1
print("%d claims checked, %d not true" % (len(CLAIMS), bad))
