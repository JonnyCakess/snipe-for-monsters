#!/usr/bin/env python3
"""runs test_dice3d.luau (Dice3D unit test) through the GUI mock bundle"""
import sys, os, subprocess
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'gui'))
import gui_render as G
path = G.bundle('/home/claude/sfm/src', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'test_dice3d.luau'), 1280, 720, 'rich', False)
r = subprocess.run([G.LUAU, path], capture_output=True, text=True)
print(r.stdout[-3000:], r.stderr[-3000:])
sys.exit(0 if 'fails=0 ' in r.stdout else 1)
