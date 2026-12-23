#!/usr/bin/env python3
"""v18: one scoped picture per zone with simple stand-ins in the colours of that zone's 8 monsters + a contact sheet.
usage: python3 lightzones.py [prefix] [zone ...]   (uses its own dump file)"""
import sys, os, re, subprocess
import numpy as np
from PIL import Image, ImageDraw
import render as R
prefix = sys.argv[1] if len(sys.argv) > 1 else 'v18_light'
only = [int(x) for x in sys.argv[2:]] or range(1, 19)
R.DUMP = '/tmp/sfm_dump_light.txt'
R.run_dump(R.DUMP)
if not os.path.exists(R.D + '/raster') or os.path.getmtime(R.D + '/raster') < os.path.getmtime(R.D + '/raster.c'):
    subprocess.check_call(['gcc', '-O3', '-march=native', '-o', R.D + '/raster', R.D + '/raster.c', '-lm'])
data = R.parse(R.DUMP); parts = data[0]
for p in parts.values(): R.add_part(p)
cfg = open(R.D + '/../../src/ReplicatedStorage/Shared/Config.luau').read()
zones = re.findall(r'\{ name = "([^"]+)",\s+range.*?palette = \{([^}]*)\}', cfg, re.S)[:18]
def blk(pos, size, hx, k=1.0):
    p = R.Part(); p.cf = np.array([*pos, 1, 0, 0, 0, 1, 0, 0, 0, 1], float); p.size = np.array(size, float)
    p.color = [int(hx[i:i + 2], 16) / 255 * k for i in (0, 2, 4)]; p.tr = 0; p.mat = 'Plastic'; p.shape = 'Block'; p.cls = 'Part'; p.mesh = None
    p.surf = {f: 'Studs' for f in R.FACES}; R.add_part(p)
for b, (nm, pal) in enumerate(zones):
    z = -b * 110 - 78
    for i, hx in enumerate(re.findall(r'[0-9a-f]{6}', pal)):
        x, zz = -21 + i * 6, z - (i % 2) * 9
        for dx in (-1, 1): blk((x + dx, .75, zz), (1.2, 1.5, 1.6), hx, .72)
        blk((x, 3.2, zz), (4, 3.4, 3.4), hx)
        for dx in (-.9, .9): blk((x + dx, 3.8, zz + 1.75), (.7, .9, .1), '101018')
ims = []
for b in only:
    e = (0, 13, -(b - 1) * 110 - 32)
    n = 'zone%02d' % b
    R.render(n, R.look(e, (0, 6, e[2] - 50), 55), *data[:7], W=640, H=360, prefix=prefix)
    fn = os.path.join(R.OUT, '%s_%s.png' % (prefix, n)); im = Image.open(fn).convert('RGB'); os.remove(fn)
    ImageDraw.Draw(im).text((8, 6), '%d %s' % (b, zones[b - 1][0]), fill='white', stroke_width=2, stroke_fill='black'); ims.append(im)
W = 3; sheet = Image.new('RGB', (640 * W, 360 * ((len(ims) + W - 1) // W)))
for i, im in enumerate(ims): sheet.paste(im, (i % W * 640, i // W * 360))
sheet.save(os.path.join(R.OUT, prefix + '_zones.jpg'), quality=88); print('sheet', prefix + '_zones.jpg')
