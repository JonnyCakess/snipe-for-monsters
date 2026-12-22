#!/usr/bin/env python3
"""v16 gun drop frame strips: real ModeController + GunDrop in the headless client mock, drawn by the world renderer.
usage: python3 strip.py <out name> [--gun N] [--rig R15|R6] [--mesh] [--again] [--leave] [--times 0,0.1,..] [--mc old.luau]
writes research/renders/v16_gundrop_<out name>.png   (world dump: check_v8.py --refresh --dump /tmp/gd_dump.txt)"""
import sys, os, subprocess, argparse
D = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(D + '/../../..')
sys.path.insert(0, ROOT + '/research/renderer')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import render as R
a = argparse.ArgumentParser()
a.add_argument('name'); a.add_argument('--gun', type=int, default=1); a.add_argument('--rig', default='R15')
a.add_argument('--mesh', action='store_true'); a.add_argument('--again', action='store_true'); a.add_argument('--leave', action='store_true')
a.add_argument('--times', default=''); a.add_argument('--mc', default=''); a.add_argument('--cols', type=int, default=4)
a.add_argument('--world', default='/tmp/gd_dump.txt'); a.add_argument('--fixcam', default='')
a = a.parse_args()
times = a.times or ('0.05,0.1,0.15,0.2,0.25,0.32,0.4,0.5' if a.leave else '0.06,0.18,0.28,0.36,0.4,0.44,0.5,0.56,0.62,0.68,0.76,0.82,0.88,0.94,1.0,1.08')
os.makedirs('/tmp/gd', exist_ok=True)
shim = '/tmp/gd/shim.luau'
open(shim, 'w').write('REC_GUN, REC_RIG, REC_TIMES, REC_AGAIN, REC_LEAVE = %d, "%s", {%s}, %s, %s\n' % (
    a.gun, a.rig, times, str(a.again).lower(), str(a.leave).lower()))
env = dict(os.environ)
if a.mc: env['GD_MC'] = a.mc
subprocess.check_call(['python3', ROOT + '/tests/gundrop/bundle.py', '/tmp/gd/rec_bundle.luau', shim, D + '/record.luau'], env=env)
txt = subprocess.run(['/tmp/luau/luau', '/tmp/gd/rec_bundle.luau'], capture_output=True, text=True)
if txt.returncode or 'WARN' in txt.stdout: print(txt.stdout[-1500:] if txt.returncode else [l for l in txt.stdout.splitlines() if 'WARN' in l][:5], txt.stderr[-1500:])
fl = lambda s: [float(x) for x in s.split(',')]
frames, order = {}, []
for l in txt.stdout.splitlines():
    t = l.split('|')
    if t[0] == 'F': frames[t[1]] = dict(cf=fl(t[2]), fov=float(t[3]), t=float(t[4]), X=[]); order.append(t[1])
    elif t[0] == 'X': frames[t[1]]['X'].append(t[2:])
    elif l.startswith('#'): print(l)
glb = None
if a.mesh: # the Blender gun, fitted into the block gun's box like GearMeshes does (length, tip, grip bottom)
    import trimesh, glob, re
    names = re.findall(r'\{ name = "([^"]+)",\s+cost = [^}]*rarity', open(ROOT + '/src/ReplicatedStorage/Shared/Config.luau').read())
    sc = trimesh.load(ROOT + '/models/guns/%s.glb' % names[a.gun - 1].replace(' ', '_'))
    m = trimesh.util.concatenate([g for g in sc.dump()]) if len(sc.geometry) > 1 else sc.dump()[0]
    vc = m.visual.to_color().vertex_colors[:, :3] / 255.0
    v = np.array(m.vertices)
    v = v * [-1, 1, -1]  # glTF front +Z -> barrel -Z
    glb = (v, np.array(m.faces), vc)
parts, guis, bbs, els, grads, children, parent, cls = R.parse(a.world)
R.TRIS = []
# only what the camera can see around the strip (x -14): keeps a frame at about a second
for p in parts.values():
    if np.linalg.norm(p.cf[:3] - [-14, 12, 4]) - max(p.size) / 2 < 60 or p.size.max() > 60: R.add_part(p)
for g in guis: R.add_surface_gui(g, parts, els, grads, children)
WORLD = list(R.TRIS)
def mk(x, i):
    p = R.Part(); p.id = 10 ** 7 + i; p.pid = 0; p.cls = x[0]; p.shape = x[1].replace('Enum.PartType.', '')
    p.cf = np.array(fl(x[2])); p.size = np.array(fl(x[3])); p.color = fl(x[4]); p.tr = float(x[5]); p.mat = x[6]
    p.top, p.front, p.path, p.mesh = x[7], x[8], x[9], None
    p.surf = {'Top': x[7], 'Front': x[8], 'Bottom': x[10], 'Back': x[11], 'Left': x[12], 'Right': x[13]}
    return p
GUNPARTS = lambda ps: [p for p in ps if p.path not in BODY and not p.path.startswith('Drop') and p.path != 'Face']
BODY = set('Head UpperTorso LowerTorso Torso'.split()) | {s + n for s in ('Right', 'Left') for n in 'UpperArm LowerArm Hand UpperLeg LowerLeg Foot'.split()} | {'Right Arm', 'Left Arm', 'Right Leg', 'Left Leg'}
W, H = 480, 330
sheet = []
font = ImageFont.truetype('/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf', 17)
fit = None
for n in order:
    fr = frames[n]
    R.TRIS = list(WORLD)
    ps = [mk(x, i) for i, x in enumerate(fr['X'])]
    if glb:
        gp = GUNPARTS(ps)
        handle = [p for p in gp if p.path == 'Handle']
        if handle:
            h = handle[0]; c = h.cf; Rm = np.array([c[3:6], c[6:9], c[9:12]]).T
            if fit is None:
                lo, hi, gl = [], [], None
                for p in gp:
                    q = np.array([p.cf[3:6], p.cf[6:9], p.cf[9:12]]).T
                    ctr = Rm.T @ (p.cf[:3] - c[:3]); e = np.abs(Rm.T @ q) @ (p.size / 2)
                    lo.append(ctr - e); hi.append(ctr + e)
                    if p.path == 'Grip': gl = (ctr - e)[1]
                lo, hi = np.min(lo, 0), np.max(hi, 0)
                v = glb[0]; a0, a1 = v.min(0), v.max(0); k = (hi[2] - lo[2]) / (a1[2] - a0[2])
                fit = (v - [(a0[0] + a1[0]) / 2, a0[1], a0[2]]) * k + [0, gl, lo[2]]
            wv = fit @ Rm.T + c[:3]
            for f in glb[1]: R.addtri(wv[f[0]], wv[f[1]], wv[f[2]], list(glb[2][f].mean(0)), 1.0, 0)
            ps = [p for p in ps if p not in gp]
    for p in ps: R.add_part(p)
    cf = fr['cf']
    if a.fixcam:
        ex, ey, ez, tx, ty, tz = fl(a.fixcam); cam = R.look((ex, ey, ez), (tx, ty, tz), 60)
    else:
        cam = (np.array(cf[0:3]), np.array(cf[3:6]), np.array(cf[6:9]), -np.array(cf[9:12]), fr['fov'])
    R.OUT = '/tmp/gd'
    sys.stdout = open(os.devnull, 'w')
    R.render('f', cam, parts, guis, bbs, els, grads, children, parent, W=W, H=H, ss=2, prefix='gd')
    sys.stdout = sys.__stdout__
    im = Image.open('/tmp/gd/gd_f.png').convert('RGB')
    ImageDraw.Draw(im).text((8, 4), '%.2f s' % fr['t'], font=font, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    sheet.append(im)
cols = a.cols; rows = (len(sheet) + cols - 1) // cols
out = Image.new('RGB', (cols * W, rows * H))
for i, im in enumerate(sheet): out.paste(im, ((i % cols) * W, (i // cols) * H))
p = ROOT + '/research/renders/v16_gundrop_%s.png' % a.name
out.save(p); print(p, len(sheet), 'frames')
