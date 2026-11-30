#!/usr/bin/env python3
"""A short report from ASHROOT's play log.

  python3 tools/playlog_report.py <ashroot_playlog.jsonl>

The game writes the log while it is played (src/autoload/PlayLog.gd). On Windows it is in
%APPDATA%\\Godot\\app_userdata\\ASHROOT\\, and play.bat copies it into playlogs\\ in the project folder.
Prints: sessions and minutes played, deaths by floor, damage taken by source, minutes on each floor, stalls
(frames longer than a quarter of a second) and the moments flagged with F9. Floor 0 is the first floor, -1 the
town.
"""
import json
import sys
from collections import defaultdict


def place(floor):
    return "town" if floor < 0 else "floor %d" % floor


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
    on_floor = defaultdict(float)   # floor -> seconds
    deaths = defaultdict(list)      # floor -> [killer]
    damage = defaultdict(lambda: [0, 0.0])      # source -> [hits, amount]
    stalls = defaultdict(list)      # floor -> [ms]
    flags = []
    bosses = []
    lives = 0
    here = -1                       # the floor the player is on
    since = 0.0                     # when they came there
    last_t = 0.0

    def leave(t):
        on_floor[here] += max(t - since, 0.0)

    for e in events:
        kind = e["kind"]
        t = float(e.get("t", last_t))
        if kind == "launch":
            if sessions:
                leave(last_t)       # the session before ended without a quit line: count it up to its last line
                played += last_t
            sessions += 1
            here, since = -1, 0.0
        elif kind == "life_begin":
            lives += 1
        elif kind == "floor_enter":
            leave(t)
            here, since = int(e.get("floor", -1)), t
        elif kind == "hit_taken":
            d = damage[str(e.get("by", "?"))]
            d[0] += 1
            d[1] += float(e.get("amount", 0.0))
        elif kind == "death":
            deaths[int(e.get("floor", here))].append(str(e.get("killer", "?")))
            leave(t)
            here, since = -1, t     # a death leads back to the town
        elif kind == "boss_dead":
            bosses.append(str(e.get("boss", "?")))
        elif kind == "stall":
            stalls[int(e.get("floor", here))].append(int(e.get("ms", 0)))
        elif kind == "flag":
            flags.append(e)
        last_t = t
    if sessions:
        leave(last_t)
        played += last_t

    print("ASHROOT play log: %s" % path)
    print("%d lines read, %d not readable" % (len(events), unreadable))
    print("sessions: %d   lives begun: %d   played: %.1f minutes" % (sessions, lives, played / 60.0))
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
    if bosses:
        print("Bosses killed: %s" % ", ".join(bosses))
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
            float(e.get("t", 0.0)), place(int(e.get("floor", -1))), e.get("hp", "?"), e.get("x", "?"), e.get("z", "?"),
            note, e.get("png", "") or "no picture"))
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
