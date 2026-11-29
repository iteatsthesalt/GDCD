#!/bin/bash
# Run the Meshy pipeline until the named assets are done (or failed), then stop it.
# usage: run_meshy_batch.sh <max minutes> <asset_id> [<asset_id> ...]
P=/home/claude/pipeline
MAXMIN="$1"
shift
cd "$P" || exit 1
python3 make_manifest.py || exit 1
rm -f STOP
nohup python3 orchestrate.py > logs/batch_run.out 2>&1 &
PID=$!
echo "orchestrator pid $PID, waiting for: $*"
T=0
while [ "$T" -lt $((MAXMIN * 60)) ]; do
	sleep 20
	T=$((T + 20))
	if python3 /home/claude/scripts/pipe_done.py "$@"; then
		break
	fi
	if ! kill -0 "$PID" 2>/dev/null; then
		echo "orchestrator exited early"
		break
	fi
done
touch STOP
wait "$PID" 2>/dev/null
echo "finished after ${T}s"
python3 /home/claude/scripts/pipe_done.py --report "$@"
tail -3 logs/pipeline.log
