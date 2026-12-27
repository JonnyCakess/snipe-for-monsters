#!/usr/bin/env python3
"""v12 mesh tests: bundles the mock runtime + real game modules + stubs + a test file into one Luau script.
usage: python3 bundle.py <test.luau> <out.luau>"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
S = os.path.abspath(os.path.join(D, '..', '..', 'src'))
SH = S + '/ReplicatedStorage/Shared/'
CL = S + '/StarterPlayer/StarterPlayerScripts/Client/'
mods = [  # (name, folder global, path)
    ('Config', 'SHARED', SH + 'Config.luau'),
    ('WildPath', 'SHARED', SH + 'WildPath.luau'),
    ('MonsterMeshes', 'SHARED', SH + 'MonsterMeshes.luau'),
    ('MonsterBuilder', 'SHARED', SH + 'MonsterBuilder.luau'),
    ('GearMeshes', 'SHARED', SH + 'GearMeshes.luau'),
    ('ModelKit', 'SHARED', SH + 'ModelKit.luau'),
    ('EggModels', 'SHARED', SH + 'EggModels.luau'),
    ('ModelImport', 'SHARED', SH + 'ModelImport.luau'),
    ('PropKit', 'SHARED', SH + 'PropKit.luau'),
    ('Net', 'SHARED', D + '/stubs/Net.luau'),
    ('Effects', 'CLIENT', D + '/stubs/Effects.luau'),
    ('Store', 'CLIENT', D + '/stubs/Store.luau'),
    ('CreatureProfiles', 'SHARED', SH + 'CreatureProfiles.luau'),
    ('MonsterMotion', 'CLIENT', CL + 'MonsterMotion.luau'),
    ('CreatureRig', 'CLIENT', CL + 'CreatureRig.luau'),
    ('Footfall', 'CLIENT', CL + 'Footfall.luau'),
    ('WildRenderer', 'CLIENT', CL + 'WildRenderer.luau'),
    ('EggShow', 'CLIENT', CL + 'EggShow.luau'),
    ('Theme', 'UI', D + '/stubs/Theme.luau'),
    ('Thumbs', 'UI', CL + 'UI/Thumbs.luau'),
]
rd = lambda p: open(p, encoding='utf-8').read()
out = [rd(D + '/rt_base.luau'), rd(D + '/prelude.luau')]
for name, folder, path in mods:
    out.append('DEFMOD(%r, %s, function(script)\n%s\nend)' % (name, folder, rd(path)))
# the real callers of the gun / dummy models, cut out of their client scripts (used by test_gear.luau)
def cut(path, a, b):
    s = rd(path)
    i = s.index(a)
    return s[i:s.index(b, i)]
MC = CL + 'ModeController.luau'
out.append('function CALLERS(ModelKit, player, mode, gunIndex, gunColor, TweenService)\nlocal flashTween\n%s\n%s\n%s\n%s\n'
           'return { muzzlePos = muzzlePos, flashDummy = flashDummy, buildDropGun = buildDropGun, gunTemplate = gunTemplate }\nend' % (
    cut(MC, 'local function muzzlePos(', '\n----'),
    cut(MC, 'local function flashDummy(', 'local function trainFire('),
    cut(CL + 'GunDrop.luau', 'local function buildDropGun(', 'local cached: any'),
    cut(CL + 'UI/GunView.luau', 'local gunTemplates', '-- distance and centre').replace('ReplicatedStorage:', 'RS:')))
out.append(rd(sys.argv[1]))
open(sys.argv[2], 'w', encoding='utf-8').write('\n'.join(out))
