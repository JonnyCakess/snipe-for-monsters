#!/usr/bin/env python3
"""v18 props: python3 run.py   lane (harmless, clear sight, counts), import path, triangles and draw calls down the lane"""
import os, sys, re, subprocess
import world as W
os.environ.pop('NODRESS', None); bad = 0
o = W.bundle(W.rd(W.D + '/lane.luau'), name='lane'); print(o.strip()); bad += 'LANE FAILS 0' not in o
if os.path.exists(W.D + '/import.luau'):
    out = W.TMP + '/import.luau'; subprocess.run([sys.executable, W.R + '/tests/mesh/bundle.py', W.D + '/import.luau', out], check=True)
    r = subprocess.run([W.LUAU, out], capture_output=True, text=True); print((r.stdout + r.stderr).strip()); bad += 'PROP IMPORT FAILS 0' not in r.stdout
subprocess.run([sys.executable, W.D + '/budget.py']) if os.path.exists(W.D + '/budget.py') else None
sys.exit(1 if bad else 0)
