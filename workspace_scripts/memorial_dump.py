#!/usr/bin/env python3
"""Print the Memorial entries (who died, how, where) from the self-play test save."""
import json
import os
import sys

path = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(
    "~/.local/share/godot/app_userdata/ASHROOT/ashroot_autotest.json")
d = json.load(open(path))
mem = d.get("memorial", [])
print("%s: %d memorial entries" % (os.path.basename(path), len(mem)))
for m in mem[:8]:
    print("  %-12s lvl %-3s cause=%-10s killer=%-28s where=%s" % (
        m.get("name"), m.get("level"), m.get("cause"), m.get("killer"), m.get("where")))
