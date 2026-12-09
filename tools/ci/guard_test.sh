#!/bin/bash
# The guard of the mutant runners (tools/ci/mutant_guard.sh), on files of its own in a scratch folder: no Godot.
# A run killed outright (kill -9: no trap runs) while a mutant is in place leaves that file broken; the next start
# of the same runner must put it back from the copy, and must not take a new copy over the only good one first.
#
#   tools/ci/guard_test.sh    seven tests, one line each, then "GUARD TEST all: <n> run, <k> failed -> ok|FAILED"
#
# Exits 0 when everything says ok. Needs nothing but bash, sed and cmp; the scratch folder is removed at the end.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASHROOT="${ASHROOT:-$(cd "$HERE/../.." && pwd)}"
OUT="${CI_OUT:-$ASHROOT/.ci}"
GUARD="$HERE/mutant_guard.sh"
S="$OUT/guard_test"
rm -rf "$S"
mkdir -p "$S"
trap 'rm -rf "$S"' EXIT

RUN=0
FAILED=0
say() {   # say <test> <what was seen> <0 when ok>
  local v=ok
  [ "$3" = 0 ] || { v=FAILED; FAILED=$((FAILED + 1)); }
  RUN=$((RUN + 1))
  echo "GUARD TEST $1: $2 -> $v"
}

fresh() {   # fresh <name>: a folder with one file, whose good copy is <file>.good
  mkdir -p "$S/$1"
  printf 'first line\nthe rule = 1\nlast line\n' > "$S/$1/rule.gd"
  cp "$S/$1/rule.gd" "$S/$1/rule.gd.good"
}

broken_and_killed() {   # broken_and_killed <keep> <file>: a shell breaks the file, then is killed with kill -9
  local ready="$1.ready"
  bash -c '. "$1" || exit 1; KEEP="$2"; guard_break "$3" "s/= 1/= 2/" && touch "$4"; sleep 60' _ "$GUARD" "$1" "$2" "$ready" &
  local pid=$! i=0
  while [ ! -f "$ready" ] && [ "$i" -lt 50 ] && kill -0 "$pid" 2>/dev/null; do
    sleep 0.1
    i=$((i + 1))
  done
  kill -9 "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  rm -f "$ready"
}

in_guard() {   # in_guard <keep> <command...>: a new shell with the guard sourced runs the command
  local keep="$1"
  shift
  ( . "$GUARD" || exit 1; KEEP="$keep"; "$@" ) 2>&1
}

# killed_then_recovered: broken by a shell killed outright, then put back by the next start
fresh k
D="$S/k"
broken_and_killed "$D/k.keep" "$D/rule.gd"
BROKE=$(cmp -s "$D/rule.gd" "$D/rule.gd.good" && echo no || echo yes)
OUTPUT=$(in_guard "$D/k.keep" guard_recover)
RC=$?
BAD=0
[ "$BROKE" = yes ] || BAD=1
[ "$RC" = 0 ] || BAD=1
cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
[ ! -e "$D/k.keep.of" ] || BAD=1
[ "$OUTPUT" = "put back a file that an earlier run left broken: $D/rule.gd" ] || BAD=1
say killed_then_recovered "broken after the kill: $BROKE; recover returned $RC, the file as it was: $(cmp -s "$D/rule.gd" "$D/rule.gd.good" && echo yes || echo no), mark left: $([ -e "$D/k.keep.of" ] && echo yes || echo no), said '$OUTPUT'" "$BAD"

# nothing_to_do: no mark, so nothing is touched and nothing is said
fresh n
D="$S/n"
OUTPUT=$(in_guard "$D/n.keep" guard_recover)
RC=$?
BAD=0
[ "$RC" = 0 ] && [ -z "$OUTPUT" ] && cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
say nothing_to_do "recover returned $RC and said '$OUTPUT'" "$BAD"

# mark_without_keep: the mark names a file but the copy is gone: the runner must stop, the file named
fresh m
D="$S/m"
echo "$D/rule.gd" > "$D/m.keep.of"
OUTPUT=$(in_guard "$D/m.keep" guard_recover)
RC=$?
BAD=0
[ "$RC" = 1 ] || BAD=1
echo "$OUTPUT" | grep -q -- "$D/rule.gd.*-> FAILED$" || BAD=1
say mark_without_keep "recover returned $RC and said '$OUTPUT'" "$BAD"

# empty_keep: the mark beside a copy that is empty (a machine that went down before the copy reached the disk):
# nothing is put back over the file, the runner must stop, the file named
fresh e
D="$S/e"
echo "$D/rule.gd" > "$D/e.keep.of"
: > "$D/e.keep"
OUTPUT=$(in_guard "$D/e.keep" guard_recover)
RC=$?
BAD=0
[ "$RC" = 1 ] || BAD=1
cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
echo "$OUTPUT" | grep -q -- "$D/rule.gd.*empty.*-> FAILED$" || BAD=1
say empty_keep "recover returned $RC, the file as it was: $(cmp -s "$D/rule.gd" "$D/rule.gd.good" && echo yes || echo no), said '$OUTPUT'" "$BAD"

# did_not_apply:an expression that changes nothing breaks nothing and leaves no mark
fresh d
D="$S/d"
OUTPUT=$(in_guard "$D/d.keep" guard_break "$D/rule.gd" 's/no such text/x/')
RC=$?
BAD=0
[ "$RC" = 1 ] && [ -z "$OUTPUT" ] && [ ! -e "$D/d.keep.of" ] && cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
say did_not_apply "break returned $RC and said '$OUTPUT', mark left: $([ -e "$D/d.keep.of" ] && echo yes || echo no)" "$BAD"

# put_back_twice: the second put back (the trap at exit after the mutant's own) does nothing and says nothing
fresh p
D="$S/p"
twice() {
  guard_break "$D/rule.gd" 's/= 1/= 2/' || return 9
  cmp -s "$D/rule.gd" "$D/rule.gd.good" && return 8
  guard_put_back || return 7
  guard_put_back || return 6
}
OUTPUT=$(in_guard "$D/p.keep" twice)
RC=$?
BAD=0
[ "$RC" = 0 ] && [ -z "$OUTPUT" ] && [ ! -e "$D/p.keep.of" ] && cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
say put_back_twice "break and two put backs returned $RC and said '$OUTPUT', the file as it was: $(cmp -s "$D/rule.gd" "$D/rule.gd.good" && echo yes || echo no)" "$BAD"

# kept_not_overwritten: after a kill, the next break (of another file) puts the first one back before it copies
fresh o
D="$S/o"
printf 'other = 1\n' > "$D/other.gd"
cp "$D/other.gd" "$D/other.gd.good"
broken_and_killed "$D/o.keep" "$D/rule.gd"
next_break() {
  guard_break "$D/other.gd" 's/= 1/= 2/' || return 9
  cmp -s "$D/other.gd" "$D/other.gd.good" && return 8
  guard_put_back
}
OUTPUT=$(in_guard "$D/o.keep" next_break)
RC=$?
BAD=0
[ "$RC" = 0 ] || BAD=1
cmp -s "$D/rule.gd" "$D/rule.gd.good" || BAD=1
cmp -s "$D/other.gd" "$D/other.gd.good" || BAD=1
[ ! -e "$D/o.keep.of" ] || BAD=1
say kept_not_overwritten "the next break returned $RC, the first file as it was: $(cmp -s "$D/rule.gd" "$D/rule.gd.good" && echo yes || echo no), the second: $(cmp -s "$D/other.gd" "$D/other.gd.good" && echo yes || echo no)" "$BAD"

[ "$FAILED" = 0 ] && V=ok || V=FAILED
echo "GUARD TEST all: $RUN run, $FAILED failed -> $V"
[ "$V" = ok ]
