# v12 bullet cam key frames: world dump + recorded bullet cam frames (real BulletCam/Cinematic code in the headless
# client mock) + MonsterBuilder monsters -> research/renders/v12_bullet_<frame>.png
import sys, os, re, math, subprocess, random
sys.path.insert(0, '/home/claude/sfm/research/renderer')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import render as R

D = '/home/claude/sfm/research/renderer'
S = '/home/claude/sfm/src/'
W, H = 960, 540
rd = lambda p: open(p).read()
fl = lambda s: [float(x) for x in s.split(',')]

rec = [l.rstrip('\n').split('|') for l in open('/tmp/v12bullet/rec.txt') if len(l) > 2 and l[1] == '|']
frames = {}
order = []
for t in rec:
    k, name = t[0], t[1]
    fr = frames.setdefault(name, {'X': [], 'T': [], 'E': [], 'W': None, 'O': None})
    if k == 'F':
        fr['cf'] = fl(t[2]); fr['fov'] = float(t[3]); fr['t'] = float(t[4]); fr['phase'] = t[5]
        order.append(name)
    elif k == 'X': fr['X'].append(t[2:])
    elif k == 'T': fr['T'].append((fl(t[2]), float(t[3])))
    elif k == 'E': fr['E'].append((t[2], fl(t[3]), float(t[4]), float(t[5])))
    elif k == 'W': fr['W'] = (int(t[2]), fl(t[3]), float(t[4]))
    elif k == 'O': fr['O'] = (float(t[2]), float(t[3]), t[4] == 'true', t[5])

# monsters (MonsterBuilder in the renderer mock)
mons = []
for name in order:
    fr = frames[name]
    if fr['W']:
        s, p, yaw = fr['W']
        mons.append((name, s, p[0], p[1], p[2], yaw))
    elif fr['X']:
        # catch: the stand-in spins inside the vortex at its centre
        vs = [fl(x[2])[:3] for x in fr['X'] if x[-1] == 'Vortex']
        if vs:
            c = np.mean(np.array(vs), axis=0)
            mons.append((name, 1, c[0], 0.0, c[2], 2.2))
out = [rd(D + '/mock.luau'), rd(D + '/extra.luau'), rd(D + '/prelude.luau'), 'SVC.CollectionService = {AddTag=function() end}',
       'do local I = getmetatable(Instance.new("Part")); local old = I.__index; I.__index = function(t, k) if k == "Position" then local c = rawget(t, "_props").CFrame; return c and c.p end return old(t, k) end end',
       'local MODS={}', 'script = {Parent = {FindFirstChild = function() return nil end, WaitForChild = function() return nil end}}']
for name, path in [('Config', S + 'ReplicatedStorage/Shared/Config.luau'), ('MonsterBuilder', S + 'ReplicatedStorage/Shared/MonsterBuilder.luau')]:
    src = rd(path)
    src = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'MODS.\1', src)
    src = re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', src)
    out.append('MODS.%s = (function()\n%s\nend)()' % (name, src))
out.append('MONS = {' + ','.join('{"%s",%d,%f,%f,%f,%f}' % m for m in mons) + '}')
out.append(rd('/tmp/v12bullet/mon.luau'))
open('/tmp/v12bullet/mon_bundle.luau', 'w').write('\n'.join(out))
res = subprocess.run(['/tmp/luau/luau', '/tmp/v12bullet/mon_bundle.luau'], capture_output=True, text=True)
if res.returncode != 0:
    print(res.stdout[-2000:], res.stderr[-2000:]); sys.exit(1)
monparts = {}
for l in res.stdout.splitlines():
    t = l.split('|')
    if t[0] == 'Q':
        monparts.setdefault(t[1], []).append(t[2:])

NEXT = [9000000]
def mkpart(cls, shape, cf, size, color, tr, mat, name='x', surf=None):
    p = R.Part()
    NEXT[0] += 1
    p.id = NEXT[0]; p.pid = 0; p.cls = cls; p.shape = shape
    p.cf = np.array(cf, float); p.size = np.array(size, float); p.color = list(color); p.tr = tr; p.mat = mat
    s = surf or {}
    p.top = s.get('Top', ''); p.front = s.get('Front', ''); p.path = name; p.mesh = None
    p.surf = {'Top': s.get('Top', ''), 'Front': s.get('Front', ''), 'Bottom': s.get('Bottom', ''), 'Back': s.get('Back', ''), 'Left': s.get('Left', ''), 'Right': s.get('Right', '')}
    return p

def from_fields(t):
    # cls|shape|cf|size(x,y,z as 1 or 3 fields)|color|tr|mat|...
    cls, shape, cf = t[0], t[1], fl(t[2])
    if ',' in t[3]:
        size = fl(t[3]); rest = t[4:]
    else:
        size = [float(t[3]), float(t[4]), float(t[5])]; rest = t[6:]
    color, tr, mat = fl(rest[0]), float(rest[1]), rest[2]
    surf = {}
    if len(rest) > 9:
        surf = {'Top': rest[3], 'Front': rest[4], 'Bottom': rest[6], 'Back': rest[7], 'Left': rest[8], 'Right': rest[9]}
    return mkpart(cls, shape.replace('Enum.PartType.', ''), cf, size, color, tr, mat, rest[-1] if not surf else rest[5], surf)

def seg_part(a, b, w, color, tr):
    a = np.array(a); b = np.array(b); d = b - a; L = np.linalg.norm(d)
    if L < 1e-3: return None
    z = -d / L
    x = np.cross([0, 1, 0], z); n = np.linalg.norm(x)
    x = x / n if n > 1e-4 else np.array([1, 0, 0])
    y = np.cross(z, x)
    c = (a + b) / 2
    return mkpart('Part', '', [*c, *x, *y, *z], [w, w, L + w * 0.3], color, tr, 'Enum.Material.Neon', 'Trail')

def ball(pos, dia, color, tr):
    return mkpart('Part', 'Ball', [*pos, 1, 0, 0, 0, 1, 0, 0, 0, 1], [dia, dia, dia], color, tr, 'Enum.Material.Neon', 'Flash')

world = '/tmp/v12bullet/world.txt'
parts, guis, bbs, els, grads, children, parent, cls = R.parse(world)
exe = os.path.join(D, 'raster')
R.TRIS = []
for p in parts.values(): R.add_part(p)
for g in guis: R.add_surface_gui(g, parts, els, grads, children)
WORLD_TRIS = list(R.TRIS)
print(len(parts), 'world parts')

try:
    FONT = ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf', 18)
except Exception:
    FONT = ImageFont.load_default()

for name in order:
    if name == 'scope':
        continue
    fr = frames[name]
    R.TRIS = list(WORLD_TRIS)
    extra = []
    for t in monparts.get(name, []):
        extra.append(from_fields(t))
    for x in fr['X']:
        extra.append(from_fields(x))
    # trail (Trail: lifetime 0.3, width 0.44 -> x0.2, transparency 0.05 -> 0.55 (60 %) -> 1, white -> gold)
    pts = sorted([q for q in fr['T'] if q[1] <= 0.18], key=lambda q: -q[1])
    for (pa, aa), (pb, ab) in zip(pts, pts[1:]):
        k = (aa + ab) / 2 / 0.18
        tr = 0.15 + 0.45 * k / 0.3 if k < 0.3 else 0.6 + 0.4 * (k - 0.3) / 0.7
        w = 0.32 * (1 - 0.9 * k)
        col = [1, 0.98 - 0.21 * k, 0.84 - 0.6 * k]
        sp = seg_part(pa, pb, max(w, 0.03), col, min(tr, 0.98))
        if sp: extra.append(sp)
    flash_age = None
    rng = random.Random(3)
    for kind, pos, val, age in fr['E']:
        if kind == 'flash':
            if age < 0.28:
                u = 1 - (1 - age / 0.28) ** 2
                extra.append(ball(pos, val * (0.25 + 0.75 * u), [1, 1, 1], u))
            if age < 0.4:
                u = 1 - (1 - age / 0.4) ** 2
                extra.append(ball(pos, val * (0.5 + 1.1 * u), [1, 1, 1], 0.55 + 0.45 * u))
            if val > 3: flash_age = age
        elif kind == 'burst':
            n = max(4, min(16, int(12 * val + 0.5)))
            for i in range(n):
                d = np.array([rng.uniform(-1, 1), rng.uniform(0.3, 1.3), rng.uniform(-1, 1)])
                d = d / np.linalg.norm(d) * rng.uniform(3, 7) * val
                tt = rng.uniform(0.45, 0.75)
                if age > tt: continue
                e = 1 - (1 - age / tt) ** 2
                sz = rng.uniform(0.35, 0.75) * max(val, 0.35) * (1 - 0.9 * (age / tt) ** 2)
                c = [0.84, 0.66, 0.24] if rng.random() < 0.6 else [rng.random() * 0.5 + 0.5, rng.random() * 0.6 + 0.3, rng.random() * 0.5 + 0.4]
                if val < 0.7: c = [0.88, 0.88, 0.88]
                p = np.array(pos) + d * e
                a1, a2 = rng.uniform(0, 6.28), rng.uniform(0, 6.28)
                cz, sz_, cy, sy = math.cos(a1), math.sin(a1), math.cos(a2), math.sin(a2)
                extra.append(mkpart('Part', '', [*p, cy, 0, -sy, sz_ * sy, cz, sz_ * cy, cz * sy, -sz_, cz * cy], [sz, sz, sz], c, 0.6 * (age / tt) ** 2, 'Enum.Material.Plastic', 'Confetti'))
    for p in extra: R.add_part(p)
    cf = fr['cf']
    eye = np.array(cf[0:3]); Rv = np.array(cf[3:6]); Uv = np.array(cf[6:9]); F = -np.array(cf[9:12])
    cam = (eye, Rv, Uv, F, fr['fov'])
    R.render(name, cam, parts, guis, bbs, els, grads, children, parent, W=W, H=H, ss=2, prefix='v12_bullet')
    # screen overlay (letterbox / skip hint / white flash), like the SFM_BulletCam ScreenGui
    path = os.path.join(R.OUT, 'v12_bullet_%s.png' % name)
    im = Image.open(path).convert('RGBA')
    ov = Image.new('RGBA', im.size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    if fr['O']:
        bar, _, hint, text = fr['O']
        bh = int(round(bar * H))
        if bh > 0:
            dr.rectangle([0, 0, W, bh], fill=(0, 0, 0, 242))
            dr.rectangle([0, H - bh, W, H], fill=(0, 0, 0, 242))
            if hint:
                tw = dr.textlength(text, font=FONT)
                dr.text((W - 16 - tw, H - bh / 2 - 12), text, font=FONT, fill=(255, 255, 255, 166))
    elif name == 'return':
        pass
    if flash_age is not None and flash_age < 0.22:
        a = 0.5 * (1 - flash_age / 0.22)
        dr.rectangle([0, 0, W, H], fill=(255, 255, 255, int(255 * a)))
    if name == 'return':
        # TOO FAR! float (UI.Float) at the hit point
        pass
    im = Image.alpha_composite(im, ov).convert('RGB')
    ImageDraw.Draw(im).text((8, 6), '%s  t=%.2fs  %s  fov %.0f' % (name, fr['t'], fr['phase'], fr['fov']), fill=(255, 255, 120))
    im.save(path)
    print('frame', name)
