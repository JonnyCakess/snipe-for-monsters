#!/usr/bin/env python3
"""v13 WP1: render the poses written by `ambtest.py --frames` (moved decor, critters, eyes). Particles / beams are
not drawn by this renderer."""
import os, subprocess, sys
import numpy as np
import render as R
os.environ['SFM_AMB_DUMP'] = '1'
subprocess.check_call([sys.executable, os.path.join(R.D, 'bundle.py')])
with open('/tmp/amb_dump.txt', 'w') as f: subprocess.check_call(['/tmp/luau/luau', '/tmp/sfm_render_bundle.luau'], stdout=f)
frames = []
for l in open('/tmp/sfm_amb_frames.txt'):
    t = l.rstrip('\n').split('|')
    if t[0] == '@F': frames.append((t[1], R.fl(t[2]), []))
    elif t[0] == '@P': frames[-1][2].append(t)
for name, cam, moved in frames:
    R.TRIS = []
    parts, guis, bbs, els, grads, children, parent, cls = R.parse('/tmp/amb_dump.txt')
    n = 0
    for t in moved:
        pid = int(t[1])
        if pid in parts: parts[pid].cf = np.array(R.fl(t[2])); n += 1
        else:
            p = R.Part(); p.id = 10**7 + len(parts); p.pid = 0; p.cls = 'Part'; p.shape = ''; p.cf = np.array(R.fl(t[2]))
            p.size = np.array(R.fl(t[3])); p.color = R.fl(t[4]); p.tr = 0.0; p.mat = t[5]; p.mesh = None; p.path = 'ClientAmbience'
            p.top = p.front = ''; p.surf = {k: '' for k in ('Top', 'Front', 'Bottom', 'Back', 'Left', 'Right')}
            parts[p.id] = p; n += 1
    for p in parts.values(): R.add_part(p)
    for g in guis: R.add_surface_gui(g, parts, els, grads, children)
    c = np.array(cam)
    view = (c[0:3], c[3:6], c[6:9], -c[9:12], 62)
    R.render(name, view, parts, guis, bbs, els, grads, children, parent, prefix='v13_ambience')
    print(name, n, 'posed parts')
