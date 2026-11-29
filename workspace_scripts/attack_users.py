#!/usr/bin/env python3
"""attack_users.py : every enemy attack table, the effects and shot looks it names, and which enemies use it."""
import re

src = open("/home/claude/ashroot/src/actors/Enemy.gd", encoding="utf-8").read()
consts = re.findall(r'^const (A_[A-Z0-9_]+) := (\{.*?\})\n(?=const|##|\n)', src, re.S | re.M)
types_block = src[src.index("const TYPES := {"):]
types_block = types_block[:types_block.index("\n}\n")]
type_lines = re.split(r'\n\t(?="[a-z_]+": \{"name")', types_block)
users = {}
for tl in type_lines[1:]:
    tid = re.match(r'"([a-z_]+)"', tl).group(1)
    for a in set(re.findall(r'\bA_[A-Z0-9_]+\b', tl)):
        users.setdefault(a, []).append(tid)
# attacks handed out in code (corpses, lords, elites, phases)
code_users = {}
for m in re.finditer(r'\b(A_[A-Z0-9_]+)\b', src[src.index("\n}\n", src.index("const TYPES := {")):]):
    code_users[m.group(1)] = code_users.get(m.group(1), 0) + 1
for name, body in consts:
    fx = sorted(set(re.findall(r'"(?:fx|muzzle|crater|trail_fx|warn_fx)": "([a-z_]+)"', body)))
    look = sorted(set(re.findall(r'"look": "([a-z_]+)"', body)))
    drop = sorted(set(re.findall(r'"drop": "([a-z_]+)"', body)))
    kind = re.search(r'"kind": "([a-z_]+)"', body)
    print("%-18s kind %-7s fx %-28s look %-10s drop %-8s used by: %s%s" % (name, kind.group(1) if kind else "?", ",".join(fx) or "-", ",".join(look) or "-", ",".join(drop) or "-",
          ", ".join(users.get(name, [])) or "NO TYPE", "  (+%d in code)" % code_users[name] if name in code_users else ""))
