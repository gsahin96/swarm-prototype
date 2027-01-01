"""Builds the game's models with Blender:

  blender -b --factory-startup -P tools/models/build.py -- <folder> [name ...]

Without names it builds everything. Then, inside game/, turn the folder into Godot resources:

  godot --headless --path . --script res://tools/bake_models.gd -- <folder>
"""
import importlib
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

args = sys.argv[sys.argv.index("--") + 1:]
out, wanted = args[0], args[1:]
os.makedirs(out, exist_ok=True)
for module in ("monsters", "heroes", "newcomers", "places", "things", "sites", "wild", "skins", "kin", "rulers", "realms", "realms_land"):
    if not os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), module + ".py")):
        continue
    for make in importlib.import_module(module).ALL:
        if wanted and make.__name__ not in wanted and module not in wanted:
            continue
        start = time.time()
        done = make()
        for m in done if isinstance(done, list) else [done]:
            m.write(os.path.join(out, m.name + ".swm"))
        print("  %.1f s" % (time.time() - start))
