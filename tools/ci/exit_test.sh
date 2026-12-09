#!/bin/bash
# Leaving the game: nothing is left behind. When a sound is still being played as the game quits, Godot ends
# its log with "N ObjectDB instances were leaked at exit" and "N resources still in use at exit": harmless in
# itself, but it hides a real leak in the noise and reads like a fault in every log. So every way out of the
# game first silences every sound and gives the mixer a moment (Sfx.hush).
#
#   tools/ci/exit_test.sh            the silence by its own rules (the bot's scene "hush": everything falls
#                                    silent, the mixer gets its moment, nothing starts afterwards); then six
#                                    ways out while a floor is sounding, whose logs may not hold such a line:
#                                    the end of a self-played minute, Quit in the game's own menu, the window
#                                    closed (asked as its close button asks it: the notification to the nodes
#                                    and the root window's close_requested; the game must still be there a
#                                    frame later), the end of a test scene, Quit from the pause menu with the game
#                                    paused (as every menu pauses it), which must end the game within 3 s, and
#                                    the end of a test scene right after a long frame, whose silence must still
#                                    last its moment ("after_long_frame"); then "hushed": on every one of the
#                                    six, Sfx was hushed as it left the tree
#   tools/ci/exit_test.sh mutants    break each rule on purpose, one at a time, and check that the test meant
#                                    to notice says FAILED; every file is put back afterwards
#
# What the engine's lines at exit prove is limited: without the silence it reports something only in about
# six runs of ten (21 of 33 self-played runs before it existed), so one clean run could be luck. It was judged
# over twelve runs in a row with nothing reported. The mutants therefore work on what is exact: the scene, a
# game that does not end while paused, whether Sfx was hushed at the moment it left the tree, and a window's
# close that the tree itself accepts (the game then ends in that frame, before "window closed" is said).
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

BAD=0
scene() {   # scene <log>: the silence by its own rules
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=hush --at-time=120 --at-speed=5 --at-seed=77 > "$1" 2>&1
}

WAYS=0
HUSHED=0
NOT_HUSHED=""
way_out() {   # way_out <test name> <what ran> <self-play args...>: nothing may be reported at exit
  local name="$1" what="$2" log left errs done_n still unpaused verdict=ok
  shift 2
  log="${WAY_LOG:-$OUT/logs/exit_$name.log}"      # WAY_LOG: where a mutant's run is written instead
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-speed=5 "$@" > "$log" 2>&1
  left=$(grep -a -c -e 'leaked at exit' -e 'still in use at exit' "$log")
  errs=$(grep -a -c 'SCRIPT ERROR' "$log")
  done_n=$(grep -a -c -e ' done: ' -e 'scene done' -e 'quit from the menu' -e 'window closed' "$log")
  still=$(grep -a -c 'STILL RUNNING' "$log")
  unpaused=$(grep -a -c 'NOT PAUSED' "$log")
  if [ "$left" != 0 ] || [ "$errs" != 0 ] || [ "$done_n" = 0 ] || [ "$still" != 0 ] || [ "$unpaused" != 0 ]; then
    verdict=FAILED
    BAD=1
  fi
  [ "$still" = 0 ] || what="$what, and the game went on running"
  [ "$unpaused" = 0 ] || what="$what, but the menu did not pause the game"
  echo "EXIT TEST $name: $what; finished $done_n, $left lines about things left behind ($(grep -a -o -e '[0-9]* ObjectDB instances' -e '[0-9]* resources still' "$log" | tr '\n' ' ')), $errs script errors -> $verdict"
  # the game's own line, printed as Sfx leaves the tree; a way out that printed none was not seen hushed
  WAYS=$((WAYS + 1))
  if [ "$(grep -a -c 'EXIT TEST hushed: .* -> ok$' "$log")" = 1 ]; then
    HUSHED=$((HUSHED + 1))
  else
    NOT_HUSHED="$NOT_HUSHED $name"
  fi
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/exit_hush.log"
  scene "$LOG"
  ERRS=$(grep -a -c 'SCRIPT ERROR' "$LOG")
  # the scene's three tests (its own way out, the bot's, is one of the six below and is not counted twice)
  grep -a -o -e 'EXIT TEST silence: .*' -e 'EXIT TEST moment: .*' -e 'EXIT TEST for_good: .*' "$LOG"
  [ "$(grep -a -c -e 'EXIT TEST silence: .* -> ok$' -e 'EXIT TEST moment: .* -> ok$' -e 'EXIT TEST for_good: .* -> ok$' "$LOG")" = 3 ] || BAD=1
  [ "$ERRS" = 0 ] || BAD=1
  way_out play "a self-played minute on floor 1" --at-time=60 --at-seed=821 --at-god --at-floor=1
  way_out menu "Quit chosen in the game's own menu, on a floor" --at-scene=quit --at-time=120 --at-seed=77
  way_out close "the window closed, on a floor" --at-scene=quitclose --at-time=120 --at-seed=77
  way_out bot "a test scene ended by the bot at the same moment" --at-scene=quitbot --at-time=120 --at-seed=77
  way_out paused "Quit chosen in the pause menu, the game paused, on a floor" --at-scene=quitpaused --at-time=120 --at-seed=77
  way_out long "a test scene ended by the bot in the frame after a long frame" --at-scene=quitlong --at-time=120 --at-seed=77
  # that scene's own test: the silence in the frame after the long frame lasted its moment
  grep -a -o 'EXIT TEST after_long_frame: .*' "$OUT/logs/exit_long.log"
  [ "$(grep -a -c 'EXIT TEST after_long_frame: .* -> ok$' "$OUT/logs/exit_long.log")" = 1 ] || BAD=1
  V=ok
  [ "$HUSHED" = "$WAYS" ] || V=FAILED
  [ "$V" = ok ] || BAD=1
  echo "EXIT TEST hushed: Sfx was hushed as it left the tree on $HUSHED of $WAYS ways out${NOT_HUSHED:+ (not on:$NOT_HUSHED)} -> $V"
  [ "$BAD" = 0 ] && echo "EXIT TEST all: 11 run, $ERRS script errors in the scene -> ok" || echo "EXIT TEST all: 11 run, $ERRS script errors in the scene -> FAILED"
  exit $BAD
fi

KEEP="$OUT/exit_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
BROKEN=""
KILLED=0
TOTAL=0
put_back() {
  if [ -n "$BROKEN" ]; then
    cp "$KEEP" "$BROKEN"
    BROKEN=""
  fi
}
trap put_back EXIT
trap 'put_back; exit 130' INT TERM

mutant() {   # mutant <test that must fail> <sed expression> [<file> <way out> <scene>]
  # With no file: the line is broken in src/autoload/Sfx.gd and the scene "hush" is run. With one: the line is
  # broken in that file and the way out is run by that scene, as the suite runs it; the test's line is then
  # the runner's (paused) or the game's own (hushed).
  local t="$1" expr="$2" f="${3:-src/autoload/Sfx.gd}" way="${4:-}" sc="${5:-}" log line out=""
  TOTAL=$((TOTAL + 1))
  log="$OUT/logs/exit_mutant_$TOTAL.log"
  cp "$f" "$KEEP"
  BROKEN="$f"
  sed -i -e "$expr" "$f"
  if cmp -s "$f" "$KEEP"; then
    BROKEN=""
    echo "[$t] MUTATION DID NOT APPLY | $expr"
    return
  fi
  if [ -z "$way" ]; then
    scene "$log"
  else
    out=$(WAY_LOG="$log" way_out "$way" "the scene $sc with $f broken" --at-scene="$sc" --at-time=120 --at-seed=77)
  fi
  put_back
  cmp -s "$f" "$KEEP" || echo "[$t] NOT PUT BACK: $f"
  line=$( { echo "$out"; cat "$log"; } | grep -a -o "EXIT TEST $t: .*" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $(echo "$line" | cut -c1-150)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -a -c 'SCRIPT ERROR' "$log") script errors) | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $expr"
  fi
}

mutant silence 's/^\t\t(p as AudioStreamPlayer)\.stop()$/\t\tpass/'
mutant silence 's/^\t\t(p as AudioStreamPlayer3D)\.stop()$/\t\tpass/'
# the silence counts its two frames but no longer the real clock
mutant moment 's/ or Time\.get_ticks_msec() - began < int(HUSH_S \* 1000\.0):$/:/'
mutant for_good 's/^\t_hushed = true$/\tpass/'
mutant for_good 's/^\tif _hushed or not _streams\.has(sound):$/\tif not _streams.has(sound):/'
mutant for_good 's/^\tif track == _track or _hushed:$/\tif track == _track:/'
mutant for_good 's/^\tif loop_id == _amb_track or _hushed:$/\tif loop_id == _amb_track:/'
mutant for_good 's/^\tif _streams\.has(sound) and not _hushed:$/\tif _streams.has(sound):/'
# the moment the mixer is given stops while the game is paused: Quit from the pause menu then does nothing
mutant paused 's/^\t\tawait get_tree()\.process_frame$/\t\tawait get_tree().create_timer(0.0, false).timeout/' src/autoload/Sfx.gd paused quitpaused
# the silence kept by a timer again, as it was: one made in the frame after a long frame is spent at its first tick
mutant after_long_frame '/^\tvar began := Time\.get_ticks_msec()$/,/^\t\tframes += 1$/c\\tawait get_tree().create_timer(HUSH_S, true, false, true).timeout' src/autoload/Sfx.gd long quitlong
# a way out that no longer silences anything before the game quits
mutant hushed '/^func quit_game() -> void:$/,/^$/{/^\tawait Sfx\.hush()$/d}' src/core/Main.gd menu quit
mutant hushed '/^func _quit() -> void:$/,/^$/{/^\tawait Sfx\.hush()$/d}' src/core/AutoBot.gd bot quitbot
# the window's close button accepted by the tree itself: the game ends in the frame the close came in, before the
# silence has had its moment, and the scene quitclose never says "window closed" (finished 0). Sfx still leaves the
# tree hushed (quit_game had begun the silence), so it is the way out's own line that says FAILED
mutant close '/^\tget_tree()\.set_auto_accept_quit(false)$/d' src/core/Main.gd close quitclose

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "EXIT TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
