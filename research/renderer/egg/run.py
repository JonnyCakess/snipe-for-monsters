# v9 egg key-frame renderer: python3 run.py '[["name", "{species, \"drop\"|\"walk\", t | {\"P\"|\"hatch\", dt}, seed, skipPlopAt?, hatchAt?}"]]' -> research/renders/v9_egg_<name>.png
import sys, os, re, json, subprocess
sys.path.insert(0, '/home/claude/sfm/research/renderer')
import numpy as np
import render as R
D = '/home/claude/sfm/research/renderer'
S = '/home/claude/sfm/src/'
rd = lambda p: open(p).read()
def bundle(scene):
    out = [rd(D + '/mock.luau'), rd(D + '/extra.luau'), rd(D + '/prelude.luau'), 'SVC.CollectionService = {AddTag=function() end}',
           'do local I = getmetatable(Instance.new("Part")); local old = I.__index; I.__index = function(t, k) if k == "Position" then local c = rawget(t, "_props").CFrame; return c and c.p end return old(t, k) end end',
           'local MODS={}']
    for name, path in [('Config', S + 'ReplicatedStorage/Shared/Config.luau'), ('MonsterBuilder', S + 'ReplicatedStorage/Shared/MonsterBuilder.luau'),
                       ('EggShow', S + 'StarterPlayer/StarterPlayerScripts/Client/EggShow.luau')]:
        src = rd(path)
        src = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', r'MODS.\1', src)
        src = re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', src)
        out.append('MODS.%s = (function()\n%s\nend)()' % (name, src))
    out.append('SCENE = ' + scene)
    out.append(rd('/home/claude/sfm/research/renderer/egg/scene.luau'))
    open('/tmp/v9egg/bundle.luau', 'w').write('\n'.join(out))
os.makedirs('/tmp/v9egg', exist_ok=True)
frames = json.loads(sys.argv[1])
exe = os.path.join(D, 'raster')
for fr in frames:
    name, scene = fr
    bundle(scene)
    res = subprocess.run(['/tmp/luau/luau', '/tmp/v9egg/bundle.luau'], capture_output=True, text=True)
    if res.returncode != 0 or 'WARN' in res.stdout:
        print(res.stdout[-3000:], res.stderr[-3000:])
        if res.returncode != 0: sys.exit(1)
    open('/tmp/v9egg/d.txt', 'w').write(res.stdout)
    cam = None
    for line in res.stdout.splitlines():
        if line.startswith('C|'):
            t = line.split('|'); e = [float(x) for x in t[1].split(',')]; g = [float(x) for x in t[2].split(',')]; cam = R.look(e, g, float(t[3]))
        if line.startswith('#T') or line.startswith('#N'): print(name, line)
    parts, guis, bbs, els, grads, children, parent, cls = R.parse('/tmp/v9egg/d.txt')
    R.TRIS = []
    for p in parts.values(): R.add_part(p)
    # 16:9 like a phone/PC, same vertical FOV
    R.render(name, cam, parts, guis, bbs, els, grads, children, parent, W=800, H=450, ss=2, prefix='v9_egg')
