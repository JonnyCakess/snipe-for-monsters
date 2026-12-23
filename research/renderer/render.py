#!/usr/bin/env python3
"""SFM world preview renderer.
usage: python3 render.py [--dump /tmp/sfm_dump.txt] [--no-dump-refresh] view [view...]
  views are presets from VIEWS below (or 'all'); output research/renders/<prefix>_<view>.png
Pipeline: bundle.py -> luau mock run (real PlotService.Init) -> dump lines -> triangles -> ./raster (C) -> PNG
"""
import sys, os, math, struct, subprocess, re, html
import numpy as np
from PIL import Image

D = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(D, '..', 'renders')

def run_dump(path):
    b = '/tmp/sfm_render_bundle_%d.luau' % os.getpid()  # own file: several agents render at the same time
    subprocess.check_call(['python3', os.path.join(D, 'bundle.py')], env=dict(os.environ, SFM_BUNDLE=b))
    with open(path, 'w') as f:
        subprocess.check_call(['/tmp/luau/luau', b], stdout=f)
    os.remove(b)

def fl(s): return [float(x) for x in s.split(',')]

class Part: pass

# ---------------------------------------------------------------- v13 WP3: lighting + colour grade approximation
LIGHT = {}  # owner (Lighting / Atmosphere / ColorCorrectionEffect / ...) -> {prop: string}
GRADE_SRC = '/home/claude/sfm/src/StarterPlayer/StarterPlayerScripts/Client/GradeData.luau'
# views that show the scope camera (Grade: per-biome grade at the camera z + scope fog); every other view = lobby
SCOPE_VIEWS = {'scope0', 'lane_mid', 'lane_far', 'lane_tunnels', 'tunnel_close'}
FOG_K = 0.0077  # renderer fog extinction per stud per unit Atmosphere.Density (Density 0.3 -> 50 % at ~300 studs past StartDistance)

def lnum(owner, prop, d):
    try: return float(LIGHT[owner][prop])
    except Exception: return d

def lcol(owner, prop, d):
    try: return [float(x) for x in LIGHT[owner][prop].split(',')]
    except Exception: return list(d)

def grade_for(name, eye):
    """GradeData.Compute(mode, z) evaluated by the real client module (luau CLI). None if disabled/missing."""
    if os.environ.get('SFM_GRADE', '1') == '0' or not os.path.exists(GRADE_SRC): return None
    import shutil, json
    shutil.copy(GRADE_SRC, '/tmp/sfm_gradedata.luau')
    mode = 'scope' if name in SCOPE_VIEWS or name.startswith('zone') else 'lobby'
    beats = os.environ.get('SFM_GRADE_BEATS', '')  # e.g. "reveal=1,lucky=1"
    wl = ','.join('%s=%s' % (b.split('=')[0], b.split('=')[1] if '=' in b else '1') for b in beats.split(',') if b)
    src = ('local G = require("./sfm_gradedata")\n'
           'local g = G.Compute("%s", %f, {%s})\n'
           'for _, k in ipairs(G.NumFields) do print("N|" .. k .. "|" .. tostring(g[k])) end\n'
           'for _, k in ipairs(G.ColFields) do local c = g[k] print("C|" .. k .. "|" .. c[1] .. "," .. c[2] .. "," .. c[3]) end\n'
           % (mode, float(eye[2]), wl))
    open('/tmp/sfm_grade_q_%d.luau' % os.getpid(), 'w').write(src)
    out = subprocess.run(['/tmp/luau/luau', '/tmp/sfm_grade_q_%d.luau' % os.getpid()], cwd='/tmp', capture_output=True, text=True).stdout
    os.remove('/tmp/sfm_grade_q_%d.luau' % os.getpid())
    g = {}
    for line in out.splitlines():
        t = line.split('|')
        if t[0] == 'N': g[t[1]] = float(t[2])
        elif t[0] == 'C': g[t[1]] = [float(x) for x in t[2].split(',')]
    return g if 'sat' in g else None

def lum(c): return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]

# v18: energy of 1 unit of Lighting.Brightness on a surface facing the sun, ESTIMATED from the user's screenshots (grass
# 62b53e showed as about (124, 241, 88) with Brightness 2.4 and ColorShift_Top FFF1DC). SFM_SUN_K overrides it.
SUN_K = float(os.environ.get('SFM_SUN_K', '0.344'))
SHIFT_ADDS = os.environ.get('SFM_SHIFT', '1') == '1'  # ColorShift_Top adds to the sun colour (assumed)
OLD_LIGHT = os.environ.get('SFM_OLD_LIGHT') == '1'  # the renderer light used before v18

def to_lin(c): return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]

def sun_dir():
    """same formula as Lighting:GetSunDirection()"""
    if OLD_LIGHT or 'ClockTime' not in LIGHT.get('Lighting', {}): return [0.45, 0.8, 0.35]
    a = math.radians(15 * lnum('Lighting', 'ClockTime', 14)); d = math.radians(lnum('Lighting', 'GeographicLatitude', 41.7) - 23.5)
    return [math.sin(a) * math.cos(d), -math.cos(a) * math.cos(d), math.sin(d)]

def light_setup18(g):
    atm, haze = g['atmColor'], g['haze']
    hz = 1 - math.exp(-0.42 * haze)  # haze 0.9 -> 0.31, 2.6 -> 0.66
    top = [t + (a - t) * hz for t, a in zip([0.10, 0.44, 0.93], atm)]
    hor = [t + (a - t) * min(1, hz * 1.5) for t, a in zip([0.42, 0.74, 0.98], atm)]
    sh = to_lin(g['shift']); e = 2 ** g['exposure']; sky = to_lin([0.35, 0.60, 0.95]); ed = lnum('Lighting', 'EnvironmentDiffuseScale', 0)
    sun = [g['sun'] * SUN_K * e * (1 + (s if SHIFT_ADDS else 0)) for s in sh]
    amb = [(o + ed * 0.4 * s) * e for o, s in zip(to_lin(g['outdoor']), sky)]
    fog = [h + (a - h) * 0.5 for h, a in zip(hor, atm)]
    ext = [*sun, *amb, g['start'], g['density'] * FOG_K, *fog, 1 - 0.35 * g['offset']]
    return top, hor, ext, dict(tint=g['tint'], bright=g['bright'], contrast=g['contrast'], sat=g['sat'])

def light_setup(name, eye):
    """-> (sky top, sky horizon, ext floats[12] or None, cc dict or None)"""
    top, hor = [0.36, 0.62, 0.95], [0.72, 0.85, 0.98]
    if not LIGHT: return top, hor, None, None
    g = grade_for(name, eye)
    if g is not None and 'sun' in g and not OLD_LIGHT: return light_setup18(g)
    if g is None:  # server values only
        g = dict(density=lnum('Atmosphere', 'Density', 0.1), start=lnum('Atmosphere', 'StartDistance', 0),
                 offset=lnum('Atmosphere', 'Offset', 0.1), haze=lnum('Atmosphere', 'Haze', 0.6),
                 atmColor=lcol('Atmosphere', 'Color', hor), sat=lnum('ColorCorrectionEffect', 'Saturation', 0),
                 contrast=lnum('ColorCorrectionEffect', 'Contrast', 0), bright=lnum('ColorCorrectionEffect', 'Brightness', 0),
                 tint=lcol('ColorCorrectionEffect', 'TintColor', (1, 1, 1)))
    atm = g['atmColor']; haze = g['haze']
    hz = min(0.6, haze * 0.3)
    hor = [h + (a - h) * hz for h, a in zip(hor, atm)]
    top = [t_ + (a - t_) * min(0.25, haze * 0.08) for t_, a in zip(top, atm)]
    cst = lcol('Lighting', 'ColorShift_Top', (1, 0.973, 0.922)); key = [c / max(1e-3, lum(cst)) for c in cst]
    oa = lcol('Lighting', 'OutdoorAmbient', (0.549, 0.549, 0.569)); amb = [c / max(1e-3, lum(oa)) * (lum(oa) / 0.551) for c in oa]
    fogc = [h + (a - h) * 0.6 for h, a in zip(hor, atm)]
    ext = [*key, *amb, g['start'], g['density'] * FOG_K, *fogc, 1 - 0.35 * g['offset']]
    cc = dict(tint=g['tint'], bright=g['bright'], contrast=g['contrast'], sat=g['sat'])
    return top, hor, ext, cc

def color_correct(a, cc):
    """Roblox ColorCorrectionEffect approximation on a float HxWx3 image (0..1)"""
    a = a * np.array(cc['tint'])[None, None, :]
    a = a + cc['bright']
    a = (a - 0.5) * (1 + cc['contrast']) + 0.5
    L = (a * np.array([0.2126, 0.7152, 0.0722])[None, None, :]).sum(axis=2, keepdims=True)
    a = L + (a - L) * (1 + cc['sat'])
    return np.clip(a, 0, 1)

def parse(path):
    parts, guis, bbs, els, grads, meshes, parent, cls = {}, [], [], {}, {}, {}, {}, {}
    children = {}
    for line in open(path):
        line = line.rstrip('\n')
        if len(line) < 2 or line[1] != '|': continue
        t = line.split('|')
        k = t[0]
        if k == 'L':  # v13 WP3: Lighting / effect properties from lightdump.luau
            LIGHT.setdefault(t[1], {})[t[2]] = t[3]
            continue
        if k == 'P':
            p = Part()
            p.id = int(t[1]); p.pid = int(t[2]); p.cls = t[3]; p.shape = t[4]
            p.cf = np.array(fl(t[5]))
            p.size = np.array([float(t[6]), float(t[7]), float(t[8])])
            p.color = fl(t[9]); p.tr = float(t[10]); p.mat = t[11]
            p.top = t[12]; p.front = t[13]; p.path = t[14]; p.mesh = None
            # v8: all six surfaces (older dumps only had Top/Front: Front stood for the four sides)
            if len(t) > 18:
                p.surf = {'Top': t[12], 'Front': t[13], 'Bottom': t[15], 'Back': t[16], 'Left': t[17], 'Right': t[18]}
            else:
                p.surf = {'Top': t[12], 'Front': t[13], 'Bottom': '', 'Back': t[13], 'Left': t[13], 'Right': t[13]}
            parts[p.id] = p
            parent[p.id] = p.pid
        elif k == 'M':
            meshes[int(t[2])] = t[3]
        elif k == 'O':
            parent[int(t[1])] = int(t[2]); cls[int(t[1])] = t[3]
        elif k == 'S':
            guis.append(dict(id=int(t[1]), part=int(t[2]), face=t[3], pps=float(t[4]), enabled=t[6] == 'true',
                             name=t[7] if len(t) > 7 else '', parented=(t[8] == 'true') if len(t) > 8 else True))
        elif k == 'B':
            u = fl(t[3])
            bbs.append(dict(id=int(t[1]), part=int(t[2]), size=u, so=[float(t[4]), float(t[5]), float(t[6])], sow=[float(t[7]), float(t[8]), float(t[9])], maxd=float(t[10]), enabled=t[11] == 'true'))
        elif k == 'F':
            e = dict(id=int(t[1]), pid=int(t[2]), cls=t[3], pos=fl(t[4]), size=fl(t[5]), bg=fl(t[6]), bgt=float(t[7]), tc=fl(t[8]), text=t[9], vis=t[10] == 'true', anchor=fl(t[11]), ic=fl(t[12]), it=float(t[13]),
                     rich=(len(t) > 14 and t[14] == 'true'), xalign=(t[15] if len(t) > 15 else ''))
            els[e['id']] = e
            children.setdefault(e['pid'], []).append(e['id'])
        elif k == 'U':
            kp = []
            if t[3]:
                for s in t[3].split(';'):
                    a, b = s.split(':'); kp.append((float(a), float(b)))
            ckp = []
            if len(t) > 5 and t[5]:
                for s in t[5].split(';'):
                    a, b = s.split(':'); ckp.append((float(a), fl(b)))
            grads[int(t[2])] = dict(kp=kp, rot=float(t[4]), ckp=ckp)
    for pid, m in meshes.items():
        if pid in parts: parts[pid].mesh = m
    return parts, guis, bbs, els, grads, children, parent, cls

# ---------------------------------------------------------------- geometry
TRIS = []  # flat list of 20-float records

def addtri(a, b, c, col, alpha, flags, uv=(0, 0, 0, 0, 0, 0)):
    TRIS.append((*a, *b, *c, col[0], col[1], col[2], alpha, flags, *uv))

def cfparts(p):
    c = p.cf
    pos = c[0:3]; X = c[3:6]; Y = c[6:9]; Z = c[9:12]
    return pos, X, Y, Z

def addquad(a, b, c, d, col, alpha, flags, uv=None):
    if uv is None: uv = [(0, 0)] * 4
    addtri(a, b, c, col, alpha, flags, (*uv[0], *uv[1], *uv[2]))
    addtri(a, c, d, col, alpha, flags, (*uv[0], *uv[2], *uv[3]))

FACES = {  # name: (normal axis idx, sign, u axis idx, v axis idx)
    'Top': (1, 1, 0, 2), 'Bottom': (1, -1, 0, 2), 'Right': (0, 1, 2, 1), 'Left': (0, -1, 2, 1),
    'Back': (2, 1, 0, 1), 'Front': (2, -1, 0, 1)}

def box(p, col, alpha, flags_base):
    pos, X, Y, Z = cfparts(p)
    ax = [X, Y, Z]; s = p.size
    for name, (n, sg, ua, va) in FACES.items():
        st = 'Studs' in p.surf.get(name, '')  # v8: each of the six faces from its own Surface property
        fl_ = flags_base | (1 if st else 0)
        c = pos + ax[n] * (sg * s[n] / 2)
        U = ax[ua] * (s[ua] / 2); Vv = ax[va] * (s[va] / 2)
        pts = [c - U - Vv, c + U - Vv, c + U + Vv, c - U + Vv]
        uvs = [(0, 0), (s[ua], 0), (s[ua], s[va]), (0, s[va])]
        # winding: outward normal = cross(b-a, c-a) must point along sg*ax[n]
        nrm = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if np.dot(nrm, ax[n] * sg) < 0:
            pts = pts[::-1]; uvs = uvs[::-1]
        addquad(*pts, col, alpha, fl_, uvs)

def poly_solid(verts, faces, col, alpha, flags):
    # faces: lists of vertex indices; orient outward from centroid
    cen = sum(verts) / len(verts)
    for f in faces:
        pts = [verts[i] for i in f]
        fc = sum(pts) / len(pts)
        nrm = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if np.dot(nrm, fc - cen) < 0: pts = pts[::-1]
        for i in range(1, len(pts) - 1):
            addtri(pts[0], pts[i], pts[i + 1], col, alpha, flags)

def wedge(p, col, alpha, flags):
    pos, X, Y, Z = cfparts(p); s = p.size / 2
    L = lambda x, y, z: pos + X * x * s[0] + Y * y * s[1] + Z * z * s[2]
    v = [L(-1, -1, -1), L(1, -1, -1), L(1, -1, 1), L(-1, -1, 1), L(-1, 1, 1), L(1, 1, 1)]
    poly_solid(v, [[0, 1, 2, 3], [3, 2, 5, 4], [0, 1, 5, 4], [0, 3, 4], [1, 2, 5]], col, alpha, flags)

def corner(p, col, alpha, flags):
    pos, X, Y, Z = cfparts(p); s = p.size / 2
    L = lambda x, y, z: pos + X * x * s[0] + Y * y * s[1] + Z * z * s[2]
    v = [L(-1, -1, -1), L(1, -1, -1), L(1, -1, 1), L(-1, -1, 1), L(1, 1, -1)]
    poly_solid(v, [[0, 1, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], col, alpha, flags)

def cylinder(p, col, alpha, flags, seg=14):
    pos, X, Y, Z = cfparts(p)
    L = p.size[0]; r = min(p.size[1], p.size[2]) / 2
    a0 = pos - X * L / 2; a1 = pos + X * L / 2
    ring = [(Y * math.cos(2 * math.pi * i / seg) + Z * math.sin(2 * math.pi * i / seg)) * r for i in range(seg)]
    for i in range(seg):
        j = (i + 1) % seg
        q = [a0 + ring[i], a0 + ring[j], a1 + ring[j], a1 + ring[i]]
        nrm = np.cross(q[1] - q[0], q[2] - q[0])
        if np.dot(nrm, ring[i] + ring[j]) < 0: q = q[::-1]
        addquad(*q, col, alpha, flags)
        t0 = [a0, a0 + ring[j], a0 + ring[i]]
        if np.dot(np.cross(t0[1] - t0[0], t0[2] - t0[0]), -X) < 0: t0 = t0[::-1]
        addtri(*t0, col, alpha, flags)
        t1 = [a1, a1 + ring[i], a1 + ring[j]]
        if np.dot(np.cross(t1[1] - t1[0], t1[2] - t1[0]), X) < 0: t1 = t1[::-1]
        addtri(*t1, col, alpha, flags)

def ellipsoid(p, col, alpha, flags, rx, ry, rz, nu=12, nv=8):
    pos, X, Y, Z = cfparts(p)
    def P(i, j):
        th = 2 * math.pi * i / nu; ph = math.pi * j / nv - math.pi / 2
        return pos + X * (rx * math.cos(ph) * math.cos(th)) + Y * (ry * math.sin(ph)) + Z * (rz * math.cos(ph) * math.sin(th))
    for i in range(nu):
        for j in range(nv):
            q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]
            c = (q[0] + q[2]) / 2
            nrm = np.cross(q[2] - q[0], q[3] - q[1])
            if np.dot(nrm, c - pos) < 0: q = q[::-1]
            addtri(q[0], q[1], q[2], col, alpha, flags); addtri(q[0], q[2], q[3], col, alpha, flags)

def add_part(p):
    alpha = 1 - p.tr
    if alpha < 0.02: return
    col = p.color
    flags = 0
    if 'Neon' in p.mat:
        flags |= 2 | 4; col = [min(1, c * 1.25 + 0.08) for c in col]
    if 'ForceField' in p.mat: alpha *= 0.4
    if p.mesh and 'Sphere' in p.mesh:
        ellipsoid(p, col, alpha, flags, *(p.size / 2)); return
    if 'Ball' in p.shape:
        d = min(p.size) / 2; ellipsoid(p, col, alpha, flags, d, d, d); return
    if 'Cylinder' in p.shape: cylinder(p, col, alpha, flags); return
    if p.cls == 'WedgePart': wedge(p, col, alpha, flags); return
    if p.cls == 'CornerWedgePart': corner(p, col, alpha, flags); return
    box(p, col, alpha, flags)

# ---------------------------------------------------------------- GUIs
FONT_PATH = '/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf'
GLYPH_EM = 40
_GLYPHS = {}

def _runs_to_rects(a):
    """binary bitmap (rows y down) -> list of (x0,y0,x1,y1) rects, horizontal runs merged vertically"""
    rects, open_ = [], {}
    Hh, Ww = a.shape
    for yy in range(Hh + 1):
        runs = set()
        if yy < Hh:
            row = a[yy]; xx = 0
            while xx < Ww:
                if row[xx]:
                    x0 = xx
                    while xx < Ww and row[xx]: xx += 1
                    runs.add((x0, xx))
                else: xx += 1
        nopen = {}
        for r_ in runs:
            nopen[r_] = open_.pop(r_, yy)
        for r_, y0 in open_.items(): rects.append((r_[0], y0, r_[1], yy))
        open_ = nopen
    return rects

def glyph(ch):
    g = _GLYPHS.get(ch)
    if g: return g
    from PIL import ImageFont, ImageDraw, ImageFilter
    font = ImageFont.truetype(FONT_PATH, GLYPH_EM)
    adv = font.getlength(ch)
    asc, desc = font.getmetrics()
    Wg = int(adv) + 8; Hg = asc + desc + 8
    im = Image.new('L', (Wg, Hg), 0)
    ImageDraw.Draw(im).text((4, 4), ch, font=font, fill=255)
    a = np.array(im) > 110
    d = np.array(im.filter(ImageFilter.MaxFilter(5))) > 60
    g = dict(adv=adv, h=asc + desc, fill=_runs_to_rects(a), stroke=_runs_to_rects(d))
    _GLYPHS[ch] = g
    return g

def text_rects(txt, x, y, w, h, tc, xalign, depth):
    """TextScaled label -> glyph rects in canvas units (x right, y down)"""
    gs = [glyph(c) for c in txt]
    adv = sum(g['adv'] for g in gs)
    lh = gs[0]['h'] if gs else GLYPH_EM
    if adv <= 0: return []
    k = min(h * 0.92 / lh, w * 0.96 / adv)  # canvas units per glyph pixel
    tw = adv * k
    if 'Left' in xalign: x_ = x
    elif 'Right' in xalign: x_ = x + w - tw
    else: x_ = x + (w - tw) / 2
    y_ = y + (h - lh * k) / 2
    out = []
    for g in gs:
        for (a0, b0, a1, b1) in g['stroke']:
            out.append((x_ + (a0 - 4) * k, y_ + (b0 - 4) * k, x_ + (a1 - 4) * k, y_ + (b1 - 4) * k, [0.06, 0.05, 0.05], 0.95, depth + 0.5))
        for (a0, b0, a1, b1) in g['fill']:
            out.append((x_ + (a0 - 4) * k, y_ + (b0 - 4) * k, x_ + (a1 - 4) * k, y_ + (b1 - 4) * k, tc, 1.0, depth + 0.6))
        x_ += g['adv'] * k
    return out

def grad_segments(e, grads):
    """split an element into (x0,x1,y0,y1 in 0..1, alpha mult, colour mult) segments by its UIGradient"""
    g = grads.get(e['id'])
    if not g or (not g['kp'] and not g['ckp']):
        return [(0, 1, 0, 1, 1.0, None)]
    kp = g['kp'] or [(0, 0), (1, 0)]
    segs = []
    vertical = abs((g['rot'] % 180) - 90) < 1
    for i in range(len(kp) - 1):
        t0, a0 = kp[i]; t1, a1 = kp[i + 1]
        if t1 - t0 < 1e-4: continue
        am = 1 - (a0 + a1) / 2
        cm = None
        if g['ckp']:
            tm = (t0 + t1) / 2
            cs = g['ckp']; cm = cs[0][1]
            for j in range(len(cs) - 1):
                if cs[j][0] <= tm <= cs[j + 1][0]:
                    f = (tm - cs[j][0]) / max(1e-6, cs[j + 1][0] - cs[j][0])
                    cm = [cs[j][1][k] + (cs[j + 1][1][k] - cs[j][1][k]) * f for k in range(3)]
        if vertical: segs.append((0, 1, t0, t1, am, cm))
        else: segs.append((t0, t1, 0, 1, am, cm))
    return segs

def gui_rects(root_id, cw, ch, els, grads, children, k_off=1.0):
    """yield (x0,y0,x1,y1, colour, alpha) in canvas units (top-left origin, y down)"""
    out = []
    def walk(pid, px0, py0, pw, ph, depth):
        for cid in children.get(pid, []):
            e = els[cid]
            if not e['vis']: continue
            xs, xo, ys, yo = e['size']; w = xs * pw + xo * k_off; h = ys * ph + yo * k_off
            pxs, pxo, pys, pyo = e['pos']
            x = px0 + pxs * pw + pxo * k_off - e['anchor'][0] * w
            y = py0 + pys * ph + pyo * k_off - e['anchor'][1] * h
            a = 1 - e['bgt']
            if a > 0.02 and w > 0 and h > 0:
                for (sx0, sx1, sy0, sy1, am, cm) in grad_segments(e, grads):
                    col = e['bg'] if cm is None else [e['bg'][i] * cm[i] for i in range(3)]
                    if a * am > 0.02:
                        out.append((x + sx0 * w, y + sy0 * h, x + sx1 * w, y + sy1 * h, col, a * am, depth))
            if e['cls'] in ('TextLabel', 'TextButton') and e['text'].strip():
                # v8: real glyphs (Poppins Bold bitmap -> rects) so mirrored / upside-down text is visible
                txt = e['text']
                if e.get('rich'):
                    txt = html.unescape(re.sub(r'<[^>]*>', '', txt))
                out.extend(text_rects(txt, x, y, w, h, e['tc'], e.get('xalign', ''), depth))
            if e['cls'] in ('ImageLabel', 'ImageButton') and e['it'] < 0.9:
                out.append((x + w * 0.15, y + h * 0.15, x + w * 0.85, y + h * 0.85, e['ic'], 0.6, depth + 0.4))
            walk(cid, x, y, w, h, depth + 1)
    walk(root_id, 0, 0, cw, ch, 0)
    out.sort(key=lambda r: r[6])
    return out

def add_surface_gui(g, parts, els, grads, children):
    p = parts.get(g['part'])
    if p is None or not g['enabled'] or not g.get('parented', True): return
    face = g['face'].split('.')[-1]
    if face not in FACES: return
    pos, X, Y, Z = cfparts(p); ax = [X, Y, Z]; s = p.size
    n, sg, _, _ = FACES[face]
    # canvas axes (u right, v down)
    if face == 'Top': U, Vd, du, dv = X, Z, s[0], s[2]
    elif face == 'Bottom': U, Vd, du, dv = X, -Z, s[0], s[2]
    elif face == 'Front': U, Vd, du, dv = -X, -Y, s[0], s[1]
    elif face == 'Back': U, Vd, du, dv = X, -Y, s[0], s[1]
    elif face == 'Right': U, Vd, du, dv = -Z, -Y, s[2], s[1]
    else: U, Vd, du, dv = Z, -Y, s[2], s[1]
    c = pos + ax[n] * (sg * s[n] / 2 + 0.01)
    origin = c - U * du / 2 - Vd * dv / 2
    pps = g['pps']
    cw, ch = du * pps, dv * pps
    nrm_ = ax[n] * sg
    rects = gui_rects(g['id'], cw, ch, els, grads, children)
    rank = {d: i for i, d in enumerate(sorted(set(r[6] for r in rects)))}  # one depth layer per gui z level
    for li, (x0, y0, x1, y1, col, a, dep) in enumerate(rects):
        x0, x1 = max(0, x0), min(cw, x1); y0, y1 = max(0, y0), min(ch, y1)
        if x1 <= x0 or y1 <= y0: continue
        o_ = origin + nrm_ * min(0.08, 0.004 * (1 + rank[dep]))
        P = lambda x, y: o_ + U * (x / pps) + Vd * (y / pps)
        q = [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)]
        if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), ax[n] * sg) < 0: q = q[::-1]
        addquad(*q, col, min(1, a), 8 | 4 | 16)  # 16: one-sided (a SurfaceGui is invisible from behind)

def add_billboards(bbs, parts, els, grads, children, parent, cam):
    eye, R, Up, F, tanH, Hpx = cam
    byparent = {}
    for p in parts.values(): byparent.setdefault(p.pid, p)
    for b in bbs:
        if not b['enabled']: continue
        p = parts.get(b['part']) or byparent.get(b['part'])
        if p is None: continue
        pos = p.cf[0:3] + R * b['so'][0] + Up * b['so'][1] + F * (-b['so'][2]) + np.array(b['sow'])
        dist = np.dot(pos - eye, F)
        if dist < 1 or np.linalg.norm(pos - eye) > b['maxd']: continue
        k = 2 * tanH * dist / Hpx  # studs per screen pixel
        xs, xo, ys, yo = b['size']
        w = xs + xo * k; h = ys + yo * k
        if w <= 0 or h <= 0: continue
        S = 100.0  # canvas units per stud
        origin = pos - R * w / 2 + Up * h / 2
        rects = gui_rects(b['id'], w * S, h * S, els, grads, children, k_off=k * S)
        rank = {d: i for i, d in enumerate(sorted(set(r[6] for r in rects)))}
        for li, (x0, y0, x1, y1, col, a, dep) in enumerate(rects):
            o_ = origin - F * min(0.2, 0.01 * (1 + rank[dep]))
            P = lambda x, y: o_ + R * (x / S) - Up * (y / S)
            q = [P(x0, y0), P(x1, y0), P(x1, y1), P(x0, y1)]
            if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), -F) < 0: q = q[::-1]
            addquad(*q, col, min(1, a), 8 | 2 | 4)

# ---------------------------------------------------------------- cameras
def look(eye, tgt, fov=70):
    eye = np.array(eye, float); tgt = np.array(tgt, float)
    F = tgt - eye; F /= np.linalg.norm(F)
    R = np.cross(F, [0, 1, 0]); R /= np.linalg.norm(R)
    U = np.cross(R, F)
    return eye, R, U, F, fov

def plot_origin(i, cfg):
    return cfg[i]

VIEWS = {}

def load_origins():
    """plot origins from the dump: the 'Plots/PlotN' base ground part named 'Ground' is not reliable, so use
    PLOTORIGIN lines printed by dump.luau"""
    o = {}
    for line in open(DUMP):
        if line.startswith('W|'):
            t = line.strip().split('|')
            o[int(t[1])] = np.array(fl(t[2]))
    return o

def local(cfv, x, y, z):
    pos = cfv[0:3]; X = cfv[3:6]; Y = cfv[6:9]; Z = cfv[9:12]
    return pos + X * x + Y * y + Z * z

def make_views(orig):
    v = {}
    o1 = orig.get(1); o4 = orig.get(4)
    BY = 12
    L = lambda o, x, y, z: local(o, x, BY + y, z)
    # (a) third person on plot 1: behind a player in the pen looking at the gun shop / sell stall
    o6 = orig.get(6)
    # v9 compact plot (pitch 100, pen x -38..22 z 16..56, stalls z 6, training x 36, spawn (4, 66), back cliff z 82)
    v['plot_stalls'] = look(L(o1, -2, 8, -15), L(o1, -24, 3, 7), 70)  # stall row (facing -Z) from the open grass
    v['plot_spawn_signs'] = look(L(o1, 20, 9, 70), L(o1, 25, 4, 8), 70)  # from the spawn: back faces of the cap / dummy signs
    # v9b: training area on the open front grass (pad (30, -4), dummy (30, -20), TrainCam (40, 26, 16) -> (30, 15, -18))
    for k_ in (1, 3, 4, 6):
        o_ = orig.get(k_)
        v['train_cam' + ('' if k_ == 1 else str(k_))] = look(local(o_, 31, 24, 6), local(o_, 24, 15, -18), 70)
    v['plot6_edge'] = look(local(o6, 20, 22, -16), local(o6, 50, 14, 20), 70)  # plot 6 right side vs row end cliff
    v['plot1_edge'] = look(local(o1, -20, 22, -16), local(o1, -50, 14, 20), 70)  # plot 1 left side vs row end cliff
    v['plot_pen'] = look(L(o1, 4, 13, 78), L(o1, -8, 0, 36), 70)
    v['pen_t0'] = look(L(o1, -8, 34, -6), L(o1, -8, 0, 36), 60)  # pen from above-front (wander snapshots)
    v['pen_t1'] = v['pen_t0']
    v['plot_train'] = look(L(o1, 14, 8, 10), L(o1, 24, 2, -20), 70)
    v['plot_train3'] = look(L(orig.get(3), 14, 8, 10), L(orig.get(3), 24, 2, -20), 70)
    v['plot_back'] = look(L(o1, -10, 9, 30), L(o1, -25, 6, 82), 70)
    v['gunshop'] = look(L(o1, -26, 7, -6), L(o1, -35, 4, 6), 70)
    v['sell'] = look(L(o1, -14, 6, -6), L(o1, -20, 4, 6), 70)
    v['sign_close'] = look(L(o1, 36, 6, -6), L(o1, 36, 4, 8), 70)
    v['plot_top'] = look(L(o1, 0, 70, 105), L(o1, 0, 0, 30), 60)
    v['train'] = look(L(o1, 10, 9, -34), L(o1, 30, 3, -10), 70)  # training area seen from the lane side
    # (b) v7 row: player on plot 3's field looking along the ledge (lane / trench on the left, like SFA's
    # plot_ledge_path_players_sniping_from_ledge frame)
    o3 = orig.get(3)
    FG = float(o3[2])  # v7b: plots start FrontGap behind the ledge (world z 0)
    v['ledge_row'] = look(L(o3, -30, 12, 34 - FG), L(o3, 60, -6, -FG), 70)
    v['ledge_row_far'] = look((-150, BY + 16, 40), (60, BY - 6, -4), 60)
    # (c) from plot 3's snipe pad down the lane (camera before scoping), and from the centre (Bounty Hunter)
    v['ledge_lane'] = look(L(o3, 0, 9, 2 - FG), (0, 4, -260), 70)
    v['ledge'] = look((0, BY + 9, 14), (0, 4, -160), 70)
    v['ledge_low'] = look((-20, BY + 5.5, 6), (20, BY - 2, 4), 70)
    v['bounty'] = look((6, BY + 7, 36), (-2, BY + 2, 13), 60)
    # trench in front of the row looking back at the plateau front face (caves, drips, ledge line)
    v['front_face'] = look((-200, 9, -60), (-200, 6, 10), 70)
    v['front_face_trench'] = look((-60, 7, -22), (-200, 6, 2), 70)
    v['front_face_wide'] = look((-60, 26, -110), (-150, 6, 10), 70)
    v['lane_far'] = look((0, 10, -400), (0, 6, -700), 70)
    # (d) overview: plot row from above-behind, and from in front above the lane mouth
    v['row_over'] = look((0, 330, 380), (0, 0, 20), 60)
    v['row_over_front'] = look((0, 150, -260), (0, 0, 60), 60)
    v['overhead'] = look((0, 150, -150), (0, 0, 75), 62)  # like the user's in-game screenshot
    # shared leaderboards (back cliff, centre seam) + pen opening toward the lane
    v['boards'] = look((40, BY + 10, FG + 10), (84, BY + 14, -4), 70)  # v9c: boards right of the lane, seen from the plots
    v['pen_front'] = look(L(o1, 0, 16, -26), L(o1, 0, 0, 40), 70)
    v['row_end'] = look((160, 60, 50), (250, 20, 60), 70)
    v['row_end_left'] = look((-160, 60, 50), (-250, 20, 60), 70)
    v['seam'] = look((-74, 30, 20), (-74, 10, 90), 70)  # seam between plots 2 and 3 (x -74)
    # v7 VALLEY views
    v['scope0'] = look((0, 13, -26), (0, 11, -200), 62)
    v['lane_tunnels'] = look((-12, 9, -420), (40, 5, -470), 70)
    v['tunnel_close'] = look((10, 6, -455), (40, 5, -462), 70)
    v['lane_mid'] = look((0, 13, -600), (0, 10, -800), 62)
    v['trench_ledge'] = look((-160, 21, 3), (-160, 14, -60), 70)
    v['trench_corner'] = look((-110, 20, 4), (-10, 10, -40), 70)
    v['sky_over'] = look((0, 600, 500), (0, 0, -300), 60)
    v['sky_over_far'] = look((0, 900, 900), (0, 0, -900), 60)
    v['side_over'] = look((-900, 400, 0), (0, 0, -400), 60)
    v['valley_over'] = look((0, 220, 120), (0, 0, -250), 60)
    v['over'] = look((0, 260, 260), (0, 0, -140), 60)
    # v8: renderer fixture (testsign.luau): each 'ABC' sign viewed from outside its gui face
    v['test_front'] = look((0, 600, -9), (0, 600, 0), 50)
    v['test_back'] = look((40, 600, 9), (40, 600, 0), 50)
    v['test_right'] = look((89, 600, 0), (80, 600, 0), 50)
    v['test_left'] = look((111, 600, 0), (120, 600, 0), 50)
    v['test_lookat'] = look((160, 600, 9), (160, 600, 0), 50)
    v['test_lookat_behind'] = look((160, 600, -9), (160, 600, 0), 50)
    # v8: billboard signs seen from where the player approaches them (plot 1)
    # v8: stalls / chest face -Z (the ledge): view them from the open grass in front of the plot
    v['sign_gunshop'] = look(L(o1, -35, 6, -12), L(o1, -35, 7, 6), 60)
    v['sign_sell'] = look(L(o1, -20, 6, -12), L(o1, -20, 7, 6), 60)
    v['sign_chest'] = look(L(o1, -9, 4, -4), L(o1, -9, 3, 6), 60)
    # whole plot seen like a shop front: player on the open grass in front of plot 1 looking +Z, eye height
    v['plot_front'] = look(L(o1, 0, 9, -17), L(o1, 0, 3, 26), 80)
    # v14: eggs in the pen (SFM_PEN_EGGS=1): from the front, from inside the pen, from the hatch scene's camera side
    v['eggs_pen_front'] = look(L(o1, 5, 8, 2), L(o1, 11, 2, 26), 70)
    v['eggs_pen_inside'] = look(L(o1, 4, 9, 44), L(o1, 6, 1.5, 20), 70)
    v['eggs_pen_top'] = look(L(o1, 0, 42, -8), L(o1, 0, 0, 32), 60)
    v['front_spot'] = look(L(o1, 0, 5, -6), L(o1, 0, 4, 30), 70)  # what a player sees at Config.PlotFrontCFrame
    v['ledge_from_lane'] = look((10, 9, -45), (0, 9, 4), 70)  # plateau front face (studded dirt) + ledge from the lane
    v['sign_bounty'] = look((-2, BY + 6, 30), (-2, BY + 4, 13), 60)  # players come from the plots (+Z)
    return v

FACE_N = {'Front': (2, -1), 'Back': (2, 1), 'Right': (0, 1), 'Left': (0, -1), 'Top': (1, 1), 'Bottom': (1, -1)}

def gui_face_frame(p, face):
    """world centre + outward normal of a part face"""
    pos, X, Y, Z = cfparts(p); ax = [X, Y, Z]
    n, sg = FACE_N[face]
    nrm = ax[n] * sg
    return pos + nrm * (p.size[n] / 2), nrm

def sign_views(parts, guis):
    """v8: head-on view of every text SurfaceGui sign on plot 1 + the shared leaderboards, from its readable side"""
    v = {}
    k = 0
    for g in guis:
        p = parts.get(g['part'])
        if p is None or not g['enabled'] or not g.get('parented', True): continue
        nm = p.path.split(':')[-1]
        if not (nm.startswith('SignPanel_') or nm == 'LeaderboardPanel'): continue
        if not (p.path.startswith('Plots/Plot1/') or '/Row' in p.path or p.path.startswith('Row')
                or 'Leaderboards' in p.path): continue
        face = g['face'].split('.')[-1]
        c, nrm = gui_face_frame(p, face)
        d = max(p.size[0], p.size[1]) * 1.25 + 2
        eye = c + nrm * d
        if nm == 'LeaderboardPanel':
            k += 1; key = 'sign_board%d' % k
        else:
            key = 'sign_' + nm[len('SignPanel_'):] + ('_back' if face == 'Back' else '')
        v[key] = look(eye, c, 50)
        v[key + '_behind'] = look(c - nrm * d, c, 50)
    return v

def render(name, cam, parts, guis, bbs, els, grads, children, parent, W=960, H=540, ss=2, prefix='v6'):
    global TRIS
    eye, R, U, F, fov = cam
    tanH = math.tan(math.radians(fov) / 2)
    base = list(TRIS)
    add_billboards(bbs, parts, els, grads, children, parent, (eye, R, U, F, tanH, H))
    Wr, Hr = W * ss, H * ss
    sun = np.array(sun_dir()); sun /= np.linalg.norm(sun)
    top, hor, ext, cc = light_setup(name, eye)
    hdr = [Wr, Hr, *eye, *R, *U, *F, tanH, *sun, *top, *hor, 1400.0, 1.0]
    fn = '/tmp/sfm_tris_%d.bin' % os.getpid()
    arr = np.array(TRIS, dtype=np.float32)
    with open(fn, 'wb') as f:
        f.write(struct.pack('<26f', *hdr))
        if ext is not None:
            f.write(struct.pack('<f', 7777.0 if OLD_LIGHT or grade_for(name, eye) is None else 7778.0))
            f.write(struct.pack('<12f', *ext))
        f.write(struct.pack('<i', len(TRIS)))
        f.write(arr.tobytes())
    TRIS = base
    subprocess.check_call([os.path.join(D, 'raster'), fn, '/tmp/sfm_out_%d.ppm' % os.getpid()])
    im = Image.open('/tmp/sfm_out_%d.ppm' % os.getpid())
    im.load()
    for f_ in (fn, '/tmp/sfm_out_%d.ppm' % os.getpid()): os.remove(f_)
    if cc is not None:
        im = Image.fromarray((color_correct(np.asarray(im).astype(np.float32) / 255.0, cc) * 255 + 0.5).astype(np.uint8))
    im = im.resize((W, H), Image.LANCZOS)
    if os.environ.get('SFM_GREY'):  # v13 WP3: grayscale value check copy (LIVING_WORLD.md c, principle 5)
        im.convert('L').save(os.path.join(OUT, '%s_%s_grey.png' % (prefix, name)))
    out = os.path.join(OUT, '%s_%s.png' % (prefix, name))
    im.save(out)
    print('wrote', out, len(arr), 'tris')

DUMP = '/tmp/sfm_dump.txt'

if __name__ == '__main__':
    args = sys.argv[1:]
    prefix = 'v6'
    if '--prefix' in args:
        i = args.index('--prefix'); prefix = args[i + 1]; del args[i:i + 2]
    if '--no-dump' not in args: run_dump(DUMP)
    else: args.remove('--no-dump')
    src = os.path.join(D, 'raster.c')
    exe = os.path.join(D, 'raster')
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
        subprocess.check_call(['gcc', '-O3', '-march=native', '-o', exe, src, '-lm'])
    parts, guis, bbs, els, grads, children, parent, cls = parse(DUMP)
    print(len(parts), 'parts', len(guis), 'surfaceguis', len(bbs), 'billboards')
    for p in parts.values(): add_part(p)
    for g in guis: add_surface_gui(g, parts, els, grads, children)
    views = make_views(load_origins())
    views.update(sign_views(parts, guis))
    names = args or ['all']
    if 'all' in names: names = list(views.keys())
    for n in names:
        render(n, views[n], parts, guis, bbs, els, grads, children, parent, prefix=prefix)
