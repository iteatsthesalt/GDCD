#!/usr/bin/env python3
"""Static audit for Godot 4.7's GDScript change (GH-115763): an override that declares no return
type now inherits the parent's return type, so (a) an override of a value-returning method must
return a value on every path and (b) an override of a void method must not return a value.

Lists every function in the project without a return annotation, says whether it overrides a
script method or a native virtual with a known return type, and flags the risky ones.
"""
import os
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/ashroot/src"

# Native virtuals that return a value (anything else starting with "_" on a native class is void).
NATIVE_TYPED = {
    "_get": "Variant", "_set": "bool", "_get_property_list": "Array[Dictionary]",
    "_property_can_revert": "bool", "_property_get_revert": "Variant", "_to_string": "String",
    "_iter_init": "bool", "_iter_next": "bool", "_iter_get": "Variant",
    "_get_configuration_warnings": "PackedStringArray",
    "_get_accessibility_configuration_warnings": "PackedStringArray",
    "_can_drop_data": "bool", "_get_drag_data": "Variant", "_get_minimum_size": "Vector2",
    "_get_tooltip": "String", "_has_point": "bool", "_make_custom_tooltip": "Object",
    "_structured_text_parser": "Array[Vector3i]", "_get_allowed_size_flags_horizontal": "PackedInt32Array",
    "_get_allowed_size_flags_vertical": "PackedInt32Array", "_get_rid": "RID",
    "_get_local_scene": "Node",
}
NATIVE_VOID = {
    "_ready", "_process", "_physics_process", "_enter_tree", "_exit_tree", "_input",
    "_unhandled_input", "_unhandled_key_input", "_shortcut_input", "_notification", "_draw",
    "_gui_input", "_drop_data", "_validate_property", "_init", "_static_init",
    "_integrate_forces", "_setup_local_to_scene", "_reset_state", "_set_window_layout",
}

FUNC = re.compile(r"^(\s*)(static\s+)?func\s+([A-Za-z_0-9]+)\s*\((.*)$")


def read_funcs(path):
    """-> (class_name, extends, {name: {ret, line, body:[(lineno, text)], indent}})"""
    cls = None
    ext = None
    funcs = {}
    lines = open(path, encoding="utf-8").read().split("\n")
    i = 0
    while i < len(lines):
        ln = lines[i]
        m = re.match(r"^class_name\s+(\w+)", ln)
        if m:
            cls = m.group(1)
        m = re.match(r"^extends\s+([\w\"./:]+)", ln)
        if m:
            ext = m.group(1)
        m = FUNC.match(ln)
        if m and not ln.lstrip().startswith("#"):
            indent = len(m.group(1).replace("\t", "    "))
            name = m.group(3)
            # the signature may span lines: read to the line that ends the header with ':'
            header = ln
            j = i
            depth = header.count("(") - header.count(")")
            while depth > 0 or not header.rstrip().endswith(":"):
                j += 1
                if j >= len(lines):
                    break
                header += " " + lines[j].strip()
                depth = header.count("(") - header.count(")")
            ret = None
            rm = re.search(r"\)\s*->\s*([\w\[\], .]+)\s*:\s*(#.*)?$", header)
            if rm:
                ret = rm.group(1).strip()
            body = []
            k = j + 1
            # single-line function body after the colon
            tail = header.rstrip()
            while k < len(lines):
                t = lines[k]
                if t.strip() == "" or t.lstrip().startswith("#"):
                    body.append((k + 1, t))
                    k += 1
                    continue
                ind = len(t) - len(t.lstrip("\t "))
                ind = len(t[:ind].replace("\t", "    "))
                if ind <= indent:
                    break
                body.append((k + 1, t))
                k += 1
            funcs[name] = {"ret": ret, "line": i + 1, "body": body, "indent": indent, "header": tail}
            i = j + 1
            continue
        i += 1
    return cls, ext, funcs


def strip_comment(s):
    out = []
    q = None
    for ch in s:
        if q:
            out.append(ch)
            if ch == q:
                q = None
            continue
        if ch in "\"'":
            q = ch
            out.append(ch)
            continue
        if ch == "#":
            break
        out.append(ch)
    return "".join(out).rstrip()


def body_info(fn):
    """Which kinds of return the function's own body has (lambda bodies are skipped), and whether
    the last top-level statement is a return with a value."""
    base = None
    value_returns = []
    bare_returns = []
    stmts = []
    lambda_indent = None
    for no, raw in fn["body"]:
        t = strip_comment(raw)
        if t.strip() == "":
            continue
        ind = len(raw) - len(raw.lstrip("\t "))
        ind = len(raw[:ind].replace("\t", "    "))
        if base is None:
            base = ind
        if lambda_indent is not None:
            if ind > lambda_indent:
                continue        # still inside a multi-line lambda
            lambda_indent = None
        s = t.strip()
        if re.search(r"\bfunc\s*\(.*\)\s*(->\s*[\w\[\]]+\s*)?:\s*$", s):
            lambda_indent = ind
        if re.match(r"return\b", s):
            if s == "return":
                bare_returns.append(no)
            else:
                value_returns.append((no, s))
        stmts.append((ind, no, s))
    last_top = None
    for ind, no, s in stmts:
        if ind == base:
            last_top = (no, s)
    return value_returns, bare_returns, last_top


def main():
    files = []
    for d, _, fs in os.walk(ROOT):
        for f in fs:
            if f.endswith(".gd"):
                files.append(os.path.join(d, f))
    files.sort()
    info = {}
    by_class = {}
    for p in files:
        cls, ext, funcs = read_funcs(p)
        info[p] = (cls, ext, funcs)
        if cls:
            by_class[cls] = p

    def ancestors(p):
        out = []
        seen = set()
        cur = info[p][1]
        while cur and cur in by_class and cur not in seen:
            seen.add(cur)
            out.append(by_class[cur])
            cur = info[by_class[cur]][1]
        return out, cur   # script ancestors, native base

    total = 0
    untyped = 0
    risky = 0
    for p in files:
        cls, ext, funcs = info[p]
        anc, native = ancestors(p)
        rel = os.path.relpath(p, ROOT)
        for name, fn in sorted(funcs.items(), key=lambda kv: kv[1]["line"]):
            total += 1
            if fn["ret"] is not None:
                continue
            untyped += 1
            parent_ret = None
            src = None
            for a in anc:
                af = info[a][2]
                if name in af:
                    parent_ret = af[name]["ret"]
                    src = os.path.relpath(a, ROOT)
                    if parent_ret is not None:
                        break
            if parent_ret is None and src is None:
                if name in NATIVE_TYPED:
                    parent_ret, src = NATIVE_TYPED[name], "native"
                elif name in NATIVE_VOID:
                    parent_ret, src = "void", "native"
                elif name.startswith("_") and name not in ("_",):
                    src = "native?"   # unknown underscore name: shown for a manual look
            vals, bares, last = body_info(fn)
            flag = ""
            if parent_ret is not None and parent_ret != "void":
                # must return a value on every path: a cheap sufficient test is that the last
                # top-level statement is a value return and there is no bare return
                ok = last is not None and re.match(r"return\b", last[1]) and last[1] != "return" and not bares
                if not ok:
                    flag = "RISK: inherits '%s' but may not return a value on every path" % parent_ret
            elif parent_ret == "void":
                if vals:
                    flag = "RISK: inherits 'void' but returns a value at line(s) %s" % ", ".join(str(v[0]) for v in vals)
            kind = "override of %s (%s)" % (src, parent_ret) if src else "not an override"
            if flag:
                risky += 1
            print("%-26s %4d  %-28s %s%s" % (rel, fn["line"], name, kind, ("   <-- " + flag) if flag else ""))
    print("\nfunctions: %d, without a return annotation: %d, risky under 4.7: %d" % (total, untyped, risky))


if __name__ == "__main__":
    main()
