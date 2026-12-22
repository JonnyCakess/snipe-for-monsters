#!/usr/bin/env python3
"""Writes tools/stud_sizes.json: the in-game size (studs) of every monster / gun / dummy / egg, measured on the real
block models (Luau modules run in the test mock). Target sizes for modelling outside Roblox: 1 LEGO stud = 1 stud. size = height (guns: length), foot = max footprint.
Rerun after changing Config.Species / Guns / Dummies or the block models. Needs /tmp/luau/luau (or LUAU=path)."""
import json, os, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
LUAU = os.environ.get('LUAU', '/tmp/luau/luau')
SRC = '''
local C, MB, MK = MOD("Config"), MOD("MonsterBuilder"), MOD("ModelKit")
for s, sp in ipairs(C.Species) do
  local d = MB.VoxelDims(s)
  print(("SIZE|monster|%d|%s|%.3f|%.3f"):format(s, sp.name, d.h, math.max(d.w, d.d) * 1.25))
end
for g, gun in ipairs(C.Guns) do
  local lo, hi = MK.VoxelBlaster(g):GetBoundingBoxMinMax(true)
  print(("SIZE|gun|%d|%s|%.3f|0"):format(g, gun.name, hi.Z - lo.Z))
end
for d, dum in ipairs(C.Dummies) do
  local lo, hi = MK.VoxelDummy(d):GetBoundingBoxMinMax(true)
  print(("SIZE|dummy|%d|%s Dummy|%.3f|%.3f"):format(d, dum.name, hi.Y - lo.Y, math.max(hi.X - lo.X, hi.Z - lo.Z) * 1.25))
end
'''
with tempfile.TemporaryDirectory() as t:
    open(t + '/s.luau', 'w').write(SRC)
    subprocess.check_call(['python3', D + '/../tests/mesh/bundle.py', t + '/s.luau', t + '/b.luau'])
    out = subprocess.run([LUAU, t + '/b.luau'], capture_output=True, text=True, check=True).stdout
rows = []
for line in out.splitlines():
    if line.startswith('SIZE|'):
        _, kind, i, name, size, foot = line.split('|')
        # size = height (guns: length); foot = widest footprint the game allows before it shrinks the mesh
        rows.append(dict(kind=kind, id=int(i), name=name, size=float(size), foot=float(foot)))
egg = open(D + '/../src/ReplicatedStorage/Shared/EggModels.luau').read()
import re
num = lambda k: float(re.search(k + r' = ([\d.]+)', egg)[1])
for i, n in enumerate(('MonsterEgg', 'RainbowEgg')):
    rows.append(dict(kind='egg', id=i + 1, name=n, size=num('EggModels.HEIGHT'), foot=round(2 * num('EggModels.RADIUS') * num('FOOT_CAP'), 3)))
with open(D + '/stud_sizes.json', 'w') as f:
    f.write('[\n' + ',\n'.join(json.dumps(r) for r in rows) + '\n]\n')
print(len(rows), 'sizes ->', D + '/stud_sizes.json')
