#!/usr/bin/env python3
"""v23 weekly boss over the real lane. usage: flock /tmp/sfm_render.lock boss_view.py OUT.png [boss numbers 1..18]"""
import sys, os, math, re
D = os.path.dirname(os.path.abspath(__file__)); f = D + '/tutorial/storyboard.py'
s = open(f).read()
out = sys.argv[1]; bosses = [int(x) for x in sys.argv[2:]] or [1, 18]
i, j, k = s.index("open(TMP + '/arg.luau'"), s.index("fl = lambda s:"), s.index("frames, cur = [], None")
k2 = s.index("NID = [10 ** 7]"); e = s.index("ims = []\nfor fr in frames")
sys.argv = [f, 'pc']
g = {'__file__': f, '__name__': 'x'}
exec(compile(s[:i] + s[j:k] + s[k2:e], f, 'exec'), g)
import numpy as np
from PIL import Image
g['print'] = print
src = open(D + '/../../src/StarterPlayer/StarterPlayerScripts/Client/BossShow.luau').read()
cfg = open(D + '/../../src/ReplicatedStorage/Shared/Config.luau').read()
P = [float(x) for x in re.search(r'pos = Vector3.new\(([^)]*)\)', cfg).group(1).split(',')]; H = float(re.search(r'height = (\d+), width', cfg).group(1))
slabs = [[float(x) for x in m[0].split(',')] + [m[1]] for m in re.findall(r'\tadd\(([-\d., ]+), (\w+)\)', src)]
def cam(eye, look):
    eye = np.array(eye, float); fw = np.array(look, float) - eye; fw /= np.linalg.norm(fw)
    r = np.cross(fw, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, fw)
    return list(eye) + list(r) + list(u) + list(-fw)
ims = []
for b in bosses:
    ground = (re.findall(r'ground = "([0-9a-f]{6})"', cfg)[:18] + ['e2effa'])[b - 1]
    col = {'top': tuple(int(ground[q:q + 2], 16) / 255 for q in (0, 2, 4)), 'STONE': (74 / 255, 78 / 255, 104 / 255), 'STONE2': (52 / 255, 54 / 255, 78 / 255)}
    X = [['%f,%f,%f,1,0,0,0,1,0,0,0,1' % (P[0] + c[3], P[1] + c[4], P[2] + c[5]), '%f,%f,%f' % tuple(c[:3]), '%f,%f,%f' % col[c[6]], '0'] for c in slabs]
    sp = 150 if b > 18 else b * 8
    h = float(re.search(r'\[%d\] = \{ ([\d.]+)' % sp, open(D + '/../../src/ReplicatedStorage/Shared/VoxelSizes.luau').read()).group(1))
    for name, c, fov in (('aim', cam((0, 13, -3), (0, P[1] + H / 2 - 3, P[2])), 62), ('lobby', cam((-20, 24, 40), (0, 26, -80)), 70)):
        fr = dict(name=name, cf=c, fov=fov, body=(-18, 15, 26) if name == 'lobby' else None, yaw=math.pi, walk=0, bg='', X=X, M=[[sp, '%f,%f,%f' % tuple(P), os.environ.get('YAW', '180'), H / h]], G=['{"id":1,"c":"ScreenGui","p":{}}'])
        try: ims.append(g['picture'](fr))
        except Exception: ims.append(Image.open(g['TMP'] + '/sbpc_%s.png' % ('scope0' if name == 'aim' else 'f')).convert('RGB').resize((1280, 720)))
o = Image.new('RGB', (1284, 724 // 2 * len(bosses) + 0))
for q, im in enumerate(ims): o.paste(im.resize((640, 360)), ((q % 2) * 644, (q // 2) * 362))
o.save(out); print(out)
