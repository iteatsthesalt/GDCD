#!/bin/bash
# The play log's self-tests (src/core/PlayLogRules.gd, scene "playlog").
#
#   tools/ci/playlog_test.sh            without a window: everything but the flag's picture
#   tools/ci/playlog_test.sh picture    under a software renderer (xvfb and Mesa's lavapipe): the picture too
#   tools/ci/playlog_test.sh mutants    take each hook away on purpose, one at a time, and check that the test
#                                       meant to notice says FAILED; every file is put back afterwards
#
# Exits 0 when "PLAY TEST all" says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1
ARGS=(--autotest --at-scene=playlog --at-time=300 --at-seed=77)

run() {   # run <log file>, without a window
  timeout 600 "$GODOT" --headless --path "$ASHROOT" -- "${ARGS[@]}" --at-speed=5 > "$1" 2>&1
}

if [ "${1:-}" = "picture" ]; then
  LOG="$OUT/logs/playlog_picture.log"
  ICD=/usr/share/vulkan/icd.d/lvp_icd.json
  [ -f "$ICD" ] && export VK_ICD_FILENAMES="$ICD"
  timeout 1500 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path "$ASHROOT" \
    --rendering-driver vulkan --audio-driver Dummy --resolution 1280x720 --fixed-fps 12 -- "${ARGS[@]}" > "$LOG" 2>&1
elif [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/playlog.log"
  run "$LOG"
fi
if [ "${1:-}" != "mutants" ]; then
  echo "exit=$? script_errors=$(grep -c 'SCRIPT ERROR' "$LOG") log=$LOG"
  grep -o 'PLAY TEST .*' "$LOG"
  grep -q 'PLAY TEST all: .* -> ok' "$LOG"
  exit $?
fi

KEEP="$OUT/playlog_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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

mutant() {   # mutant <file> <sed expression> <test that must fail>
  local f="$1" expr="$2" t="$3" log line
  TOTAL=$((TOTAL + 1))
  log="$OUT/logs/playlog_mutant_$TOTAL.log"
  cp "$f" "$KEEP"
  BROKEN="$f"
  sed -i -e "$expr" "$f"
  if cmp -s "$f" "$KEEP"; then
    BROKEN=""
    echo "[$t] MUTATION DID NOT APPLY | $f | $expr"
    return
  fi
  run "$log"
  put_back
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
mutant src/ui/Screens.gd 's/^\t\tPlayLog\.flag_soon(), 26, 560))$/\t\tm.is_queued_for_deletion(), 26, 560))/' menu
mutant src/autoload/PlayLog.gd 's/^const STALL_MS := 250\.0/const STALL_MS := 2500.0/' stall
mutant src/autoload/G.gd 's/^var VERSION: String = .*$/var VERSION: String = "1.0.0"/' version

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && VERDICT=ok
echo "PLAY TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
