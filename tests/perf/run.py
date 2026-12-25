#!/usr/bin/env python3
"""v16 performance tests, see README "Performance". usage: run.py [--dims] (--dims: write Shared/VoxelSizes.luau)"""
import os, re, subprocess, sys
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.dirname(os.path.dirname(D))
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
mods = ''.join('DEFMOD(%r, CLIENT, function(script)\n%s\nend)\n' % (n, rd(cl + n + '.luau')) for n in ('PenLod', 'PerfHud'))
open('/tmp/sfm_perf_units_src.luau', 'w', encoding='utf-8').write(mods + rd(D + '/units.luau'))
out = bundle('/tmp/sfm_perf_units_src.luau', 'units')
print(out.strip()); fails += 'UNIT FAILS 0' not in out

out = bundle(D + '/motion.luau', 'motion')  # v28: gaits stay inside the hit area
print(out.strip()); fails += 'MOTION FAILS 0' not in out
old = rd(D + '/v15/WildRenderer.luau')
exact = old.replace('local CULL_EVERY = 12', 'local CULL_EVERY = 1').replace('local LOD_BEHIND_DIST = 60', 'local LOD_BEHIND_DIST = 1e9').replace('math.abs(sy - cur) < 0.002', 'math.abs(sy - cur) < 1e-9'); assert exact != old
pre = 'FRAMES = %s VIEWS = true FAR = %%s' % os.environ.get('FRAMES', '400')
res = {}
for name, swap, far in (('exact', exact, 'false'), ('v15', old, 'false'), ('new', None, 'false'), ('new+far', None, 'true')):
    out = bundle(D + '/scene.luau', name, pre % far, swap)
    shots = {int(a): (b, float(c)) for a, b, c in re.findall(r'^SHOT (\d+) (\S+) (\S+)$', out, re.M)}
    tot = dict((k, float(v)) for k, v in re.findall(r'(\w+)=([-\d.]+)', re.search(r'^TOTAL (.*)$', out, re.M)[1]))
    views = {a: (float(b), float(c)) for a, b, c in re.findall(r'^VIEW (\w+) ms=(\S+) parts=(\S+)$', out, re.M)}
    res[name] = (shots, tot, views, out)
    print('\n%-8s %s' % (name, ' '.join('%s=%g' % x for x in tot.items())))
    for l in out.splitlines():
        if l.startswith(('BANDS', 'STATS', 'LEAK', 'WARN')): print('        ', l)
    print('         ' + '  '.join('%s: %.1f parts, %.3f ms' % (k, v[1], v[0]) for k, v in sorted(views.items())))
early = set()
def diff(a, b):
    same = wrong = 0; worst = 0; early.clear()
    for f, (i, d) in res[a][0].items():
        j, e = res[b][0][f]
        if i == '-' and j != '-' and e > 600: early.add(j)  # already shown, where the old game had not built it yet
        elif i != j: wrong += 1
        else:
            same += 1; worst = max(worst, abs(d - e))
    return wrong, worst
print()
n = len(res['exact'][0]); hits = sum(1 for i, _ in res['exact'][0].values() if i != '-')
check(hits > n * .15 and hits < n * .95, '%d shots, %d hit a monster' % (n, hits))
w, d = diff('exact', 'v15'); print('      v15 against exact poses: %d other results, up to %.2f studs' % (w, d))
for v in ('new', 'new+far'):
    w, d = diff('exact', v)
    check(w == 0 and d < .02, '%s: %d other results, hit point up to %.4f studs off' % (v, w, d))
    t, o = res[v][1], res['v15'][1]
    if early: print('      (%d monsters beyond 600 studs could be hit earlier than in v15, which had not built them yet)' % len(early))
    check(t['worstPx'] <= 1.5, '%s: monsters on screen are at most %.2f px behind (v15 %.2f)' % (v, t['worstPx'], o['worstPx']))
    check(t['face'] <= 6, '%s: heads at most %.1f degrees off the walking direction on screen (v15 %.1f)' % (v, t['face'], o['face']))
    check(t['popped'] <= o['popped'], '%s: appeared in the open on screen: %d (v15 %d), nearest at %.0f studs (v15 %.0f)' % (v, t['popped'], o['popped'], t['popDist'], o['popDist']))
    check(t['parts'] < o['parts'], '%s: parts moved per frame %.1f (v15 %.1f), script time %.0f %%' % (v, t['parts'], o['parts'], 100 * t['ms'] / o['ms']))
    check('LEAK entries 144' in res[v][3], v + ': no wilds left over after 40 catches')
print('\nPERF FAILS %d' % fails); sys.exit(1 if fails else 0)
