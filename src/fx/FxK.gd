class_name FxK
extends RefCounted
## Short ways to write down the parts of a library effect. Every function returns one part (a
## plain Dictionary) that FxLib knows how to play. A colour may be a Color or one of the
## stand-ins "$" (the colour passed by the caller), "$hot" (lighter) and "$dim" (darker).

const FIRE := Color(1.0, 0.42, 0.08)
const HOT := Color(1.0, 0.85, 0.45)
const EMBER := Color(1.0, 0.4, 0.08)
const ICE := Color(0.5, 0.85, 1.0)
const FROST := Color(0.85, 0.95, 1.0)
const BOLT := Color(1.0, 0.92, 0.5)
const VENOM := Color(0.5, 1.0, 0.35)
const HEX := Color(0.75, 0.4, 1.0)
const DARK := Color(0.36, 0.12, 0.55)
const HOLY := Color(1.0, 0.9, 0.55)
const BLOOD := Color(0.55, 0.02, 0.03)
const WATER := Color(0.35, 0.65, 1.0)
const EARTH := Color(0.42, 0.36, 0.3)
const STONE := Color(0.42, 0.42, 0.46)
const WOOD := Color(0.36, 0.25, 0.16)
const CLAY := Color(0.42, 0.24, 0.2)
const BONE := Color(0.86, 0.82, 0.72)
const TEAL := Color(0.2, 0.95, 0.85)
const WHITE := Color(1, 1, 1)
const DUST := Color(0.6, 0.56, 0.5, 0.42)
const SMOKE := Color(0.09, 0.085, 0.08, 0.68)


## The whole effect: where it is filed, what it is called, when the game plays it, what it is made of.
static func fx(cat: String, title: String, use: String, parts: Array) -> Dictionary:
	return {"cat": cat, "name": title, "use": use, "parts": parts}


## The same part with a few keys changed or added (a delay, an offset, "aim": true ...).
static func w(part: Dictionary, extra: Dictionary) -> Dictionary:
	var p := part.duplicate()
	for k in extra:
		p[k] = extra[k]
	return p


# --- particles ------------------------------------------------------------------------------------
## One bright sprite that swells and is gone: the instant of an impact.
static func pop(c, size: float = 0.95, life: float = 0.14, tex: String = "p_glow") -> Dictionary:
	return {"t": "puff", "tex": tex, "n": 1, "life": life, "speed": [0.0, 0.0], "size": [size * 0.55, size * 0.6], "color": c, "grav": 0.0, "curve": "puff", "energy": 2.0}


static func sparks(c, n: int = 14, speed: float = 7.0, length: float = 0.55) -> Dictionary:
	return {"t": "puff", "tex": "p_spark", "stretch": true, "n": n, "life": 0.36, "speed": [speed * 0.4, speed], "size": [length * 0.5, length],
		"color": c, "grav": -10.0, "spread": 70.0, "aim": true, "energy": 3.2, "damp": [0.5, 2.0]}


static func motes(c, n: int = 12, speed: float = 4.0, size: float = 0.2, life: float = 0.5, grav: float = -3.0) -> Dictionary:
	return {"t": "puff", "tex": "p_dot", "n": n, "life": life, "speed": [speed * 0.4, speed], "size": [size * 0.5, size], "color": c, "grav": grav}


static func rise(c, n: int = 10, size: float = 0.1, life: float = 1.0, speed: float = 1.5, radius: float = 0.4, tex: String = "p_dot") -> Dictionary:
	return {"t": "puff", "tex": tex, "n": n, "life": life, "speed": [speed * 0.3, speed], "size": [size * 0.5, size], "color": c, "grav": 1.6,
		"spread": 25.0, "shape": "sphere", "radius": radius, "energy": 1.9, "damp": [0.0, 0.6], "explode": 0.6}


static func smoke(c, n: int = 5, size: float = 0.6, life: float = 0.9, speed: float = 1.0, lift: float = 0.6) -> Dictionary:
	return {"t": "puff", "tex": "p_smoke1", "mode": "mix", "n": n, "life": life, "speed": [speed * 0.3, speed], "size": [size * 0.6, size], "color": c,
		"grav": lift, "curve": "grow", "spin": 50.0, "damp": [0.5, 1.5], "shape": "sphere", "radius": size * 0.2}


## Dust thrown outward along the ground from a ring.
static func dust(n: int = 6, size: float = 0.5, push: float = 5.0, radius: float = 0.3, c = DUST) -> Dictionary:
	return {"t": "puff", "tex": "p_smoke2", "mode": "mix", "n": n, "life": 0.7, "speed": [0.2, 0.8], "size": [size * 0.6, size], "color": c, "grav": 0.3,
		"curve": "grow", "spin": 40.0, "shape": "ring", "radius": radius, "inner": radius * 0.5, "pull": -push, "damp": [2.0, 4.0], "spread": 40.0, "at": Vector3(0, 0.15, 0)}


static func flames(c, n: int = 10, size: float = 0.5, life: float = 0.5, speed: float = 2.0, radius: float = 0.3) -> Dictionary:
	return {"t": "puff", "tex": "p_flame", "n": n, "life": life, "speed": [speed * 0.4, speed], "size": [size * 0.6, size], "color": c, "color2": Color(0.6, 0.1, 0.0, 0.0),
		"grav": 2.5, "spread": 25.0, "shape": "sphere", "radius": radius, "mode": "fire", "energy": 0.95, "curve": "puff", "damp": [0.0, 0.6], "explode": 0.7}


## The body of a blast: bright blobs that swell and darken.
static func fireball(c, n: int = 8, size: float = 0.9, life: float = 0.45, speed: float = 2.5) -> Dictionary:
	return {"t": "puff", "tex": "p_smoke2", "n": n, "life": life, "speed": [speed * 0.3, speed], "size": [size * 0.6, size], "color": c, "color2": Color(0.5, 0.08, 0.0, 0.0),
		"grav": 1.0, "mode": "glow", "energy": 1.5, "curve": "grow", "spin": 90.0, "damp": [1.5, 3.0], "shape": "sphere", "radius": size * 0.15}


static func shards(c, n: int = 10, speed: float = 6.0, size: float = 0.28) -> Dictionary:
	return {"t": "puff", "tex": "p_shard", "n": n, "life": 0.6, "speed": [speed * 0.4, speed], "size": [size * 0.5, size], "color": c, "grav": -9.0,
		"spin": 360.0, "energy": 2.4, "spread": 80.0, "aim": true, "curve": "flat", "damp": [0.3, 1.2]}


static func chips(c, n: int = 8, speed: float = 4.5, size: float = 0.17, tex: String = "p_chip") -> Dictionary:
	return {"t": "puff", "tex": tex, "mode": "lit", "n": n, "life": 0.7, "speed": [speed * 0.4, speed], "size": [size * 0.5, size], "color": c,
		"color2": c, "grav": -14.0, "spin": 420.0, "spread": 65.0, "aim": true, "curve": "flat", "damp": [0.0, 0.8]}


static func flakes(c, n: int = 14, size: float = 0.14, life: float = 1.2, speed: float = 2.0) -> Dictionary:
	return {"t": "puff", "tex": "p_flake", "n": n, "life": life, "speed": [speed * 0.3, speed], "size": [size * 0.5, size], "color": c, "grav": -1.2,
		"spin": 120.0, "energy": 2.2, "damp": [1.0, 2.5]}


static func leaves(c, n: int = 8, size: float = 0.16, speed: float = 3.0) -> Dictionary:
	return {"t": "puff", "tex": "p_leaf", "mode": "lit", "n": n, "life": 1.3, "speed": [speed * 0.3, speed], "size": [size * 0.6, size], "color": c, "color2": c,
		"grav": -2.2, "spin": 260.0, "curve": "flat", "damp": [1.0, 2.5]}


## Droplets of something wet: thrown up, pulled down.
static func drops(c, n: int = 12, speed: float = 5.0, size: float = 0.11) -> Dictionary:
	return {"t": "puff", "tex": "p_dot", "mode": "mix", "n": n, "life": 0.6, "speed": [speed * 0.4, speed], "size": [size * 0.6, size], "color": c, "color2": c,
		"grav": -14.0, "spread": 60.0, "aim": true, "curve": "flat", "damp": [0.0, 0.5]}


static func bubbles(c, n: int = 8, size: float = 0.12, life: float = 1.0) -> Dictionary:
	return {"t": "puff", "tex": "p_bubble", "n": n, "life": life, "speed": [0.3, 1.0], "size": [size * 0.5, size], "color": c, "grav": 1.4, "spread": 40.0,
		"shape": "sphere", "radius": 0.35, "curve": "puff", "explode": 0.3, "damp": [0.0, 0.4]}


static func wisps(c, n: int = 6, size: float = 0.5, life: float = 0.9) -> Dictionary:
	return {"t": "puff", "tex": "p_wisp", "n": n, "life": life, "speed": [0.6, 1.8], "size": [size * 0.6, size], "color": c, "grav": 1.2, "spread": 30.0,
		"shape": "sphere", "radius": 0.4, "curve": "puff", "energy": 2.0, "explode": 0.5}


## Rune glyphs drifting up ("p_rune?" picks a different glyph each time it is played).
static func runes(c, n: int = 6, size: float = 0.28, life: float = 1.1, radius: float = 0.7) -> Dictionary:
	return {"t": "puff", "tex": "p_rune?", "n": n, "life": life, "speed": [0.3, 0.9], "size": [size * 0.7, size], "color": c, "grav": 0.5, "spread": 20.0,
		"shape": "ring", "radius": radius, "inner": radius * 0.8, "height": 0.6, "curve": "puff", "energy": 2.6, "explode": 0.5}


static func sparkles(c, n: int = 10, size: float = 0.18, life: float = 0.7, radius: float = 0.5) -> Dictionary:
	return {"t": "puff", "tex": "p_sparkle", "n": n, "life": life, "speed": [0.3, 1.2], "size": [size * 0.5, size], "color": c, "grav": 0.8, "spread": 60.0,
		"shape": "sphere", "radius": radius, "curve": "puff", "energy": 3.0, "explode": 0.4, "spin": 90.0}


static func spores(c, n: int = 12, size: float = 0.2, life: float = 1.4, radius: float = 0.5) -> Dictionary:
	return {"t": "puff", "tex": "p_spore", "n": n, "life": life, "speed": [0.3, 1.4], "size": [size * 0.5, size], "color": c, "grav": 0.25, "spread": 180.0,
		"shape": "sphere", "radius": radius, "curve": "puff", "energy": 1.8, "damp": [0.5, 1.5], "spin": 40.0}


## Particles born on a ring and drawn in to the middle (charging up, things re-forming, a vacuum).
static func implode(c, n: int = 18, radius: float = 2.0, life: float = 0.4, size: float = 0.12) -> Dictionary:
	return {"t": "puff", "tex": "p_dot", "n": n, "life": life, "speed": [0.0, 0.2], "size": [size * 0.5, size], "color": c, "grav": 0.0, "shape": "sphere",
		"radius": radius, "pull": radius * 2.2 / maxf(life * life, 0.01), "curve": "grow", "energy": 2.6, "damp": [0.0, 0.0], "explode": 0.5}


## Particles circling up round an axis for `dur` seconds (whirlwinds, portals, vortexes).
static func swirl(c, n: int = 24, radius: float = 1.2, dur: float = 1.0, life: float = 0.9, lift: float = 2.0, size: float = 0.14, tex: String = "p_dot") -> Dictionary:
	return {"t": "puff", "tex": tex, "n": n, "life": life, "dur": dur, "speed": [0.0, 0.3], "size": [size * 0.5, size], "color": c, "grav": lift, "shape": "ring",
		"radius": radius, "inner": radius * 0.6, "height": 0.2, "swirl": radius * 9.0, "pull": radius * 5.0, "energy": 1.7, "damp": [0.0, 0.2]}


## Long streaks flying one way (gusts, rain, anything fast).
static func streaks(c, n: int = 10, speed: float = 12.0, length: float = 0.6, life: float = 0.3) -> Dictionary:
	return {"t": "puff", "tex": "p_spark", "stretch": true, "n": n, "life": life, "speed": [speed * 0.7, speed], "size": [length * 0.6, length], "color": c,
		"grav": 0.0, "spread": 8.0, "aim": true, "energy": 2.0, "shape": "sphere", "radius": 0.6, "damp": [0.0, 0.0]}


static func stars(c, n: int = 5, radius: float = 0.4) -> Dictionary:
	return {"t": "puff", "tex": "p_star", "n": n, "life": 0.9, "speed": [0.0, 0.1], "size": [0.1, 0.16], "color": c, "grav": 0.0, "shape": "ring", "radius": radius,
		"inner": radius * 0.9, "swirl": 14.0, "pull": 9.0, "energy": 2.8, "curve": "puff", "explode": 0.2, "spin": 200.0}


# --- everything that is not particles -------------------------------------------------------------
static func flash(c, e: float = 4.0, r: float = 6.0, time: float = 0.25) -> Dictionary:
	return {"t": "flash", "color": c, "e": e, "r": r, "time": time}


static func ring(c, r: float, time: float = 0.35) -> Dictionary:
	return {"t": "ring", "color": c, "r": r, "time": time}


static func shock(r: float, time: float = 0.4, k: float = 0.05) -> Dictionary:
	return {"t": "shock", "r": r, "time": time, "k": k, "at": Vector3(0, 0.6, 0)}


static func shell(c, r: float, time: float = 0.4, r0: float = 0.2, cells: float = 0.0) -> Dictionary:
	return {"t": "shell", "color": c, "r": r, "r0": r0, "time": time, "cells": cells, "at": Vector3(0, 0.9, 0)}


static func pillar(c, r: float, h: float, time: float = 0.8, energy: float = 3.0) -> Dictionary:
	return {"t": "pillar", "color": c, "r": r, "h": h, "time": time, "energy": energy}


static func mark(tex: String, size: float, c = WHITE, life: float = 12.0, glow: float = 0.0, spin: float = 0.0) -> Dictionary:
	return {"t": "mark", "tex": tex, "size": size, "color": c, "life": life, "glow": glow, "spin": spin}


static func debris(kind: String, c, n: int = 8, speed: float = 5.0, up: float = 6.0, size: float = 0.25) -> Dictionary:
	return {"t": "debris", "kind": kind, "color": c, "n": n, "speed": [speed * 0.3, speed], "up": [up * 0.4, up], "size": [size * 0.5, size]}


## Meshy spike clusters bursting out of the ground: `n` of them scattered within `spread` metres.
static func spikes(prop: String, h: float = 1.8, n: int = 1, spread: float = 0.0, stay: float = 0.9) -> Dictionary:
	return {"t": "spikes", "prop": prop, "h": h, "n": n, "spread": spread, "stay": stay}


## Lightning. With no end point given by the caller it comes down from above.
static func bolt(c, width: float = 0.14, life: float = 0.22, forks: int = 2, jag: float = 0.2) -> Dictionary:
	return {"t": "bolt", "color": c, "width": width, "life": life, "forks": forks, "jag": jag}


static func beam(c, width: float = 0.35, life: float = 0.5) -> Dictionary:
	return {"t": "beam", "color": c, "width": width, "life": life}


static func slash(c, r: float = 2.4, arc: float = 120.0, time: float = 0.18, tilt: float = 0.0) -> Dictionary:
	return {"t": "slash", "color": c, "r": r, "arc": arc, "time": time, "tilt": tilt}


static func text(msg: String, c = WHITE, size: int = 44) -> Dictionary:
	return {"t": "text", "msg": msg, "color": c, "size": size, "at": Vector3(0, 1.6, 0)}


static func sound(id: String, db: float = -4.0, vary: float = 0.1, pitch: float = 1.0) -> Dictionary:
	return {"t": "sound", "id": id, "db": db, "var": vary, "pitch": pitch}


static func shake(k: float) -> Dictionary:
	return {"t": "shake", "k": k}


static func stop(time: float = 0.06) -> Dictionary:
	return {"t": "stop", "time": time}


static func slow(scale: float = 0.3, time: float = 0.5) -> Dictionary:
	return {"t": "slow", "scale": scale, "time": time}


## A kick of a screen effect: chroma radial barrel warp glitch desat lines blur.
static func post(what: String, k: float, time: float = 0.3) -> Dictionary:
	return {"t": "post", "what": what, "k": k, "time": time}


static func pflash(c, k: float = 0.4, time: float = 0.18) -> Dictionary:
	return {"t": "post", "what": "flash", "color": c, "k": k, "time": time}


static func rumble(weak: float, strong: float, time: float = 0.2) -> Dictionary:
	return {"t": "rumble", "weak": weak, "strong": strong, "time": time}


## Plays another library effect at the same place after a delay (fuses, aftershocks, chains).
static func after(id: String, delay: float) -> Dictionary:
	return {"t": "after", "id": id, "delay": delay}
