#!/usr/bin/env python3
"""v18 effect frame strips: the real Client/Vfx.luau (or, with --old <src folder>, the v17 effects) in the headless client mock.
usage: python3 strip.py <scene> <out name> [--arg '<luau table>'] [--old DIR] [--tier Lite] [--cols N] [--world dump.txt]
scenes: muzzle impact miss catch reveal egg train big   -> research/renders/v18_vfx_<out name>.png"""
import sys, os, subprocess, argparse, re, math, struct
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(D + '/../../..')
sys.path.insert(0, ROOT + '/research/renderer')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import types
# own temp files: several strips (and other people's renders) can run at the same time
PID = '/tmp/vfx%d_' % os.getpid()
R = types.ModuleType('render'); R.__file__ = ROOT + '/research/renderer/render.py'
exec(compile(open(R.__file__).read().replace("'/tmp/sfm_", "'" + PID), 'render.py', 'exec'), R.__dict__)
a = argparse.ArgumentParser()
a.add_argument('scene'); a.add_argument('name'); a.add_argument('--arg', default='{}'); a.add_argument('--old', default='')
a.add_argument('--tier', default=''); a.add_argument('--cols', type=int, default=0); a.add_argument('--world', default='/tmp/gd_dump.txt'); a.add_argument('--w', type=int, default=400)
a = a.parse_args()
SRC = (a.old or ROOT + '/src') + '/'
C = SRC + 'StarterPlayer/StarterPlayerScripts/Client/'; SH = ROOT + '/src/ReplicatedStorage/Shared/'
rd = lambda p: open(p, encoding='utf-8').read()
def lstr(s):
    l = 1
    while ']' + '=' * l + ']' in s: l += 1
    return '[' + '=' * l + '[\n' + s + ']' + '=' * l + ']'
out = ['SOURCES = {}']
for k, p in [(n, SH + n + '.luau') for n in ('Config', 'WildPath')] + [(n, C + n + '.luau') for n in ('Vfx', 'FxTier', 'Effects', 'BulletCam', 'GunDrop', 'ModeController', 'Cinematic')]:
    if os.path.exists(p): out.append('SOURCES["%s"] = %s' % (k, lstr(rd(p))))
rec = rd(D + '/record.luau')
if a.scene == 'flow': # the real shot: ModeController + BulletCam + Cinematic, set up like the bullet camera test
    base = rd(ROOT + '/research/renderer/bullet/test_bulletcam.luau'); base = base[:base.index('-- fires a shot, steps')]
    i = rec.index('local Client = '); j = rec.index('local cam = workspace', i); k = rec.index('local n = 0')
    base = base.replace('STUB(Client, "Effects", Effects)', 'STUB(Client, "Audio", setmetatable({ SoundBank = {} }, { __index = function() return function() end end }))\nif not OLD then MODULE(Client, "FxTier", "FxTier") MODULE(Client, "Vfx", "Vfx") end\nMODULE(Client, "Effects", "Effects")\nEffects = require(Client.Effects)\nSTUB(SHARED, "MonsterBuilder", { Build = function(s) local m = Instance.new("Model") m.Name = "MON" local p = Instance.new("Part") p.Transparency = 1 p.Parent = m m.PrimaryPart = p m:SetAttribute("s", s) return m end })')
    rec = rec[:i] + base + rec[j:k].replace('local cam = workspace.CurrentCamera\n', '') + rd(D + '/flow.luau')
out += [rd(ROOT + '/research/renderer/bullet/mock_client.luau'), 'SCENE, OLD, TIER, ARG = "%s", %s, %s, %s' % (a.scene, 'true' if a.old else 'false', '"%s"' % a.tier if a.tier else 'nil', a.arg), rec]
open(PID + 'rec.luau', 'w').write('\n'.join(out))
r = subprocess.run(['/tmp/luau/luau', PID + 'rec.luau'], capture_output=True, text=True)
if r.returncode or 'WARN' in r.stdout or 'TASK ERROR' in r.stdout: print([l for l in r.stdout.splitlines() if 'WARN' in l or 'ERROR' in l][:4], r.stderr[-1500:])
fl = lambda s: [float(x) for x in s.split(',')]
frames, order, need = {}, [], set()
for l in r.stdout.splitlines():
    t = l.split('|')
    if t[0] == 'F': frames[t[1]] = dict(cf=fl(t[2]), fov=float(t[3]), label=t[4], X=[], B=[], M=[]); order.append(t[1])
    elif t[0] in 'XBM' and len(t) > 3:
        frames[t[1]][t[0]].append(t[2:])
        if t[0] == 'M': need.add((int(t[2]), int(t[6])))
# monsters: the block models of MonsterBuilder at the origin
mons = {}
if need:
    S = ROOT + '/src/'; B = ROOT + '/research/renderer/'
    o = [rd(B + 'mock.luau'), rd(B + 'extra.luau'), rd(B + 'prelude.luau'), 'SVC.CollectionService = {AddTag=function() end}',
         'do local I = getmetatable(Instance.new("Part")); local old = I.__index; I.__index = function(t, k) if k == "Position" then local c = rawget(t, "_props").CFrame; return c and c.p end return old(t, k) end end',
         'local MODS={}', 'script = {Parent = {FindFirstChild = function() return nil end, WaitForChild = function() return nil end}}']
    for n in ('Config', 'MonsterBuilder'):
        s = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'MODS.\1', rd(SH + n + '.luau'))
        o.append('MODS.%s = (function()\n%s\nend)()' % (n, re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', s)))
    o.append('MONS = {' + ','.join('{"%d_%d",%d,0,0,0,0,%d}' % (s, m, s, m) for s, m in need) + '}')
    o.append(rd(B + 'bullet/mon.luau').replace('MB.Build(m[2], 1)', 'MB.Build(m[2], m[7])'))
    open(PID + 'mon.luau', 'w').write('\n'.join(o))
    q = subprocess.run(['/tmp/luau/luau', PID + 'mon.luau'], capture_output=True, text=True)
    if q.returncode: print(q.stderr[-800:])
    for l in q.stdout.splitlines():
        t = l.split('|')
        if t[0] == 'Q': mons.setdefault(t[1], []).append(t[2:])
NID = [10 ** 7]
def mk(cls, shape, cf, size, color, tr, mat, st='', all_=False):
    p = R.Part(); NID[0] += 1
    p.id = NID[0]; p.pid = 0; p.cls = cls; p.shape = shape.replace('Enum.PartType.', ''); p.cf = np.array(cf, float); p.size = np.array(size, float)
    p.color = list(color); p.tr = tr; p.mat = mat; p.path = 'x'; p.mesh = None; p.top = p.front = st
    p.surf = {k: st for k in ('Top', 'Front', 'Bottom', 'Back', 'Left', 'Right')}
    return p
FLAT = 2 | 4
def beam(t, eye):
    P = [np.array(fl(x)) for x in t[:4]]; w0, w1 = float(t[4]), float(t[5]); col = fl(t[6]); al = 1 - float(t[7]); n = int(t[8])
    pts, L = [], []
    for i in range(n + 1):
        u = i / n; v = 1 - u
        p = P[0] * v ** 3 + P[1] * 3 * v * v * u + P[2] * 3 * v * u * u + P[3] * u ** 3
        d = (P[1] - P[0]) * 3 * v * v + (P[2] - P[1]) * 6 * v * u + (P[3] - P[2]) * 3 * u * u
        if np.linalg.norm(d) < 1e-9: d = P[3] - P[0]
        s = np.cross(d, eye - p); m = np.linalg.norm(s); s = s / m if m > 1e-9 else np.array([0, 1, 0])
        w = w0 + (w1 - w0) * u
        pts.append((p + s * w / 2, p - s * w / 2))
    for i in range(n):
        (a0, a1), (b0, b1) = pts[i], pts[i + 1]
        for tri in ((a0, b0, b1), (a0, b1, a1)):
            if np.dot(np.cross(tri[1] - tri[0], tri[2] - tri[0]), eye - tri[0]) < 0: tri = tri[::-1]
            R.addtri(*tri, col, min(al, 1.0), FLAT)
parts, guis, bbs, els, grads, children, parent, cls = R.parse(a.world)
eyes = [np.array(frames[n]['cf'][:3]) for n in order]
R.TRIS = []
for p in parts.values():
    if min(np.linalg.norm(p.cf[:3] - e) for e in eyes[::5]) - max(p.size) / 2 < 130: R.add_part(p)
WB, WN = np.array(R.TRIS, dtype=np.float32).tobytes(), len(R.TRIS)
def draw(cam): # render.render() without the billboards, with the world kept as ready bytes
    eye, X, U, F, fov = cam
    sun = np.array([0.45, 0.8, 0.35]); sun /= np.linalg.norm(sun)
    top, hor, ext, cc = LS
    with open(PID + 't.bin', 'wb') as f:
        f.write(struct.pack('<26f', W * 2, H * 2, *eye, *X, *U, *F, math.tan(math.radians(fov) / 2), *sun, *top, *hor, 1400.0, 1.0))
        if ext is not None: f.write(struct.pack('<f', 7777.0)); f.write(struct.pack('<12f', *ext))
        f.write(struct.pack('<i', WN + len(R.TRIS))); f.write(WB); f.write(np.array(R.TRIS, dtype=np.float32).reshape(-1, 20).tobytes())
    subprocess.check_call([ROOT + '/research/renderer/raster', PID + 't.bin', PID + 't.ppm'])
    im = Image.open(PID + 't.ppm')
    if cc is not None: im = Image.fromarray((R.color_correct(np.asarray(im).astype(np.float32) / 255.0, cc) * 255 + 0.5).astype(np.uint8))
    im.resize((W, H), Image.LANCZOS).save(PID + 'f.png')
LS = R.light_setup('f', eyes[0])
W, H = a.w, int(a.w * 9 / 16)
font = ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf', max(11, a.w // 28))
R.OUT = '/tmp'
sheet = []
for n in order:
    fr = frames[n]; R.TRIS = []
    eye = np.array(fr['cf'][:3])
    for x in fr['X']:
        if 'EGG' in x[1]:
            p = mk('Part', '', fl(x[2]), fl(x[3]), fl(x[4]), 0, ''); R.ellipsoid(p, p.color, 1, 0, *(p.size / 2)); continue
        p = mk(x[0], x[1], fl(x[2]), fl(x[3]), fl(x[4]), float(x[5]), x[6], x[7])
        if 'Cylinder' in x[1] and 'Neon' in x[6]: R.cylinder(p, p.color, 1 - p.tr, FLAT, seg=28)
        else: R.add_part(p)
    for m in fr['M']:
        pos, yaw, sc = np.array(fl(m[1])), float(m[2]), float(m[3])
        c, s = math.cos(yaw), math.sin(yaw); Y = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        fill = fl(m[5]) if m[5] else None
        for t in mons.get('%s_%s' % (m[0], m[4]), []):
            cf = fl(t[2]); o_ = [Y @ np.array(cf[i:i + 3]) for i in (0, 3, 6, 9)]
            co = fl(t[6])
            if fill: co = [co[k] * (1 - fill[3]) + fill[k] * fill[3] for k in range(3)]
            p = mk(t[0], t[1], np.concatenate([o_[0] * sc + pos, o_[1], o_[2], o_[3]]), np.array([float(z) for z in t[3:6]]) * sc, co, float(t[7]), 'Neon' if fill and fill[3] > .5 else t[8], t[9])
            R.add_part(p)
    for b in fr['B']: beam(b, eye)
    cf = fr['cf']; cam = (eye, np.array(cf[3:6]), np.array(cf[6:9]), -np.array(cf[9:12]), fr['fov'])
    draw(cam)
    im = Image.open(PID + 'f.png').convert('RGB')
    ImageDraw.Draw(im).text((6, 3), fr['label'], font=font, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    sheet.append(im)
cols = a.cols or max(int(n.split('_')[1]) for n in order); rows = (len(sheet) + cols - 1) // cols
o = Image.new('RGB', (cols * W, rows * H))
for i, im in enumerate(sheet): o.paste(im, ((i % cols) * W, (i // cols) * H))
p = ROOT + '/research/renders/v18_vfx_%s.png' % a.name
o.save(p); print(p, len(sheet), 'frames; most strokes', max((len(f['B']) for f in frames.values()), default=0))
import glob
for x in glob.glob(PID + '*'): os.remove(x)
