#!/usr/bin/env python3
"""Audit probe, second form (TEST COPY only): the PERF line also says how many of the triangles are drawn for the
view itself and how many again for shadows."""
path = "/home/claude/accept/ASHROOT/src/core/AutoBot.gd"
src = open(path).read()
old_head = '\t\tsay("PERF %s prims=%d draws=%d objects=%d vmem=%.0f tex=%.0f buf=%.0f static=%.0f" % [tag,\n'
new_head = ('\t\tvar vp := get_viewport()\n'
            '\t\tsay("PERF %s view=%d shadow=%d prims=%d draws=%d objects=%d vmem=%.0f tex=%.0f buf=%.0f static=%.0f" % [tag,\n'
            '\t\t\tvp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),\n'
            '\t\t\tvp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),\n')
if "view=%d shadow=%d" in src:
    print("already in the second form")
elif src.count(old_head) == 1:
    open(path, "w").write(src.replace(old_head, new_head))
    print("patched to the second form")
else:
    raise SystemExit("anchor not found; nothing written")
