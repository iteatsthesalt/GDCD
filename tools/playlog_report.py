#!/usr/bin/env python3
"""A short report from ASHROOT's play log.

  python3 tools/playlog_report.py <ashroot_playlog.jsonl>
  python3 tools/playlog_report.py --metrics                       the balance gate's metrics, one a line
  python3 tools/playlog_report.py --gate <limits file> <log>...   the balance gate over self-played runs' logs

The game writes the log while it is played (src/autoload/PlayLog.gd). On Windows it is in
%APPDATA%\\Godot\\app_userdata\\ASHROOT\\, and play.bat copies it into playlogs\\ in the project folder.
Prints: each session (when, which version, minutes, and whether it has no quit line: cut off, crashed or still
running), trouble with the saved world, deaths by place, damage taken by source, minutes in each place, how long
each place took to appear behind its loading screen (with the frame it was built in and the one after, marked when
a flag's picture was saved in them, and each session's longest such frame after, named by what was built: a place,
a lab, the second hero; only where the log has first_draw lines), models read from disk in the middle of
play, stalls in play (frames longer than a quarter of a second) and the moments flagged with F9, each with its
session and the place it was pressed in.
Lines of kinds it does not read are counted by kind. Floor 0 is the first floor. Time on the title and in a lab
belongs to no place; so does the time after a death that seems the last hero's (the death and rise screens),
which is a guess and is printed on a line of its own under the minutes.
Last, where the log has floor_exit lines, a section Balance: per floor (and Dive depth) its visits and the medians
of their game seconds, kills, damage taken, flasks, embers gained and lost, and damage taken a game minute; deaths
by killer and by life (the first of its session, later ones); the share of damage from no foe (hit_taken's foe
false; in an older log without that field, "the world").

The gate (tools/ci/balance_runs.sh, docs/DESIGN.md "The balance gate") reads one self-played run a log, its kind
the file name's beginning (nat_, jump_ or heat_), and a limits file of lines <metric>|<op>|<value>|<source>. It
prints "BALANCE RUN <metric>: <measured> (limit <op> <value>, over <runs>) -> ok|FAILED" a limit, a line FAILED
for each log without a quit line (a run cut short, not counted), then "BALANCE RUN all: <n> limits, <k> failed
-> ok|FAILED"; it exits 0 only when all is ok. A metric whose kinds of run are not all among the logs, or whose
ratio has nothing to divide by, is "no data" and fails. The tests are tools/ci/report_test.py.
"""
import json
import os
import sys
from collections import defaultdict

TOWN = -1
DIVE = -2          # the log writes floor -1 in the Dive as in the town: where the player is tells them apart
AWAY = -3          # the title or a lab: no place, and not play (the log writes floor -1 there too)
SLOW_S = 10.0      # a place that takes longer than this to appear is marked
# The lines written in a frame the game spent on its own work: building a place, waking the second hero, saving a
# flag's picture. Older versions of the game wrote that frame as a stall at the same time as the line.
OWN_WORK = ("floor_enter", "town_enter", "dive_enter", "lab_enter", "companion_wake", "flag")
# The kinds this report sums up; any other is listed with its count
READ = ("launch", "quit", "life_begin", "floor_enter", "town_enter", "dive_enter", "title_enter", "lab_enter",
        "model_read", "save_trouble", "hit_taken", "death", "boss_dead", "stall", "flag", "first_draw", "floor_exit")


def place(floor):
    if floor == AWAY:
        return "the title or a lab"
    if floor == DIVE:
        return "the Dive"
    return "town" if floor < 0 else "floor %d" % floor


def is_event(e):
    return isinstance(e, dict) and "kind" in e


def read_line(line):
    """One line of the log: (the event, or None; whether something in it could not be read).
    A session cut off in the middle of its last line leaves it torn, and the next launch's line may be glued to
    it: then the whole line at its end is read, and only the torn beginning is lost."""
    try:
        e = json.loads(line)
    except ValueError:
        decoder = json.JSONDecoder()
        start = line.find("{", 1)
        while start >= 0:
            try:
                e, end = decoder.raw_decode(line, start)
            except ValueError:
                e, end = None, -1
            if end == len(line) and is_event(e):
                return e, True
            start = line.find("{", start + 1)
        return None, True
    return (e, False) if is_event(e) else (None, True)


def median(values):
    s = sorted(values)
    n = len(s)
    return 0.0 if n == 0 else (s[n // 2] if n % 2 else (s[n // 2 - 1] + s[n // 2]) / 2.0)


def read_log(path):
    """The events of a play log, and how many of its lines could not be read (whole or in part)."""
    events = []
    unreadable = 0
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            e, lost = read_line(line)
            if lost:
                unreadable += 1
            if e is not None:
                events.append(e)
    return events, unreadable


def per_minute(taken, game_s):
    return taken * 60.0 / game_s if game_s > 0 else 0.0


def no_foe(hit):
    """Whether a hit_taken line had no foe behind it: its field foe (the game writes it since Actor.blame named the
    blows), or in an older log without it the words "the world"."""
    if "foe" in hit:
        return hit["foe"] is False
    return hit.get("by") == "the world"


def balance_section(events):
    """The Balance section's lines: per floor (and Dive depth) its visits and the medians of their floor_exit
    lines; damage taken a game minute; deaths by killer and by life (the first of its session or a later one); the
    share of damage taken (every hit_taken, ticks of damage over time too) from no foe (no_foe)."""
    visits = defaultdict(list)      # (floor, Dive depth or 0) -> [floor_exit line]
    killers = defaultdict(int)
    first_deaths = 0
    later_deaths = 0
    life = 0                        # the life being played, counted within its session
    world = 0.0
    hits = 0.0
    for e in events:
        kind = e["kind"]
        if kind == "launch":
            life = 0
        elif kind == "life_begin":
            life += 1
        elif kind == "floor_exit":
            visits[(int(e.get("floor", 0)), int(e.get("depth", 0)))].append(e)
        elif kind == "death":
            killers[str(e.get("killer", "")) or "no one named"] += 1
            if life <= 1:
                first_deaths += 1
            else:
                later_deaths += 1
        elif kind == "hit_taken":
            amount = float(e.get("amount", 0.0))
            hits += amount
            if no_foe(e):
                world += amount
    lines = ["Balance (from the floor_exit lines, one a visit of a floor or a Dive depth; game seconds leave out"
             " time under a menu)"]
    all_s = 0.0
    all_taken = 0.0
    # the floors in order, then the Dive's depths
    for floor, depth in sorted(visits, key=lambda fd: (fd[0] < 0, fd[1], fd[0])):
        v = visits[(floor, depth)]
        s = sum(float(x.get("game_s", 0)) for x in v)
        taken = sum(float(x.get("taken", 0)) for x in v)
        all_s += s
        all_taken += taken

        def med(key):
            return median([float(x.get(key, 0)) for x in v])
        name = "the Dive depth %d" % depth if floor < 0 else place(floor)
        lines.append("  %-8s %d visit%s; medians: %.1f game s, %.1f kills, %.1f taken, %.1f flasks, %.1f embers gained,"
                     " %.1f embers lost; %.1f taken a game minute" % (
                         name, len(v), "" if len(v) == 1 else "s", med("game_s"), med("kills"), med("taken"),
                         med("flasks"), med("embers_gained"), med("embers_lost"), per_minute(taken, s)))
    lines.append("  damage taken a game minute, every visit: %.1f" % per_minute(all_taken, all_s))
    lines.append("  deaths by killer: %s" % (", ".join("%s x%d" % kv for kv in sorted(
        killers.items(), key=lambda kv: (-kv[1], kv[0]))) or "none"))
    lines.append("  deaths by life: first life of a session %d, later lives %d" % (first_deaths, later_deaths))
    lines.append("  damage taken with no foe behind it: %.0f of %.0f (%.0f%%)" % (
        world, hits, 100.0 * world / hits if hits > 0 else 0.0))
    return lines


def main(path):
    events, unreadable = read_log(path)

    # the moments of the game's own work, by session (each session's clock starts again at 0)
    own_frames = set()
    n = 0
    for e in events:
        if e["kind"] == "launch":
            n += 1
        elif e["kind"] in OWN_WORK and "t" in e:
            own_frames.add((n, float(e["t"])))

    sessions = 0
    runs = []                       # one a session: {when, version, seconds, quit}
    played = 0.0                    # seconds, summed over sessions
    on_floor = defaultdict(float)   # place -> seconds
    deaths = defaultdict(list)      # place -> [killer]
    damage = defaultdict(lambda: [0, 0.0])      # source -> [hits, amount]
    stalls = defaultdict(list)      # place (the title or a lab too) -> [ms]
    own_stalls = 0                  # stalls written in a frame of the game's own work (older logs)
    loading = defaultdict(list)     # place -> [[build ms, of which reading models ms, its first two frames or None]]
    after_build = {}                # session -> (the longest frame after a building frame, ms; its place)
    reads = defaultdict(list)       # place -> [(file name, ms)]
    troubles = []
    flags = []                      # (the line, its place, its session)
    bosses = []
    others = defaultdict(int)       # a kind this report does not read -> lines
    lives = 0
    here = TOWN                     # the place the player is in
    since = 0.0                     # when they came there
    dead_at = None                  # when a hero died in this place, if nothing since shows play going on
    after_death = 0.0               # seconds taken out of places as the death and rise screens (a guess)
    last_t = 0.0

    def leave(t):
        """The time in the place ends at t. After a death with no sign of play since (no blow taken, no boss
        killed, no place entered), it ended at the death: that was the last hero's, and the death and rise screens
        that follow have no line of their own. That is a guess (a second hero may have played on unhit), so the
        time after the death is added up apart, to be said as one."""
        nonlocal dead_at, after_death
        if here != AWAY:
            end = t if dead_at is None else min(dead_at, t)
            on_floor[here] += max(end - since, 0.0)
            after_death += max(t - end, 0.0)
        dead_at = None

    def where(e):
        """The place an event happened in. In the Dive, on the title and in a lab the log says floor -1, as it
        does in the town."""
        if here == AWAY:
            return AWAY
        floor = int(e.get("floor", here))
        return DIVE if floor < 0 and here == DIVE else floor

    for e in events:
        kind = e["kind"]
        t = float(e.get("t", last_t))
        if kind == "launch":
            if sessions:
                leave(last_t)       # the session before ended without a quit line: count it up to its last line
                played += last_t
                runs[-1]["seconds"] = last_t
            sessions += 1
            runs.append({"when": e.get("when", "?"), "version": e.get("version", "?"), "seconds": 0.0, "quit": False})
            here, since = AWAY, 0.0         # the game opens on the title
        elif kind == "quit":
            if runs:
                runs[-1]["quit"] = True
        elif kind in ("title_enter", "lab_enter"):
            leave(t)
            here, since = AWAY, t
        elif kind == "life_begin":
            lives += 1
            leave(t)                # a new life rises at the surface (a death alone moves nobody: in the
            here, since = TOWN, t   # two-hero mode the other hero fights on where they are)
        elif kind in ("floor_enter", "town_enter", "dive_enter"):
            dead_at = None          # someone walked here: a hero was still playing
            leave(t)
            here = int(e.get("floor", TOWN)) if kind == "floor_enter" else (TOWN if kind == "town_enter" else DIVE)
            since = t
            if "build_ms" in e:
                loading[here].append([float(e["build_ms"]), float(e.get("load_ms", 0.0)), None])
        elif kind == "first_draw":
            # the frame a place was built in (a lab opened, the second hero woken) and the one after it, and whether
            # a flag's picture was saved in them (its time is in them then)
            frames = (int(e.get("frame_ms", 0)), int(e.get("next_ms", 0)), e.get("flag") is True)
            after = e.get("after")
            entered = loading.get(here)
            if after in ("floor_enter", "town_enter", "dive_enter") and entered and entered[-1][2] is None:
                entered[-1][2] = frames         # the place just entered
            if sessions and (sessions not in after_build or frames[1] > after_build[sessions][0]):
                built = {"lab_enter": "a lab was opened", "companion_wake": "the second hero was woken"}.get(
                    after, "%s was built" % place(where(e)))
                after_build[sessions] = (frames[1], built, frames[2])
        elif kind == "model_read":
            reads[where(e)].append((os.path.basename(str(e.get("file", "?"))), int(e.get("ms", 0))))
        elif kind == "save_trouble":
            troubles.append(e)
        elif kind == "hit_taken":
            dead_at = None          # a hero is still being hit, so still playing
            d = damage[str(e.get("by", "?"))]
            d[0] += 1
            d[1] += float(e.get("amount", 0.0))
        elif kind == "death":
            deaths[where(e)].append(str(e.get("killer", "?")))
            if here != AWAY:
                dead_at = t
        elif kind == "boss_dead":
            dead_at = None
            bosses.append(str(e.get("boss", "?")))
        elif kind == "stall":
            if (sessions, t) in own_frames:
                own_stalls += 1
            else:
                stalls[where(e)].append(int(e.get("ms", 0)))
        elif kind == "flag":
            flags.append((e, where(e), sessions))
        if kind not in READ:
            others[kind] += 1
        last_t = t
    if sessions:
        leave(last_t)
        played += last_t
        runs[-1]["seconds"] = last_t

    print("ASHROOT play log: %s" % path)
    print("%d lines read, %d not readable" % (len(events), unreadable))
    if others:
        print("Lines of kinds this report does not read: %s" % ", ".join(
            "%s x%d" % kv for kv in sorted(others.items())))
    print("sessions: %d   lives begun: %d   played: %.1f minutes" % (sessions, lives, played / 60.0))
    for i, run in enumerate(runs, 1):
        print("  session %d: %s, version %s, %.1f minutes%s" % (
            i, run["when"], run["version"], run["seconds"] / 60.0,
            # no quit line: the report cannot tell a game cut off or crashed from one still running as it is made
            "" if run["quit"] else ", without quit (the game was cut off or crashed, or is still running)"))
    for e in troubles:
        if e.get("status") == "not_written" or "step" in e:
            # a step of writing the save went wrong; which step says whether the new save landed
            print("Trouble while saving, at the step: %s" % e.get("step", "?"))
        else:
            kept = (", the damaged file was kept as %s" % e["kept"]) if e.get("kept") else ""
            print("The saved world could not be read as it should at a launch: %s%s" % (e.get("status", "?"), kept))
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
    if after_death > 0.0:
        print("  after a death with no later blow, boss or place: %.1f minutes, taken as the death and rise screens"
              " (a guess: if a second hero played on unhit, that time was theirs, in the place of the death)"
              % (after_death / 60.0))
    print()
    print("Loading: how long each place took to appear behind its loading screen (the game stands still for it)")
    for floor in sorted(loading):
        took = loading[floor]
        longest = max(took, key=lambda blf: blf[0])
        # an older game wrote no first_draw: then the row is as it was
        frames = ""
        if longest[2] is not None:
            frames = ", its first two frames %d ms and %d ms%s" % (longest[2][0], longest[2][1],
                                                                    " (a flag's picture was saved in them)" if longest[2][2] else "")
        print("  %-8s %d time%s, median %.1f s, longest %.1f s of which %.1f s reading models from disk%s%s" % (
            place(floor), len(took), "" if len(took) == 1 else "s", median([blf[0] for blf in took]) / 1000.0, longest[0] / 1000.0, longest[1] / 1000.0,
            frames, "   <- over %.0f s" % SLOW_S if longest[0] / 1000.0 > SLOW_S else ""))
    for n in sorted(after_build):
        ms, built, flagged = after_build[n]
        print("  session %d: the longest frame after the one in which %s: %d ms%s" % (
            n, built, ms, " (a flag's picture was saved in these two frames)" if flagged else ""))
    print()
    if bosses:
        print("Bosses killed: %s" % ", ".join(bosses))
        print()
    n = sum(len(v) for floor, v in reads.items() if floor != AWAY)
    print("Models read from disk in the middle of play (each one a hitch; there should be none): %d" % n)
    for floor in sorted(reads):
        if floor != AWAY:
            print("  %-8s %s" % (place(floor), ", ".join("%s %d ms" % fm for fm in reads[floor])))
    if reads.get(AWAY):
        print("  and %d on the title or in a lab (%s): not play" % (
            len(reads[AWAY]), ", ".join("%s %d ms" % fm for fm in reads[AWAY])))
    print()
    n = sum(len(v) for floor, v in stalls.items() if floor != AWAY)
    print("Stalls in play (a frame over 250 ms): %d" % n)
    for floor in sorted(stalls):
        if floor != AWAY:
            ms = stalls[floor]
            print("  %-8s %d, the longest %d ms" % (place(floor), len(ms), max(ms)))
    if stalls[AWAY]:
        print("  and %d on the title or in a lab, the longest %d ms: not play" % (len(stalls[AWAY]), max(stalls[AWAY])))
    if own_stalls:
        print("  and %d written in a frame the game spent building a place or saving a flag's picture (an older"
              " version of the game): its own work, not counted" % own_stalls)
    print()
    print("Flags (F9): %d" % len(flags))
    for e, at, n in flags:
        note = (" note: %s" % e["note"]) if e.get("note") else ""
        print("  %s, at %.0f s on %s, hp %s, at (%s, %s)%s  %s" % (
            "session %d" % n if n else "before any launch", float(e.get("t", 0.0)), place(at), e.get("hp", "?"),
            e.get("x", "?"), e.get("z", "?"), note, e.get("png", "") or "no picture"))
    # a log from a game older than the floor_exit line has no Balance section: its report reads as it did
    if any(e["kind"] == "floor_exit" for e in events):
        print()
        for line in balance_section(events):
            print(line)
    return 0


# --- the balance gate (tools/ci/balance_runs.sh; docs/DESIGN.md "The balance gate") -----------------------------

RUN_KINDS = ("nat", "jump", "heat")      # a run's kind is its file name's beginning: nat_, jump_ or heat_
UNNAMED = ("the dark", "poison, fire or folly", "a blow from nowhere", "")      # words that blame nothing


def run_of(path):
    """One self-played run as the gate reads it: its being (its first life's), whether it has a quit line, the
    deepest floor its first life entered (-1: none), its deaths in order with the life each ended (1 the first,
    lives in the order of life_begin), and its floor_exit lines of floors (not Dive depths)."""
    events, _ = read_log(path)
    run = {"being": "", "quit": False, "first_deepest": -1, "deaths": [], "exits": []}
    life = 0
    for e in events:
        kind = e["kind"]
        if kind == "life_begin":
            life += 1
            run["being"] = run["being"] or str(e.get("being", ""))
        elif kind == "floor_enter" and life <= 1:
            run["first_deepest"] = max(run["first_deepest"], int(e.get("floor", -1)))
        elif kind == "death":
            run["deaths"].append(dict(e, life=max(life, 1)))
        elif kind == "floor_exit" and "depth" not in e:
            run["exits"].append(e)
        elif kind == "quit":
            run["quit"] = True
    return run


def killer_kind(death, golems_as_one):
    """The kind of what killed: the foe's kind (every golem_* one kind when golems_as_one); with no foe, the
    killer's name."""
    kind = str(death.get("killer_type", ""))
    if not kind:
        return "no foe: %s" % death.get("killer", "")
    return "golem" if golems_as_one and kind.startswith("golem_") else kind


def share(part, whole):
    return float(part) / whole if whole else 0.0      # nothing to count is nothing over the limit


def first_life_deepest(runs):
    """The median over runs of the deepest floor the first life entered, 1-based (0: it entered none)."""
    return median([r["first_deepest"] + 1 for r in runs]) if runs else None


def later_deaths_shallow(runs):
    """Of the deaths of second and later lives, the share on floor 0 or 1 (F1 or F2)."""
    later = [d for r in runs for d in r["deaths"] if d["life"] > 1]
    return share(sum(1 for d in later if int(d.get("floor", -1)) in (0, 1)), len(later))


def later_deaths_to_lords(runs):
    """Of the deaths of second and later lives, the share to a foe that was a Chaos Lord."""
    later = [d for r in runs for d in r["deaths"] if d["life"] > 1]
    return share(sum(1 for d in later if d.get("lord") is True), len(later))


def top_killer_share(runs):
    """The largest share of all deaths by one kind of killer, every golem counted as one kind."""
    counts = defaultdict(int)
    for r in runs:
        for d in r["deaths"]:
            counts[killer_kind(d, True)] += 1
    return share(max(counts.values()) if counts else 0, sum(counts.values()))


def unnamed(death):
    """Whether a death line names nothing to blame: its field named (the game writes it since Actor.blame named the
    deaths; false is "a blow from nowhere"), or in an older log its killer's words (UNNAMED)."""
    if "named" in death:
        return death["named"] is False
    return str(death.get("killer", "")) in UNNAMED


def unnamed_deaths(runs):
    """The share of deaths whose killer names nothing to blame."""
    deaths = [d for r in runs for d in r["deaths"]]
    return share(sum(1 for d in deaths if unnamed(d)), len(deaths))


def f2_f1_damage(runs):
    """Damage taken a game minute on floor 1 (F2) over that on floor 0 (F1), from every floor_exit of those floors."""
    def rate(floor):
        visits = [x for r in runs for x in r["exits"] if int(x.get("floor", -1)) == floor]
        return per_minute(sum(float(x.get("taken", 0)) for x in visits), sum(float(x.get("game_s", 0)) for x in visits))
    f1 = rate(0)
    f2 = rate(1)
    return f2 / f1 if f1 > 0 and f2 > 0 else None      # a floor never left alive or dead has no rate to compare


def death_streak(runs):
    """The longest row of deaths in one run to the same kind of foe (killer_type as it is; with no foe, the
    killer's name)."""
    longest = 0
    for r in runs:
        row_of, last = 0, None
        for d in r["deaths"]:
            kind = killer_kind(d, False)
            row_of = row_of + 1 if kind == last else 1
            last = kind
            longest = max(longest, row_of)
    return longest


def nightfox_knight_deaths(runs):
    """The mean deaths of a Nightfox run over the mean deaths of a Knight run."""
    def mean(being):
        deaths = [len(r["deaths"]) for r in runs if r["being"] == being]
        return float(sum(deaths)) / len(deaths) if deaths else None
    nightfox, knight = mean("nightfox"), mean("knight")
    return nightfox / knight if nightfox is not None and knight else None


# name -> (the kinds of run it is measured over, how)
METRICS = {
    "first_life_deepest": (("nat",), first_life_deepest),
    "later_deaths_shallow": (("nat", "heat"), later_deaths_shallow),
    "later_deaths_to_lords": (RUN_KINDS, later_deaths_to_lords),
    "top_killer_share": (RUN_KINDS, top_killer_share),
    "unnamed_deaths": (RUN_KINDS, unnamed_deaths),
    "f2_f1_damage": (("nat",), f2_f1_damage),
    "death_streak": (RUN_KINDS, death_streak),
    "nightfox_knight_deaths": (("nat",), nightfox_knight_deaths),
}


def shown(value):
    return "%d" % round(value) if abs(value - round(value)) < 1e-9 else "%.2f" % value


def gate(limits_path, paths):
    """Judge the self-played runs' logs against the limits: one line a limit, then the line of all. Exit 0 only when
    every limit is met and every run was counted."""
    runs = {kind: [] for kind in RUN_KINDS}
    not_counted = 0
    for path in paths:
        name = os.path.basename(path)
        kind = name.split("_", 1)[0]
        if "_" not in name or kind not in RUN_KINDS:
            print("BALANCE RUN %s: its name does not begin with nat_, jump_ or heat_, not counted -> FAILED" % name)
            not_counted += 1
            continue
        run = run_of(path)
        if not run["quit"]:
            print("BALANCE RUN %s: cut short, not counted -> FAILED" % name)
            not_counted += 1
            continue
        runs[kind].append(run)
    limits = []
    with open(limits_path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith("#"):
                limits.append(line)
    failed = 0
    for line in limits:
        fields = line.split("|")
        metric = fields[0]
        try:
            limit = float(fields[2])
        except (IndexError, ValueError):
            limit = None
        if len(fields) != 4 or fields[1] not in (">=", "<=") or limit is None or metric not in METRICS:
            print("BALANCE RUN %s: the limit [%s] is not <metric>|<op>|<value>|<source> with a metric of the gate -> FAILED"
                  % (metric or "?", line))
            failed += 1
            continue
        kinds, measure = METRICS[metric]
        over = [r for kind in kinds for r in runs[kind]]
        # every kind of run the metric is measured over must be there: a share of nothing is no measure
        missing = [kind for kind in kinds if not runs[kind]]
        value = None if missing else measure(over)
        good = value is not None and (value >= limit if fields[1] == ">=" else value <= limit)
        failed += 0 if good else 1
        if missing:
            said = "no data, no %s run" % " or ".join(missing)
        else:
            said = "no data" if value is None else shown(value)
        print("BALANCE RUN %s: %s (limit %s %s, over %d %srun%s) -> %s" % (
            metric, said, fields[1], fields[2], len(over),
            "" if kinds == RUN_KINDS else " and ".join(kinds) + " ", "" if len(over) == 1 else "s",
            "ok" if good else "FAILED"))
    good = failed == 0 and not_counted == 0 and len(limits) > 0
    print("BALANCE RUN all: %d limits, %d failed%s -> %s" % (
        len(limits), failed, ", %d run%s not counted" % (not_counted, "" if not_counted == 1 else "s") if not_counted else "",
        "ok" if good else "FAILED"))
    return 0 if good else 1


if __name__ == "__main__":
    if sys.argv[1:] == ["--metrics"]:
        print("\n".join(METRICS))
        sys.exit(0)
    if len(sys.argv) >= 3 and sys.argv[1] == "--gate":
        sys.exit(gate(sys.argv[2], sys.argv[3:]))
    if len(sys.argv) != 2 or sys.argv[1].startswith("--"):
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
