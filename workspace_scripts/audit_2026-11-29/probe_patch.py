#!/usr/bin/env python3
"""Audit probe: in the leftover test copy of the game ONLY (/home/claude/accept/ASHROOT), make every still also
print what the renderer was asked to draw: triangles, draw calls, objects, video memory (textures, buffers).
The main project is not touched.
"""
import sys

path = "/home/claude/accept/ASHROOT/src/core/AutoBot.gd"
src = open(path).read()
if "PERF " in src:
    print("already patched")
    sys.exit(0)
old = '\t\tsay("shot " + path)\n'
new = old + (
    '\t\tsay("PERF %s prims=%d draws=%d objects=%d vmem=%.0f tex=%.0f buf=%.0f static=%.0f" % [tag,\n'
    '\t\t\tint(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),\n'
    '\t\t\tint(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),\n'
    '\t\t\tint(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),\n'
    '\t\t\tPerformance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,\n'
    '\t\t\tPerformance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,\n'
    '\t\t\tPerformance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,\n'
    '\t\t\tPerformance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])\n'
)
if src.count(old) != 1:
    raise SystemExit(f"anchor found {src.count(old)} times; nothing written")
open(path, "w").write(src.replace(old, new))
print("patched", path)
