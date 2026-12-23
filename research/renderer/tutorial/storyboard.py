#!/usr/bin/env python3
"""v21 storyboard of the moving tutorial: real client code (tests/tutorial harness), real plot row, Blender monsters.
usage: flock /tmp/sfm_render.lock storyboard.py pc|phone|portrait [out.png] [--only walk,aim] [--raw DIR]"""
import os, sys, subprocess, glob, re
D = os.path.dirname(os.path.abspath(__file__)); RD = os.path.dirname(D); ROOT = os.path.abspath(RD + '/../..'); GUI = RD + '/gui'
os.environ.setdefault('SFM_GUI_FONT', GUI + '/FredokaOne-Regular.ttf')
sys.path[:0] = [RD, GUI]
import numpy as np, trimesh
from PIL import Image, ImageDraw, ImageFont
import render as R, gui_render as G
a = [x for x in sys.argv[1:] if not x.startswith('--')]
opt = {k: sys.argv[sys.argv.index(k) + 1] for k in ('--only', '--raw') if k in sys.argv}
for v in opt.values(): a = [x for x in a if x != v]
kind = a[0]; out = a[1] if len(a) > 1 else None
DEV, VW, VH, SHOW, COLS = dict(pc=('mouse', 1280, 720, 640, 4), phone=('touch', 844, 390, 640, 4), portrait=('touch', 390, 844, 300, 8), pad=('pad', 1280, 720, 640, 4))[kind]
TMP = '/tmp/tut'; os.makedirs(TMP, exist_ok=True)
DUMP, WALLS = TMP + '/dump.txt', TMP + '/walls.luau'
T = ROOT + '/tests/tutorial/'
if not os.path.exists(WALLS) or '--world' in sys.argv: subprocess.check_call(['python3', T + 'world.py', DUMP, WALLS])
open(TMP + '/arg.luau', 'w').write('ARG = { dev = "%s", vw = %d, vh = %d, only = %s }\n' % (DEV, VW, VH, '"%s"' % opt['--only'] if '--only' in opt else 'nil'))
b = TMP + '/rec_%s.luau' % kind
subprocess.check_call(['python3', T + 'bundle.py', b, WALLS, TMP + '/arg.luau', os.environ.get('REC', D + '/record.luau')], env=dict(os.environ, THUMBS='1'))
r = subprocess.run(['timeout', '120', '/tmp/luau/luau', b], capture_output=True, text=True)
if r.returncode or 'ERROR' in r.stdout: print([l for l in r.stdout.splitlines() if not l.startswith('{"id"') and not l.startswith('X|')][-12:], r.stderr[-1500:])
fl = lambda s: [float(x) for x in s.split(',')]
frames, cur = [], None
for l in r.stdout.splitlines():
    if l.startswith('F|'):
        t = l.split('|'); cur = dict(name=t[1], cf=fl(t[2]), fov=float(t[3]), body=None if t[4] == 'none' else fl(t[4]), yaw=float(t[5]), walk=float(t[6]), bg=t[7], X=[], M=[], G=[]); frames.append(cur)
    elif cur is None: continue
    elif l.startswith('X|'): cur['X'].append(l.split('|')[1:])
    elif l.startswith('M|'): cur['M'].append(l.split('|')[1:])
    else: cur['G'].append(l)
NID = [10 ** 7]
# the egg renderer without its own labels
EGG = 'import sys; f = %r; s = open(f).read().replace("d.text((12, H", "(lambda *a, **k: 0)((12, H").replace("for k in range(1, 10): d.line", "for k in (): d.line"); sys.argv[0] = f; exec(compile(s, f, "exec"), {"__file__": f, "__name__": "__main__"})' % (RD + '/egg/grow_strip.py')
def mk(cf, size, color, tr=0.0, st='Enum.SurfaceType.Studs', mat='Enum.Material.Plastic'):
    p = R.Part(); NID[0] += 1
    p.id = NID[0]; p.pid = 0; p.cls = 'Part'; p.shape = ''; p.cf = np.array(cf, float); p.size = np.array(size, float); p.color = list(color); p.tr = tr; p.mat = mat; p.path = 'x'; p.mesh = None
    p.top = p.front = st; p.surf = {k: st for k in ('Top', 'Front', 'Bottom', 'Back', 'Left', 'Right')}
    return p
def rotY(yaw): c, s = np.cos(yaw), np.sin(yaw); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])  # +z -> (sin, cos)
def person(pos, yaw, walk):
    M = rotY(yaw); o = np.array(pos) - [0, 3, 0]; sw = np.sin(walk * 0.42) * 0.7 if walk else 0
    def b(x, y, z, w, h, d, col, swing=0.0, top=None):
        c, s = np.cos(swing), np.sin(swing); S = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
        piv = np.array([x, top if top else y, z]); ctr = piv + S @ (np.array([x, y, z]) - piv); Q = M @ S
        R.add_part(mk(list(o + M @ ctr) + list(Q[:, 0]) + list(Q[:, 1]) + list(Q[:, 2]), (w, h, d), col, st='', mat='Enum.Material.SmoothPlastic'))
    skin, shirt, pants = (0.96, 0.80, 0.19), (0.05, 0.41, 0.67), (0.29, 0.59, 0.29)
    b(-.5, 1, 0, .98, 2, .98, pants, sw, 2); b(.5, 1, 0, .98, 2, .98, pants, -sw, 2); b(0, 3, 0, 2, 2, 1, shirt)
    b(-1.5, 3, 0, 1, 2, 1, skin, -sw, 4); b(1.5, 3, 0, 1, 2, 1, skin, sw, 4); b(0, 4.6, 0, 1.2, 1.2, 1.2, skin); b(0, 5.15, -.05, 1.35, .5, 1.35, (0.35, 0.2, 0.1))
GLB = {}
def monster(s, pos, yaw, k):
    if s not in GLB:
        h = float(re.search(r'\[%d\] = \{ ([\d.]+)' % s, open(ROOT + '/src/ReplicatedStorage/Shared/VoxelSizes.luau').read()).group(1))
        m = trimesh.load(glob.glob(ROOT + '/models/monsters/S%03d_*.glb' % s)[0]).to_geometry()
        vc = m.visual.to_color().vertex_colors[:, :3] / 255.0; v = np.array(m.vertices) * [-1, 1, -1]
        lo, hi = v.min(0), v.max(0); v = (v - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * h / (hi - lo)[1]
        GLB[s] = v, np.array(m.faces), vc
    v, fa, vc = GLB[s]; v = (v * k) @ rotY(np.radians(yaw)).T + pos
    for f in fa: R.addtri(v[f[0]], v[f[1]], v[f[2]], list(vc[f].mean(0)), 1.0, 0)
parts, guis, bbs, els, grads, children, parent, cls = R.parse(DUMP)
G.SS = 1 if VW > 900 else 2
def picture(fr):
    cf = fr['cf']; eye = np.array(cf[:3])
    if fr['bg'] == 'egg':
        p = TMP + '/egg_%d.png' % VW
        if not os.path.exists(p):
            q = subprocess.run(['python3', '-c', EGG, 'tut_tmp', '--z', '3', '--s', '2', '--luck', '20', '--times', '3.05', '--cols', '1', '--w', str(VW), '--aspect', '%.5f' % (VW / VH), '--vh', str(VH), '--world', DUMP], capture_output=True, text=True)
            f = ROOT + '/research/renders/v19_egg_tut_tmp.png'
            if not os.path.exists(f): print(q.stdout[-500:], q.stderr[-800:])
            os.replace(f, p)
        bg = Image.open(p).convert('RGB').resize((VW, VH))
    else:
        R.TRIS = []
        for p in parts.values():
            if np.linalg.norm(p.cf[:3] - eye) - max(p.size) / 2 < 230 or p.size.max() > 60: R.add_part(p)
        R.guis = guis
        for g in guis:
            try:
                q = parts.get(g['part'])
                if q is not None and np.linalg.norm(q.cf[:3] - eye) < 120: R.add_surface_gui(g, parts, els, grads, children)
            except Exception as e: pass
        for x in fr['X']: R.add_part(mk(fl(x[0]), fl(x[1]), fl(x[2]), float(x[3])))
        if fr['body']: person(fr['body'], fr['yaw'], fr['walk'])
        for m in fr['M']: monster(int(m[0]), np.array(fl(m[1])), float(m[2]), float(m[3]))
        R.OUT = TMP; so = sys.stdout; sys.stdout = open(os.devnull, 'w')
        near = [x for x in bbs]
        R.render('scope0' if fr['name'] in ('aim', 'shoot', 'luck') else 'f', (eye, np.array(cf[3:6]), np.array(cf[6:9]), -np.array(cf[9:12]), fr['fov']), parts, guis, near, els, grads, children, parent, W=VW, H=VH, ss=2, prefix='sb%s' % kind)
        sys.stdout = so
        bg = Image.open(TMP + '/sb%s_%s.png' % (kind, 'scope0' if fr['name'] in ('aim', 'shoot', 'luck') else 'f')).convert('RGB')
    root, nodes, _ = G.parse('\n'.join(fr['G']))
    root.p['Size'] = {'t': 'UDim2', 'v': [0, VW, 0, VH]}
    G.layout(root, (0, 0, VW, VH), 1)
    return G.render(root, nodes, 0, 0, VW, VH, bg).convert('RGB')
ims = []
for fr in frames:
    im = picture(fr); im.save(TMP + '/%s_%s.png' % (kind, fr['name'])); ims.append((fr['name'], im)); print(fr['name'], flush=True)
if out:
    w = SHOW; h = round(w * VH / VW); g = 8
    rows = -(-len(ims) // COLS); o = Image.new('RGB', (COLS * (w + g) - g, rows * (h + g) - g), (20, 22, 40)); d = ImageDraw.Draw(o); font = ImageFont.truetype(os.environ['SFM_GUI_FONT'], 26)
    for i, (n, im) in enumerate(ims):
        x, y = (i % COLS) * (w + g), (i // COLS) * (h + g)
        o.paste(im.resize((w, h), Image.LANCZOS), (x, y)); d.rounded_rectangle((x + 6, y + h - 40, x + 44, y + h - 6), 10, fill=(20, 26, 74)); d.text((x + 25, y + h - 23), str(i + 1), font=font, fill='white', anchor='mm')
    o.save(out); print(out)
