#!/usr/bin/env python3
"""v16 performance tests, see README "Performance". usage: run.py [--dims] (--dims: write Shared/VoxelSizes.luau)"""
import os, re, subprocess, sys
D = '/home/claude/sfm/tests/perf'; R = os.path.dirname(os.path.dirname(D))
LUAU = os.environ.get('LUAU', '/tmp/luau/luau')
sys.path.insert(0, R + '/tests/mesh')
SIZES = R + '/src/ReplicatedStorage/Shared/VoxelSizes.luau'
rd = lambda p: open(p, encoding='utf-8').read()
def bundle(test, name, pre='', swap=None):
    out = '/tmp/sfm_perf_%s.luau' % name
    subprocess.run([sys.executable, R + '/tests/mesh/bundle.py', test, out], check=True)
    s = rd(out)
    if swap:
        new = rd(R + '/src/StarterPlayer/StarterPlayerScripts/Client/WildRenderer.luau'); assert new in s
        s = s.replace(new, swap)
    if os.path.exists(SIZES) and '--dims' not in sys.argv:
        s = s.replace("DEFMOD('MonsterBuilder'", "DEFMOD('VoxelSizes', SHARED, function(script)\n%s\nend)\nDEFMOD('MonsterBuilder'" % rd(SIZES), 1)
    open(out, 'w', encoding='utf-8').write(pre + '\n' + s)
    r = subprocess.run([LUAU, out], capture_output=True, text=True)
    open('/tmp/team/monsters/%s.out'%name,'w').write(r.stdout)
    if r.returncode: sys.exit(name + ' failed\n' + r.stdout[-2000:] + r.stderr[-2000:])
    return r.stdout
fails = 0
def check(ok, text):
    global fails
    fails += not ok
    print(('ok    ' if ok else 'FAIL  ') + text)

if '--dims' in sys.argv:
    out = bundle(D + '/dims.luau', 'dims')
    rows = re.findall(r'^DIM (\d+) (\S+) (\S+) (\S+) (.*)$', out, re.M); assert len(rows) == 150
    open(SIZES, 'w', encoding='utf-8').write('-- Written by tests/perf/run.sh --dims, don\'t edit: size of each block monster { height, width, depth, shape key }.\n'
        '-- Used by MonsterBuilder.VoxelDims to size the 3D meshes without building the block model first.\nreturn {\n'
        + ''.join('\t[%s] = { %s, %s, %s, "%s" },\n' % r for r in rows) + '}\n')
    print('wrote', SIZES); sys.exit()

cl = R + '/src/StarterPlayer/StarterPlayerScripts/Client/'
old = rd(D + '/v15/WildRenderer.luau')
exact = old.replace('local CULL_EVERY = 12', 'local CULL_EVERY = 1').replace('local LOD_BEHIND_DIST = 60', 'local LOD_BEHIND_DIST = 1e9').replace('math.abs(sy - cur) < 0.002', 'math.abs(sy - cur) < 1e-9'); assert exact != old

pre = 'FRAMES = 40 VIEWS = true FAR = %s'
best={}
orig=rd('/tmp/team/monsters/orig/WildRenderer.luau')
for rep in range(4):
    for name, swap in (('orig', orig), ('now', None)):
        out = bundle(D + '/scene.luau', 'bench_'+name, pre % 'false', swap)
        r={'TOTAL':float(re.search(r'TOTAL.*?ms=([\d.]+)',out)[1])}
        r.update({a: float(b) for a, b in re.findall(r'^VIEW (\w+) ms=(\S+)', out, re.M)})
        for k,v in r.items(): best[(k,name)]=min(v,best.get((k,name),9e9))
for k in sorted({k for k,_ in best}): print('%-8s before %.3f  now %.3f ms  (%+.0f %%)'%(k,best[(k,'orig')],best[(k,'now')],100*(best[(k,'now')]/best[(k,'orig')]-1)))
