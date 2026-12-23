#!/usr/bin/env python3
"""v18 props: builds the lane offline (real Decor + ZoneDress + PropKit in the renderer's mock) and renders it.
usage: world.py <out prefix> view [view ...]     views: z<b> (scope camera as the game parks it before zone b), z<b>+40 (40 studs
further down the lane), z<b>L / z<b>R (looking at one slope), hub
env: MESH=1 props as the Blender models in models/props (else the block fallback)   DUMP=file   ZONES=1-6 (build only these)
     NODRESS=1 without ZoneDress   FLAT=1 neutral light (not the game's grade)"""
import os, re, sys, subprocess, math, struct
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(D)); RD = R + '/research/renderer'
sys.path.insert(0, RD)
LUAU = os.environ.get('LUAU', '/tmp/luau/luau')
rd = lambda p: open(p, encoding='utf-8').read()
S = R + '/src/ServerScriptService/Server/'; SH = R + '/src/ReplicatedStorage/Shared/'
TMP = os.environ.get('SFM_TMP', '/tmp/sfm_props'); os.makedirs(TMP, exist_ok=True)
def bundle(tail, mesh=False, name='world'):
    out = [rd(RD + '/' + f) for f in ('mock.luau', 'extra.luau', 'prelude.luau')] + ['local MODS={}\nSVC.ReplicatedStorage.FindFirstChild = function() end']
    mods = [('Config', SH), ('PropKit', SH), ('Build', S), ('WorldArt', S), ('DecorExtra', S), ('ZoneDress', S), ('Decor', S), ('Atmosphere', S)]
    for n, d in mods:
        if not os.path.exists(d + n + '.luau'): continue
        if n == 'ZoneDress' and os.environ.get('NODRESS'): continue
        s = rd(d + n + '.luau')
        if n == 'Decor': s = s.replace('script.Parent:FindFirstChild("ZoneDress")', 'MODS.ZoneDress').replace('pcall(require, inst)', 'true, inst')
        s = re.sub(r'require\((?:ReplicatedStorage:WaitForChild\("Shared"\)|Shared):WaitForChild\("(\w+)"\)\)', r'MODS.\1', s)
        s = re.sub(r'require\(script\.Parent\.(\w+)\)', r'MODS.\1', s); s = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'MODS.\1', s)
        s = re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', s)
        s = s.replace('script.Parent:FindFirstChild("ZoneDress")', 'MODS.ZoneDress and { ClassName = "ModuleScript" }').replace('pcall(require, inst)', 'true, MODS.ZoneDress')
        out.append('MODS.%s = (function()\n%s\nend)()' % (n, s))
    if mesh:
        out.append('MODS.PropKit.Hook = function(b, name, cf, s) print(table.concat({ "X", b, name, s, cf.p.X, cf.p.Y, cf.p.Z, cf.x.X, cf.x.Y, cf.x.Z, cf.y.X, cf.y.Y, cf.y.Z, cf.z.X, cf.z.Y, cf.z.Z }, "|")) end')
    out.append(tail)
    p = '%s/%s.luau' % (TMP, name); open(p, 'w', encoding='utf-8').write('\n'.join(out))
    r = subprocess.run([LUAU, p], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stdout[-3000:] + r.stderr[-3000:])
    for l in r.stdout.splitlines():
        if l.startswith('WARN') or l.startswith('#INIT\tfalse'): print(l)
    return r.stdout
def zones():
    z = os.environ.get('ZONES')
    if not z: return ''
    a, b = (z.split('-') + [z])[:2]
    return 'do local B = MODS.Config.BiomeZ LO, HI = %s, %s end\n' % (a, b)
WORLD = '''MODS.PlotService = { Init = function() local root = Instance.new("Folder") root.Name = "Map" if MODS.Atmosphere then pcall(MODS.Atmosphere.Apply) end
 MODS.Decor.BuildValley(root) %s end }
'''
def glb(path):
    """triangles (n,3,3) and one colour per triangle, in Roblox axes (front -Z)"""
    import json, io, numpy as np
    from PIL import Image
    d = open(path, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); b = d[20 + n + 8:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(b, t, a['count'] * k, o).reshape(-1, k)
    p = j['meshes'][0]['primitives'][0]; V = acc(p['attributes']['POSITION']).astype(float); T = acc(p['attributes']['TEXCOORD_0']); F = acc(p['indices']).reshape(-1, 3)
    v = j['bufferViews'][j['images'][0]['bufferView']]; im = np.asarray(Image.open(io.BytesIO(b[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGB')) / 255.
    uv = T[F]; H, W = im.shape[:2]; c = 0
    for w in ((.34, .33, .33), (.6, .2, .2), (.2, .6, .2), (.2, .2, .6)):
        q = (uv * np.array(w)[None, :, None]).sum(1); c = c + im[np.clip((q[:, 1] * H).astype(int), 0, H - 1), np.clip((q[:, 0] * W).astype(int), 0, W - 1)] / 4
    V = V * np.array([-1, 1, -1]) * 1.0          # glTF front is +Z, ours -Z (half turn)
    return V[F], c
def main():
    import render as Q, numpy as np
    from PIL import Image
    prefix, views = sys.argv[1], sys.argv[2:]; mesh = bool(os.environ.get('MESH'))
    dump = os.environ.get('DUMP') or TMP + '/dump.txt'
    world = 'MODS.Decor.BuildWorld(root)'
    s = bundle(zones() + WORLD % world + rd(RD + '/dump.luau') + '\n' + rd(RD + '/lightdump.luau'), mesh); open(dump, 'w').write(s)
    parts, guis, bbs, els, grads, ch, par, cls = Q.parse(dump)
    for p in parts.values(): Q.add_part(p)
    base = np.array(Q.TRIS, np.float32); extra = []; cache = {}; nt = 0
    for l in s.splitlines():
        if not l.startswith('X|'): continue
        t = l.split('|'); key = 'Z%02d_%s' % (int(t[1]), t[2]); f = [float(x) for x in t[3:]]
        if key not in cache: cache[key] = glb(R + '/models/props/' + key + '.glb')
        T, C = cache[key]; M = np.array(f[4:13]).reshape(3, 3); W = (T * f[0]) @ M + np.array(f[1:4]); a = np.zeros((len(T), 20), np.float32)
        a[:, :9] = W.reshape(-1, 9); a[:, 9:12] = C; a[:, 12] = 1; extra.append(a); nt += len(T)
    if extra: base = np.concatenate([base] + extra)
    print(len(parts), 'parts', nt, 'mesh triangles')
    Q.SCOPE_VIEWS |= set(views); sun = np.array([0.45, 0.8, 0.35] if os.environ.get('FLAT') else Q.sun_dir()); sun /= np.linalg.norm(sun)
    for v in views:
        m = re.match(r'z(\d+)([LR]?)([+-]\d+)?$', v)
        if v == 'hub': cam = Q.look((0, 21, 14), (0, 6, -160), 70)
        else:
            b = int(m[1]); z = min(-3, -(b - 1) * 110 + 14) - int(m[3] or 0); y = 13 - 2 * min(1, b / 18)
            cam = Q.look((0, y, z), {'': (0, y - 3, z - 200), 'L': (-46, 24, z - 55), 'R': (46, 24, z - 55)}[m[2]], 62)
        eye, Rt, U, F, fov = cam; W_, H_, ss = 1100, 620, 2; top, hor, ext, cc = Q.light_setup(v, eye) if not os.environ.get('FLAT') else ([.20, .50, .93], [.70, .85, .98], [1.12, 1.04, .9, .92, .97, 1.12, 90, .0016, .62, .80, .95, .92], None)
        fn = '%s/tris%d.bin' % (TMP, os.getpid())
        with open(fn, 'wb') as f:
            f.write(struct.pack('<26f', W_ * ss, H_ * ss, *eye, *Rt, *U, *F, math.tan(math.radians(fov) / 2), *sun, *top, *hor, 1400., 1.))
            if ext is not None: f.write(struct.pack('<13f', 7777. if os.environ.get('FLAT') or Q.OLD_LIGHT or Q.grade_for(v, eye) is None else 7778., *ext))
            f.write(struct.pack('<i', len(base))); f.write(base.tobytes())
        subprocess.check_call([RD + '/raster', fn, fn + '.ppm']); im = Image.open(fn + '.ppm')
        if cc is not None: im = Image.fromarray((Q.color_correct(np.asarray(im).astype(np.float32) / 255., cc) * 255 + .5).astype(np.uint8))
        o = '%s_%s.png' % (prefix, v); im.resize((W_, H_), Image.LANCZOS).save(o); print('wrote', o); os.remove(fn); os.remove(fn + '.ppm')
if __name__ == '__main__': main()
