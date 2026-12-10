#!/bin/bash
# The load probe under a software renderer, so it needs no graphics card: what each place asks of a card.
#
#   tools/ci/perf_shots.sh [quality 0|1|2] [frames per view] [folder for stills] [places, e.g. town,mines] [seed]
#   tools/ci/perf_shots.sh logname [quality] [folder for stills] [places] [seed]
#   tools/ci/perf_shots.sh compare <log a> <log b> <fields, of: view shadow draws vmem tex>
#   tools/ci/perf_shots.sh heaviest <log>...
#   tools/ci/perf_shots.sh seeds [seeds, default 11,12,13] [places, default all seven]
#   tools/ci/perf_shots.sh repeat [places, default all seven] [place alone, default mines]
#
# Prints the PERF lines of src/core/PerfProbe.gd and exits 0 when every place it visited came up as asked and is
# inside the budget, no model was drawn as a placeholder or could not be read ("PERF TEST models") and the run had
# no script error.
# The quality must be 0, 1 or 2 (default 2, High); any other word starts no run and prints
# "PERF TEST all: quality '<word>' is not 0, 1 or 2 -> FAILED" (Godot would read a word as 0, Low). The seed is the
# probe's (--at-seed, default 11) and must be a whole number; the log of a run at another seed has "_seed<N>" in its
# name. logname prints the path of the log such a run writes, and starts nothing.
# Every run has a time limit of 10 minutes a place (70 for all seven); a run that reaches it is stopped and prints
# "PERF TEST all: the run was stopped after <n> minutes -> FAILED".
# It measures as the heaviest being (PerfProbe.BEING); the "PERF setup" line names it.
# Without a list of places it visits all seven and ends with "PERF TEST all", the line that counts as the gate.
# All seven take about 25 minutes in software without stills, and stills add about 10 to 15 (23 and 37 minutes on
# 7 December); one place takes about 5. Give "" to skip an argument.
# Triangle counts and video memory are what a real card is asked for at the same settings, picture size and number
# of processor threads: the engine sizes its occlusion buffer by the threads, so the triangles read are those of
# the machine that runs the probe (shown by setting the buffer by hand, not on another machine). The frame rate is
# not a card's (PerfProbe says so and does not judge it here). A place reads the same triangles, draws and video
# memory with and without stills (fps= and worst_ms= are wall-clock time and differ): each place starts from its
# own seed, after the place before is freed. A run with stills keeps its own log (perf_q<quality>..._shots.log),
# so the two can be compared.
#
# compare: for every place whose "PERF <place> q=" line is in both logs, the fields named must be equal. It prints
# each difference and one line "PERF TEST compare: ... -> ok|FAILED", which also names the places found in one log
# only (they are not judged). Two logs with no place in common fail, and so does a log that holds a place twice.
# repeat: three probe runs one after another, at quality 2 and 6 frames a view: the places without stills, the
# same with stills (into a scratch folder, removed afterwards), and one chosen place alone. The three logs it writes
# are removed first, and without a scratch folder it fails before any run. Then compare: with against without
# stills on all five fields; the place alone against the places on view shadow draws. Video memory is left out
# there: the game's caches outlive a place, so a run of several places reads the long session's memory, not the
# place's alone. All seven and the Mines take about 65 minutes by the sum of the parts measured on 7 December; the
# mode with its defaults has not been run as one command (it was run on the Fall and the Mines). It runs its Godots
# one after another: start it under the one-Godot lock as a whole, it takes no lock itself. Its last line is the
# one "PERF TEST repeat" line, and it exits 0 only on ok.
# heaviest: starts no Godot. For every place found in the logs given ("PERF TEST <place>: ..." lines), the largest
# triangle count and the largest video memory over them, with the log each came from and the room left under the
# cap in percent (the caps are read from the lines). Ends with "PERF TEST heaviest: <n> places in <k> logs, <m> over
# budget -> ok|FAILED"; a log with no place in it fails too.
# seeds: one run without stills at quality 2 for each seed, one after another (their logs are removed first), then
# heaviest over their logs. Its last line is "PERF TEST seeds: <seed> ok|FAILED, ...; heaviest ok|FAILED ->
# ok|FAILED", and it exits 0 only on ok. With its defaults (three seeds, all seven places) it took about 54 minutes
# on 9 December (a62ff0a: "PERF TEST seeds: 11 ok, 12 ok, 13 ok; heaviest ok -> ok"); like repeat it takes no lock
# itself.
#
# Needs xvfb-run and Mesa's software Vulkan driver (lavapipe). GODOT names the Godot 4.7.2 binary (default: godot).
# One Godot at a time: this run needs about 3 GB of memory.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
FIELDS_KNOWN="view shadow draws vmem tex"

# The log of a probe run: quality, places, stills (non-empty when the run saves them), seed (default 11, which the
# name leaves out, so that the logs of runs at the default keep the names they had).
log_of() {
  local only="$2" seed="${4:-11}"
  [ "$seed" = 11 ] && seed=""
  echo "$OUT/logs/perf_q$1${only:+_${only//,/_}}${seed:+_seed$seed}${3:+_shots}.log"
}

# quality_ok <word>: 0, 1 or 2, else the gate's line FAILED. Godot reads any other word as 0 (Low) and the probe would
# print the same gate line as at the quality asked for.
quality_ok() {
  case "$1" in
    0|1|2) return 0 ;;
  esac
  echo "PERF TEST all: quality '$1' is not 0, 1 or 2 -> FAILED"
  return 1
}

# seed_ok <word>: a whole number, else the gate's line FAILED (Godot would run at a seed nobody asked for).
seed_ok() {
  case "$1" in
    ''|*[!0-9]*) echo "PERF TEST all: seed '$1' is not a whole number -> FAILED"
                 return 1 ;;
  esac
  return 0
}

# heaviest <log>...: the largest triangle count and video memory of each place over the logs, against the caps the
# probe printed with them.
heaviest() {
  if [ $# = 0 ]; then
    echo "PERF TEST heaviest: no log given -> FAILED"
    return 1
  fi
  local f
  for f in "$@"; do
    if [ ! -f "$f" ]; then
      echo "PERF TEST heaviest: the log $f is not there -> FAILED"
      return 1
    fi
  done
  awk '
    BEGIN { for (i = 1; i < ARGC; i++) { logs[++nl] = ARGV[i]; found[ARGV[i]] = 0 } }
    match($0, /PERF TEST [^ :]+: [0-9]+ triangles \(cap [0-9]+\), [0-9.]+ MB \(cap [0-9]+\)/) {
      split(substr($0, RSTART, RLENGTH), w, " ")
      # w: PERF TEST <place>: <tris> triangles (cap <c>), <mb> MB (cap <c>)
      place = substr(w[3], 1, length(w[3]) - 1)
      tris = w[4] + 0; tcap = w[7] + 0; mb = w[8] + 0; mcap = w[11] + 0
      found[FILENAME]++
      if (!(place in tmax)) { order[++np] = place; tmax[place] = -1; mmax[place] = -1 }
      if (tris > tmax[place]) { tmax[place] = tris; tcapof[place] = tcap; tlog[place] = FILENAME }
      if (mb > mmax[place]) { mmax[place] = mb; mcapof[place] = mcap; mlog[place] = FILENAME }
      if (tris > tcap || mb > mcap) over[place] = 1
    }
    function room(v, cap) {
      return (v <= cap) ? sprintf("%.1f%% left", (cap - v) * 100 / cap) : sprintf("over by %.1f%%", (v - cap) * 100 / cap)
    }
    END {
      nover = 0
      for (k = 1; k <= np; k++) {
        p = order[k]
        if (p in over) nover++
        printf "  %s: %d triangles (cap %d, %s) in %s; %s MB (cap %d, %s) in %s\n", p, tmax[p], tcapof[p], room(tmax[p], tcapof[p]), tlog[p], mmax[p], mcapof[p], room(mmax[p], mcapof[p]), mlog[p]
      }
      # a log with no place in it is a run cut short, or not a log of the probe: what it would have read is not known
      empty = ""
      for (i = 1; i <= nl; i++) if (found[logs[i]] == 0) empty = empty (empty == "" ? "" : ", ") logs[i]
      ok = (np > 0 && nover == 0 && empty == "")
      printf "PERF TEST heaviest: %d places in %d logs, %d over budget%s -> %s\n", np, nl, nover, (empty == "" ? "" : "; no place in " empty), (ok ? "ok" : "FAILED")
      exit (ok ? 0 : 1)
    }' "$@"
}

# compare <log a> <log b> <fields...>: the fields of every place in both logs, equal or not.
compare() {
  local a="${1:-}" b="${2:-}"
  shift 2 2>/dev/null
  local fields
  fields="$(echo "$*" | tr ',' ' ' | xargs)"
  local f
  for f in "$a" "$b"; do
    if [ -z "$f" ]; then
      echo "PERF TEST compare: needs two logs and the fields -> FAILED"
      return 1
    fi
    if [ ! -f "$f" ]; then
      echo "PERF TEST compare: $a with $b: the log $f is not there -> FAILED"
      return 1
    fi
  done
  if [ -z "$fields" ]; then
    echo "PERF TEST compare: $a with $b: no fields named (of: $FIELDS_KNOWN) -> FAILED"
    return 1
  fi
  for f in $fields; do
    case " $FIELDS_KNOWN " in
      *" $f "*) ;;
      *) echo "PERF TEST compare: $a with $b: '$f' is not a field (of: $FIELDS_KNOWN) -> FAILED"
         return 1 ;;
    esac
  done
  { grep -o 'PERF [^ ]* q=.*' "$a" | sed 's/^/A /'
    grep -o 'PERF [^ ]* q=.*' "$b" | sed 's/^/B /'; } | awk -v fields="$fields" -v la="$a" -v lb="$b" '
    {
      side = $1; place = $3
      if (!((side, place) in count)) {
        if (side == "A") orderA[++na] = place; else orderB[++nb] = place
      }
      count[side, place]++
      if (side == "A") inA[place] = 1; else inB[place] = 1
      for (i = 4; i <= NF; i++) {
        eq = index($i, "=")
        if (eq > 0) val[side, place, substr($i, 1, eq - 1)] = substr($i, eq + 1)
      }
    }
    END {
      # a log that holds a place twice is not one run of each place: which reading would count is not known
      twice = ""
      for (k = 1; k <= na; k++) if (count["A", orderA[k]] > 1) twice = twice (twice == "" ? "" : ", ") orderA[k] " in " la
      for (k = 1; k <= nb; k++) if (count["B", orderB[k]] > 1) twice = twice (twice == "" ? "" : ", ") orderB[k] " in " lb
      if (twice != "") {
        printf "PERF TEST compare: %s against %s: a place more than once (%s) -> FAILED\n", la, lb, twice
        exit 1
      }
      # the places of one log only are named, so that a log cut short shows; they are not judged
      only = ""
      for (k = 1; k <= na; k++) if (!(orderA[k] in inB)) onlyA = onlyA (onlyA == "" ? "" : ", ") orderA[k]
      for (k = 1; k <= nb; k++) if (!(orderB[k] in inA)) onlyB = onlyB (onlyB == "" ? "" : ", ") orderB[k]
      if (onlyA != "") only = only "; only in " la ": " onlyA
      if (onlyB != "") only = only "; only in " lb ": " onlyB
      nf = split(fields, fs, " ")
      common = ""; shared = 0; diffs = 0
      for (k = 1; k <= na; k++) {
        p = orderA[k]
        if (!(p in inB)) continue
        shared++
        common = common (common == "" ? "" : ", ") p
        for (j = 1; j <= nf; j++) {
          x = ((("A", p, fs[j]) in val) ? val["A", p, fs[j]] : "none")
          y = ((("B", p, fs[j]) in val) ? val["B", p, fs[j]] : "none")
          if (x != y || x == "none") {
            diffs++
            printf "  %s %s: %s in %s, %s in %s\n", p, fs[j], x, la, y, lb
          }
        }
      }
      if (shared == 0) {
        printf "PERF TEST compare: %s against %s on %s: no place in both logs%s -> FAILED\n", la, lb, fields, only
        exit 1
      }
      printf "PERF TEST compare: %s against %s on %s, places in both: %s%s; differences: %d -> %s\n", la, lb, fields, common, only, diffs, (diffs == 0 ? "ok" : "FAILED")
      exit (diffs == 0 ? 0 : 1)
    }'
}

if [ "${1:-}" = "compare" ]; then
  shift
  compare "$@"
  exit $?
fi

if [ "${1:-}" = "heaviest" ]; then
  shift
  heaviest "$@"
  exit $?
fi

if [ "${1:-}" = "logname" ]; then
  quality_ok "${2:-2}" || exit 1
  seed_ok "${5:-11}" || exit 1
  log_of "${2:-2}" "${4:-}" "${3:-}" "${5:-11}"
  exit 0
fi

if [ "${1:-}" = "seeds" ]; then
  SEEDS="${2:-11,12,13}"
  PLACES_ARG="${3:-}"
  # every seed is checked before the first run: a run of 25 minutes must not end on a typing error in the third
  for s in ${SEEDS//,/ }; do
    seed_ok "$s" > /dev/null || { echo "PERF TEST seeds: seed '$s' of '$SEEDS' is not a whole number; no run started -> FAILED"; exit 1; }
  done
  if [ -z "${SEEDS//,/}" ]; then
    echo "PERF TEST seeds: no seed given -> FAILED"
    exit 1
  fi
  # the logs this mode reads are removed first: a log left from an earlier run must never be judged
  for s in ${SEEDS//,/ }; do
    rm -f "$(log_of 2 "$PLACES_ARG" "" "$s")"
  done
  word() { [ "$1" = 0 ] && echo ok || echo FAILED; }
  VERDICT=ok
  SUMMARY=""
  SEED_LOGS=()
  for s in ${SEEDS//,/ }; do
    bash "$HERE/perf_shots.sh" 2 6 "" "$PLACES_ARG" "$s"
    R=$?
    [ "$R" = 0 ] || VERDICT=FAILED
    SUMMARY="$SUMMARY${SUMMARY:+, }$s $(word $R)"
    SEED_LOGS+=("$(log_of 2 "$PLACES_ARG" "" "$s")")
  done
  heaviest "${SEED_LOGS[@]}"
  H=$?
  [ "$H" = 0 ] || VERDICT=FAILED
  echo "PERF TEST seeds: $SUMMARY; heaviest $(word $H) -> $VERDICT"
  [ "$VERDICT" = ok ]
  exit $?
fi

if [ "${1:-}" = "repeat" ]; then
  PLACES_ARG="${2:-}"
  ALONE="${3:-mines}"
  if [ "$PLACES_ARG" = "$ALONE" ]; then
    echo "PERF TEST repeat: the place alone ($ALONE) is the whole list of places: nothing to compare it with -> FAILED"
    exit 1
  fi
  # without its scratch folder the run with stills would be one without, and write over the first run's log
  if ! STILLS="$(mktemp -d "${TMPDIR:-/tmp}/perf_repeat_stills.XXXXXX")" || [ ! -d "$STILLS" ]; then
    echo "PERF TEST repeat: no scratch folder for the stills could be made under ${TMPDIR:-/tmp}; no run started -> FAILED"
    exit 1
  fi
  trap 'rm -rf "$STILLS"' EXIT
  # the logs this mode writes are removed first: a log left from an earlier run must never be compared
  rm -f "$(log_of 2 "$PLACES_ARG" "")" "$(log_of 2 "$PLACES_ARG" stills)" "$(log_of 2 "$ALONE" "")"
  bash "$HERE/perf_shots.sh" 2 6 "" "$PLACES_ARG"
  R1=$?
  bash "$HERE/perf_shots.sh" 2 6 "$STILLS" "$PLACES_ARG"
  R2=$?
  rm -rf "$STILLS"
  bash "$HERE/perf_shots.sh" 2 6 "" "$ALONE"
  R3=$?
  PLAIN="$(log_of 2 "$PLACES_ARG" "")"
  compare "$PLAIN" "$(log_of 2 "$PLACES_ARG" stills)" $FIELDS_KNOWN
  C1=$?
  echo "(video memory is not compared for the place alone: the game's caches outlive a place, so a run of several places reads the long session's memory)"
  compare "$(log_of 2 "$ALONE" "")" "$PLAIN" view shadow draws
  C2=$?
  word() { [ "$1" = 0 ] && echo ok || echo FAILED; }
  VERDICT=ok
  for c in $R1 $R2 $R3 $C1 $C2; do
    [ "$c" = 0 ] || VERDICT=FAILED
  done
  echo "PERF TEST repeat: ${PLACES_ARG:-all seven} and $ALONE alone; runs: without stills $(word $R1), with stills $(word $R2), $ALONE alone $(word $R3); with against without stills $(word $C1), $ALONE alone against the places $(word $C2) -> $VERDICT"
  [ "$VERDICT" = ok ]
  exit $?
fi

Q="${1:-2}"
SEED="${5:-11}"
# before anything else: a quality or a seed the probe cannot take starts no run and writes no log
quality_ok "$Q" || exit 1
seed_ok "$SEED" || exit 1
GODOT="${GODOT:-godot}"
FRAMES="${2:-6}"
SHOTS="${3:-}"
ONLY="${4:-}"
LOG="$(log_of "$Q" "$ONLY" "$SHOTS" "$SEED")"
# 10 minutes a place: one takes about 5 with stills, all seven about 37 (7 December); the scene itself never ends
COUNT=7
[ -n "$ONLY" ] && COUNT=$(echo "$ONLY" | tr ',' '\n' | grep -c .)
LIMIT_MIN=$((10 * COUNT))
mkdir -p "$OUT/logs"
ICD=/usr/share/vulkan/icd.d/lvp_icd.json
[ -f "$ICD" ] && export VK_ICD_FILENAMES="$ICD"
export LIBGL_ALWAYS_SOFTWARE=1
ARGS=(--autotest --at-scene=perf --at-quality="$Q" --at-perf-frames="$FRAMES" --at-seed="$SEED")
if [ -n "$SHOTS" ]; then
  mkdir -p "$SHOTS"
  ARGS+=(--at-shots="$SHOTS")
fi
[ -n "$ONLY" ] && ARGS+=(--at-only="$ONLY")
# timeout signals its whole process group, xvfb-run's Xvfb and Godot with it; a kill follows a minute later if the
# signal is not heeded
START=$SECONDS
timeout -k 1m "${LIMIT_MIN}m" xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path "$ASHROOT" --rendering-driver vulkan \
  --audio-driver Dummy --resolution 1280x720 --fixed-fps 12 -- "${ARGS[@]}" > "$LOG" 2>&1
CODE=$?
ERRORS=$(grep -c 'SCRIPT ERROR' "$LOG")
echo "exit=$CODE script_errors=$ERRORS log=$LOG"
grep -o 'PERF .*' "$LOG"
# 124: stopped by the signal, 137: by the kill after it; the time spent tells the kill from a Godot killed otherwise
if { [ "$CODE" = 124 ] || [ "$CODE" = 137 ]; } && [ $((SECONDS - START)) -ge $((LIMIT_MIN * 60)) ]; then
  echo "PERF TEST all: the run was stopped after $LIMIT_MIN minutes -> FAILED"
  exit 1
fi
# a script error stops only the function it happened in: the rest may still say ok, the run does not
[ "$ERRORS" = 0 ] || exit 1
grep -q -E 'PERF TEST (all|part): .* -> ok' "$LOG"
