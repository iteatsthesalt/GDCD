#!/bin/bash
# The play log's self-tests (src/core/PlayLogRules.gd, scene "playlog").
#
#   tools/ci/playlog_test.sh            without a window: everything but the flag's picture
#   tools/ci/playlog_test.sh picture    under a software renderer (xvfb and Mesa's lavapipe): the picture too,
#                                       but not PLAY TEST unwritten (see below); its summary says so
#   tools/ci/playlog_test.sh mutants    take each hook away on purpose, one at a time, and check that the test
#                                       meant to notice says FAILED; every file is put back afterwards
#
# PLAY TEST unwritten needs a full disk. Without a window, Godot runs with a file size limit of 32 MB (ulimit -f,
# which any user may lower for itself) and with SIGXFSZ ignored, so a write past the limit fails instead of
# stopping the game; the test fills a file up to the limit, which then refuses every line as a full disk does.
# No privilege is needed. The software renderer cannot run under such a limit (it stops with a bus error below
# 512 MB), so the picture run leaves that one test out: it is about a full disk, not about a picture.
#
# PLAY TEST quit is this runner's own: once Godot has ended, the last line of the play log must be its quit line
# (written as the game leaves the tree). The scene prints where the log is; the runner reads it there.
#
# Exits 0 when "PLAY TEST all" and "PLAY TEST quit" say ok and the run had no script error. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1
KEEP="$OUT/playlog_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
. "$HERE/mutant_guard.sh"
guard_recover || exit 1      # a mutant that a run killed outright left in src/ is put back before anything runs
ARGS=(--autotest --at-scene=playlog --at-time=300 --at-seed=77)

run() {   # run <log file>, without a window, with the file size limit (PLAYLOG_FULL_DISK tells the test)
  ( trap '' XFSZ
    ulimit -f 32768 || exit 1
    export PLAYLOG_FULL_DISK=limit
    exec timeout 600 "$GODOT" --headless --path "$ASHROOT" -- "${ARGS[@]}" --at-speed=5 ) > "$1" 2>&1
}

quit_check() {   # quit_check <log file>: PLAY TEST quit, from the play log's last line once Godot has ended
  # the scene prints where the log is ("PLAY LOG file: <absolute path>"): this runner does not know Godot's user folder
  local file kind
  file=$(sed -n 's/.*PLAY LOG file: //p' "$1" | tail -1)
  kind="no log file named"
  if [ -n "$file" ]; then
    kind=$(tail -n 1 "$file" 2>/dev/null | sed -n 's/^{"t":[^,]*,"kind":"\([^"]*\)".*$/\1/p')
  fi
  # added to the run's log, where the lines of the scene's tests are read from
  echo "PLAY TEST quit: the last line of the log is '$kind' -> $([ "$kind" = quit ] && echo ok || echo FAILED)" >> "$1"
}

if [ "${1:-}" = "picture" ]; then
  LOG="$OUT/logs/playlog_picture.log"
  ICD=/usr/share/vulkan/icd.d/lvp_icd.json
  [ -f "$ICD" ] && export VK_ICD_FILENAMES="$ICD"
  PLAYLOG_FULL_DISK=none timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path "$ASHROOT" \
    --rendering-driver vulkan --audio-driver Dummy --resolution 1280x720 --fixed-fps 12 -- "${ARGS[@]}" > "$LOG" 2>&1
  RC=$?
elif [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/playlog.log"
  run "$LOG"
  RC=$?
fi
if [ "${1:-}" != "mutants" ]; then
  quit_check "$LOG"
  ERRS=$(grep -c 'SCRIPT ERROR' "$LOG")
  echo "exit=$RC script_errors=$ERRS log=$LOG"
  grep -o 'PLAY TEST .*' "$LOG"
  # a script error is a failure even when every line it let run said ok; without a window, nothing may be left out
  grep -q 'PLAY TEST all: .* -> ok' "$LOG" && grep -q 'PLAY TEST quit: .* -> ok' "$LOG" && [ "$ERRS" = 0 ] || exit 1
  if [ "${1:-}" != "picture" ] && grep -q 'PLAY TEST all: .*left out' "$LOG"; then
    echo "a test was left out of a run without a window"
    exit 1
  fi
  exit 0
fi

KILLED=0
TOTAL=0
trap guard_put_back EXIT
trap 'guard_put_back; exit 130' INT TERM

mutant() {   # mutant <file> <sed expression> <test that must fail>
  local f="$1" expr="$2" t="$3" log line
  TOTAL=$((TOTAL + 1))
  log="$OUT/logs/playlog_mutant_$TOTAL.log"
  if ! guard_break "$f" "$expr"; then
    echo "[$t] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  run "$log"
  quit_check "$log"          # the runner's own test, read from the log like the scene's
  guard_put_back
  cmp -s "$f" "$KEEP" || echo "[$t] NOT PUT BACK: $f"
  line=$(grep -o "PLAY TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

# the four hooks in the game: without one of them its line is missing from the log
mutant src/autoload/Save.gd '/PlayLog\.event("life_begin"/d' order
mutant src/core/Main.gd 's/PlayLog\.event("floor_enter", /PlayLog.event("floor_entered", /' order
mutant src/core/Main.gd '/h\.damaged\.connect(PlayLog\.hero_hit)/d' order
mutant src/core/Main.gd 's/PlayLog\.event("death", /PlayLog.event("dying", /' order
# what a line says
mutant src/core/Main.gd 's/"floor": PlayLog\.current_floor(),$/"floor": -1,/' fields
mutant src/autoload/PlayLog.gd 's/^\t\tlost += minf(float(actor\.hp), 0\.0).*$/\t\tpass/' fields
mutant src/autoload/PlayLog.gd 's/^\tif lost <= 0\.0:$/\tif lost < 0.0:/' nothing
# the key, the menu button, the stall watch
mutant src/autoload/G.gd '/"flag": \[KEY_F9\]/d' key
mutant src/ui/Screens.gd 's/func(): PlayLog\.flag_from_menu(m), 26, 560))$/func(): m.close(), 26, 560))/' menu
mutant src/autoload/PlayLog.gd '/^\tmain\.post\.drop("blur")$/d' menu_sharp
mutant src/autoload/PlayLog.gd 's/^const STALL_MS := 250\.0/const STALL_MS := 2500.0/' stall
mutant src/autoload/PlayLog.gd 's/^\t\t_unwatched = 2 .*$/\t\tpass/' own_stall
mutant src/autoload/PlayLog.gd '/^\t_unwatched = maxi(_unwatched, 1) .*$/d' flag_frame
# the first drawing of a place: never written; written for a flag's frame too; a flag inside its two frames not
# said; a flag outside them said all the same; a second line of BUILT inside them mixing one frame of each
mutant src/autoload/PlayLog.gd 's/^\t\t\t\tevent("first_draw", d)$/\t\t\t\tpass/' first_draw
mutant src/autoload/PlayLog.gd 's/^const BUILT := \["floor_enter", /const BUILT := ["flag", "floor_enter", /' first_draw
mutant src/autoload/PlayLog.gd '/^\t_flagged = true .*$/d' first_draw
mutant src/autoload/PlayLog.gd '/^\t_flagged = false$/d' first_draw
mutant src/autoload/PlayLog.gd '/^\t\t_drawing_ms\.clear()$/d' first_draw
# a flag in the frames of a first drawing cut short by a second line of BUILT: the second's line says it
mutant src/autoload/PlayLog.gd '/^\t\t_drawing_flag = false$/d' flag_once
# the three hooks of the game's own: a long frame measured in _process, the boss's death, the quit line
mutant src/autoload/PlayLog.gd 's/^\t\tframe_took(float(now - _last_ms))$/\t\tpass/' wired
mutant src/world/Dungeon.gd '/^\t\tPlayLog\.event("boss_dead", {"boss": boss_id})$/d' boss_dead
mutant src/autoload/PlayLog.gd 's/^\tevent("quit")$/\tpass/' quit
# two games writing to one log; a log that cannot be written; a read on the floor after the hero fell
mutant src/autoload/PlayLog.gd '/^\t_file\.seek_end() .*$/d' two_writers
mutant src/autoload/PlayLog.gd 's/^\treturn stored and _file\.get_length() .*$/\treturn stored/' unwritten
mutant src/autoload/PlayLog.gd 's/^\treturn main\.level is Dungeon or main\.level is Hub$/\treturn main.in_play()/' dead_read
mutant src/autoload/G.gd 's/^var VERSION: String = .*$/var VERSION: String = "1.0.0"/' version
# the lines that measure balance: a kill counted twice in the visit's tally; the flasks left out of floor_exit; a
# tick of damage over time not marked; the bank after a spend read as it was before; the killer's kind not written
mutant src/world/Dungeon.gd 's/^\ttally\["kills"\] = int(tally\["kills"\]) + 1$/\ttally["kills"] += 2/' floor_exit
mutant src/world/Dungeon.gd '/^\t\t"flasks": int(tally\["flasks"\]),$/d' floor_exit
mutant src/autoload/PlayLog.gd 's/^\t\td\["dot"\] = true .*$/\t\tpass/' dot_marked
mutant src/autoload/Save.gd 's/"bank_after": int(bank\["embers"\]),$/"bank_after": int(bank["embers"]) + amount,/' \
  spend_line
mutant src/core/Main.gd '/^\t\t"killer_type": String(by\.get("type", "")),$/d' death_fields
mutant src/core/Main.gd 's/"had_weapon": bool(entry\.get("had_weapon", false)),/"had_weapon": false,/' death_fields
# what the visit's tally counts: no game time under a pausing menu; the health foes lost to the heroes (arts and
# damage over time too); a level gained and a rest as healing; a Dive's depths with their depth, each with its own
# share of the embers kept, and written when the Dive is left for the title
mutant src/actors/Enemy.gd 's/^\t\t(source as Hero)\.add_to_tally("dealt", .*$/\t\tpass/' floor_exit
mutant src/world/Level.gd '/^\tprocess_mode = Node\.PROCESS_MODE_PAUSABLE$/d' game_s_paused
mutant src/actors/Hero.gd 's/^\t\tadd_to_tally("healed", maxf(.*$/\t\tpass/' heal_counted
mutant src/actors/Hero.gd '/^\tadd_to_tally("healed", max_hp - hp)$/d' heal_counted
mutant src/world/Dungeon.gd '/^\t\tline\["depth"\] = depth$/d' dive_exit
mutant src/core/Main.gd 's/^\t\tvar kept: int = left if i == .*$/\t\tvar kept: int = 0 if i < 1 else left/' dive_exit
mutant src/core/Main.gd 's/^\tsettle_dive(0\.0, 0) .*$/\tpass/' dive_title

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && VERDICT=ok
echo "PLAY TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
