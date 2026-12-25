#!/usr/bin/env python3
"""mk.py SRC DRIVER OUT.luau  (bundle = tests/tutorial/bundle.py + film.luau + driver)"""
import sys, os, subprocess
H=os.path.dirname(os.path.abspath(__file__))+'/'; R=os.path.abspath(H+'../../..')
src, drv, out = sys.argv[1:4]
w='/tmp/guifilm/walls.luau'
if not os.path.exists(w): subprocess.check_call(['python3', R+'/tests/tutorial/world.py', '/tmp/guifilm/world.txt', w])
subprocess.check_call(['python3', R+'/tests/tutorial/bundle.py', out, w, H+'film.luau', drv], env=dict(os.environ, SFM_TUT_SRC=src, THUMBS=os.environ.get('THUMBS','1')))
