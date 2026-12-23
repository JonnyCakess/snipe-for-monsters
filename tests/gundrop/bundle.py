#!/usr/bin/env python3
"""v16 gun drop: client mock + rig simulation + real modules + a test / recorder file -> one Luau script.
usage: python3 bundle.py <out.luau> <file.luau> [more.luau ...]   (GD_MC=<path> uses another ModeController)"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__))
R = os.path.abspath(os.path.join(D, '..', '..'))
S, C = R + '/src/ReplicatedStorage/Shared/', R + '/src/StarterPlayer/StarterPlayerScripts/Client/'
files = {n: S + n + '.luau' for n in ('Config', 'ModelKit', 'GearMeshes')}
files.update({n: C + n + '.luau' for n in ('GunDrop', 'FxTier')})
files['BossShow'] = C + 'BossShow.luau'
files['ModeController'] = os.environ.get('GD_MC', C + 'ModeController.luau')
rd = lambda p: open(p, encoding='utf-8').read()
def lstr(s):
    l = 1
    while ']' + '=' * l + ']' in s: l += 1
    return '[' + '=' * l + '[\n' + s + ']' + '=' * l + ']'
out = ['SOURCES = {}'] + ['SOURCES["%s"] = %s' % (k, lstr(rd(f))) for k, f in files.items()]
out.append(rd(R + '/research/renderer/bullet/mock_client.luau'))
out += [rd(D + '/rt.luau'), rd(D + '/setup.luau')] + [rd(f) for f in sys.argv[2:]]
open(sys.argv[1], 'w', encoding='utf-8').write('\n'.join(out))
