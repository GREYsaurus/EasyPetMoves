"""Runs tests/smoke.lua (the addon against a mocked WoW API). Needs: pip install lupa

    python tests/run_tests.py
"""
import os
import sys

try:
    from lupa import lua51 as lupa
except ImportError:  # older lupa builds
    import lupa

import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The game's Lua 5.1 quietly turns an unknown escape like "\F" into "F", so a path written as
# "Fonts\FRIZQT__.TTF" loads fine and only fails later as "Font not set". Catch that here.
BAD_ESCAPE = re.compile(r'(?<!\\)(?:\\\\)*\\([^\\nrtabfv"\'0-9\n])')
bad = []
for folder, _, files in os.walk(os.path.join(ROOT, "EasyPetMoves")):
    for name in files:
        if not name.endswith(".lua"):
            continue
        path = os.path.join(folder, name)
        with open(path, encoding="utf-8") as fh:
            for n, line in enumerate(fh, 1):
                code = line.split("--", 1)[0]
                for s in re.findall(r'"(?:[^"\\]|\\.)*"', code):
                    if BAD_ESCAPE.search(s):
                        bad.append(f"{os.path.relpath(path, ROOT)}:{n}: {s}")
if bad:
    print("ERROR: single backslash in a string (use \\\\ in paths):")
    print("\n".join(bad))
    sys.exit(1)

lua = lupa.LuaRuntime(unpack_returned_tuples=True)
addon_dir = os.path.join(ROOT, "EasyPetMoves").replace("\\", "/")
with open(os.path.join(ROOT, "tests", "smoke.lua"), encoding="utf-8") as f:
    source = f.read()
try:
    lua.execute("local f = assert(loadstring(...)); return f", source)(addon_dir)
except SystemExit:
    raise
except Exception as e:  # a Lua error
    print("ERROR:", e)
    sys.exit(1)
