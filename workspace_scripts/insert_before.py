#!/usr/bin/env python3
"""insert_before.py <target-file> <marker> <insert-file>
Insert the contents of <insert-file> (followed by two blank lines) before the one line of
<target-file> that starts with <marker>."""
import sys

target, marker, ins = sys.argv[1:4]
lines = open(target, encoding="utf-8").read().split("\n")
at = [i for i, l in enumerate(lines) if l.startswith(marker)]
if len(at) != 1:
    sys.exit("marker matches %d lines" % len(at))
new = open(ins, encoding="utf-8").read().rstrip("\n").split("\n")
out = lines[:at[0]] + new + ["", ""] + lines[at[0]:]
open(target, "w", encoding="utf-8").write("\n".join(out))
print("inserted %d lines before line %d" % (len(new), at[0] + 1))
