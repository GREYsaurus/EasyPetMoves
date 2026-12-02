"""Runs tests/smoke.lua (the addon against a mocked WoW API). Needs: pip install lupa

    python tests/run_tests.py
"""
import os
import sys

try:
    from lupa import lua51 as lupa
except ImportError:  # older lupa builds
    import lupa

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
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
