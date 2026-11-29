#!/usr/bin/env python3
"""Return types and property types the game's scripts rely on: did any change between two Godot
versions? (A method that starts returning Variant would turn `var x := obj.method()` into the
INFERENCE_ON_VARIANT error.)
Usage: audit_types.py <apidocs/NEW> <apidocs/OLD>
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audit_usage import strip  # noqa: E402

SRC = os.environ.get("AUDIT_SRC", "/home/claude/ashroot/src")


def load_types(root):
    out = {}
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
            cls = t.get("name")
            for m in t.findall("./methods/method"):
                r = m.find("return")
                params = [(p.get("type"), p.get("default")) for p in m.findall("param")]
                out[(cls, "method", m.get("name"))] = (r.get("type") if r is not None else "void", params)
            for m in t.findall("./members/member"):
                out[(cls, "property", m.get("name"))] = (m.get("type"), None)
    return out


def main():
    new, old = load_types(sys.argv[1]), load_types(sys.argv[2])
    used = set()
    for d, _, fs in os.walk(SRC):
        for f in fs:
            if f.endswith(".gd"):
                used |= set(re.findall(r"[A-Za-z_]\w*", strip(open(os.path.join(d, f), encoding="utf-8").read())))
    ret_changes, param_changes, compared = [], [], 0
    for key, (otype, oparams) in sorted(old.items()):
        cls, kind, name = key
        if name not in used or key not in new:
            continue
        compared += 1
        ntype, nparams = new[key]
        if ntype != otype:
            ret_changes.append((cls, kind, name, otype, ntype))
        if kind == "method" and oparams is not None:
            o_types = [p[0] for p in oparams]
            n_types = [p[0] for p in nparams]
            if o_types != n_types[:len(o_types)] or len(n_types) < len(o_types):
                param_changes.append((cls, name, o_types, n_types))
            elif any(p[1] is None for p in nparams[len(o_types):]):
                param_changes.append((cls, name, o_types, n_types + ["<- new REQUIRED parameter"]))
    print("engine methods and properties the scripts name, present in both versions: %d" % compared)
    print("return / property type changed: %d" % len(ret_changes))
    for cls, kind, name, o, n in ret_changes:
        print("   %-30s %-9s %-28s %s -> %s" % (cls, kind, name, o, n))
    print("parameter list changed (other than new optional parameters at the end): %d" % len(param_changes))
    for cls, name, o, n in param_changes:
        print("   %s.%s  (%s) -> (%s)" % (cls, name, ", ".join(o), ", ".join(n)))


if __name__ == "__main__":
    main()
