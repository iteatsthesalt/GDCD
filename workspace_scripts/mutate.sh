#!/bin/bash
# mutate.sh <file relative to the project> <sed-script-file> <seed> <game-seconds> [extra args]
# Break one thing on purpose, run the self-play, show what the tests say, put the file back.
# A test that still says "ok" with the thing broken is not testing it.
cd /home/claude/ashroot || exit 1
F="$1"; SED="$2"; SEED="$3"; SECS="$4"; shift 4
cp "$F" /home/claude/tmp/mutate_backup.gd
sed -i -f "$SED" "$F"
if cmp -s "$F" /home/claude/tmp/mutate_backup.gd; then
  echo "MUTATION DID NOT APPLY (sed changed nothing)"
  exit 1
fi
echo "--- mutation applied:"
diff /home/claude/tmp/mutate_backup.gd "$F" | grep '^[<>]' | cut -c1-170 | head -8
TAILN=0 bash /home/claude/scripts/at_seeds.sh "$SECS" 5 "$SEED" -- "$@" | head -3
cp /home/claude/tmp/mutate_backup.gd "$F"
echo "--- file restored: $(cmp -s "$F" /home/claude/tmp/mutate_backup.gd && echo yes || echo NO)"
grep -h "camera test\|CAMERA CHECK\|smooth test\|lunge test\|swap test\|SCRIPT ERROR" /home/claude/logs/at_$SEED.log | sed 's/^\[AT\] *//' | cut -c1-420 | head -8
grep -h "done:" /home/claude/logs/at_$SEED.log | sed 's/^\[AT\] *//' | cut -c1-200
