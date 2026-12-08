#!/usr/bin/env python3
"""Model textures in GPU formats.

Godot writes each model's textures beside its .glb when it imports the model. It switches a texture to a GPU
format only when it sees it in the editor's 3D view, and this game is built in code, so they all stayed
lossless: every one went to the graphics card uncompressed (3.7 GB of video memory in the town, measured on
29 November 2026; 1.2 GB with GPU formats).

  python3 tools/tex_modes.py apply [--prune-cache]
      Set every model texture's import settings: GPU format, mipmaps, normal maps marked as normal maps, no size
      limit.
      With --prune-cache, also remove the old imported copies of the textures it changed, so the import
      cache does not keep both (only files in .godot/imported itself, on Windows too). Then run a Godot import:
      godot --headless --path . --import
      Ends with  TEX set: <n> changed... -> ok|FAILED : FAILED, exit 1, when a model texture has no .import file
      (the project was not imported yet: there is nothing of it to set), and when there is no model texture at all
      (the models are not there).
  python3 tools/tex_modes.py check
      Prints  TEX TEST modes: <n> model textures, <k> not in a GPU format -> ok|FAILED  and exits 0 or 1.
      It reads the settings and what Godot imported: a listed name must be imported in the better format and
      every other name in the plain one, so after `apply` it says FAILED until the second import is done. It
      cannot tell a normal map imported as a colour map from the .import file; tools/ci/tex_quality.gd reads the
      imported textures themselves and does.
      Its own test: python3 tools/ci/tex_modes_test.py

project.godot carries the same settings as import defaults ([importer_defaults] texture), so a fresh copy of
the project already imports GPU formats. On a fresh copy `apply` only has to mark the normal maps, and the
second import redoes just those.

Names listed in data/tex_high_quality.json (an array of file names) get the better format, at twice the size.
A model texture is any .png or .jpg in assets/chars or assets/props.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ("assets/chars", "assets/props")
HQ_LIST = os.path.join(ROOT, "data", "tex_high_quality.json")


def model_textures():
    out = []
    for folder in FOLDERS:
        full = os.path.join(ROOT, folder)
        if not os.path.isdir(full):
            continue
        for name in sorted(os.listdir(full)):
            if name.lower().endswith((".png", ".jpg", ".jpeg")):
                out.append(os.path.join(full, name))
    return out


def high_quality_names():
    if not os.path.exists(HQ_LIST):
        return set()
    return set(json.load(open(HQ_LIST)))


def is_normal(path):
    return os.path.splitext(os.path.basename(path))[0].endswith("_normal")


def wanted(path, hq):
    """The settings a model texture must have, as (key, test, value to write)."""
    normal = is_normal(path)
    return [
        ("compress/mode", lambda v: v == "2", "2"),
        ("mipmaps/generate", lambda v: v == "true", "true"),
        ("detect_3d/compress_to", lambda v: v == "0", "0"),
        # 1 = a normal map; 0 (detect) and 2 (no) both mean "not a normal map" outside the editor
        ("compress/normal_map", (lambda v: v == "1") if normal else (lambda v: v in ("0", "2")), "1" if normal else "0"),
        ("compress/high_quality", (lambda v: v == "true") if os.path.basename(path) in hq else (lambda v: v == "false"),
         "true" if os.path.basename(path) in hq else "false"),
        # 0 = the size the model was made with; any other number cuts the texture down
        ("process/size_limit", lambda v: v == "0", "0"),
    ]


def gpu_format(path, hq):
    """The imported file a model texture must have, by the key Godot writes for it in the .import file: the better
    format (BPTC) for a name listed in data/tex_high_quality.json, the plain one (S3TC) for every other."""
    return "bptc" if os.path.basename(path) in hq else "s3tc"


def read_settings(text):
    return dict(re.findall(r"^([a-z0-9_/]+)=(.*)$", text, re.M))


def cache_files(text):
    """The imported copies an .import file points at, as paths on disk."""
    found = set(re.findall(r'"res://(\.godot/imported/[^"]+)"', text))
    out = []
    for rel in found:
        out.append(os.path.join(ROOT, rel))
        base = re.sub(r"\.(s3tc|bptc|etc2|astc)\.ctex$|\.ctex$", "", rel)
        out.append(os.path.join(ROOT, base + ".md5"))
    return out


def may_prune(path, root, pathmod=os.path):
    """Whether `path` is an imported file of the project in `root`, so that --prune-cache may remove it: it must lie
    in <root>/.godot/imported itself. The paths an .import file names use "/", and on Windows the project's path
    uses "\\", so both sides are normalised before they are compared (`pathmod` is os.path; the test passes ntpath)."""
    def norm(p):
        return pathmod.normcase(pathmod.normpath(p))
    return norm(pathmod.dirname(pathmod.normpath(path))) == norm(pathmod.join(root, ".godot", "imported"))


def apply(prune):
    hq = high_quality_names()
    texs = model_textures()
    if not texs:
        # no model was fetched (tools/get_models.sh): there is nothing to set, and the step is not done
        print("TEX set: no model textures in %s (the models are not there: fetch them, then import) -> FAILED"
              % " or ".join(FOLDERS))
        return 1
    changed = pruned = missing = 0
    for tex in texs:
        imp = tex + ".import"
        if not os.path.exists(imp):
            missing += 1
            continue
        text = open(imp).read()
        have = read_settings(text)
        new = text
        for key, ok, value in wanted(tex, hq):
            if key in have and not ok(have[key]):
                new = re.sub(r"^%s=.*$" % re.escape(key), "%s=%s" % (key, value), new, flags=re.M)
        if new != text:
            if prune:
                for f in cache_files(text):
                    if os.path.exists(f) and may_prune(f, ROOT):
                        os.remove(f)
                        pruned += 1
            open(imp, "w").write(new)
            changed += 1
    # a texture without an .import file was never imported: there is nothing of it to set, so the step is not done
    print("TEX set: %d changed%s%s -> %s" % (changed, ", %d old imported files removed" % pruned if prune else "",
                                              ", %d textures without an .import file (import the project first)" % missing if missing else "",
                                              "FAILED" if missing else "ok"))
    return 1 if missing else 0


def check():
    hq = high_quality_names()
    texs = model_textures()
    bad = []
    for tex in texs:
        imp = tex + ".import"
        if not os.path.exists(imp):
            bad.append((tex, "no .import file"))
            continue
        text = open(imp).read()
        have = read_settings(text)
        wrong = [key for key, ok, _ in wanted(tex, hq) if key not in have or not ok(have[key])]
        if wrong:
            bad.append((tex, "settings: " + ", ".join(wrong)))
            continue
        # What Godot imported, not what the settings ask for: after `apply` the settings are right at once, but
        # the imported files stay the old ones until the next import.
        imported = dict(re.findall(r'^path\.(s3tc|bptc)="res://([^"]+)"', text, re.M))
        want = gpu_format(tex, hq)
        if not imported:
            bad.append((tex, "not imported in a GPU format yet"))
        elif set(imported) != {want}:
            bad.append((tex, "imported as %s, asks for %s: import again" % ("+".join(sorted(imported)), want)))
        elif not os.path.exists(os.path.join(ROOT, imported[want])):
            bad.append((tex, "its imported file is missing"))
    for tex, why in bad[:5]:
        print("  %s: %s" % (os.path.relpath(tex, ROOT), why))
    if len(bad) > 5:
        print("  ... and %d more" % (len(bad) - 5))
    ok = bool(texs) and not bad
    print("TEX TEST modes: %d model textures, %d not in a GPU format -> %s" % (len(texs), len(bad), "ok" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "apply":
        sys.exit(apply("--prune-cache" in sys.argv[2:]))
    elif cmd == "check":
        sys.exit(check())
    else:
        print(__doc__)
        sys.exit(2)
