#!/usr/bin/env python3
"""What can be checked of the Windows batch files without Windows.

  python3 tools/ci/bat_check.py [file.bat ...]

Without arguments it checks the project's play.bat, perf_test.bat, tools/ci/bat_test.bat and
tools/get_models.bat. For each file:
  BAT TEST crlf: <file>: <n> lines, <k> without CRLF -> ok|FAILED
      every line ends in CR LF, the last one too. A line that ends in a bare LF is what a copy zipped from a
      working tree can hold when git never rewrote the file there (finding M2 of docs/reviews_2026-12-06/phase2.md);
      cmd.exe can then misread labels and jumps.
  BAT TEST line_length: <file>: longest line <n> characters (cmd.exe allows 8191) -> ok|FAILED
      Microsoft's page "Command prompt (Cmd.exe) command-line string limitation" gives 8191 characters, for a
      command line and for batch file processing. The variables in a line can make it longer when it runs.
  BAT TEST ascii: <file>: <n> bytes not ASCII, byte-order mark: yes|no -> ok|FAILED
      no UTF-8 byte-order mark at the start and no byte above 127 anywhere. cmd.exe reads a batch file in the
      console's code page, not as UTF-8: a mark before the first line spoils that line's command, and a letter
      outside ASCII can come out as other letters, in an echo or in a name.
Three files, known by their names, get one more line each (findings 7.2, 7.3 and 7.6 of
docs/reviews_2026-12-06/deferred.md):
  BAT TEST copy_checked: play.bat: ... -> ok|FAILED
      the line that copies the play log is followed, before any other command, by
      "if errorlevel 1 goto :not_copied", and no line deletes the copy before it is made. A delete that fails
      leaves the old copy there, so "the copy exists afterwards" cannot tell a new copy from an old one.
  BAT TEST old_report_checked: perf_test.bat: ... -> ok|FAILED
      each line that deletes an earlier run's report (%FULL% or %REPORT%) comes before Godot is started and is
      followed by "if exist <that report> goto :<label>", whose block says in plain words that the old report
      could not be deleted and goes to :end while RESULT is still 1. del does not say when it fails.
  BAT TEST delayed_off: tools/ci/bat_test.bat: ... -> ok|FAILED
      its first setlocal turns delayed expansion off: the C# source it writes holds "!=", which cmd.exe eats
      on a PC where delayed expansion is on by default.
Then "BAT TEST all: <n> files, <k> failed -> ok|FAILED". Exit 0 when nothing failed.
It reads the files only: it does not run them, and it cannot say whether cmd.exe does what they mean.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFAULT = ["play.bat", "perf_test.bat", os.path.join("tools", "ci", "bat_test.bat"), os.path.join("tools", "get_models.bat")]
BOM = b"\xef\xbb\xbf"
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


def commands_of(data):
    """The file's commands as (line number, text without its ending and outer blanks); rem lines, :: lines and
    empty lines are left out. Labels are kept: a label between two lines is a place a goto can land."""
    out = []
    for n, raw in enumerate(lines_of(data)):
        text = raw.rstrip(b"\r\n").decode("latin-1").strip()
        low = text.lower()
        if not text or low == "rem" or low.startswith("rem ") or text.startswith("::"):
            continue
        out.append((n + 1, text))
    return out


def next_command(commands, i):
    """The command after the i-th one, or (None, "") at the end of the file."""
    return commands[i + 1] if i + 1 < len(commands) else (None, "")


def label_index(commands, label):
    """Where the label is among the commands, or -1."""
    for i, (_, text) in enumerate(commands):
        if text.lower() == ":" + label.lower():
            return i
    return -1


def copy_checked(commands):
    """7.2, play.bat: returns (passed, what was found)."""
    copies = [i for i, (_, t) in enumerate(commands)
              if t.lower().startswith("copy ") and '"%log%"' in t.lower() and '"%copy%"' in t.lower()]
    if not copies:
        return False, "no line copies %LOG% to %COPY%"
    wrong = []
    for i in copies:
        line, text = commands[i]
        for n, t in commands[:i]:
            if re.search(r'\bdel\b[^&|]*"%copy%"', t, re.I):
                wrong.append("line %d deletes the copy before line %d makes it" % (n, line))
        n, t = next_command(commands, i)
        if not re.fullmatch(r"if\s+errorlevel\s+1\s+goto\s+:?not_copied", t, re.I):
            wrong.append("the command after line %d (line %s) is not \"if errorlevel 1 goto :not_copied\"" % (line, n))
    if label_index(commands, "not_copied") < 0:
        wrong.append("there is no label :not_copied")
    if wrong:
        return False, "; ".join(wrong)
    return True, "the copy of the play log (line %s) is followed by \"if errorlevel 1 goto :not_copied\", " \
        "and no line deletes the copy before it" % ", ".join(str(commands[i][0]) for i in copies)


def block_of(commands, start):
    """The commands after the label at start, up to the one that leaves the block (included); the last is
    another label when the block falls through into it."""
    out = []
    for n, t in commands[start + 1:]:
        out.append((n, t))
        low = t.lower()
        if t.startswith(":") or re.fullmatch(r"goto\s+:?\w+", low) or low.startswith("exit "):
            break
    return out


def old_report_checked(commands):
    """7.3, perf_test.bat: returns (passed, what was found)."""
    starts = [i for i, (_, t) in enumerate(commands) if t.lower().startswith("start ")]
    first_start = starts[0] if starts else len(commands)
    wrong = []
    deleted = set()
    for i, (line, text) in enumerate(commands):
        m = re.search(r'\bdel\s+"(%full%|%report%)"', text, re.I)
        if not m:
            continue
        name = m.group(1).upper()
        deleted.add(name)
        if i > first_start:
            wrong.append("line %d deletes %s after Godot is started" % (line, name))
        sets = [t for _, t in commands[:i] if re.match(r'set\s+"result=', t, re.I)]
        if not sets or sets[-1].lower() != 'set "result=1"':
            wrong.append("RESULT is not 1 when line %d deletes %s" % (line, name))
        n, t = next_command(commands, i)
        test = re.fullmatch(r'if\s+exist\s+"' + re.escape(name) + r'"\s+goto\s+:?(\w+)', t, re.I)
        if not test:
            wrong.append("the command after line %d (line %s) is not a test that %s is gone" % (line, n, name))
            continue
        at = label_index(commands, test.group(1))
        if at < 0:
            wrong.append("line %s goes to :%s, which is not there" % (n, test.group(1)))
            continue
        block = block_of(commands, at)
        said = any(t.lower().startswith("echo") and "could not be deleted" in t.lower() for _, t in block)
        last = block[-1][1].lower() if block else ""
        bad = [t for _, t in block if re.match(r'set\s+"result=|start\s|call\s|type\s', t, re.I)]
        if not said:
            wrong.append(":%s does not say that the old report could not be deleted" % test.group(1))
        if not re.fullmatch(r"goto\s+:?end", last):
            wrong.append(":%s does not end with goto :end" % test.group(1))
        if bad:
            wrong.append(":%s runs %s" % (test.group(1), bad[0]))
    for name in ("%FULL%", "%REPORT%"):
        if name not in deleted:
            wrong.append("no line deletes %s" % name)
    if wrong:
        return False, "; ".join(dict.fromkeys(wrong))       # each finding once, in order
    return True, "each delete of an earlier report is tested before Godot starts, and a report still there " \
        "is said in plain words and ends the file with RESULT 1"


def delayed_off(commands):
    """7.6, tools/ci/bat_test.bat: returns (passed, what was found)."""
    for line, text in commands:
        if re.match(r"setlocal\b", text, re.I):
            if "disabledelayedexpansion" in text.lower():
                return True, "the first setlocal (line %d) turns delayed expansion off" % line
            return False, "the first setlocal (line %d) leaves delayed expansion as the PC has it" % line
    return False, "there is no setlocal"


# the checks that belong to one file, by its name
NAMED = {
    "play.bat": ("copy_checked", copy_checked),
    "perf_test.bat": ("old_report_checked", old_report_checked),
    "bat_test.bat": ("delayed_off", delayed_off),
}


def check(path):
    """Prints the three lines for one file, and its own check's line if it has one. Returns the number of
    checks that failed."""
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
    marked = data.startswith(BOM)
    rest = data[len(BOM):] if marked else data
    wide = [n + 1 for n, line in enumerate(lines_of(rest)) if any(b > 0x7F for b in line)]
    count = sum(1 for b in rest if b > 0x7F)
    plain = not marked and count == 0
    print("BAT TEST ascii: %s: %d bytes not ASCII%s, byte-order mark: %s -> %s" % (
        name, count, "" if not wide else " (line %s)" % ", ".join(str(n) for n in wide[:5]),
        "yes" if marked else "no", "ok" if plain else "FAILED"))
    failed = (0 if lines and not bad else 1) + (0 if longest <= LIMIT else 1) + (0 if plain else 1)
    if os.path.basename(full).lower() in NAMED:
        title, test = NAMED[os.path.basename(full).lower()]
        passed, found = test(commands_of(data))
        print("BAT TEST %s: %s: %s -> %s" % (title, name, found, "ok" if passed else "FAILED"))
        failed += 0 if passed else 1
    return failed


# files named on the command line are taken from where it runs; the four default ones from the project
files = sys.argv[1:] or [os.path.join(ROOT, p) for p in DEFAULT]
failed = 0
for path in files:
    if check(path) > 0:
        failed += 1
print("BAT TEST all: %d files, %d failed -> %s" % (len(files), failed, "ok" if failed == 0 else "FAILED"))
sys.exit(0 if failed == 0 else 1)
