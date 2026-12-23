#!/usr/bin/env python3
"""characters holding monsters: real HoldPet, real Blender models, real name tags in the lobby. writes research/renders/v20_hold.png
usage: hold.py [out.png] [--quick]   (world dump: check_v8.py --refresh --dump /tmp/gd_dump.txt)"""
import sys, os, subprocess, glob, io
D = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(D + '/../../..')
GUI = ROOT + '/research/renderer/gui'
os.environ.setdefault('SFM_GUI_FONT', GUI + '/FredokaOne-Regular.ttf')
sys.path[:0] = [ROOT + '/research/renderer', GUI]
import numpy as np, trimesh
from PIL import Image
import render as R, gui_render as G
out = next((a for a in sys.argv[1:] if not a.startswith('-')), ROOT + '/research/renders/v20_hold.png')
LUAU = '/tmp/luau/luau'
# kind, species, size, mutation, x, z, yaw, seconds since the pick-up
CAST = [('R15', 10, 1, 1, -8, 1, 12, 1.6), ('R15', 27, 6, 1, -14, 0, 0, 1.6), ('R6', 33, 2, 3, -20, 1, -12, 1.6), ('R15', 38, 3, 1, -2.5, 2.5, 24, 1.6)]
def dims(s): # MonsterBuilder.VoxelDims height, the model's own proportions
    import re
    h = float(re.search(r'\[%d\] = \{ ([\d.]+)' % s, open(ROOT + '/src/ReplicatedStorage/Shared/VoxelSizes.luau').read()).group(1))
    m = trimesh.load(glob.glob(ROOT + '/models/monsters/S%03d_*.glb' % s)[0]).to_geometry()
    vc = m.visual.to_color().vertex_colors[:, :3] / 255.0
    v = np.array(m.vertices) * [-1, 1, -1]
    lo, hi = v.min(0), v.max(0); k = h / (hi - lo)[1]
    return h, (hi - lo) * k, (v - (lo + hi) / 2) / (hi - lo), np.array(m.faces), vc
GLB = {c[1]: dims(c[1]) for c in CAST}
def record(cast):
    os.makedirs('/tmp/hold', exist_ok=True)
    rec = ', '.join('{ "%s", %d, %d, %d, %g, %g, %g, %g, %g, %g, %g }' % (c[:7] + tuple(GLB[c[1]][1]) + (c[7],)) for c in cast)
    open('/tmp/hold/rec.luau', 'w').write('REC = { %s }\n' % rec)
    subprocess.check_call(['python3', ROOT + '/tests/hold/bundle.py', 'client', '/tmp/hold/b.luau', '/tmp/hold/rec.luau', D + '/record.luau'])
    t = subprocess.run([LUAU, '/tmp/hold/b.luau'], capture_output=True, text=True)
    if t.returncode or 'WARN' in t.stdout: print(t.stdout[-800:], t.stderr[-800:])
    return [l.split('|') for l in t.stdout.splitlines()]
fl = lambda s: [float(x) for x in s.split(',')]
TINT = {2: (0.84, 0.87, 0.9), 3: (1.0, 0.79, 0.23), 4: (1.0, 0.23, 0.42), 6: (0.6, 0.88, 1.0)}
def add(lines):
    tags = []
    for i, t in enumerate(lines):
        if t[0] == 'T': tags.append((fl(t[2]), float(t[3])))
        if t[0] != 'X': continue
        x = t[1:]; c = fl(x[2]); size = np.array(fl(x[3]))
        if x[9].startswith('GLB'):
            s, m = map(int, x[9][3:].split('_')); g = GLB[s]
            Rm = np.array([c[3:6], c[6:9], c[9:12]]).T
            v = (g[2] * size) @ Rm.T + c[:3]
            for f in g[3]:
                col = g[4][f].mean(0)
                if m in TINT: col = np.array(TINT[m]) * (0.35 + 0.65 * col.mean()) # (the game: a tinted copy of the texture)
                R.addtri(v[f[0]], v[f[1]], v[f[2]], list(col), 1.0, 0)
            continue
        p = R.Part(); p.id = 10 ** 7 + i; p.pid = 0; p.cls = x[0]; p.shape = x[1].replace('Enum.PartType.', ''); p.cf = np.array(c); p.size = size
        p.color = fl(x[4]); p.tr = float(x[5]); p.mat = x[6]; p.top, p.front, p.path, p.mesh = x[7], x[8], x[9], None
        p.surf = {'Top': x[7], 'Front': x[8], 'Bottom': x[10], 'Back': x[11], 'Left': x[12], 'Right': x[13]}
        R.add_part(p)
    return tags
def tag_image(c):
    base = G.bundle
    def bundle(*a):
        p = base(*a); t = open(p).read(); cl = ROOT + '/src/StarterPlayer/StarterPlayerScripts/Client/'
        i = t.rindex('SCENE = { vw')
        extra = 'game:GetService("Players").LocalPlayer.FindFirstChildOfClass = nil\n' + 'MODSRC["HoldPet"] = [=====[\n%s]=====]\nmakeModule(CLIENT, "HoldPet", "HoldPet")\n' % open(cl + 'HoldPet.luau').read()
        extra = extra.split('\n', 1)[1]
        open(p, 'w').write(t[:i] + extra + t[i:]); return p
    path = bundle(ROOT + '/src', '../hold/scene_tag.luau', 230, 72, '%d-%d-%d' % c[1:4], False)
    root, nodes, _ = G.parse(G.run(path)); root.p['Size'] = {'t': 'UDim2', 'v': [0, 230, 0, 72]}; G.layout(root, (0, 0, 230, 72), 1)
    ims = [np.asarray(G.render(root, nodes, 0, 0, 230, 72, Image.new('RGB', (230, 72), k)).convert('RGB')).astype(float) for k in ('black', 'white')]
    a = np.clip(1 - (ims[1] - ims[0]).mean(2) / 255, 0, 1)
    rgb = ims[0] / np.maximum(a, 1e-3)[..., None]
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8), 'RGBA')
parts, guis, bbs, els, grads, children, parent, cls = R.parse('/tmp/gd_dump.txt')
def world(at, r=70):
    R.TRIS = []
    for p in parts.values():
        if np.linalg.norm(p.cf[:3] - np.array(at)) - max(p.size) / 2 < r or p.size.max() > 60: R.add_part(p)
def shot(cast, eye, tgt, W, H, fov=60, tagscale=1.0, tags=True):
    world(tgt); pts = add(record(cast))
    cam = R.look(eye, tgt, fov)
    R.OUT = '/tmp/hold'; so = sys.stdout; sys.stdout = open(os.devnull, 'w')
    R.render('f', cam, parts, guis, [], els, grads, children, parent, W=W, H=H, ss=2, prefix='h')
    sys.stdout = so
    im = Image.open('/tmp/hold/h_f.png').convert('RGBA')
    f = np.array(tgt, float) - eye; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f)
    if tags:
        for c, (p, h) in zip(cast, pts):
            d = np.array(p) - eye; k = H / 2 / np.tan(np.radians(fov / 2)) / d.dot(f)
            x, y = W / 2 + d.dot(r) * k, H / 2 - d.dot(u) * k
            t = tag_image(c); special = c[2] > 1 or c[3] > 1; th = 68 if special else 50
            t = t.crop((0, 0, 230, th)); t = t.resize((int(230 * tagscale), int(th * tagscale)), Image.LANCZOS)
            im.alpha_composite(t, (max(0, int(x - t.width / 2)), max(0, int(y - h * tagscale))))
    return im.convert('RGB')
if __name__ == '__main__':
    a = shot(CAST, (-12, 16, -17), (-11, 16.6, 0), 1100, 760, 52, 1.1)
    # what the holder sees: default camera (12.5 studs behind the head, looking a little down)
    b = shot([('R15', 27, 8, 1, -14, 0, 0, 1.6)], (-14, 20.2, 12.2), (-14, 17.6, 0), 560, 375, 70, 0.9)
    c = shot([('R15', 10, 1, 1, -14, 0, 0, 1.6)], (-10, 19.2, 11.4), (-14, 17.2, 0), 560, 375, 70, 0.9)
    o = Image.new('RGB', (1670, 760), 'white'); o.paste(a, (0, 0)); o.paste(b, (1110, 0)); o.paste(c, (1110, 385)); o.save(out); print(out)
