#!/usr/bin/env python3
"""v19 growing egg: picture strips of the real code (Cinematic + EggShow + Vfx + UI/Dice) with the egg's height in % of the screen.
usage: flock /tmp/sfm_render.lock python3 grow_strip.py <name> --z 4 [--s 1 --m 1 --luck 36 --times 1.3,1.6,.. --cols 4 --w 480 --aspect 1.78 --tier Lite --calm --tap 2.0 --egg]
-> research/renders/v19_egg_<name>.png"""
import sys, os, subprocess, argparse, math, struct, types, glob
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(D + '/../../..'); RD = ROOT + '/research/renderer'
sys.path[:0] = [RD, RD + '/gui', ROOT + '/tests/egggrow']
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import harness, gui_render as G
PID = '/tmp/egrow%d_' % os.getpid()
R = types.ModuleType('render'); R.__file__ = RD + '/render.py'
exec(compile(open(R.__file__).read().replace("'/tmp/sfm_", "'" + PID), 'render.py', 'exec'), R.__dict__)
a = argparse.ArgumentParser()
a.add_argument('name'); a.add_argument('--z', type=int, default=1); a.add_argument('--s', type=int, default=1); a.add_argument('--m', type=int, default=1); a.add_argument('--luck', type=int, default=0)
a.add_argument('--times', default=''); a.add_argument('--cols', type=int, default=4); a.add_argument('--w', type=int, default=480); a.add_argument('--aspect', type=float, default=16 / 9)
a.add_argument('--tier', default=''); a.add_argument('--calm', action='store_true'); a.add_argument('--tap', type=float); a.add_argument('--egg', action='store_true'); a.add_argument('--quick', action='store_true')
a.add_argument('--world', default='/tmp/gd_dump.txt'); a.add_argument('--pos', default='6,0,-110'); a.add_argument('--vh', type=int, default=720)
a = a.parse_args()
HIT = [0, .65, 1.45, 2.15, 2.81, 3.47, 4.17, 5.02]
if a.times: times = [float(x) for x in a.times.split(',')]
else:
    times = [0.35, 0.95, 1.15, 1.35, 1.62]
    for h in HIT[1:a.z]: times += [1.3 + h + d for d in (-.03, .035, .1, .36)]
    last = 1.3 + (HIT[a.z - 1] if a.z > 1 else -.4)
    times += [last + 1.18, last + 1.48, last + 1.62, last + 1.72, last + 1.85, last + 2.6] if a.z < 8 else [last + 1.18, last + 1.42, last + 1.6, last + 2.3, last + 2.52, last + 2.8, last + 3.6]
vh = a.vh; vw = round(vh * a.aspect)
arg = '{ s = %d, z = %d, m = %d, luck = %d, egg = %s, quick = %s, tap = %s, times = { %s } }' % (a.s, a.z, a.m, a.luck, str(a.egg).lower(), str(a.quick).lower(), a.tap or 'nil', ','.join(map(str, times)))
harness.bundle(D + '/grow_rec.luau', PID + 'rec.luau', 'VW, VH, TIER, CALM, ARG = %d, %d, %s, %s, %s' % (vw, vh, '"%s"' % a.tier if a.tier else 'nil', str(a.calm).lower(), arg))
s = open(PID + 'rec.luau').read(); s = s.replace('HITPOS = Vector3.new(4, 0, -300)', 'HITPOS = Vector3.new(%s)' % a.pos); open(PID + 'rec.luau', 'w').write(s)
r = subprocess.run(['/tmp/luau/luau', PID + 'rec.luau'], capture_output=True, text=True)
open('/tmp/grow_last.txt','w').write(r.stdout + r.stderr)
if r.returncode or 'WARN' in r.stdout or 'TASK ERROR' in r.stdout: print([l for l in r.stdout.splitlines() if 'WARN' in l or 'ERROR' in l][:4], r.stderr[-1500:])
fl = lambda s: [float(x) for x in s.split(',')]
frames, cur = [], None
for l in r.stdout.splitlines():
    if l.startswith('{"id"'): cur['G'].append(l); continue
    t = l.split('|')
    if t[0] == 'F': cur = dict(cf=fl(t[2]), fov=float(t[3]), label=t[4], h=float(t[5]), X=[], B=[], G=[]); frames.append(cur)
    elif t[0] in ('X', 'B') and len(t) > 3: cur[t[0]].append(t[2:])
NID = [10 ** 7]
def mk(cls, shape, cf, size, color, tr, mat, st=''):
    p = R.Part(); NID[0] += 1
    p.id = NID[0]; p.pid = 0; p.cls = cls; p.shape = shape.replace('Enum.PartType.', ''); p.cf = np.array(cf, float); p.size = np.array(size, float)
    p.color = list(color); p.tr = tr; p.mat = mat; p.path = 'x'; p.mesh = None; p.top = p.front = st
    p.surf = {k: st for k in ('Top', 'Front', 'Bottom', 'Back', 'Left', 'Right')}
    return p
FLAT = 2 | 4
def beam(t, eye):
    P = [np.array(fl(x)) for x in t[:4]]; w0, w1 = float(t[4]), float(t[5]); col = fl(t[6]); n = int(t[8]); pts = []
    ks = [tuple(map(float, q.split(','))) for q in t[7].split(';')] if ',' in t[7] else [(0, float(t[7])), (1, float(t[7]))]
    if len(ks) > 2: n = 12
    alpha = lambda u: 1 - np.interp(u, [q[0] for q in ks], [q[1] for q in ks])
    for i in range(n + 1):
        u = i / n; v = 1 - u
        p = P[0] * v ** 3 + P[1] * 3 * v * v * u + P[2] * 3 * v * u * u + P[3] * u ** 3
        d = (P[1] - P[0]) * 3 * v * v + (P[2] - P[1]) * 6 * v * u + (P[3] - P[2]) * 3 * u * u
        if np.linalg.norm(d) < 1e-9: d = P[3] - P[0]
        s = np.cross(d, eye - p); m = np.linalg.norm(s); s = s / m if m > 1e-9 else np.array([0, 1, 0])
        w = w0 + (w1 - w0) * u
        pts.append((p + s * w / 2, p - s * w / 2))
    for i in range(n):
        al = alpha((i + .5) / n)
        if al < .01: continue
        (a0, a1), (b0, b1) = pts[i], pts[i + 1]
        for tri in ((a0, b0, b1), (a0, b1, a1)):
            if np.dot(np.cross(tri[1] - tri[0], tri[2] - tri[0]), eye - tri[0]) < 0: tri = tri[::-1]
            R.addtri(*tri, col, min(al, 1.0), FLAT)
parts, *_ = R.parse(a.world)
eyes = [np.array(q['cf'][:3]) for q in frames]
R.TRIS = []
for p in parts.values():
    if min(np.linalg.norm(p.cf[:3] - e) for e in eyes[::5]) - max(p.size) / 2 < 170: R.add_part(p)
WB, WN = np.array(R.TRIS, dtype=np.float32).tobytes(), len(R.TRIS)
LS = R.light_setup('f', eyes[-1])
W, H = a.w, round(a.w / a.aspect)
def draw(cam):
    eye, X, U, F, fov = cam
    sun = np.array([0.45, 0.8, 0.35]); sun /= np.linalg.norm(sun)
    top, hor, ext, cc = LS
    with open(PID + 't.bin', 'wb') as f:
        f.write(struct.pack('<26f', W * 2, H * 2, *eye, *X, *U, *F, math.tan(math.radians(fov) / 2), *sun, *top, *hor, 1400.0, 1.0))
        if ext is not None: f.write(struct.pack('<f', 7777.0)); f.write(struct.pack('<12f', *ext))
        f.write(struct.pack('<i', WN + len(R.TRIS))); f.write(WB); f.write(np.array(R.TRIS, dtype=np.float32).reshape(-1, 20).tobytes())
    subprocess.check_call([RD + '/raster', PID + 't.bin', PID + 't.ppm'])
    im = Image.open(PID + 't.ppm')
    if cc is not None: im = Image.fromarray((R.color_correct(np.asarray(im).astype(np.float32) / 255.0, cc) * 255 + 0.5).astype(np.uint8))
    return im.resize((W, H), Image.LANCZOS).convert('RGB')
G.SS = 1
font = ImageFont.truetype(RD + '/gui/FredokaOne-Regular.ttf', max(13, a.w // 20))
sheet = []
for fr in frames:
    R.TRIS = []; eye = np.array(fr['cf'][:3])
    for x in fr['X']:
        p = mk(x[0], x[1], fl(x[2]), fl(x[3]), fl(x[4]), float(x[5]), x[6], x[7])
        if 'Cylinder' in x[1] and 'Neon' in x[6]: R.cylinder(p, p.color, 1 - p.tr, FLAT, seg=28)
        else: R.add_part(p)
    for b in fr['B']: beam(b, eye)
    cf = fr['cf']
    im = draw((eye, np.array(cf[3:6]), np.array(cf[6:9]), -np.array(cf[9:12]), fr['fov']))
    root, nodes, _e = G.parse('\n'.join(fr['G']))
    root.p['Size'] = {'t': 'UDim2', 'v': [0, vw, 0, vh]}
    G.layout(root, (0, 0, vw, vh), 1)
    im = G.render(root, nodes, 0, 0, vw, vh, im.resize((vw, vh), Image.BICUBIC)).convert('RGB').resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.text((12, H - int(font.size * 1.6)), fr['label'] + ('   egg %d%%' % round(fr['h'] * 100) if fr['h'] else ''), font=font, fill=(255, 240, 90), stroke_width=2, stroke_fill=(0, 0, 0))
    if fr['h']: # ruler: every 10 % of the screen
        for k in range(1, 10): d.line((0, H * k // 10, 7, H * k // 10), fill=(255, 40, 40), width=2)
    sheet.append(im)
rows = -(-len(sheet) // a.cols)
o = Image.new('RGB', (a.cols * (W + 4) - 4, rows * (H + 4) - 4), (16, 16, 20))
for i, im in enumerate(sheet): o.paste(im, ((i % a.cols) * (W + 4), (i // a.cols) * (H + 4)))
p = ROOT + '/research/renders/v19_egg_%s.png' % a.name
o.save(p); print(p, len(sheet), 'frames; most strokes', max(len(f['B']) for f in frames), 'parts', max(len(f['X']) for f in frames))
for x in glob.glob(PID + '*'): os.remove(x)
