#!/usr/bin/env python3
"""bundles for the holding tests. usage: bundle.py server|client|panel <out.luau> <driver.luau> [more.luau ...]"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(D + '/../..')
SRC = R + '/src/'; SH = SRC + 'ReplicatedStorage/Shared/'; CL = SRC + 'StarterPlayer/StarterPlayerScripts/Client/'; GUI = R + '/research/renderer/gui/'
rd = lambda p: open(p, encoding='utf-8').read()
def lstr(s):
    l = 1
    while ']' + '=' * l + ']' in s or '[' + '=' * l + '[' in s: l += 1
    return '[' + '=' * l + '[\n' + s + ']' + '=' * l + ']'
kind, out, drivers = sys.argv[1], sys.argv[2], sys.argv[3:]
if kind == 'server':
    o = ['SOURCES = {}']
    for f in ['ReplicatedStorage/Shared/%s.luau' % n for n in ('Config', 'Net', 'Odds')] + ['ServerScriptService/Server/%s.luau' % n for n in ('GameService', 'DataService', 'HoldService', 'Guide')]:
        o.append('SOURCES["%s"] = %s' % (f, lstr(rd(SRC + f))))
    o.append(rd(R + '/tests/eggs/mock_server.luau'))
elif kind == 'client':
    o = ['SOURCES = {}']
    for n, p in [(f[:-5], SH + f) for f in sorted(os.listdir(SH)) if f.endswith('.luau')] + [(n, CL + n + '.luau') for n in ('FxTier', 'MonsterMotion', 'HoldPet')]:
        o.append('SOURCES["%s"] = %s' % (n, lstr(rd(p))))
    o += [rd(R + '/research/renderer/bullet/mock_client.luau'), rd(R + '/tests/gundrop/rt.luau'), rd(D + '/setup.luau')]
else:
    o = [rd(R + '/research/renderer/mock.luau'), rd(GUI + 'gui_mock.luau'), 'MODSRC = MODSRC or {}']
    def mod(parent, name, path, src): o.append('MODSRC["%s"] = %s\nmakeModule(%s, "%s", "%s")' % (path, lstr(rd(src)), parent, name, path))
    for f in sorted(os.listdir(SH)):
        if f.endswith('.luau'): mod('SHARED_FOLDER', f[:-5], 'Shared/' + f[:-5], SH + f)
    mod('CLIENT', 'FxTier', 'FxTier', CL + 'FxTier.luau')
    for f in sorted(os.listdir(CL + 'UI')):
        if f.endswith('.luau') and f not in ('init.luau', 'Thumbs.luau'): mod('CLIENT_UI', f[:-5], 'UI/' + f[:-5], CL + 'UI/' + f)
    o.append(rd(GUI + 'stubs.luau'))
o += [rd(f) for f in drivers]
open(out, 'w', encoding='utf-8').write('\n'.join(o))
