#!/bin/bash
# Leaving the game: nothing is left behind. When a sound is still being played as the game quits, Godot ends
# its log with "N ObjectDB instances were leaked at exit" and "N resources still in use at exit": harmless in
# itself, but it hides a real leak in the noise and reads like a fault in every log. So every way out of the
# game first silences every sound and gives the mixer a moment (Sfx.hush).
#
#   tools/ci/exit_test.sh            the silence by its own rules (the bot's scene "hush": everything falls
#                                    silent, the mixer gets its moment, nothing starts afterwards); then three
#                                    ways out while a floor is sounding, whose logs may not hold such a line:
#                                    the end of a self-played minute, Quit in the game's own menu, the end of a
#                                    test scene
#   tools/ci/exit_test.sh mutants    break each rule of the silence on purpose, one at a time, and check that
#                                    the test meant to notice says FAILED; every file is put back afterwards
#
# What the three ways out prove is limited: without the silence the engine reports something only in about
# six runs of ten (21 of 33 self-played runs before it existed), so one clean run could be luck. It was judged
# over twelve runs in a row with nothing reported. The mutants therefore work on the scene, which is exact.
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

way_out() {   # way_out <test name> <what ran> <self-play args...>: nothing may be reported at exit
  local name="$1" what="$2" log left errs done_n still verdict=ok
  shift 2
  log="$OUT/logs/exit_$name.log"
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-speed=5 "$@" > "$log" 2>&1
  left=$(grep -a -c -e 'leaked at exit' -e 'still in use at exit' "$log")
  errs=$(grep -a -c 'SCRIPT ERROR' "$log")
  done_n=$(grep -a -c -e ' done: ' -e 'scene done' -e 'quit from the menu' -e 'window closed' "$log")
  still=$(grep -a -c 'STILL RUNNING' "$log")
  if [ "$left" != 0 ] || [ "$errs" != 0 ] || [ "$done_n" = 0 ] || [ "$still" != 0 ]; then
    verdict=FAILED
    BAD=1
  fi
  [ "$still" = 0 ] || what="$what, and the game went on running"
  echo "EXIT TEST $name: $what; finished $done_n, $left lines about things left behind ($(grep -a -o -e '[0-9]* ObjectDB instances' -e '[0-9]* resources still' "$log" | tr '\n' ' ')), $errs script errors -> $verdict"
}

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/exit_hush.log"
  scene "$LOG"
  ERRS=$(grep -a -c 'SCRIPT ERROR' "$LOG")
  grep -a -o 'EXIT TEST .*' "$LOG"
  [ "$(grep -a -c 'EXIT TEST .* -> ok$' "$LOG")" = 3 ] || BAD=1
  [ "$ERRS" = 0 ] || BAD=1
  way_out play "a self-played minute on floor 1" --at-time=60 --at-seed=821 --at-god --at-floor=1
  way_out menu "Quit chosen in the game's own menu, on a floor" --at-scene=quit --at-time=120 --at-seed=77
  way_out close "the window closed, on a floor" --at-scene=quitclose --at-time=120 --at-seed=77
  way_out bot "a test scene ended by the bot at the same moment" --at-scene=quitbot --at-time=120 --at-seed=77
  [ "$BAD" = 0 ] && echo "EXIT TEST all: 7 run, $ERRS script errors in the scene -> ok" || echo "EXIT TEST all: 7 run, $ERRS script errors in the scene -> FAILED"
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

mutant() {   # mutant <test that must fail> <sed expression>, in src/autoload/Sfx.gd
  local t="$1" expr="$2" f="src/autoload/Sfx.gd" log line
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
  scene "$log"
  put_back
  cmp -s "$f" "$KEEP" || echo "[$t] NOT PUT BACK: $f"
  line=$(grep -a -o "EXIT TEST $t: .*" "$log" | tail -1)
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
mutant moment 's/create_timer(HUSH_S, true, false, true)/create_timer(0.0, true, false, true)/'
mutant for_good 's/^\t_hushed = true$/\tpass/'
mutant for_good 's/^\tif _hushed or not _streams\.has(sound):$/\tif not _streams.has(sound):/'
mutant for_good 's/^\tif track == _track or _hushed:$/\tif track == _track:/'
mutant for_good 's/^\tif loop_id == _amb_track or _hushed:$/\tif loop_id == _amb_track:/'
mutant for_good 's/^\tif _streams\.has(sound) and not _hushed:$/\tif _streams.has(sound):/'

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "EXIT TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
