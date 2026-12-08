#!/usr/bin/env python3
"""The self-test of tools/tex_modes.py: does `check` say FAILED when the model textures are not in the GPU format
they ask for?

  python3 tools/ci/tex_modes_test.py

It never reads or writes the project's own textures. For each case it builds a small copy of the project in a
temporary folder (the script itself, data/tex_high_quality.json, a few textures with their .import files and the
imported files they point at), runs the script there and reads its "TEX TEST modes" line. Prints one
"TEX TEST <case>: ... -> ok|FAILED" line per case, then "TEX TEST all", and exits 0 when that says ok.
"""
import importlib.util
import json
import ntpath
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(os.path.dirname(HERE), "tex_modes.py")
LISTED = "hall_Image_0.jpg"          # in the copy's data/tex_high_quality.json: the better format
PLAIN = "crate_Image_0.jpg"
NORMAL = "crate_normal.jpg"

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://fabricated{n}"
path.{fmt}="res://.godot/imported/{name}-0123456789abcdef.{fmt}.ctex"
metadata={{
"imported_formats": ["s3tc_bptc"],
"vram_texture": true
}}

[deps]

source_file="res://assets/props/{name}"
dest_files=["res://.godot/imported/{name}-0123456789abcdef.{fmt}.ctex"]

[params]

compress/mode=2
compress/high_quality={hq}
compress/lossy_quality=0.7
compress/normal_map={normal}
mipmaps/generate=true
mipmaps/limit=-1
process/size_limit={size}
detect_3d/compress_to=0
"""

results = []


def build(root, textures, imported=True):
    """A copy of the project in `root`: textures is [(name, imported format, high_quality, normal_map, size_limit)].
    Without `imported` the textures are there but nothing was imported yet: no .import file, no imported file."""
    os.makedirs(os.path.join(root, "tools"))
    os.makedirs(os.path.join(root, "data"))
    os.makedirs(os.path.join(root, "assets", "props"))
    os.makedirs(os.path.join(root, ".godot", "imported"))
    shutil.copy(SCRIPT, os.path.join(root, "tools", "tex_modes.py"))
    with open(os.path.join(root, "data", "tex_high_quality.json"), "w") as f:
        json.dump([LISTED], f)
    for n, (name, fmt, hq, normal, size) in enumerate(textures):
        with open(os.path.join(root, "assets", "props", name), "wb") as f:
            f.write(b"\xff\xd8 not a picture: the script only reads the .import files")
        if not imported:
            continue
        with open(os.path.join(root, "assets", "props", name + ".import"), "w") as f:
            f.write(IMPORT.format(n=n, name=name, fmt=fmt, hq=hq, normal=normal, size=size))
        with open(os.path.join(root, ".godot", "imported", "%s-0123456789abcdef.%s.ctex" % (name, fmt)), "wb") as f:
            f.write(b"GST2")


def run(root, cmd):
    return run_coded(root, cmd)[0]


def run_coded(root, cmd):
    """What the copy's script printed for `cmd`, and its exit status."""
    done = subprocess.run([sys.executable, os.path.join(root, "tools", "tex_modes.py"), cmd],
                          capture_output=True, text=True)
    return done.stdout, done.returncode


def verdict(out):
    """What the copy's `check` said: "ok", "FAILED", or "no line"."""
    m = re.findall(r"^TEX TEST modes: .* -> (ok|FAILED)$", out, re.M)
    return m[-1] if m else "no line"


def case(name, good, detail):
    results.append(good)
    print("TEX TEST %s: %s -> %s" % (name, detail, "ok" if good else "FAILED"))


def in_copy(textures, steps):
    """Build a copy, run the given commands in it, return what each printed."""
    root = tempfile.mkdtemp(prefix="tex_modes_test_")
    try:
        build(root, textures)
        return [run(root, s) for s in steps]
    finally:
        shutil.rmtree(root)


# 1. every texture imported as it asks: the listed one in the better format (bptc), the rest in the plain one
#    (s3tc), the normal map marked as one, no size limit. `check` must say ok, or the cases below prove nothing.
good = [(LISTED, "bptc", "true", "0", "0"), (PLAIN, "s3tc", "false", "0", "0"), (NORMAL, "s3tc", "false", "1", "0")]
said = verdict(in_copy(good, ["check"])[0])
case("imported", said == "ok", "three textures imported as they ask: check says %s" % said)

# 2. a fresh copy after the first import: every texture plain (s3tc), the listed one not yet asking for the better
#    format, the normal map not yet marked. `apply` sets what each must ask for; until the second import their
#    imported files are still the old ones, so `check` must say FAILED.
fresh = [(LISTED, "s3tc", "false", "0", "0"), (PLAIN, "s3tc", "false", "0", "0"), (NORMAL, "s3tc", "false", "0", "0")]
before, applied, after = in_copy(fresh, ["check", "apply", "check"])
set_line = applied.strip().splitlines()[-1] if applied.strip() else "nothing"
case("stale", verdict(before) == "FAILED" and verdict(after) == "FAILED",
     "before apply check says %s; apply says '%s'; after apply, before the second import, check says %s"
     % (verdict(before), set_line, verdict(after)))

# 3. imported as it asks, but cut down to 1024 pixels: a smaller texture than the model was made with
small = [(LISTED, "bptc", "true", "0", "0"), (PLAIN, "s3tc", "false", "0", "1024"), (NORMAL, "s3tc", "false", "1", "0")]
said = verdict(in_copy(small, ["check"])[0])
case("size_limit", said == "FAILED", "one texture with process/size_limit=1024: check says %s" % said)

# 4. nothing imported yet: the textures are there, no .import file beside them. `apply` can set nothing, so it must
#    not end as if it had: exit 1, its last line ending "-> FAILED".
root = tempfile.mkdtemp(prefix="tex_modes_test_")
try:
    build(root, good, imported=False)
    out, code = run_coded(root, "apply")
finally:
    shutil.rmtree(root)
last = out.strip().splitlines()[-1] if out.strip() else "nothing"
case("apply_unimported", code == 1 and last.endswith("-> FAILED"),
     "three textures without an .import file: apply exits %d, says '%s'" % (code, last))

# 5. no model texture at all (the models were never fetched): `apply` has nothing to set and must say so: exit 1,
#    its last line ending "-> FAILED" and saying there are no model textures.
root = tempfile.mkdtemp(prefix="tex_modes_test_")
try:
    build(root, [])
    out, code = run_coded(root, "apply")
finally:
    shutil.rmtree(root)
last = out.strip().splitlines()[-1] if out.strip() else "nothing"
case("apply_no_models", code == 1 and last.endswith("-> FAILED") and "no model textures" in last,
     "a project without models: apply exits %d, says '%s'" % (code, last))

# 6. --prune-cache on Windows: the paths in an .import file use "/", the project's path "\". The function that
#    decides whether a file may be pruned, with ntpath in place of os.path, must say yes for an imported file and
#    no for a file outside .godot/imported.
win_root = "C:\\Games\\ashroot"
inside = ntpath.join(win_root, ".godot/imported/crate_Image_0.jpg-0123456789abcdef.s3tc.ctex")
outside = ntpath.join(win_root, "assets/props/crate_Image_0.jpg")
try:
    spec = importlib.util.spec_from_file_location("tex_modes_under_test", SCRIPT)
    tex_modes = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(tex_modes)
    said_in = tex_modes.may_prune(inside, win_root, ntpath)
    said_out = tex_modes.may_prune(outside, win_root, ntpath)
    detail = "may_prune says %s for %s and %s for %s" % (said_in, inside, said_out, outside)
except Exception as e:  # the function missing or failing is this case's FAILED, not the end of the test
    said_in = said_out = None
    detail = "may_prune could not be asked: %s: %s" % (type(e).__name__, e)
case("prune_mixed", said_in is True and said_out is False, detail)

failed = results.count(False)
print("TEX TEST all: %d run, %d failed -> %s" % (len(results), failed, "ok" if failed == 0 else "FAILED"))
sys.exit(0 if failed == 0 else 1)
