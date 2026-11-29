#!/usr/bin/env python3
"""Say which mesh-processing tools this machine has."""
import importlib
import shutil
import sys

print("python", sys.version.split()[0])
for name in ("numpy", "scipy", "trimesh", "pymeshlab", "bpy", "open3d", "fast_simplification", "pyfqmr", "xatlas", "PIL", "meshoptimizer", "pygltflib", "igl"):
    try:
        mod = importlib.import_module(name)
        print(f"  {name:20s} yes  {getattr(mod, '__version__', '')}")
    except Exception as exc:  # noqa: BLE001
        print(f"  {name:20s} no   ({type(exc).__name__})")
for exe in ("blender", "gltfpack", "meshlabserver", "node", "npm", "npx", "gltf-transform"):
    print(f"  {exe:20s} {shutil.which(exe) or '-'}")
