#!/bin/bash
# The battery's own check: no test in tools/ci/ is left out of tools/ci/battery.sh, and nothing there names this
# machine's folders. No Godot.
#
#   tools/ci/selfcheck.sh    four tests, one line each, then "SELF TEST all: 4 run, <k> failed -> ok|FAILED"
#     paths    no file under tools/ci/ holds the cloud workspace's home folder (a runner names no path of a machine)
#     listed   every *.sh and *.py under tools/ci/ is run by battery.sh (a line "part ... tools/ci/<file> ...")
#              or named in its header as not part of it, with the reason ("#   not run: <file> -- <reason>")
#     modes    every runner that has a mode mutants is run in it by battery.sh full (a line
#              "part ... tools/ci/<runner> mutants" inside full_parts)
#     limits   every line of tools/ci/balance_limits.txt (but blank lines and lines that begin with #) is
#              <metric>|<op>|<value>|<source>: a metric that python3 tools/playlog_report.py --metrics lists, >= or
#              <=, a number and a source. BALANCE_LIMITS names another limits file to check instead
#
# Exits 0 when everything says ok. Needs bash, grep, awk, find and python3; reads files only.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
cd "$ASHROOT" || exit 1
BATTERY="tools/ci/battery.sh"
LIMITS="${BALANCE_LIMITS:-tools/ci/balance_limits.txt}"

RUN=0
FAILED=0
say() {   # say <test> <what was seen> <0 when ok>
  local v=ok
  [ "$3" = 0 ] || { v=FAILED; FAILED=$((FAILED + 1)); }
  RUN=$((RUN + 1))
  echo "SELF TEST $1: $2 -> $v"
}

# paths: written in two halves, so that this file does not hold the path it looks for
HOME_PATH="/home/""claude"
HOLD=$(grep -rlF "$HOME_PATH" tools/ci/ | sort | tr '\n' ' ')
if [ -z "$HOLD" ]; then
  say paths "no file under tools/ci/ holds $HOME_PATH" 0
else
  say paths "files under tools/ci/ that hold $HOME_PATH: ${HOLD% }" 1
fi

# listed
if [ ! -f "$BATTERY" ]; then
  say listed "there is no $BATTERY" 1
else
  MISSING=""
  for f in $(find tools/ci -name '*.sh' -o -name '*.py' | sort); do
    rel="${f#tools/ci/}"
    if grep -qE "^[[:space:]]*part \"[^\"]+\" tools/ci/$rel( |\$)" "$BATTERY"; then
      continue
    fi
    grep -qE "^#[[:space:]]+not run: $rel -- [^[:space:]]" "$BATTERY" || MISSING="$MISSING $rel"
  done
  if [ -z "$MISSING" ]; then
    say listed "every *.sh and *.py under tools/ci/ is run by battery.sh or named in its header with the reason" 0
  else
    say listed "neither run by battery.sh nor named in its header:$MISSING" 1
  fi
fi

# modes: a runner has a mode mutants when it tests its first argument against "mutants"
if [ ! -f "$BATTERY" ]; then
  say modes "there is no $BATTERY" 1
else
  FULL=$(awk '/^full_parts\(\) *\{/ {f = 1; next} f && /^\}/ {f = 0} f' "$BATTERY")
  MISSING=""
  N=0
  for f in $(grep -lE '"\$\{1:-\}" !?= "mutants"' tools/ci/*.sh | sort); do
    N=$((N + 1))
    echo "$FULL" | grep -qE "^[[:space:]]*part \"[^\"]+\" $f mutants\$" || MISSING="$MISSING ${f#tools/ci/}"
  done
  if [ "$N" = 0 ]; then
    say modes "no runner with a mode mutants found under tools/ci/" 1
  elif [ -z "$MISSING" ]; then
    say modes "all $N runners with a mode mutants are run in it by battery.sh full" 0
  else
    say modes "of $N runners with a mode mutants, not run in it by battery.sh full:$MISSING" 1
  fi
fi

# limits: every limit of the balance gate names a metric the gate knows, an op, a number and a source
if [ ! -f "$LIMITS" ]; then
  say limits "there is no $LIMITS" 1
else
  KNOWN=$(python3 tools/playlog_report.py --metrics 2>/dev/null)
  BAD=""
  N=0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    N=$((N + 1))
    IFS='|' read -r -a fields <<< "$line"
    metric="${fields[0]:-}" op="${fields[1]:-}" value="${fields[2]:-}" source="${fields[3]:-}"
    why=""
    # exactly four fields, as the gate reads them (a fifth would end up in the source here and be refused there)
    [ "${#fields[@]}" = 4 ] && [ "${line: -1}" != "|" ] || why="not four fields"
    echo "$KNOWN" | grep -qxF -- "$metric" || why="no such metric"
    case "$op" in '>='|'<=') ;; *) why="${why:+$why, }op '$op' is not >= or <=" ;; esac
    [[ "$value" =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || why="${why:+$why, }'$value' is not a number"
    [ -n "${source// /}" ] || why="${why:+$why, }no source"
    [ -z "$why" ] || BAD="$BAD [$line: $why]"
  done < "$LIMITS"
  if [ -z "$KNOWN" ]; then
    say limits "python3 tools/playlog_report.py --metrics lists no metric" 1
  elif [ "$N" = 0 ]; then
    say limits "$LIMITS holds no limit" 1
  elif [ -z "$BAD" ]; then
    say limits "all $N limits in $LIMITS name a metric of the gate, an op, a number and a source" 0
  else
    say limits "limits in $LIMITS that are not right:$BAD" 1
  fi
fi

V=ok
[ "$FAILED" = 0 ] || V=FAILED
echo "SELF TEST all: $RUN run, $FAILED failed -> $V"
[ "$V" = ok ]
