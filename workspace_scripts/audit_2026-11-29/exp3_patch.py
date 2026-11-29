#!/usr/bin/env python3
"""Experiment 3, TEST COPY ONLY: let three environment variables switch the cheaper shadow settings on,
so the load probe can measure what each one saves. With none of them set the game behaves as before.

  ASH_SUN_SPLITS=2    the sun's shadow in 2 cascades instead of 4
  ASH_SUN_DIST=<m>    the sun's shadow reach (60 today)
  ASH_LANTERN=dual    the hero's lantern shadow as two half-spheres instead of a six-sided cube
  ASH_LANTERN=off     no lantern shadow
  ASH_LAMPS=dual      the town's shadow-casting lamps as two half-spheres
"""
import sys

ROOT = "/home/claude/accept/ASHROOT"
if not ROOT.startswith("/home/claude/accept/"):
    sys.exit("refusing: not the test copy")

EDITS = [
    ("src/world/Level.gd",
     "\tsun.shadow_blur = 1.5\n",
     "\tif OS.get_environment(\"ASH_SUN_SPLITS\") == \"2\":\n"
     "\t\tsun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS\n"
     "\tif OS.get_environment(\"ASH_SUN_DIST\") != \"\":\n"
     "\t\tsun.directional_shadow_max_distance = float(OS.get_environment(\"ASH_SUN_DIST\"))\n"),
    ("src/actors/Hero.gd",
     "\tlantern.shadow_enabled = int(Save.settings.get(\"quality\", 2)) >= 2\n",
     "\tif OS.get_environment(\"ASH_LANTERN\") == \"dual\":\n"
     "\t\tlantern.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID\n"
     "\telif OS.get_environment(\"ASH_LANTERN\") == \"off\":\n"
     "\t\tlantern.shadow_enabled = false\n"),
    ("src/world/Hub.gd",
     "\tl.shadow_enabled = shadows and int(Save.settings.get(\"quality\", 2)) >= 2\n",
     "\tif OS.get_environment(\"ASH_LAMPS\") == \"dual\":\n"
     "\t\tl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID\n"),
]

for rel, anchor, extra in EDITS:
    path = "%s/%s" % (ROOT, rel)
    src = open(path).read()
    if "ASH_" in src and extra in src:
        print("already patched:", rel)
        continue
    if src.count(anchor) != 1:
        sys.exit("anchor not found exactly once in %s (%d)" % (rel, src.count(anchor)))
    open(path, "w").write(src.replace(anchor, anchor + extra))
    print("patched:", rel)
