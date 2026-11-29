#!/usr/bin/env python3
"""Lab search reads the new facets; the lab test checks them; the fxdump scene writes the library out."""
import sys

ROOT = "/home/claude/ashroot/"
EDITS = {
    "src/ui/FxLabPanel.gd": [
        ("\tvar hay := (\"%s %s %s %s %s\" % [id.replace(\"_\", \" \"), String(e[\"name\"]), String(e[\"cat\"]), String(e[\"use\"]), FxLib.describe(id)]).to_lower()\n",
         "\tvar hay := (\"%s %s %s %s %s %s\" % [id.replace(\"_\", \" \"), String(e[\"name\"]), String(e[\"cat\"]), String(e[\"use\"]), FxLib.describe(id),\n"
         "\t\tFxLib.facet_lines(id)]).to_lower()\n"),
    ],
    "src/core/FxRules.gd": [
        ("\tvar parts := panel._parts.text\n\tpanel.tint_i = 2\n",
         "\tvar parts := panel._parts.text\n"
         "\t# the six facets: what it is made of, what it takes, where it is used, what it needs, what it costs, where it draws\n"
         "\tvar facets := panel._facets.text\n"
         "\tvar takes: Array = FxLib.params(\"fire_explosion\")\n"
         "\tvar needs: Dictionary = FxLib.deps(\"fire_explosion\")\n"
         "\tvar slash_takes: Array = FxLib.params(\"slash\")\n"
         "\tvar marked := 0\n"
         "\tvar odd: Array = []\n"
         "\tfor id in FxLib.all():\n"
         "\t\tvar dd: Dictionary = FxLib.deps(id)\n"
         "\t\tif (dd[\"systems\"] as Array).has(\"decals\"):\n"
         "\t\t\tmarked += 1\n"
         "\t\t\tif not String(FxLib.renderers(id)[\"compatibility\"]).begins_with(\"without\"):\n"
         "\t\t\t\todd.append(\"%s leaves a mark but claims Compatibility whole\" % id)\n"
         "\t\tfor k in FxLib.params(id):\n"
         "\t\t\tif not FxLib.PARAM_HELP.has(k):\n"
         "\t\t\t\todd.append(\"%s takes unknown %s\" % [id, k])\n"
         "\t\tfor child in dd[\"effects\"]:\n"
         "\t\t\tif not FxLib.has(String(child)):\n"
         "\t\t\t\todd.append(\"%s chains to unknown %s\" % [id, child])\n"
         "\t\tfor s in dd[\"sprites\"] + dd[\"marks\"]:\n"
         "\t\t\tif not ResourceLoader.exists(FxParts.TEX_DIR + String(s).trim_suffix(\"0-7\") + (\"3\" if String(s).ends_with(\"0-7\") else \"\") + \".png\"):\n"
         "\t\t\t\todd.append(\"%s needs a picture that is not there: %s\" % [id, s])\n"
         "\tpanel.search(\"decals\")\n"
         "\tawait bot._frames(1)\n"
         "\tvar by_need := panel.shown.size()\n"
         "\tpanel.search(\"\")\n"
         "\tawait bot._frames(1)\n"
         "\tvar back = JSON.parse_string(JSON.stringify(FxLib.library()))\n"
         "\tvar whole: bool = back is Dictionary and (back[\"effects\"] as Array).size() == total and (back[\"statuses\"] as Array).size() == Status.DEFS.size()\n"
         "\tif whole:\n"
         "\t\tfor e in back[\"effects\"]:\n"
         "\t\t\tfor k in [\"components\", \"parameters\", \"trigger\", \"dependencies\", \"cost\", \"renderers\"]:\n"
         "\t\t\t\tif not (e as Dictionary).has(k) or (k == \"trigger\" and String(e[k]) == \"\"):\n"
         "\t\t\t\t\todd.append(\"%s has no %s\" % [String(e[\"id\"]), k])\n"
         "\tif not facets.contains(\"Takes:\") or not facets.contains(\"Needs:\") or not facets.contains(\"Draws in:\") or not takes.has(\"scale\") or not takes.has(\"quiet\") \\\n"
         "\t\t\tor (needs[\"sounds\"] as Array).is_empty() or (needs[\"sprites\"] as Array).is_empty() or not slash_takes.has(\"reverse\") or slash_takes.has(\"to\") \\\n"
         "\t\t\tor marked < 10 or by_need != marked or not whole or not odd.is_empty():\n"
         "\t\tbad.append(\"facets: panel '%s'; an explosion takes %s and needs %s; a sword arc takes %s; %d leave marks, search by need finds %d; written out whole %s; %s\" % [\n"
         "\t\t\tfacets.replace(\"\\n\", \" / \").substr(0, 90), str(takes), str(needs), str(slash_takes), marked, by_need, str(whole), \"; \".join(odd.slice(0, 5))])\n"
         "\tpanel.tint_i = 2\n"),
        ("search finds thunder (%d) and explosions by their sound (%d); picking one plays it and lists its parts; Rig Lab and back%s\" % [\n"
         "\t\teverything, by_cat, FxLib.CATS.size(), thunder.size(), booms, ",
         "search finds thunder (%d), explosions by their sound (%d) and the %d that leave a mark; picking one plays it and lists its parts, what it takes, needs and where it draws; the library writes out whole; Rig Lab and back%s\" % [\n"
         "\t\teverything, by_cat, FxLib.CATS.size(), thunder.size(), booms, marked, "),
    ],
    "src/core/AutoBot.gd": [
        ("\t\t\"fxshow\":\n",
         "\t\t\"fxdump\":\n"
         "\t\t\t# the whole effects library written out as data, for other tools and other engines\n"
         "\t\t\tvar lib := FxLib.library()\n"
         "\t\t\tvar path := \"res://tools/effects_library.json\"\n"
         "\t\t\tvar f := FileAccess.open(path, FileAccess.WRITE)\n"
         "\t\t\tif f == null:\n"
         "\t\t\t\tsay(\"FX TEST dump: cannot write %s -> FAILED\" % path)\n"
         "\t\t\telse:\n"
         "\t\t\t\tf.store_string(JSON.stringify(lib, \" \") + \"\\n\")\n"
         "\t\t\t\tf.close()\n"
         "\t\t\t\tvar text := FileAccess.get_file_as_string(path)\n"
         "\t\t\t\tvar back = JSON.parse_string(text)\n"
         "\t\t\t\tvar whole: bool = back is Dictionary and (back[\"effects\"] as Array).size() == FxLib.all().size()\n"
         "\t\t\t\tsay(\"FX TEST dump: %d effects in %d groups and %d statuses written to %s (%d KB) -> %s\" % [(lib[\"effects\"] as Array).size(),\n"
         "\t\t\t\t\t(lib[\"groups\"] as Array).size(), (lib[\"statuses\"] as Array).size(), path, text.length() / 1024, \"ok\" if whole else \"FAILED\"])\n"
         "\t\t\"fxshow\":\n"),
    ],
}
total = 0
for rel, edits in EDITS.items():
    src = open(ROOT + rel, encoding="utf-8").read()
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit("%s: edit matches %d times: %r" % (rel, n, old[:100]))
        src = src.replace(old, new)
        total += 1
    open(ROOT + rel, "w", encoding="utf-8").write(src)
print("applied %d edits" % total)
