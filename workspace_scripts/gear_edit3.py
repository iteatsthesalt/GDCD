#!/usr/bin/env python3
"""RigLabPanel.gd (staged): a button that dresses the playable being on the stage in each form of its armour."""
PATH = "/home/claude/stage/src/ui/RigLabPanel.gd"
src = open(PATH).read()

a = '''var _spin_btn: Button
'''
b = '''var _spin_btn: Button
var _armour_btn: Button
'''
assert src.count(a) == 1
src = src.replace(a, b)

a = '''	lv.add_child(_spin_btn)
'''
b = '''	lv.add_child(_spin_btn)
	# a playable being can be dressed in each form of its armour, or shown bare
	_armour_btn = UI.button("", func():
		lab.set_armour((lab.armour + 1) % (Gear.FORMS + 1))
		_sync(), 20, 380)
	lv.add_child(_armour_btn)
'''
assert src.count(a) == 1
src = src.replace(a, b)

a = '''	_recipe.text = lab.recipe()
'''
b = '''	_recipe.text = lab.recipe()
	var being := lab.being_shown()
	_armour_btn.disabled = being == ""
	if being == "":
		_armour_btn.text = "Armour: playable beings only"
	elif lab.armour == 0:
		_armour_btn.text = "Armour: off (the bare body)"
	else:
		_armour_btn.text = "Armour: %s %s" % [Gear.SETS[being]["forms"][lab.armour - 1], Gear.ROMAN[lab.armour - 1]]
		_armour_btn.add_theme_color_override("font_color", Gear.form_color(being, lab.armour))
'''
assert src.count(a) == 1
src = src.replace(a, b)
open(PATH, "w").write(src)
print("ok")
