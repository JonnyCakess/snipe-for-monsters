#!/usr/bin/env python3
"""client bundle for the tutorial tests and pictures: the real UI (init, Hud, Panels ...), Tutorial, TutorialTrail, PromptUI on the GUI mock.
usage: bundle.py <out.luau> <walls.luau> <driver.luau> [more ...]    env THUMBS=1 = real 3D pictures in the windows"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(D + '/../..')
SRC = os.environ.get('SFM_TUT_SRC', R + '/src') + '/'; SH = SRC + 'ReplicatedStorage/Shared/'; CL = SRC + 'StarterPlayer/StarterPlayerScripts/Client/'; GUI = R + '/research/renderer/gui/'
rd = lambda p: open(p, encoding='utf-8').read()
def lstr(s):
    l = 1
    while ']' + '=' * l + ']' in s or '[' + '=' * l + '[' in s: l += 1
    return '[' + '=' * l + '[\n' + s + ']' + '=' * l + ']'
out, walls, drivers = sys.argv[1], sys.argv[2], sys.argv[3:]
o = [rd(R + '/research/renderer/mock.luau'), rd(GUI + 'gui_mock.luau'), 'MODSRC = MODSRC or {}']
def mod(parent, name, path, src): o.append('MODSRC["%s"] = %s\nmakeModule(%s, "%s", "%s")' % (path, lstr(rd(src)), parent, name, path))
for f in sorted(os.listdir(SH)):
    if f.endswith('.luau') and f != 'Net.luau': mod('SHARED_FOLDER', f[:-5], 'Shared/' + f[:-5], SH + f)
for n in ('FxTier', 'EggShow', 'PromptUI', 'TutorialTrail', 'Tutorial', 'PadSigns'): mod('CLIENT', n, n, CL + n + '.luau')
thumbs = os.environ.get('THUMBS') == '1'
if thumbs: o.append('REAL_THUMBS = true')
for f in sorted(os.listdir(CL + 'UI')):
    if f.endswith('.luau') and f != 'init.luau' and (thumbs or f != 'Thumbs.luau'): mod('CLIENT_UI', f[:-5], 'UI/' + f[:-5], CL + 'UI/' + f)
o.append('MODSRC["UI"] = %s\nrawset(CLIENT_UI, "_path", "UI")' % lstr(rd(CL + 'UI/init.luau')))
o += [rd(GUI + 'stubs.luau'), rd(walls), rd(D + '/harness.luau')] + [rd(f) for f in drivers]
open(out, 'w', encoding='utf-8').write('\n'.join(o))
