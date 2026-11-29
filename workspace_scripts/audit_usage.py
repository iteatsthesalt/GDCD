#!/usr/bin/env python3
"""Does everything the game's scripts USE from the engine still exist in a newer Godot?

Two checks against the class-reference XML of two versions (old = the version the game runs on):
  1. every engine name the scripts mention (method, property, signal, constant, enum, class) that
     exists somewhere in the old reference must still exist somewhere in the new one;
  2. every qualified reference `ClassName.member` must resolve in that class or an ancestor.
Usage: audit_usage.py <apidocs/NEW> <apidocs/OLD>
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audit_api import load_api  # noqa: E402

SRC = os.environ.get("AUDIT_SRC", "/home/claude/ashroot/src")


def all_names(api):
    names = set(api)
    for c in api.values():
        names |= set(c["methods"]) | c["members"] | c["signals"] | c["constants"] | c["enums"]
    return names


def strip(text):
    """Remove comments and string contents (keep the quotes) so only code identifiers remain."""
    out = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "#":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if ch in "\"'":
            triple = text[i:i + 3] in ('"""', "'''")
            q = text[i:i + 3] if triple else ch
            i += len(q)
            while i < n and text[i:i + len(q)] != q:
                if text[i] == "\\":
                    i += 1
                if i < n and text[i] == "\n":
                    out.append("\n")
                i += 1
            i += len(q)
            out.append('""')
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def member_of(api, cls, name):
    c = cls
    while c and c in api:
        a = api[c]
        if name in a["methods"] or name in a["members"] or name in a["signals"] or name in a["constants"] or name in a["enums"]:
            return True
        c = a["inherits"]
    return False


def main():
    new_root, old_root = sys.argv[1], sys.argv[2]
    new, old = load_api(new_root), load_api(old_root)
    new_names, old_names = all_names(new), all_names(old)
    files = []
    for d, _, fs in os.walk(SRC):
        for f in fs:
            if f.endswith(".gd"):
                files.append(os.path.join(d, f))
    files.sort()
    own = set()
    texts = {}
    for p in files:
        t = strip(open(p, encoding="utf-8").read())
        texts[p] = t
        for m in re.finditer(r"\b(?:func|var|const|signal|enum|class|class_name)\s+([A-Za-z_]\w*)", t):
            own.add(m.group(1))
    used = {}
    qualified = {}
    for p, t in texts.items():
        rel = os.path.relpath(p, SRC)
        for ln_no, ln in enumerate(t.split("\n"), 1):
            for m in re.finditer(r"[A-Za-z_]\w*", ln):
                used.setdefault(m.group(0), (rel, ln_no))
            for m in re.finditer(r"\b([A-Z][A-Za-z0-9]*)\.([A-Za-z_]\w*)", ln):
                qualified.setdefault((m.group(1), m.group(2)), (rel, ln_no))
    gone = sorted(n for n in used if n in old_names and n not in new_names)
    print("identifiers in the scripts: %d; of those known to the %s reference: %d" % (
        len(used), os.path.basename(old_root), len([n for n in used if n in old_names])))
    print("1. engine names used that no longer exist anywhere in %s: %d" % (os.path.basename(new_root), len(gone)))
    for n in gone:
        print("     %-34s first used at %s:%d%s" % (n, used[n][0], used[n][1], "  (also a name of the game's own)" if n in own else ""))
    bad_new, bad_old, checked = [], [], 0
    for (cls, mem), where in sorted(qualified.items()):
        if cls not in old and cls not in new:
            continue    # one of the game's own classes or autoloads
        checked += 1
        if mem == "new":
            continue
        ok_old = cls in old and member_of(old, cls, mem)
        ok_new = cls in new and member_of(new, cls, mem)
        if not ok_new:
            (bad_new if ok_old else bad_old).append((cls, mem, where))
    print("2. qualified engine references checked: %d" % checked)
    print("   resolve in %s but not in %s: %d" % (os.path.basename(old_root), os.path.basename(new_root), len(bad_new)))
    for cls, mem, where in bad_new:
        print("     %s.%s  (%s:%d)" % (cls, mem, where[0], where[1]))
    print("   unresolved in both (inner enums, builtin constants and the like; not a version matter): %d" % len(bad_old))
    for cls, mem, where in bad_old[:40]:
        print("     %s.%s  (%s:%d)" % (cls, mem, where[0], where[1]))


def lost_per_class():
    """3. For every engine name the scripts use: classes that had it in OLD and lost it in NEW
    (even if some other class still has a member of that name)."""
    new_root, old_root = sys.argv[1], sys.argv[2]
    new, old = load_api(new_root), load_api(old_root)
    used = set()
    for d, _, fs in os.walk(SRC):
        for f in fs:
            if f.endswith(".gd"):
                used |= set(re.findall(r"[A-Za-z_]\w*", strip(open(os.path.join(d, f), encoding="utf-8").read())))
    rows = []
    for cls, a in sorted(old.items()):
        own_names = set(a["methods"]) | a["members"] | a["signals"] | a["constants"] | a["enums"]
        for n in sorted(own_names & used):
            if cls not in new:
                rows.append((n, cls, "class removed"))
            elif not member_of(new, cls, n):
                rows.append((n, cls, "member removed or renamed"))
    print("3. used names that some class had in %s and lost in %s: %d" % (
        os.path.basename(old_root), os.path.basename(new_root), len(rows)))
    for n, cls, why in rows:
        print("     %-30s %-34s %s" % (n, cls, why))


def count_args(text, start):
    """Number of top-level arguments of the call whose '(' is at text[start]."""
    depth = 0
    n = 0
    seen = False
    i = start
    while i < len(text):
        ch = text[i]
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                return n + (1 if seen else 0)
        elif ch == "," and depth == 1:
            n += 1
            seen = False
        elif depth >= 1 and not ch.isspace():
            seen = True
        i += 1
    return None


def call_arity():
    """4. Every `.method(args)` call: some class that has the method in NEW must accept that many
    arguments, if some class in OLD did."""
    new_root, old_root = sys.argv[1], sys.argv[2]
    new, old = load_api(new_root), load_api(old_root)

    def accepts(api, name, n):
        found = False
        for c in api.values():
            m = c["methods"].get(name)
            if m is None:
                continue
            found = True
            if m.get("accessor") or m["vararg"] or m["req"] <= n <= m["argc"]:
                return True, True
        return found, False

    own_funcs = set()
    texts = {}
    for d, _, fs in os.walk(SRC):
        for f in fs:
            if f.endswith(".gd"):
                p = os.path.join(d, f)
                texts[p] = strip(open(p, encoding="utf-8").read())
                own_funcs |= set(re.findall(r"\bfunc\s+([A-Za-z_]\w*)", texts[p]))
    calls = 0
    bad = []
    for p, t in texts.items():
        rel = os.path.relpath(p, SRC)
        for m in re.finditer(r"\.([A-Za-z_]\w*)\s*\(", t):
            name = m.group(1)
            if name in own_funcs:
                continue        # may be one of the game's own methods
            n = count_args(t, m.end() - 1)
            if n is None:
                continue
            f_old, ok_old = accepts(old, name, n)
            if not f_old:
                continue
            calls += 1
            f_new, ok_new = accepts(new, name, n)
            if ok_old and not ok_new:
                bad.append((rel, t.count("\n", 0, m.start()) + 1, name, n))
    print("4. engine method calls checked for argument count: %d; accepted in %s but not in %s: %d" % (
        calls, os.path.basename(old_root), os.path.basename(new_root), len(bad)))
    for rel, line, name, n in bad:
        print("     %s:%d  .%s() with %d argument(s)" % (rel, line, name, n))


if __name__ == "__main__":
    main()
    lost_per_class()
    call_arity()
