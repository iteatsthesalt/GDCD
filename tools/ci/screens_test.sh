#!/bin/bash
# Windows of other shapes: every screen in a 4:3 (960 x 720), a 16:9 (1280 x 720) and a 21:9 (1680 x 720) window.
# What can be read or pressed lies wholly inside the window, and no two things to press overlap (see
# src/core/ScreenRules.gd, the scene "screens": the pause menu, the settings, the beings, the memorial, the
# stars, the forge, the death screen, the HUD in the town and the HUD in a fight; one line a screen and shape).
#
#   tools/ci/screens_test.sh                    the rules at every shape, without a window (about 3 minutes)
#   tools/ci/screens_test.sh mutants            break a screen on purpose, one at a time, and check that the line
#                                               meant to notice says FAILED; every file is put back afterwards
#   tools/ci/screens_test.sh pictures <dir>     the same run in a window, with one picture a screen and shape in
#                                               <dir>, for a person to look at (needs xvfb and Mesa's software
#                                               Vulkan, lavapipe; slow: every frame is drawn on the processor)
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1

run() {   # run <log file>: the scene, without a window (the scene gives the window each shape itself)
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=screens --at-time=900 --at-seed=77 > "$1" 2>&1
}

verdict() {   # verdict <log file> <exit status>: the lines, and 0 when the summary says ok and nothing went wrong
  local errs
  errs=$(grep -c 'SCRIPT ERROR' "$1")
  echo "exit=$2 script_errors=$errs log=$1"
  grep -o 'SCREEN TEST .*' "$1"
  [ "$errs" = 0 ] || return 1
  grep -q 'SCREEN TEST all: .* -> ok' "$1"
}

if [ "${1:-}" = "pictures" ]; then
  DIR="${2:-}"
  if [ -z "$DIR" ]; then
    echo "usage: tools/ci/screens_test.sh pictures <dir>"
    exit 2
  fi
  mkdir -p "$DIR"
  DIR="$(cd "$DIR" && pwd)"
  LOG="$OUT/logs/screens_pictures.log"
  ICD=/usr/share/vulkan/icd.d/lvp_icd.json
  [ -f "$ICD" ] && export VK_ICD_FILENAMES="$ICD"
  export LIBGL_ALWAYS_SOFTWARE=1
  # the X screen is larger than the widest window, so that the window can take every shape
  timeout 5400 xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path "$ASHROOT" --rendering-driver vulkan --audio-driver Dummy \
    --resolution 1280x720 --fixed-fps 12 -- --autotest --at-scene=screens --at-time=100000 --at-seed=77 --at-shots="$DIR" > "$LOG" 2>&1
  CODE=$?
  verdict "$LOG" "$CODE"
  RC=$?
  echo "$(find "$DIR" -name '*.png' | wc -l) pictures in $DIR"
  exit $RC
fi

if [ "${1:-}" != "mutants" ]; then
  LOG="$OUT/logs/screens.log"
  run "$LOG"
  verdict "$LOG" "$?"
  exit $?
fi

KEEP="$OUT/screens_mutant_backup.keep"      # not .gd: Godot must never take the copy for a second script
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
  log="$OUT/logs/screens_mutant_$TOTAL.log"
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
  line=$(grep -o "SCREEN TEST $t: .*" "$log" | tail -1)
  if echo "$line" | grep -q 'FAILED$'; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f | $(echo "$line" | cut -c1-170)"
  elif [ -z "$line" ]; then
    echo "[$t] NO RESULT ($(grep -c 'SCRIPT ERROR' "$log") script errors) | $f | $expr"
  else
    echo "[$t] MUTANT SURVIVED | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/screens_mutants.txt"
while IFS='|' read -r file test expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$expr" "$test"
done < "$MUTANTS_FILE"

VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && VERDICT=ok
echo "SCREEN TEST mutants: $KILLED of $TOTAL killed -> $VERDICT"
[ "$VERDICT" = ok ]
