#!/usr/bin/env python3
"""A short report from ASHROOT's play log.

  python3 tools/playlog_report.py <ashroot_playlog.jsonl>

The game writes the log while it is played (src/autoload/PlayLog.gd). On Windows it is in
%APPDATA%\\Godot\\app_userdata\\ASHROOT\\, and play.bat copies it into playlogs\\ in the project folder.
Prints: sessions and minutes played, deaths by place, damage taken by source, minutes in each place, how long
each place took to appear behind its loading screen, models read from disk in the middle of play, stalls
(frames longer than a quarter of a second) and the moments flagged with F9. Floor 0 is the first floor.
The tests are tools/ci/report_test.py.
"""
import json
import os
import sys
from collections import defaultdict

TOWN = -1
DIVE = -2          # the log writes floor -1 in the Dive as in the town: where the player is tells them apart
SLOW_S = 10.0      # a place that takes longer than this to appear is marked


def place(floor):
    if floor == DIVE:
        return "the Dive"
    return "town" if floor < 0 else "floor %d" % floor


def median(values):
    s = sorted(values)
    n = len(s)
    return 0.0 if n == 0 else (s[n // 2] if n % 2 else (s[n // 2 - 1] + s[n // 2]) / 2.0)


def main(path):
    events = []
    unreadable = 0
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                e = json.loads(line)
            except ValueError:
                unreadable += 1
                continue
            if isinstance(e, dict) and "kind" in e:
                events.append(e)
            else:
                unreadable += 1

    sessions = 0
    played = 0.0                    # seconds, summed over sessions
    on_floor = defaultdict(float)   # place -> seconds
    deaths = defaultdict(list)      # place -> [killer]
    damage = defaultdict(lambda: [0, 0.0])      # source -> [hits, amount]
    stalls = defaultdict(list)      # place -> [ms]
    loading = defaultdict(list)     # place -> [(build ms, of which reading models ms)]
    reads = defaultdict(list)       # place -> [(file name, ms)]
    troubles = []
    flags = []
    bosses = []
    lives = 0
    here = TOWN                     # the place the player is in
    since = 0.0                     # when they came there
    last_t = 0.0

    def leave(t):
        on_floor[here] += max(t - since, 0.0)

    def where(e):
        """The place an event happened in. In the Dive the log says floor -1, as it does in the town."""
        floor = int(e.get("floor", here))
        return DIVE if floor < 0 and here == DIVE else floor

    for e in events:
        kind = e["kind"]
        t = float(e.get("t", last_t))
        if kind == "launch":
            if sessions:
                leave(last_t)       # the session before ended without a quit line: count it up to its last line
                played += last_t
            sessions += 1
            here, since = TOWN, 0.0
        elif kind == "life_begin":
            lives += 1
            if here != TOWN:        # a new life rises at the surface (a death alone moves nobody: in the
                leave(t)            # two-hero mode the other hero fights on where they are)
                here, since = TOWN, t
        elif kind in ("floor_enter", "town_enter", "dive_enter"):
            leave(t)
            here = int(e.get("floor", TOWN)) if kind == "floor_enter" else (TOWN if kind == "town_enter" else DIVE)
            since = t
            if "build_ms" in e:
                loading[here].append((float(e["build_ms"]), float(e.get("load_ms", 0.0))))
        elif kind == "model_read":
            reads[where(e)].append((os.path.basename(str(e.get("file", "?"))), int(e.get("ms", 0))))
        elif kind == "save_trouble":
            troubles.append(e)
        elif kind == "hit_taken":
            d = damage[str(e.get("by", "?"))]
            d[0] += 1
            d[1] += float(e.get("amount", 0.0))
        elif kind == "death":
            deaths[where(e)].append(str(e.get("killer", "?")))
        elif kind == "boss_dead":
            bosses.append(str(e.get("boss", "?")))
        elif kind == "stall":
            stalls[where(e)].append(int(e.get("ms", 0)))
        elif kind == "flag":
            flags.append(e)
        last_t = t
    if sessions:
        leave(last_t)
        played += last_t

    print("ASHROOT play log: %s" % path)
    print("%d lines read, %d not readable" % (len(events), unreadable))
    print("sessions: %d   lives begun: %d   played: %.1f minutes" % (sessions, lives, played / 60.0))
    for e in troubles:
        kept = (", the damaged file was kept as %s" % e["kept"]) if e.get("kept") else ""
        print("The saved world could not be read at a launch: %s%s" % (e.get("status", "?"), kept))
    print()
    total = sum(len(v) for v in deaths.values())
    print("Deaths: %d" % total)
    for floor in sorted(deaths):
        by = defaultdict(int)
        for k in deaths[floor]:
            by[k] += 1
        print("  %-8s %d   (%s)" % (place(floor), len(deaths[floor]),
                                    ", ".join("%s x%d" % kv for kv in sorted(by.items(), key=lambda kv: -kv[1]))))
    print()
    print("Damage taken, by source: %.0f in all" % sum(v[1] for v in damage.values()))
    for name, (hits, amount) in sorted(damage.items(), key=lambda kv: -kv[1][1]):
        print("  %-24s %7.1f in %d hits" % (name, amount, hits))
    print()
    print("Minutes in each place")
    for floor in sorted(on_floor):
        print("  %-8s %6.1f" % (place(floor), on_floor[floor] / 60.0))
    print()
    print("Loading: how long each place took to appear behind its loading screen (the game stands still for it)")
    for floor in sorted(loading):
        took = loading[floor]
        longest = max(took, key=lambda bl: bl[0])
        print("  %-8s %d time%s, median %.1f s, longest %.1f s of which %.1f s reading models from disk%s" % (
            place(floor), len(took), "" if len(took) == 1 else "s", median([b for b, _ in took]) / 1000.0, longest[0] / 1000.0, longest[1] / 1000.0,
            "   <- over %.0f s" % SLOW_S if longest[0] / 1000.0 > SLOW_S else ""))
    print()
    if bosses:
        print("Bosses killed: %s" % ", ".join(bosses))
        print()
    n = sum(len(v) for v in reads.values())
    print("Models read from disk in the middle of play (each one a hitch; there should be none): %d" % n)
    for floor in sorted(reads):
        print("  %-8s %s" % (place(floor), ", ".join("%s %d ms" % fm for fm in reads[floor])))
    print()
    n = sum(len(v) for v in stalls.values())
    print("Stalls (a frame over 250 ms): %d" % n)
    for floor in sorted(stalls):
        ms = stalls[floor]
        print("  %-8s %d, the longest %d ms" % (place(floor), len(ms), max(ms)))
    print()
    print("Flags (F9): %d" % len(flags))
    for e in flags:
        note = (" note: %s" % e["note"]) if e.get("note") else ""
        print("  at %.0f s on %s, hp %s, at (%s, %s)%s  %s" % (
            float(e.get("t", 0.0)), place(where(e)), e.get("hp", "?"), e.get("x", "?"), e.get("z", "?"),
            note, e.get("png", "") or "no picture"))
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
