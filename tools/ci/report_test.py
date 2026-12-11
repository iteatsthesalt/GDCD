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
RUNNER = os.path.join(HERE, "balance_runs.sh")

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
# then the last one ends on floor 1 and, after half a minute of the death and rise screens, a new life rises at
# the surface. Those screens are no place: half a minute on floor 1 was played.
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

# A flag in the town, then the Dive; a flag in the Dive, then floor 3. Each flag is where it was pressed.
FLAG_PLACE = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-02 14:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 30.0, "kind": "flag", "floor": -1, "hp": 100.0, "x": 1.0, "z": 2.0, "png": ""},
    {"t": 60.0, "kind": "dive_enter", "depth": 1, "biome": "mine", "build_ms": 600, "load_ms": 500, "files": []},
    {"t": 90.0, "kind": "flag", "floor": -1, "hp": 80.0, "x": 3.0, "z": 4.0, "png": ""},
    {"t": 120.0, "kind": "floor_enter", "floor": 3, "name": "Deep", "build_ms": 900, "load_ms": 800, "files": []},
    {"t": 180.0, "kind": "quit"},
]

# Two sessions in one file. The first ends without a quit line (a crash): five minutes, its last line at 300 s.
# The second, a newer version, is quit after seven minutes. Each has a flag at 300 s. The second writes a kind
# the report does not sum up (the second hero woken).
SESSIONS = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 10:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 300.0, "kind": "flag", "floor": -1, "hp": 100.0, "x": 1.0, "z": 2.0, "png": ""},
    {"t": 0.0, "kind": "launch", "version": "1.2.0", "when": "2026-12-03 11:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 300.0, "kind": "flag", "floor": -1, "hp": 90.0, "x": 5.0, "z": 6.0, "png": ""},
    {"t": 400.0, "kind": "companion_wake", "being": "knight", "load_ms": 300, "files": []},
    {"t": 420.0, "kind": "quit"},
]

# A minute on floor 0, then ten at the title (where a long frame is written with floor -1, as in the town).
TITLE = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 12:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 122.0, "kind": "title_enter"},
    {"t": 300.0, "kind": "stall", "ms": 400, "floor": -1},
    {"t": 722.0, "kind": "quit"},
]

# Written by an older game: the frame floor 0 was built in is written as a stall at the floor_enter's own time.
# Later on that floor one frame really stalls.
BUILD_FRAME = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 13:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 62.0, "kind": "stall", "ms": 812, "floor": 0},
    {"t": 90.0, "kind": "stall", "ms": 300, "floor": 0},
    {"t": 122.0, "kind": "quit"},
]

# A first session of 11.1 minutes cut off in the middle of its last line; the next launch is glued to it.
# Then a second session of 11.1 minutes.
CUT_FIRST = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 14:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 666.0, "kind": "hit_taken", "by": "Goblin Scout", "amount": 5.0, "floor": -1, "who": "knight"},
]
CUT_TORN = '{"t": 666.5, "kind": "stall", "ms'
CUT_SECOND = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 15:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 666.0, "kind": "quit"},
]

# A save whose writing had trouble: the step named is the one where a copy of the save from before could not be
# kept, which the game writes though the new save itself landed. Nothing says the save was lost.
SAVE_WRITE = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 16:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 100.0, "kind": "save_trouble", "status": "not_written", "step": "keep the save from before"},
    {"t": 120.0, "kind": "quit"},
]

# A hero dies on floor 0 and nothing after says play went on (no blow, boss or place) until the title ten minutes
# later: the last hero's death and its screens, or a second hero who played on unhit. The log cannot tell which.
DEATH_GUESS = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-03 17:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 92.0, "kind": "death", "killer": "Goblin Scout", "floor": 0, "lived_s": 90, "who": "Sable"},
    {"t": 692.0, "kind": "title_enter"},
    {"t": 702.0, "kind": "quit"},
]

# A newer game writes the two frames after each place was built: the town, floor 0 (F9 pressed as it appeared, so
# a flag's picture was saved in its two frames), then floor 1, whose frame after its building frame is the first
# session's longest (900 ms). The Rig Lab opened from the title has its own. In the second session the longest such
# frame follows the second hero's waking, which is no place built.
FIRST_DRAW = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-07 10:00:00", "save": "ok"},
    {"t": 0.5, "kind": "lab_enter"},
    {"t": 0.6, "kind": "first_draw", "after": "lab_enter", "frame_ms": 300, "next_ms": 20, "floor": -1},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 3.6, "kind": "first_draw", "after": "town_enter", "frame_ms": 1600, "next_ms": 40, "floor": -1},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 62.8, "kind": "flag", "floor": 0, "hp": 100.0, "x": 1.0, "z": 2.0, "png": ""},
    {"t": 62.9, "kind": "first_draw", "after": "floor_enter", "frame_ms": 850, "next_ms": 30, "floor": 0, "flag": True},
    {"t": 122.0, "kind": "floor_enter", "floor": 1, "name": "The Emerald Mines", "build_ms": 12000, "load_ms": 11000, "files": []},
    {"t": 135.0, "kind": "first_draw", "after": "floor_enter", "frame_ms": 12100, "next_ms": 900, "floor": 1},
    {"t": 182.0, "kind": "quit"},
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-07 13:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1400, "load_ms": 1000, "files": []},
    {"t": 3.5, "kind": "first_draw", "after": "town_enter", "frame_ms": 1450, "next_ms": 50, "floor": -1},
    {"t": 30.0, "kind": "companion_wake", "being": "knight", "load_ms": 300, "files": []},
    {"t": 31.0, "kind": "first_draw", "after": "companion_wake", "frame_ms": 320, "next_ms": 700, "floor": -1},
    {"t": 60.0, "kind": "quit"},
]

# F9 pressed as floor 0 appeared: a flag's picture was saved in its two frames, and the frame after its building
# frame is the session's longest such frame (the town's is shorter).
FLAG_SHOWN = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-08 10:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 3.6, "kind": "first_draw", "after": "town_enter", "frame_ms": 1600, "next_ms": 40, "floor": -1},
    {"t": 62.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 62.8, "kind": "flag", "floor": 0, "hp": 100.0, "x": 1.0, "z": 2.0, "png": ""},
    {"t": 63.5, "kind": "first_draw", "after": "floor_enter", "frame_ms": 850, "next_ms": 600, "floor": 0, "flag": True},
    {"t": 122.0, "kind": "quit"},
]

# What the report printed for LOG (a log without first_draw lines) before first_draw existed, but for its first
# line, which names the file: an older log must read exactly so
OLD_LOG_SAID = [
    "13 lines read, 0 not readable",
    "sessions: 1   lives begun: 1   played: 5.0 minutes",
    "  session 1: 2026-12-02 12:00:00, version 1.1.0, 5.0 minutes",
    "The saved world could not be read as it should at a launch: restored, the damaged file was kept as ashroot_save.broken_20261202_120000.json",
    "",
    "Deaths: 0",
    "",
    "Damage taken, by source: 5 in all",
    "  Goblin Scout                 5.0 in 1 hits",
    "",
    "Minutes in each place",
    "  the Dive    1.0",
    "  town        2.0",
    "  floor 0     1.0",
    "  floor 1     1.0",
    "",
    "Loading: how long each place took to appear behind its loading screen (the game stands still for it)",
    "  the Dive 1 time, median 0.6 s, longest 0.6 s of which 0.5 s reading models from disk",
    "  town     2 times, median 1.4 s, longest 1.5 s of which 1.1 s reading models from disk",
    "  floor 0  1 time, median 0.8 s, longest 0.8 s of which 0.7 s reading models from disk",
    "  floor 1  1 time, median 12.0 s, longest 12.0 s of which 11.0 s reading models from disk   <- over 10 s",
    "",
    "Models read from disk in the middle of play (each one a hitch; there should be none): 1",
    "  floor 0  item_flask.glb 40 ms",
    "",
    "Stalls in play (a frame over 250 ms): 2",
    "  the Dive 1, the longest 400 ms",
    "  floor 0  1, the longest 300 ms",
    "",
    "Flags (F9): 0",
]

# A minute on floor 0; then the title, where a model is read, and the Rig Lab, where another is: neither is play.
TITLE_READS = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-07 11:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 62.0, "kind": "title_enter"},
    {"t": 63.0, "kind": "model_read", "file": "res://assets/chars/knight.glb", "ms": 90, "floor": -1},
    {"t": 70.0, "kind": "lab_enter"},
    {"t": 71.0, "kind": "model_read", "file": "res://assets/chars/rogue.glb", "ms": 80, "floor": -1},
    {"t": 90.0, "kind": "quit"},
]

# One session with no quit line: the game was cut off, crashed, or is still running as the report is made.
RUNNING = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-07 12:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "town_enter", "tier": 0, "build_ms": 1500, "load_ms": 1100, "files": []},
    {"t": 120.0, "kind": "hit_taken", "by": "Goblin Scout", "amount": 5.0, "floor": -1, "who": "knight"},
]

# Two visits of floor 0 (game seconds 60 and 120, damage taken 100 and 400: 500 in 180 game seconds is 166.7 a
# game minute) and three lives: the first dies to a Goblin Scout, the second and third to "the dark". Of 200
# damage taken (every hit_taken line, ticks of damage over time too), 50 came from no foe ("the world": 25%).
BALANCE = [
    {"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-10 10:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 10.0, "kind": "hit_taken", "by": "the world", "amount": 50.0, "floor": 0, "who": "Sable"},
    {"t": 20.0, "kind": "hit_taken", "by": "Goblin Scout", "amount": 150.0, "floor": 0, "who": "Sable"},
    {"t": 62.0, "kind": "floor_exit", "floor": 0, "why": "town", "game_s": 60, "level_in": 1, "level_out": 2,
     "kills": 4, "kills_by": {"goblin": 4}, "elites": 0, "dealt": 300, "taken": 100, "healed": 40, "flasks": 1,
     "embers_gained": 50, "embers_banked": 0, "embers_lost": 0, "gear_broke": [], "lords_met": 0},
    {"t": 70.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 80.0, "kind": "death", "killer": "Goblin Scout", "floor": 0, "lived_s": 80, "who": "Sable", "cause": "wounds",
     "had_weapon": False, "killer_type": "goblin", "lord": False},
    {"t": 190.0, "kind": "floor_exit", "floor": 0, "why": "death", "game_s": 120, "level_in": 2, "level_out": 2,
     "kills": 8, "kills_by": {"goblin": 8}, "elites": 1, "dealt": 600, "taken": 400, "healed": 80, "flasks": 3,
     "embers_gained": 150, "embers_banked": 0, "embers_lost": 30, "gear_broke": ["head"], "lords_met": 0},
    {"t": 200.0, "kind": "life_begin", "being": "knight"},
    {"t": 210.0, "kind": "death", "killer": "the dark", "floor": 0, "lived_s": 10, "who": "Aldric", "cause": "wounds",
     "had_weapon": False, "killer_type": "", "lord": False},
    {"t": 220.0, "kind": "life_begin", "being": "knight"},
    {"t": 230.0, "kind": "death", "killer": "the dark", "floor": 0, "lived_s": 10, "who": "Bram", "cause": "wounds",
     "had_weapon": False, "killer_type": "", "lord": False},
    {"t": 240.0, "kind": "quit"},
]


# A newer game says on each hit_taken line whether a foe was behind it (foe) and on each death line whether it named
# something to blame (named); the words of "by" no longer say "the world". Of 120 damage taken, 60 had no foe
# behind it: 30 of burns whose foe was gone and 10 of the hero's own spark (foe false), and 20 on an older line
# without the field, read by its words ("the world"): 50%.
BALANCE_FIELDS = [
    {"t": 0.0, "kind": "launch", "version": "1.2.0", "when": "2026-12-11 10:00:00", "save": "ok"},
    {"t": 1.0, "kind": "life_begin", "being": "knight"},
    {"t": 2.0, "kind": "floor_enter", "floor": 0, "name": "The Fall", "build_ms": 800, "load_ms": 700, "files": []},
    {"t": 10.0, "kind": "hit_taken", "by": "burns from the Horned Skull", "foe": False, "dot": True, "amount": 30.0,
     "floor": 0, "who": "Sable"},
    {"t": 11.0, "kind": "hit_taken", "by": "your own spark", "foe": False, "amount": 10.0, "floor": 0, "who": "Sable"},
    {"t": 12.0, "kind": "hit_taken", "by": "Goblin Scout", "foe": True, "amount": 60.0, "floor": 0, "who": "Sable"},
    {"t": 13.0, "kind": "hit_taken", "by": "the world", "amount": 20.0, "floor": 0, "who": "Sable"},
    {"t": 62.0, "kind": "floor_exit", "floor": 0, "why": "town", "game_s": 60, "level_in": 1, "level_out": 1,
     "kills": 0, "kills_by": {}, "elites": 0, "dealt": 0, "taken": 120, "healed": 0, "flasks": 0,
     "embers_gained": 0, "embers_banked": 0, "embers_lost": 0, "gear_broke": [], "lords_met": 0},
    {"t": 70.0, "kind": "quit"},
]


def run_log(being, lives, exits, quit=True):
    """A made-up self-played run: lives is a list of (floors entered, death or None), a death being (floor,
    killer, killer_type, lord), or with a fifth, named (the newer game's field); exits its floor_exit lines as
    (floor, game_s, taken)."""
    log = [{"t": 0.0, "kind": "launch", "version": "1.1.0", "when": "2026-12-10 11:00:00", "save": "none"}]
    t = 1.0
    for floors, death in lives:
        log.append({"t": t, "kind": "life_begin", "being": being})
        for floor in floors:
            t += 1.0
            log.append({"t": t, "kind": "floor_enter", "floor": floor, "name": "?", "build_ms": 1, "load_ms": 1, "files": []})
        if death is not None:
            t += 1.0
            floor, killer, killer_type, lord = death[:4]
            log.append({"t": t, "kind": "death", "killer": killer, "floor": floor, "lived_s": 10, "who": "x",
                        "cause": "wounds", "had_weapon": False, "killer_type": killer_type, "lord": lord})
            if len(death) > 4:
                log[-1]["named"] = death[4]
        t += 1.0
    for floor, game_s, taken in exits:
        t += 1.0
        log.append({"t": t, "kind": "floor_exit", "floor": floor, "why": "exit", "game_s": game_s, "level_in": 1,
                    "level_out": 1, "kills": 1, "kills_by": {}, "elites": 0, "dealt": 1, "taken": taken, "healed": 0,
                    "flasks": 0, "embers_gained": 0, "embers_banked": 0, "embers_lost": 0, "gear_broke": [], "lords_met": 0})
    if quit:
        log.append({"t": t + 1.0, "kind": "quit"})
    return log


# Four made-up runs for the gate, one of each kind the gate needs. Deaths: 11 (nat Knight 2, nat Nightfox 4, the
# jump run 3, the heat run 2).
# nat Knight: the first life goes down to floor 2 (the third, F3) and dies to a golem; the second dies on floor 0
#   to a golem that was a lord.
# nat Nightfox: the first life dies on floor 0 to "poison, fire or folly"; the later lives on floor 1, floor 0
#   (both to goblins: a row of 2) and floor 3 (a Horned Skull that was a lord).
# jump Knight: the first life dies on floor 3 to "the dark", the later lives on floor 0 to a golem and to a bat.
# heat Knight: the first life dies on floor 1 to the Gloom Champion, the second on floor 2 to its lord.
# So: first_life_deepest (nat only) median of 3 and 1 = 2; later_deaths_shallow (nat and heat) 3 of 5 = 0.6 (0.75
# without the heat run, 0.71 with the jump run too); later_deaths_to_lords 3 of 7 = 0.43; top_killer_share the
# golems, three kinds counted as one, 3 of 11 = 0.27; unnamed_deaths 2 of 11 = 0.18; death_streak 2;
# nightfox_knight_deaths (nat only) 4 / 2 = 2.
# f2_f1_damage (nat only): floor 1 takes 200 + 150 in 120 s (175 a minute), floor 0 takes 100 + 200 in 180 s
# (100 a minute): 1.75. The jump and heat runs' own floor 0 (600 and 900 in 60 s) are not counted.
GATE_RUNS = {
    "nat_k1.jsonl": run_log("knight", [
        ([0, 1, 2], (2, "Emerald Golem", "golem_emerald", False)),
        ([0], (0, "Topaz Golem Lord", "golem_topaz", True))],
        [(0, 60, 100), (1, 60, 200)]),
    "nat_n1.jsonl": run_log("nightfox", [
        ([0], (0, "poison, fire or folly", "", False)),
        ([0, 1], (1, "Goblin Scout", "goblin", False)),
        ([0], (0, "Goblin Scout", "goblin", False)),
        ([0, 1, 2, 3], (3, "Horned Skull Lord", "skull", True))],
        [(0, 120, 200), (1, 60, 150)]),
    "jump_k1.jsonl": run_log("knight", [
        ([3], (3, "the dark", "", False)),
        ([0], (0, "Obsidian Golem", "golem_obsidian", False)),
        ([0], (0, "Gloom Bat", "bat", False))],
        [(0, 60, 600)]),
    "heat_k1.jsonl": run_log("knight", [
        ([0, 1], (1, "The Gloom Champion", "champion_gloom", False)),
        ([0, 1, 2], (2, "Drarim, The Gloom Champion Lord", "champion_gloom", True))],
        [(0, 60, 900)]),
}
GATE_EXPECT = {"first_life_deepest": 2.0, "later_deaths_shallow": 0.6, "later_deaths_to_lords": 3.0 / 7.0,
               "top_killer_share": 3.0 / 11.0, "unnamed_deaths": 2.0 / 11.0, "f2_f1_damage": 1.75, "death_streak": 2.0,
               "nightfox_knight_deaths": 2.0}
# limits every run above meets, and one that death_streak (2) misses
LIMITS_LOOSE = "\n".join([
    "# a comment line",
    "first_life_deepest|>=|2|test", "later_deaths_shallow|<=|0.75|test", "later_deaths_to_lords|<=|0.5|test",
    "top_killer_share|<=|0.5|test", "unnamed_deaths|<=|0.3|test", "f2_f1_damage|<=|2|test",
    "death_streak|<=|2|test", "nightfox_knight_deaths|<=|2|test"]) + "\n"
LIMITS_TIGHT = LIMITS_LOOSE.replace("death_streak|<=|2|test", "death_streak|<=|1|test")

failed = 0
ran = 0


def report(log):
    """Write the lines as a play log, run the report on it; returns the finished process."""
    return report_text("".join(json.dumps(e) + "\n" for e in log))


def report_text(text):
    """Run the report on a play log written exactly as given (a torn line, say)."""
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "ashroot_playlog.jsonl")
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        return subprocess.run([sys.executable, REPORT, path], capture_output=True, text=True)


def gate(runs, limits):
    """Write the runs (file name -> lines) and the limits file, run the report's gate on them; returns the finished
    process."""
    with tempfile.TemporaryDirectory() as tmp:
        paths = []
        for name, log in runs.items():
            paths.append(os.path.join(tmp, name))
            with open(paths[-1], "w", encoding="utf-8") as f:
                f.write("".join(json.dumps(e) + "\n" for e in log))
        limits_path = os.path.join(tmp, "limits.txt")
        with open(limits_path, "w", encoding="utf-8") as f:
            f.write(limits)
        return subprocess.run([sys.executable, REPORT, "--gate", limits_path] + paths, capture_output=True, text=True)


def check_dir(runs):
    """Write the runs into a folder and run tools/ci/balance_runs.sh check on it (the committed limits file);
    returns the finished process."""
    with tempfile.TemporaryDirectory() as tmp:
        for name, log in runs.items():
            with open(os.path.join(tmp, name), "w", encoding="utf-8") as f:
                f.write("".join(json.dumps(e) + "\n" for e in log))
        return subprocess.run(["bash", RUNNER, "check", tmp], capture_output=True, text=True)


# A stand-in for Godot that plays nothing: it names a play log that an earlier run left (an hour old) and says
# done, as a run whose own log was never opened would
FAKE_GODOT = """#!/bin/bash
echo "[AT] play log: $STALE_LOG"
echo "[AT]  900.0 done: lives=1 deaths=0"
"""


def gate_lines(text):
    """The gate's lines by what they are about (a metric, a file or all)."""
    got = {}
    for line in text.splitlines():
        m = re.match(r"BALANCE RUN ([^:]+): (.*)$", line)
        if m:
            got[m.group(1)] = m.group(2)
    return got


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

    # a death does not move the player (the other hero may fight on); a new life rises at the surface; the death
    # and rise screens between the last hero's death and the new life are no place's time
    text = report(DEATHS).stdout
    got = minutes_of(text, ("town", "floor 0", "floor 1"))
    both = section(text, "Deaths")
    ok("deaths", got == {"town": 2.0, "floor 0": 1.0, "floor 1": 0.5} and both and both[0].rstrip().endswith(": 2"),
       "town %(town).1f, floor 0 %(floor 0).1f, floor 1 %(floor 1).1f (2, 1 and 0.5 were played)" % got + "; %s" % (both[0].strip() if both else "no deaths said"))

    # a flag is where it was pressed, not where the log ends up
    rows = section(report(FLAG_PLACE).stdout, "Flags")[1:]
    ok("flag_place", len(rows) == 2 and "town" in rows[0] and "Dive" not in rows[0] and "the Dive" in rows[1] and "floor 3" not in rows[1],
       " | ".join(r.strip() for r in rows) or "no flag rows")

    # each session is said, and how it ended; each flag says which session it is from
    text = report(SESSIONS).stdout
    first = [line for line in text.splitlines() if "2026-12-03 10:00:00" in line]
    second = [line for line in text.splitlines() if "2026-12-03 11:00:00" in line]
    rows = section(text, "Flags")[1:]
    other = [line for line in text.splitlines() if "companion_wake" in line]
    ok("sessions", len(first) == 1 and "1.1.0" in first[0] and "5.0 minutes" in first[0] and "without quit" in first[0]
       and len(second) == 1 and "1.2.0" in second[0] and "7.0 minutes" in second[0] and "without quit" not in second[0]
       and len(rows) == 2 and "session 1" in rows[0] and "session 2" in rows[1]
       and len(other) == 1 and re.search(r"companion_wake\D*1\b", other[0]) is not None,
       "first [%s]; second [%s]; flags [%s]; other kinds [%s]" % (
           first[0].strip() if first else "", second[0].strip() if second else "",
           " | ".join(r.strip() for r in rows), other[0].strip() if other else ""))

    # the title is no floor: its time is not the last floor's, and a long frame there is not the town's
    text = report(TITLE).stdout
    got = minutes_of(text, ("floor 0",))
    town_stall = row(section(text, "Stalls"), "town")
    ok("title", got["floor 0"] == 1.0 and town_stall == "",
       "floor 0 %.1f minutes (1 was played); a stall in the town [%s]" % (got["floor 0"], town_stall.strip()))

    # the frame an older game built a place in is the game's own work, not a stall in play
    stalls = section(report(BUILD_FRAME).stdout, "Stalls")
    floor0 = row(stalls, "floor 0")
    ok("build_frame", re.match(r"\s*floor 0\s+1, the longest 300 ms", floor0) is not None,
       "floor 0 [%s] (one stall of 300 ms in play)" % floor0.strip())

    # a session cut in its last line, then a new launch glued to it: two sessions
    text = report_text("".join(json.dumps(e) + "\n" for e in CUT_FIRST) + CUT_TORN
                       + "".join(json.dumps(e) + "\n" for e in CUT_SECOND)).stdout
    count = re.search(r"sessions: (\d+)", text)
    second = [line for line in text.splitlines() if "2026-12-03 15:00:00" in line]
    ok("cut_then_launch", count is not None and count.group(1) == "2" and len(second) == 1 and "11.1 minutes" in second[0],
       "sessions: %s; the second [%s]" % (count.group(1) if count else "?", second[0].strip() if second else ""))

    # trouble while writing the save is said as that, with its step, and not as a save lost or unread at launch
    trouble = [line for line in report(SAVE_WRITE).stdout.splitlines() if "save" in line.lower() and ("trouble" in line.lower() or "could not" in line.lower())]
    ok("save_write", len(trouble) == 1 and "while saving" in trouble[0] and "keep the save from before" in trouble[0]
       and "could not be read" not in trouble[0] and "lost" not in trouble[0] and "not written" not in trouble[0].replace("_", " "),
       trouble[0].strip() if trouble else "not said")

    # time taken out of a place because a death was guessed to be the last hero's is said, as a guess
    text = report(DEATH_GUESS).stdout
    got = minutes_of(text, ("floor 0",))
    guess = [line for line in section(text, "Minutes in each place") if "after a death" in line]
    ok("death_guess", got["floor 0"] == 0.5 and len(guess) == 1 and "10.0" in guess[0] and "guess" in guess[0]
       and "second hero" in guess[0],
       "floor 0 %.1f; [%s]" % (got["floor 0"], guess[0].strip() if guess else "the ten minutes after the death are said nowhere"))

    # the two frames after each place was built are shown beside how long it took to appear (and whether a flag's
    # picture was saved in them), and each session's longest frame after a building frame is named with what was
    # built; a log from an older game, without them, reads exactly as before
    text = report(FIRST_DRAW).stdout
    loading = section(text, "Loading")
    town = row(loading, "town")
    first = row(loading, "floor 0")
    deep = row(loading, "floor 1")
    longest = [line for line in loading if line.strip().startswith("session 1:")]
    woken = [line for line in loading if line.strip().startswith("session 2:")]
    unread = [line for line in text.splitlines() if line.startswith("Lines of kinds")]
    old = report(LOG).stdout.splitlines()[1:]
    differ = [i for i in range(max(len(old), len(OLD_LOG_SAID))) if i >= len(old) or i >= len(OLD_LOG_SAID) or old[i] != OLD_LOG_SAID[i]]
    ok("first_draw", "1600 ms" in town and "40 ms" in town and "flag" not in town and "flag's picture" in first
       and "12100 ms" in deep and "900 ms" in deep and "flag" not in deep
       and len(longest) == 1 and "900 ms" in longest[0] and "floor 1" in longest[0]
       and len(woken) == 1 and "700 ms" in woken[0] and "second hero" in woken[0] and "town" not in woken[0] and "place" not in woken[0]
       and not any("first_draw" in line for line in unread) and not differ,
       "town [%s]; floor 0 [%s]; floor 1 [%s]; [%s]; [%s]; %s; an older log's report: %s" % (
           town.strip(), first.strip(), deep.strip(), longest[0].strip() if longest else "session 1 not named",
           woken[0].strip() if woken else "session 2 not named", "first_draw unread" if any("first_draw" in line for line in unread) else "first_draw is read",
           "as before" if not differ else "line %d differs: [%s]" % (differ[0] + 2, old[differ[0]] if differ[0] < len(old) else "none")))

    # a session whose longest frame after a building frame had a flag's picture saved in its two frames: the
    # session's line says so
    longest = [line for line in section(report(FLAG_SHOWN).stdout, "Loading") if line.strip().startswith("session 1:")]
    ok("flag_shown", len(longest) == 1 and "600 ms" in longest[0] and "floor 0" in longest[0]
       and "(a flag's picture was saved in these two frames)" in longest[0],
       longest[0].strip() if longest else "session 1 not named")

    # a model read on the title or in a lab is not play: not counted as read in the middle of play
    reads = section(report(TITLE_READS).stdout, "Models read from disk")
    away = [line for line in reads[1:] if "title" in line]
    ok("title_reads", bool(reads) and reads[0].rstrip().endswith(": 0") and len(reads) == 2 and len(away) == 1
       and away[0].strip().startswith("and 2 on the title or in a lab") and "not play" in away[0],
       " | ".join(line.strip() for line in reads) if reads else "no such section")

    # a session without a quit line may still be running when the report is made: it is not said to have ended
    said = [line for line in report(RUNNING).stdout.splitlines() if "2026-12-07 12:00:00" in line]
    ok("still_running", len(said) == 1 and "cut off" in said[0] and "crashed" in said[0] and "still running" in said[0],
       said[0].strip() if said else "the session is not said")

    # the Balance section: per floor its visits and the medians of their floor_exit lines, damage taken a game
    # minute, deaths by killer and by life, and the share of damage from no foe
    bal = section(report(BALANCE).stdout, "Balance")
    floor0 = row(bal, "floor 0")
    per_minute = [line for line in bal if "game minute, every visit" in line]
    killers = [line for line in bal if "deaths by killer" in line]
    lives = [line for line in bal if "deaths by life" in line]
    world = [line for line in bal if "no foe" in line]
    ok("balance_section", "2 visits" in floor0 and "90.0 game s" in floor0 and "6.0 kills" in floor0
       and "250.0 taken" in floor0 and "2.0 flasks" in floor0 and "100.0 embers gained" in floor0
       and "15.0 embers lost" in floor0 and "166.7 taken a game minute" in floor0
       and len(per_minute) == 1 and per_minute[0].rstrip().endswith("166.7")
       and len(killers) == 1 and "the dark x2" in killers[0] and "Goblin Scout x1" in killers[0]
       and len(lives) == 1 and "first life of a session 1" in lives[0] and "later lives 2" in lives[0]
       and len(world) == 1 and "50 of 200" in world[0] and "25%" in world[0],
       " | ".join(line.strip() for line in bal) if bal else "no Balance section")

    # a newer game's lines: damage with no foe behind it is counted from hit_taken's foe, an older line by its words
    bal = section(report(BALANCE_FIELDS).stdout, "Balance")
    world = [line for line in bal if "no foe" in line]
    ok("balance_no_foe", len(world) == 1 and "60 of 120" in world[0] and "50%" in world[0],
       world[0].strip() if world else "no line about damage with no foe behind it")

    # a newer game's deaths: one that named nothing says named false ("a blow from nowhere"); an older line is read
    # by its words ("the dark"). Beside the four runs above (2 of 11 unnamed): 4 of 15
    named_runs = dict(GATE_RUNS)
    named_runs["nat_k2.jsonl"] = run_log("knight", [
        ([0], (0, "a blow from nowhere", "", False, False)),
        ([0], (0, "burns from the Horned Skull", "", False, True)),
        ([0], (0, "the corpse of the Volatile Goblin Scout", "", False, True)),
        ([0], (0, "the dark", "", False))],
        [(0, 60, 100)])
    unnamed = gate_lines(gate(named_runs, LIMITS_LOOSE).stdout).get("unnamed_deaths", "not printed")
    m = re.match(r"([0-9.]+) \(limit", unnamed)
    ok("gate_unnamed_named", m is not None and abs(float(m.group(1)) - 4.0 / 15.0) < 0.006,
       "unnamed_deaths over the four runs and a newer one with 'a blow from nowhere' (named false), two named deaths"
       " and an older 'the dark': [%s], want 0.27" % unnamed)

    # the gate's metrics over three made-up runs: each measured value is the case's own count
    done = gate(GATE_RUNS, LIMITS_LOOSE)
    got = gate_lines(done.stdout)
    wrong = []
    for metric, want in sorted(GATE_EXPECT.items()):
        m = re.match(r"([0-9.]+) \(limit", got.get(metric, ""))
        if m is None or abs(float(m.group(1)) - want) > 0.006:
            wrong.append("%s [%s], not %.2f" % (metric, got.get(metric, "not printed"), want))
    ok("gate_metrics", not wrong and len(GATE_EXPECT) == 8,
       "; ".join(wrong) if wrong else "all 8 as counted by hand: " + ", ".join("%s %s" % (k, got[k].split(" ")[0]) for k in sorted(GATE_EXPECT)))

    # a limit the runs miss fails its line, all, and the exit; loosened, everything is ok
    tight = gate(GATE_RUNS, LIMITS_TIGHT)
    tight_got = gate_lines(tight.stdout)
    loose_all = got.get("all", "")
    ok("gate_limit", tight.returncode == 1 and tight_got.get("death_streak", "").endswith("-> FAILED")
       and tight_got.get("all", "").startswith("8 limits, 1 failed") and tight_got.get("all", "").endswith("-> FAILED")
       and done.returncode == 0 and loose_all.startswith("8 limits, 0 failed") and loose_all.endswith("-> ok"),
       "tight: death_streak [%s], all [%s], exit %d; loosened: all [%s], exit %d" % (
           tight_got.get("death_streak", "not printed"), tight_got.get("all", "not printed"), tight.returncode,
           loose_all or "not printed", done.returncode))

    # a run without a quit line is cut short: named, not counted (the first life's deepest is then the Knight's
    # alone, 3), and all fails
    cut = dict(GATE_RUNS)
    cut["nat_n1.jsonl"] = [e for e in GATE_RUNS["nat_n1.jsonl"] if e["kind"] != "quit"]
    done = gate(cut, LIMITS_LOOSE)
    cut_got = gate_lines(done.stdout)
    deepest = re.match(r"([0-9.]+) \(limit", cut_got.get("first_life_deepest", ""))
    ok("gate_cut_run", cut_got.get("nat_n1.jsonl", "") == "cut short, not counted -> FAILED"
       and deepest is not None and float(deepest.group(1)) == 3.0
       and cut_got.get("all", "").endswith("-> FAILED") and done.returncode == 1,
       "nat_n1.jsonl [%s]; first_life_deepest [%s]; all [%s], exit %d" % (
           cut_got.get("nat_n1.jsonl", "not named"), cut_got.get("first_life_deepest", "not printed"),
           cut_got.get("all", "not printed"), done.returncode))

    # a metric whose base was never measured is no data, and fails: without a Nightfox run there is no ratio of
    # Nightfox deaths to Knight deaths
    alone = dict(GATE_RUNS)
    del alone["nat_n1.jsonl"]
    done = gate(alone, LIMITS_LOOSE)
    nd_got = gate_lines(done.stdout)
    ratio = nd_got.get("nightfox_knight_deaths", "")
    ok("gate_no_data", ratio.startswith("no data") and ratio.endswith("-> FAILED")
       and nd_got.get("all", "").startswith("8 limits, 1 failed") and nd_got.get("all", "").endswith("-> FAILED")
       and done.returncode == 1,
       "nightfox_knight_deaths [%s]; all [%s], exit %d" % (ratio or "not printed", nd_got.get("all", "not printed"),
                                                            done.returncode))

    # over no run at all, every metric is no data, shares and the streak too: no limit is met by nothing
    done = gate({}, LIMITS_LOOSE)
    zero_got = gate_lines(done.stdout)
    passed = [m for m in GATE_EXPECT if not (zero_got.get(m, "").startswith("no data") and zero_got.get(m, "").endswith("-> FAILED"))]
    ok("gate_zero_runs", not passed and zero_got.get("all", "").startswith("8 limits, 8 failed") and done.returncode == 1,
       "not no data and FAILED: %s; all [%s], exit %d" % (", ".join("%s [%s]" % (m, zero_got.get(m, "not printed")) for m in passed) or "none",
                                                         zero_got.get("all", "not printed"), done.returncode))

    # balance_runs.sh check over a folder that lacks the heat run, or the jump run: what is measured over a kind
    # of run that is missing is no data, and fails
    all_kinds = ("later_deaths_to_lords", "top_killer_share", "unnamed_deaths", "death_streak")
    said = []
    bad = []
    for gone, needs in (("heat_k1.jsonl", ("later_deaths_shallow",) + all_kinds), ("jump_k1.jsonl", all_kinds)):
        runs = dict(GATE_RUNS)
        del runs[gone]
        done = check_dir(runs)
        got_check = gate_lines(done.stdout)
        for m in needs:
            line = got_check.get(m, "not printed")
            if not (line.startswith("no data") and line.endswith("-> FAILED")):
                bad.append("without %s: %s [%s]" % (gone, m, line))
        if done.returncode != 1:
            bad.append("without %s: exit %d" % (gone, done.returncode))
        said.append("without %s: %s [%s]" % (gone, needs[0], got_check.get(needs[0], "not printed")))
    ok("check_missing_kind", not bad, "; ".join(bad) if bad else "; ".join(said))

    # the full runner keeps only a play log its own run wrote: a stand-in for Godot that names an old log (as a run
    # whose log was never opened would leave the last run's) fails every run, and no log is kept
    with tempfile.TemporaryDirectory() as tmp:
        stale = os.path.join(tmp, "ashroot_playlog_test.jsonl")
        with open(stale, "w", encoding="utf-8") as f:
            f.write("".join(json.dumps(e) + "\n" for e in GATE_RUNS["nat_k1.jsonl"]))
        hour_ago = os.path.getmtime(stale) - 3600
        os.utime(stale, (hour_ago, hour_ago))
        fake = os.path.join(tmp, "fake_godot")
        with open(fake, "w", encoding="utf-8") as f:
            f.write(FAKE_GODOT)
        os.chmod(fake, 0o755)
        env = dict(os.environ, GODOT=fake, CI_OUT=os.path.join(tmp, "out"), STALE_LOG=stale)
        done = subprocess.run(["bash", RUNNER], capture_output=True, text=True, env=env)
        runs_said = [line for line in done.stdout.splitlines() if re.match(r"BALANCE RUN (nat|jump|heat)_\w+: exit", line)]
        kept = sorted(k for k in os.listdir(os.path.join(tmp, "out", "balance")) if k.endswith(".jsonl")) if os.path.isdir(os.path.join(tmp, "out", "balance")) else []
        # the runner's own last line counts the failed runs (the gate alone would fail too, with no logs)
        last = [line for line in done.stdout.splitlines() if line.startswith("BALANCE RUN runs:")]
        ok("runner_stale_log", len(runs_said) == 10 and all(line.endswith("-> FAILED") for line in runs_said)
           and not kept and done.returncode == 1 and last == ["BALANCE RUN runs: 10 of 10 failed -> FAILED"],
           "%d run lines, %d FAILED; logs kept: %s; [%s]; exit %d" % (
               len(runs_said), sum(1 for line in runs_said if line.endswith("-> FAILED")),
               ", ".join(kept) or "none", last[0] if last else "no runs line", done.returncode))

    print("REPORT TEST all: %d run, %d failed -> %s" % (ran, failed, "ok" if failed == 0 else "FAILED"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
