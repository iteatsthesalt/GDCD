#!/bin/bash
# mutate_gear.sh <file relative to the project> <sed expression> <scene> <test name> [extra args]
# Break one armour rule on purpose, run the one test that should notice, put the file back.
# Prints MUTANT KILLED when the test failed (good) or MUTANT SURVIVED when it still said ok (the test is blind to it).
# "soak:rules" = run only soak, judge the rules line. For the scene "gearhub" every test runs; the name picks the line.
cd /home/claude/ashroot || exit 1
F="$1"; EXPR="$2"; SCENE="$3"; ONLY="${4%%:*}"; TEST="${4##*:}"; shift 4
mkdir -p /home/claude/tmp
cp "$F" /home/claude/tmp/mutate_gear_backup.gd
sed -i -e "$EXPR" "$F"
if cmp -s "$F" /home/claude/tmp/mutate_gear_backup.gd; then
  echo "[$TEST] MUTATION DID NOT APPLY: $EXPR"
  exit 1
fi
CHANGED=$(diff /home/claude/tmp/mutate_gear_backup.gd "$F" | grep -c '^>')
LOG=/home/claude/logs/mutant_gear_${TEST}.log
timeout 400 /home/claude/tools/godot_bin --headless --path . -- --autotest --at-scene="$SCENE" --at-time=120 --at-speed=5 --at-seed=77 --at-only="$ONLY" "$@" > "$LOG" 2>&1
cp /home/claude/tmp/mutate_gear_backup.gd "$F"
RESTORED=$(cmp -s "$F" /home/claude/tmp/mutate_gear_backup.gd && echo yes || echo NO)
LINE=$(grep "GEAR TEST $TEST:" "$LOG" | tail -1)
if echo "$LINE" | grep -q "FAILED"; then
  VERDICT="MUTANT KILLED"
elif [ -z "$LINE" ]; then
  VERDICT="NO RESULT (script error?) $(grep -c 'SCRIPT ERROR' "$LOG") script errors"
else
  VERDICT="MUTANT SURVIVED"
fi
echo "[$TEST] $VERDICT | $CHANGED line(s) changed in $F | restored: $RESTORED"
echo "$LINE" | sed 's/^.*GEAR TEST //' | cut -c1-260 | sed 's/^/      /'
