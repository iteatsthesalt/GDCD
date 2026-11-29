#!/bin/bash
# One headless self-play run, then its errors, failures and summary line.
# usage: selfplay.sh <seconds> <seed> [extra autotest args...]
SECS="${1:-150}"
SEED="${2:-71}"
shift
shift
L=/home/claude/logs
TAILN=1 bash /home/claude/scripts/at_seeds.sh "$SECS" 5 "$SEED" -- "$@" > $L/reg_$SEED.out 2>&1
LOG=$L/at_$SEED.log
grep -o 'exit=[0-9]*' $L/reg_$SEED.out | head -1
echo "script errors: $(grep -c 'SCRIPT ERROR' $LOG)   failures: $(grep -c 'FAILED\|button not found' $LOG)"
grep -E "SCRIPT ERROR|ERROR:" -A2 $LOG | grep -v "^--$" | grep -v "resources still in use\|at: clear\|ObjectDB" | sed 's/^ *//' | awk '!seen[$0]++' | head -${ERRN:-36}
grep -h "FAILED\|button not found" $LOG | cut -c1-220 | awk '!seen[$0]++' | head -12
grep -h "FX TEST\|status test\|keg test\|spore test\|proj test\|post test\|dodge test\|weather test\|lab test" $LOG | cut -c1-400 | tail -20
grep -h "done:" $LOG | cut -c1-400
