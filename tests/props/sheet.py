#!/usr/bin/env python3
"""contact sheet of a zone's props: Blender meshes in the back row, block versions in front.
usage: sheet.py <out folder> zone [zone ...]   (prints triangles and parts per prop)"""
import sys, os, subprocess, struct, math
import numpy as np
from world import *
import render as Q
out = sys.argv[1]; Z = [int(z) for z in sys.argv[2:]]
TAIL = '''for b, list in pairs(MODS.PropKit.List) do local x = 0
 for i, d in ipairs(list) do x += d.w / 2 + 1.5 local f = Instance.new("Folder") f.Name = b .. "_" .. d.name
  local n = MODS.PropKit.Blocks(b, d, f, CFrame.new(x, 0, b * 1000), 1) print("Y|" .. b .. "|" .. d.name .. "|" .. d.kind .. "|" .. x .. "|" .. n .. "|" .. d.w .. "|" .. d.d) x += d.w / 2 + 1.5 end end
MODS.PlotService = { Init = function() end }
''' + rd(RD + '/dump.luau')
s = bundle(TAIL, name='sheet'); open(TMP + '/sheet.txt', 'w').write(s)
parts = Q.parse(TMP + '/sheet.txt')[0]; I = [l.split('|') for l in s.splitlines() if l.startswith('Y|')]
for z in Z:
    Q.TRIS.clear(); rows = [t for t in I if int(t[1]) == z]
    for p in parts.values():
        if abs(p.cf[2] - z * 1000) < 100: p.cf[2] -= z * 1000; Q.add_part(p)
    g = Q.Part(); g.cls = 'Part'; g.shape = ''; g.cf = np.array([30, -.5, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1.]); g.size = np.array([160, 1, 90]); g.color = [.45, .62, .35]; g.tr = 0; g.mat = ''; g.mesh = None; g.surf = {}; Q.add_part(g)
    A = [np.array(Q.TRIS, np.float32)]; W = float(rows[-1][4]) + 8
    for t in rows:
        pp = [p for p in parts.values() if p.path.split(':')[0].split('/')[-1] == '%d_%s' % (z, t[2])]; x = float(t[4])
        f = R + '/models/props/Z%02d_%s.glb' % (z, t[2]); lo = np.array([9e9] * 3); hi = -lo
        for p in pp:
            e = sum(abs(p.cf[3 + 3 * i:6 + 3 * i]) * p.size[i] / 2 for i in range(3)); lo = np.minimum(lo, p.cf[:3] - e); hi = np.maximum(hi, p.cf[:3] + e)
        d = hi - lo; msg = 'blocks %2s  %.1f x %.1f x %.1f' % (t[5], d[0], d[2], d[1])
        if os.path.exists(f):
            T, C = glb(f); q = T.reshape(-1, 3); m = q.max(0) - q.min(0); msg += '   mesh %4d tris  %.1f x %.1f x %.1f' % (len(T), m[0], m[2], m[1])
            if len(T) > {'S': 400, 'M': 1200, 'L': 3000}[t[3]]: msg += ' !!! OVER'
            a = np.zeros((len(T), 20), np.float32); a[:, :9] = (T + np.array([x, 0, 0])).reshape(-1, 9); a[:, 9:12] = C; a[:, 12] = 1; A.append(a)
        print('Z%02d %-14s %s %s' % (z, t[2], t[3], msg))
    from PIL import Image
    cam = Q.look((W * .40, 17, -W * .66), (W * .5 - 1.5, 6, 0), 46); eye, Rt, U, F, fov = cam
    W_, H_, ss = 1300, 560, 2; sun = np.array([0.45, 0.8, -0.45]); sun /= np.linalg.norm(sun); fn = TMP + '/s%d.bin' % os.getpid(); im = Image.new('RGB', (W_, H_ * 2))
    ground = A[0][-12:]
    for i, tr in enumerate((A[0], np.concatenate([ground] + A[1:]))):
        with open(fn, 'wb') as f:
            f.write(struct.pack('<26f', W_ * ss, H_ * ss, *eye, *Rt, *U, *F, math.tan(math.radians(fov) / 2), *sun, .36, .62, .95, .72, .85, .98, 1400., 1.)); f.write(struct.pack('<i', len(tr))); f.write(tr.tobytes())
        subprocess.check_call([RD + '/raster', fn, fn + '.ppm']); im.paste(Image.open(fn + '.ppm').resize((W_, H_), Image.LANCZOS), (0, i * H_))
    im.save('%s/zone%02d.png' % (out, z)); os.remove(fn); os.remove(fn + '.ppm')
