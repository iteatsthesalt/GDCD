#!/usr/bin/env python3
"""GearRules.gd: a test function and its local variable shared the name `rig`; a lambda had a default argument.
Rename them (staged copy)."""
import re

PATH = "/home/claude/stage/src/core/GearRules.gd"
src = open(PATH).read()
src = src.replace("static func rig(bot) -> void:", "static func drawn(bot) -> void:")
src = src.replace('"rig": rig, "temper"', '"rig": drawn, "temper"')
src = src.replace("var rig := hero.gear_rig", "var gr := hero.gear_rig")
src = re.sub(r"\brig\.(count_drawn|hanging|shown|_parts|has_blade)", r"gr.\1", src)
old_lambda = '''	var by_text := func(prefix: String, nth: int = 0):
		var seen := 0
		for b in buttons:
			if String((b as Button).text).begins_with(prefix):
				if seen == nth:
					return b
				seen += 1
		return null
'''
new_lambda = '''	var by_text := func(prefix: String):
		for b in buttons:
			if String((b as Button).text).begins_with(prefix):
				return b
		return null
'''
assert old_lambda in src
src = src.replace(old_lambda, new_lambda)
open(PATH, "w").write(src)
left = [ln for ln in src.split("\n") if re.search(r"\brig\b", ln) and "gear_rig" not in ln.replace("hero.gear_rig", "")]
print("lines still saying rig:", len(left))
for ln in left[:12]:
    print("   ", ln.strip()[:150])
