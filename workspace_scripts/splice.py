#!/usr/bin/env python3
"""splice.py <target-file> <start-marker> <end-marker> <replacement-file>
Replace everything from the line that starts with <start-marker> up to (not including) the line
that starts with <end-marker> by the contents of <replacement-file> (followed by two blank lines).
Both markers must each match exactly one line."""
import sys

target, start, end, repl = sys.argv[1:5]
lines = open(target, encoding="utf-8").read().split("\n")
si = [i for i, l in enumerate(lines) if l.startswith(start)]
ei = [i for i, l in enumerate(lines) if l.startswith(end)]
if len(si) != 1 or len(ei) != 1 or si[0] >= ei[0]:
    sys.exit("markers not unique or out of order: start=%s end=%s" % (si, ei))
new = open(repl, encoding="utf-8").read().rstrip("\n").split("\n")
out = lines[:si[0]] + new + ["", ""] + lines[ei[0]:]
open(target, "w", encoding="utf-8").write("\n".join(out))
print("replaced lines %d..%d (%d lines) with %d lines" % (si[0] + 1, ei[0], ei[0] - si[0], len(new)))
