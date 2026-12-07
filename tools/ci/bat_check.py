#!/usr/bin/env python3
"""What can be checked of the Windows batch files without Windows.

  python3 tools/ci/bat_check.py [file.bat ...]

Without arguments it checks the project's play.bat, perf_test.bat and tools/ci/bat_test.bat. For each file:
  BAT TEST crlf: <file>: <n> lines, <k> without CRLF -> ok|FAILED
      every line ends in CR LF, the last one too. A line that ends in a bare LF is what a copy zipped from a
      working tree can hold when git never rewrote the file there (finding M2 of docs/reviews_2026-12-06/phase2.md);
      cmd.exe can then misread labels and jumps.
  BAT TEST line_length: <file>: longest line <n> characters (cmd.exe allows 8191) -> ok|FAILED
      Microsoft's page "Command prompt (Cmd.exe) command-line string limitation" gives 8191 characters, for a
      command line and for batch file processing. The variables in a line can make it longer when it runs.
Then "BAT TEST all: <n> files, <k> failed -> ok|FAILED". Exit 0 when nothing failed.
It reads the files only: it does not run them, and it cannot say whether cmd.exe does what they mean.
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFAULT = ["play.bat", "perf_test.bat", os.path.join("tools", "ci", "bat_test.bat")]
LIMIT = 8191


def lines_of(data):
    """The file's lines, each with its own ending, so that the ending can be checked."""
    out = []
    start = 0
    for i, b in enumerate(data):
        if b == 0x0A:
            out.append(data[start:i + 1])
            start = i + 1
    if start < len(data):
        out.append(data[start:])           # a last line with no ending at all
    return out


def check(path):
    """Prints the two lines for one file. Returns the number of checks that failed."""
    full = os.path.abspath(path)
    name = os.path.relpath(full, ROOT) if full.startswith(ROOT + os.sep) else full
    if not os.path.isfile(full):
        print("BAT TEST crlf: %s: no such file -> FAILED" % name)
        return 1
    with open(full, "rb") as f:
        data = f.read()
    lines = lines_of(data)
    # a good line ends in CR LF and holds no other CR
    bad = [n + 1 for n, line in enumerate(lines) if not line.endswith(b"\r\n") or b"\r" in line[:-2]]
    where = "" if not bad else " (line %s)" % ", ".join(str(n) for n in bad[:5])
    print("BAT TEST crlf: %s: %d lines, %d without CRLF%s -> %s" % (
        name, len(lines), len(bad), where, "ok" if lines and not bad else "FAILED"))
    longest = max([len(line.rstrip(b"\r\n")) for line in lines] or [0])
    print("BAT TEST line_length: %s: longest line %d characters (cmd.exe allows %d) -> %s" % (
        name, longest, LIMIT, "ok" if longest <= LIMIT else "FAILED"))
    return (0 if lines and not bad else 1) + (0 if longest <= LIMIT else 1)


# files named on the command line are taken from where it runs; the three default ones from the project
files = sys.argv[1:] or [os.path.join(ROOT, p) for p in DEFAULT]
failed = 0
for path in files:
    if check(path) > 0:
        failed += 1
print("BAT TEST all: %d files, %d failed -> %s" % (len(files), failed, "ok" if failed == 0 else "FAILED"))
sys.exit(0 if failed == 0 else 1)
