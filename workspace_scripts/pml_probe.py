#!/usr/bin/env python3
"""List the pymeshlab filters whose names contain any of the given words, with their parameters.

    pml_probe.py decimation texcoord merge
"""
import contextlib
import io
import sys

import pymeshlab

words = sys.argv[1:] or ["decimation"]
names = [n for n in pymeshlab.filter_list() if any(w in n for w in words)]
ms = pymeshlab.MeshSet()
for n in names:
    print("==", n)
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        try:
            pymeshlab.print_filter_parameter_list(n)
        except Exception as exc:  # noqa: BLE001
            print("   (no parameter list:", exc, ")")
    for line in buf.getvalue().splitlines():
        if line.strip():
            print("   ", line[:150])
