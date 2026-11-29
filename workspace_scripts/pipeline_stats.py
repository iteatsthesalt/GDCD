#!/usr/bin/env python3
"""Summarise what the asset pipeline did (for the docs)."""
import json, subprocess, collections

m = json.load(open('/home/claude/pipeline/manifest.json'))
s = json.load(open('/home/claude/pipeline/state.json'))
assets = m if isinstance(m, list) else m.get('assets', m)
print("manifest type", type(m).__name__, "entries", len(assets))
ops = collections.Counter()
src = collections.Counter()
ex = []
for a in (assets if isinstance(assets, list) else list(assets.values())):
    steps = a.get('steps') or a.get('ops') or []
    for st in steps:
        op = st.get('op') if isinstance(st, dict) else st
        ops[op] += 1
    kind = 'existing' if (a.get('source_task') or a.get('existing') or a.get('input_task')) else 'new'
    src[kind] += 1
    if len(ex) < 4:
        ex.append({k: (v if not isinstance(v, str) or len(v) < 160 else v[:160] + '…') for k, v in a.items()})
print("ops", dict(ops))
print("sources", dict(src))
for e in ex:
    print(json.dumps(e)[:900])
try:
    out = subprocess.run(['meshy', 'balance', '--format', 'json'], capture_output=True, text=True, timeout=60).stdout
    print("balance", json.loads(out)['result'])
except Exception as e:
    print("balance err", e)
cs = json.load(open('/home/claude/pipeline/char_state.json'))
print("char_state keys", list(cs.keys())[:5], "n", len(cs))
k = list(cs.keys())[0]
print(json.dumps(cs[k])[:600])
