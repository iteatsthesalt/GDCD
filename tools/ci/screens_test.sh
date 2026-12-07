#!/bin/bash
# Windows of other shapes: every screen in a 4:3 (960 x 720), a 16:9 (1280 x 720) and a 21:9 (1680 x 720) window.
# What can be read or pressed lies wholly inside the window, and no two things to press overlap (see
# src/core/ScreenRules.gd, the scene "screens": the pause menu, the settings, the beings, the memorial, the
# stars, the forge, the death screen, the HUD in the town and the HUD in a fight; one line a screen and shape).
#
#   tools/ci/screens_test.sh                    the rules at every shape, without a window (about 5 seconds)
#   tools/ci/screens_test.sh mutants            break a screen on purpose, one at a time, and check that every line
#                                               meant to notice says FAILED; ok only when each mutant is killed and
#                                               each of the 27 lines is named by one; every file is put back
#                                               (under 2 minutes)
#   tools/ci/screens_test.sh pictures <dir>     the same run in a window, with one picture a screen and shape in
#                                               <dir>, for a person to look at (needs xvfb and Mesa's software
#                                               Vulkan, lavapipe; about 15 minutes: every frame is drawn on the
#                                               processor); it fails if this run made fewer than 27 pictures
#
# Exits 0 when everything says ok. GODOT names the Godot 4.7.2 binary (default: godot). One Godot at a time.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
GODOT="${GODOT:-godot}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
mkdir -p "$OUT/logs"
cd "$ASHROOT" || exit 1
TESTS=27          # nine screens, three shapes: the lines a whole run gives, and the pictures it makes

run() {   # run <log file>: the scene, without a window (the scene gives the window each shape itself)
  timeout 900 "$GODOT" --headless --path "$ASHROOT" -- --autotest --at-scene=screens --at-time=900 --at-seed=77 > "$1" 2>&1
}

verdict() {   # verdict <log file> <exit status>: the lines, and 0 when the summary says ok and nothing went wrong
  local errs
  errs=$(grep -c 'SCRIPT ERROR' "$1")
  echo "exit=$2 script_errors=$errs log=$1"
  grep -o 'SCREEN TEST .*' "$1"
  [ "$errs" = 0 ] || return 1
  # every screen at every shape: fewer lines than that is a run that left some out
  grep -q "SCREEN TEST all: $TESTS run, 0 failed -> ok" "$1"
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
  # pictures an earlier run left in <dir> are not counted: only those written after this mark
  MARK="$OUT/screens_pictures.mark"
  touch "$MARK"
  sleep 1
  # the X screen is larger than the widest window, so that the window can take every shape
  timeout 5400 xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --path "$ASHROOT" --rendering-driver vulkan --audio-driver Dummy \
    --resolution 1280x720 --fixed-fps 12 -- --autotest --at-scene=screens --at-time=100000 --at-seed=77 --at-shots="$DIR" > "$LOG" 2>&1
  CODE=$?
  verdict "$LOG" "$CODE"
  RC=$?
  MADE=$(find "$DIR" -name '*.png' -newer "$MARK" | wc -l)
  [ "$MADE" -ge "$TESTS" ] && P=ok || P=FAILED
  echo "SCREEN TEST pictures: $MADE pictures made by this run in $DIR ($TESTS wanted) -> $P"
  [ "$P" = ok ] || RC=1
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

NAMED=""
mutant() {   # mutant <file> <sed expression> <tests that must all fail, separated by commas>
  local f="$1" expr="$2" t="$3" log line one bad=""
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
  # killed only when every test the line names says FAILED
  for one in ${t//,/ }; do
    NAMED="$NAMED $one"
    line=$(grep -o "SCREEN TEST $one: .*" "$log" | tail -1)
    if [ -z "$line" ]; then
      bad="$bad $one(no result, $(grep -c 'SCRIPT ERROR' "$log") script errors)"
    elif ! echo "$line" | grep -q 'FAILED$'; then
      bad="$bad $one(ok)"
    else
      echo "    $(echo "$line" | cut -c1-170)"
    fi
  done
  if [ -z "$bad" ]; then
    KILLED=$((KILLED + 1))
    echo "[$t] MUTANT KILLED | $f"
  else
    echo "[$t] MUTANT SURVIVED:$bad | $f | $expr"
  fi
}

MUTANTS_FILE="$HERE/screens_mutants.txt"
while IFS='|' read -r file test expr; do
  [ -z "$file" ] && continue
  case "$file" in \#*) continue ;; esac
  mutant "$file" "$expr" "$test"
done < "$MUTANTS_FILE"

# every test of a whole run must be named by at least one line (and so be seen FAILED by its mutant)
COVERED=$(echo "$NAMED" | tr ' ' '\n' | sed '/^$/d' | sort -u | wc -l)
VERDICT=FAILED
[ "$KILLED" = "$TOTAL" ] && [ "$TOTAL" -gt 0 ] && [ "$COVERED" -ge "$TESTS" ] && VERDICT=ok
echo "SCREEN TEST mutants: $KILLED of $TOTAL killed, $COVERED of the $TESTS tests seen FAILED -> $VERDICT"
[ "$VERDICT" = ok ]
