#!/usr/bin/env python3
"""Check the game's scripts against a Godot version's class reference (the XML in the engine
repository), without running the engine.

For every script it walks the native ancestors of its base class and reports:
  * a variable / constant / signal / enum / inner class whose name is a property, signal or
    constant of an ancestor  -> parse error "Member redefined (original in native class)"
  * a function whose name is a non-virtual native method -> NATIVE_METHOD_OVERRIDE (an error by default)
  * a function overriding a native virtual: missing return annotation, or wrong argument count
  * a member whose name is itself a native class or builtin type name -> parse error
Usage: audit_api.py <apidocs/VERSION> [<older apidocs/VERSION for comparison>]
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

SRC = os.environ.get("AUDIT_SRC", "/home/claude/ashroot/src")


def load_api(root):
    api = {}
    for d, _, fs in os.walk(root):
        for f in fs:
            if not f.endswith(".xml"):
                continue
            try:
                t = ET.parse(os.path.join(d, f)).getroot()
            except ET.ParseError:
                continue
            if t.tag != "class":
                continue
            name = t.get("name")
            c = {"inherits": t.get("inherits"), "methods": {}, "members": set(), "signals": set(), "constants": set(), "enums": set()}
            for m in t.findall("./methods/method"):
                q = m.get("qualifiers") or ""
                ret = m.find("return")
                params = m.findall("param")
                req = len([p for p in params if p.get("default") is None])
                c["methods"][m.get("name")] = {
                    "virtual": "virtual" in q, "static": "static" in q, "vararg": "vararg" in q,
                    "ret": ret.get("type") if ret is not None else "void",
                    "argc": len(params), "req": req,
                }
            for m in t.findall("./members/member"):
                c["members"].add(m.get("name"))
                # setters and getters are methods too
                for k in ("setter", "getter"):
                    v = m.get(k)
                    if v and v not in c["methods"]:
                        c["methods"][v] = {"virtual": False, "static": False, "vararg": False, "ret": "?", "argc": 0, "req": 0, "accessor": True}
            for s in t.findall("./signals/signal"):
                c["signals"].add(s.get("name"))
            for k in t.findall("./constants/constant"):
                c["constants"].add(k.get("name"))
                if k.get("enum"):
                    c["enums"].add(k.get("enum").split(".")[-1])
            api[name] = c
    return api


DECL = re.compile(r"^(?:@[\w_]+(?:\(.*?\))?\s+)*(static\s+)?(var|const|signal|enum|class|func)\s+([A-Za-z_][A-Za-z_0-9]*)")


def read_script(path):
    cls = ext = None
    decls = []      # (kind, name, line, header)
    lines = open(path, encoding="utf-8").read().split("\n")
    for i, ln in enumerate(lines):
        if ln[:1] in (" ", "\t", "#", ""):
            continue
        m = re.match(r"^class_name\s+(\w+)", ln)
        if m:
            cls = m.group(1)
            continue
        m = re.match(r"^extends\s+([\w.]+)", ln)
        if m:
            ext = m.group(1)
            continue
        m = DECL.match(ln)
        if m:
            header = ln
            j = i
            if m.group(2) == "func":
                depth = header.count("(") - header.count(")")
                while (depth > 0 or not header.rstrip().endswith(":")) and j + 1 < len(lines):
                    j += 1
                    header += " " + lines[j].strip()
                    depth = header.count("(") - header.count(")")
            decls.append((m.group(2), m.group(3), i + 1, header))
            if m.group(2) == "enum":
                # anonymous or named enum values become members too
                body = ln
                k = i
                while "}" not in body and k + 1 < len(lines):
                    k += 1
                    body += " " + lines[k]
                inner = body[body.find("{") + 1: body.find("}")] if "{" in body else ""
                for part in inner.split(","):
                    nm = part.split("=")[0].strip()
                    if re.match(r"^[A-Za-z_]\w*$", nm):
                        decls.append(("enum value", nm, i + 1, ln))
    return cls, ext, decls


def func_sig(header):
    """-> (has_return_annotation, total params, required params)"""
    has_ret = re.search(r"\)\s*->\s*[\w\[\], .]+\s*:", header) is not None
    inner = header[header.find("(") + 1:]
    depth = 1
    out = []
    for ch in inner:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                break
        out.append(ch)
    args = "".join(out).strip()
    if not args:
        return has_ret, 0, 0
    parts = []
    depth = 0
    cur = ""
    for ch in args:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    if cur.strip():
        parts.append(cur)
    req = len([p for p in parts if "=" not in p])
    return has_ret, len(parts), req


BUILTIN_TYPES = {"bool", "int", "float", "String", "Vector2", "Vector2i", "Rect2", "Rect2i", "Vector3", "Vector3i",
                 "Transform2D", "Vector4", "Vector4i", "Plane", "Quaternion", "AABB", "Basis", "Transform3D",
                 "Projection", "Color", "StringName", "NodePath", "RID", "Object", "Callable", "Signal",
                 "Dictionary", "Array", "PackedByteArray", "PackedInt32Array", "PackedInt64Array",
                 "PackedFloat32Array", "PackedFloat64Array", "PackedStringArray", "PackedVector2Array",
                 "PackedVector3Array", "PackedColorArray", "PackedVector4Array", "Variant", "void", "Nil"}


def audit(api, label):
    files = []
    for d, _, fs in os.walk(SRC):
        for f in fs:
            if f.endswith(".gd"):
                files.append(os.path.join(d, f))
    files.sort()
    info = {p: read_script(p) for p in files}
    by_class = {info[p][0]: p for p in files if info[p][0]}
    findings = []
    stats = {"scripts": len(files), "members": 0, "virtual_overrides": 0}
    script_classes = set(by_class)
    for p in files:
        cls, ext, decls = info[p]
        # native base
        cur = ext
        hops = 0
        while cur in by_class and hops < 20:
            cur = info[by_class[cur]][1]
            hops += 1
        native = cur
        chain = []
        c = native
        while c and c in api:
            chain.append(c)
            c = api[c]["inherits"]
        rel = os.path.relpath(p, SRC)
        if native not in api:
            findings.append((rel, 0, "ERROR", "base class '%s' is not in the %s class reference" % (native, label)))
            continue
        for kind, name, line, header in decls:
            stats["members"] += 1
            if name in api and kind != "func":
                findings.append((rel, line, "ERROR", "%s '%s' shadows the native class %s" % (kind, name, name)))
            if name in BUILTIN_TYPES:
                findings.append((rel, line, "ERROR", "%s '%s' has the name of a builtin type" % (kind, name)))
            for anc in chain:
                a = api[anc]
                if kind == "func":
                    if name in a["methods"]:
                        m = a["methods"][name]
                        if m["virtual"]:
                            stats["virtual_overrides"] += 1
                            has_ret, argc, req = func_sig(header)
                            if not has_ret and m["ret"] not in ("void",):
                                findings.append((rel, line, "RISK", "override of virtual %s.%s() -> %s has no return annotation (4.7 inherits the type)" % (anc, name, m["ret"])))
                            if not m["vararg"] and not (req <= m["req"] and m["argc"] <= argc):
                                findings.append((rel, line, "ERROR", "override of %s.%s takes %d..%d args, the engine passes %d..%d" % (anc, name, req, argc, m["req"], m["argc"])))
                        else:
                            findings.append((rel, line, "ERROR", "func '%s' overrides the non-virtual native method %s.%s (NATIVE_METHOD_OVERRIDE)" % (name, anc, name)))
                    # a function may share a name with a property/signal? report for a manual look
                    if name in a["members"] or name in a["signals"]:
                        findings.append((rel, line, "LOOK", "func '%s' has the name of a property/signal of %s" % (name, anc)))
                else:
                    if name in a["members"]:
                        findings.append((rel, line, "ERROR", "%s '%s' redefines the property %s.%s" % (kind, name, anc, name)))
                    if name in a["signals"]:
                        findings.append((rel, line, "ERROR", "%s '%s' redefines the signal %s.%s" % (kind, name, anc, name)))
                    if name in a["constants"]:
                        findings.append((rel, line, "ERROR", "%s '%s' redefines the constant %s.%s" % (kind, name, anc, name)))
                    if name in a["methods"]:
                        findings.append((rel, line, "LOOK", "%s '%s' has the name of the method %s.%s" % (kind, name, anc, name)))
    return findings, stats, script_classes


def main():
    new_root = sys.argv[1]
    api = load_api(new_root)
    label = os.path.basename(new_root.rstrip("/"))
    findings, stats, script_classes = audit(api, label)
    print("%s: %d classes in the reference; %d scripts, %d declared members, %d virtual overrides checked" % (
        label, len(api), stats["scripts"], stats["members"], stats["virtual_overrides"]))
    old = None
    if len(sys.argv) > 2:
        old_api = load_api(sys.argv[2])
        old, _, _ = audit(old_api, os.path.basename(sys.argv[2].rstrip("/")))
        old = set((f[0], f[2], f[3].replace(os.path.basename(sys.argv[2].rstrip("/")), label)) for f in old)
        added = sorted(set(api) - set(old_api))
        clash = [c for c in added if c in script_classes]
        print("classes added since %s: %d; of those, same name as one of the game's classes: %s" % (
            os.path.basename(sys.argv[2].rstrip("/")), len(added), clash or "none"))
    n_new = 0
    for rel, line, sev, msg in sorted(findings):
        is_new = old is not None and (rel, sev, msg) not in old
        if is_new:
            n_new += 1
        print("%-5s %-24s %4d  %s%s" % (sev, rel, line, msg, "   [NEW in this version]" if is_new else ""))
    print("findings: %d (errors %d, risks %d, to look at %d)%s" % (
        len(findings), len([f for f in findings if f[2] == "ERROR"]), len([f for f in findings if f[2] == "RISK"]),
        len([f for f in findings if f[2] == "LOOK"]), ("; new in this version: %d" % n_new) if old is not None else ""))


if __name__ == "__main__":
    main()
