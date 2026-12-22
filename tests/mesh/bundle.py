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
    ('Net', 'SHARED', D + '/stubs/Net.luau'),
    ('Effects', 'CLIENT', D + '/stubs/Effects.luau'),
    ('Store', 'CLIENT', D + '/stubs/Store.luau'),
    ('WildRenderer', 'CLIENT', CL + 'WildRenderer.luau'),
    ('EggShow', 'CLIENT', CL + 'EggShow.luau'),
    ('Theme', 'UI', D + '/stubs/Theme.luau'),
    ('Thumbs', 'UI', CL + 'UI/Thumbs.luau'),
]
rd = lambda p: open(p, encoding='utf-8').read()
out = [rd(D + '/rt_base.luau'), rd(D + '/prelude.luau')]
for name, folder, path in mods:
    out.append('DEFMOD(%r, %s, function(script)\n%s\nend)' % (name, folder, rd(path)))
out.append(rd(sys.argv[1]))
open(sys.argv[2], 'w', encoding='utf-8').write('\n'.join(out))
