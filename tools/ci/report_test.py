#!/usr/bin/env python3
"""Tests for tools/playlog_report.py: a small play log is written, the report is run on it, and what it prints
is checked. Prints one "REPORT TEST <name>: ... -> ok" line each (or FAILED) and exits 1 if any failed.

  python3 tools/ci/report_test.py
"""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPORT = os.path.join(HERE, "..", "playlog_report.py")

# One session: the save was restored at launch; the town; floor 0 (a model read in play, a stall); floor 1,
# which took 12 s to appear; back to the town alive; the Dive (a blow taken there says floor -1, like the
# town); quit. A minute in each place, two in the town.
LOG = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-02 12:00:00", "save": "restored"},
    {"t": 0.5, "kind": "save_trouble", "status": "restored", "kept": "ashroot_save.broken_20261202_120000.json"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": ["res://a.glb", "res://b.glb"]},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": ["res://c.glb"]},
    {"t": 70.0, "kind": "model_read", "file": "res://assets/props/item_flask.glb", "ms": 40, "floor": 0},
    {"t": 80.0, "kind": "stall", "ms": 300, "floor": 0},
    {"t": 122.0, "kind": "floor_enter", "floor": 1, "name": "The Emerald Mines", "build_ms": 12000, "load_ms": 11000, "files": ["res://d.glb"]},
    {"t": 182.0, "kind": "town_enter", "tier": 0, "build_ms": 1300, "load_ms": 900, "files": []},
    {"t": 242.0, "kind": "dive_enter", "depth": 1, "biome": "mine", "build_ms": 600, "load_ms": 500, "files": ["res://e.glb"]},
    {"t": 250.0, "kind": "hit_taken", "by": "Goblin Scout", "amount": 5.0, "floor": -1, "who": "knight"},
    {"t": 260.0, "kind": "stall", "ms": 400, "floor": -1},
    {"t": 302.0, "kind": "quit"},
]

# Two heroes: one ends on floor 0 and the other fights on (no new life, so the player is still down there);
# then the last one ends on floor 1 and, half a minute of ending later, a new life rises at the surface.
DEATHS = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-02 13:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 92.0, "kind": "death", "killer": "Goblin Scout", "floor": 0, "lived_s": 90, "who": "Sable"},
    {"t": 122.0, "kind": "floor_enter", "floor": 1, "name": "The Emerald Mines", "build_ms": 900, "load_ms": 800, "files": []},
    {"t": 152.0, "kind": "death", "killer": "The Gloom Champion", "floor": 1, "lived_s": 150, "who": "Aldric"},
    {"t": 182.0, "kind": "life_begin", "being": "knight"},
    {"t": 184.0, "kind": "town_enter", "tier": 0, "build_ms": 1400, "load_ms": 1000, "files": []},
    {"t": 242.0, "kind": "quit"},
]

failed = 0
ran = 0


def report(log):
    """Write the lines as a play log, run the report on it; returns the finished process."""
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "ashroot_playlog.jsonl")
        with open(path, "w", encoding="utf-8") as f:
            for e in log:
                f.write(json.dumps(e) + "\n")
        return subprocess.run([sys.executable, REPORT, path], capture_output=True, text=True)


def minutes_of(text, places):
    lines = section(text, "Minutes in each place")
    got = {}
    for place in places:
        m = re.search(r"([0-9.]+)\s*$", row(lines, place))
        got[place] = float(m.group(1)) if m else -1.0
    return got


def ok(name, good, detail):
    global failed, ran
    ran += 1
    if not good:
        failed += 1
    print("REPORT TEST %s: %s -> %s" % (name, detail, "ok" if good else "FAILED"))


def section(text, heading):
    """The lines under a heading that begins with `heading`, up to the next empty line."""
    out = []
    inside = False
    for line in text.splitlines():
        if inside:
            if not line.strip():
                break
            out.append(line)
        elif line.startswith(heading):
            inside = True
            out.append(line)
    return out


def row(lines, place):
    for line in lines[1:]:
        if line.strip().startswith(place):
            return line
    return ""


def main():
    done = report(LOG)
    text = done.stdout
    ok("runs", done.returncode == 0 and "ASHROOT play log" in text, "exit %d, %d lines printed%s" % (
        done.returncode, len(text.splitlines()), (", error: " + done.stderr.strip().splitlines()[-1]) if done.stderr.strip() else ""))

    # where the time went: coming back to the town alive, and the Dive, are places too
    got = minutes_of(text, ("town", "floor 0", "floor 1", "the Dive"))
    ok("minutes", got == {"town": 2.0, "floor 0": 1.0, "floor 1": 1.0, "the Dive": 1.0},
       "town %(town).1f, floor 0 %(floor 0).1f, floor 1 %(floor 1).1f, the Dive %(the Dive).1f (2, 1, 1 and 1 were played)" % got)

    # what happens in the Dive is not counted as the town's, though both say floor -1
    stalls = section(text, "Stalls")
    ok("dive", "400" in row(stalls, "the Dive") and row(stalls, "town") == "" and "300" in row(stalls, "floor 0"),
       "stalls: town [%s], the Dive [%s], floor 0 [%s]" % (row(stalls, "town").strip(), row(stalls, "the Dive").strip(), row(stalls, "floor 0").strip()))

    # how long each place took to appear: what the owner's PC is measured by
    loading = section(text, "Loading")
    town = row(loading, "town")
    slow = row(loading, "floor 1")
    ok("loading", "2 times," in town and "1.5 s" in town and "1.1 s" in town and "1 time," in slow and "12.0 s" in slow and "11.0 s" in slow and "over 10 s" in slow
       and "over 10 s" not in town and row(loading, "the Dive") != "",
       "town [%s]; floor 1 [%s]; %d places listed" % (town.strip(), slow.strip(), max(len(loading) - 1, 0)))

    # a model read in the middle of play is a hitch: counted and named
    reads = section(text, "Models read from disk in the middle of play")
    ok("model_read", len(reads) >= 2 and reads[0].rstrip().endswith(": 1") and "item_flask.glb" in row(reads, "floor 0") and "40 ms" in row(reads, "floor 0"),
       "%s" % " | ".join(line.strip() for line in reads) if reads else "no such section")

    # a save that could not be read at launch is said, with the name the damaged file was kept under
    trouble = [line for line in text.splitlines() if "saved world" in line.lower()]
    ok("save_trouble", len(trouble) == 1 and "restored" in trouble[0] and "ashroot_save.broken_20261202_120000.json" in trouble[0],
       trouble[0].strip() if trouble else "not said")

    # a death does not move the player (the other hero may fight on); a new life rises at the surface
    text = report(DEATHS).stdout
    got = minutes_of(text, ("town", "floor 0", "floor 1"))
    both = section(text, "Deaths")
    ok("deaths", got == {"town": 2.0, "floor 0": 1.0, "floor 1": 1.0} and both and both[0].rstrip().endswith(": 2"),
       "town %(town).1f, floor 0 %(floor 0).1f, floor 1 %(floor 1).1f (2, 1 and 1 were played)" % got + "; %s" % (both[0].strip() if both else "no deaths said"))

    print("REPORT TEST all: %d run, %d failed -> %s" % (ran, failed, "ok" if failed == 0 else "FAILED"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
