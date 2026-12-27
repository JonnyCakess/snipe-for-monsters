#!/usr/bin/env python3
"""bundle for the growing-egg tests and pictures: the real Cinematic + EggShow + Vfx + FxTier + Effects + UI/Dice (+ Theme, PanelKit,
MonsterBuilder, EggModels, Config) on one simulated clock. usage: harness.py <driver.luau> <out.luau> ['lua prefix']"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(D + '/../..')
SH = R + '/src/ReplicatedStorage/Shared/'; CL = R + '/src/StarterPlayer/StarterPlayerScripts/Client/'; GUI = R + '/research/renderer/gui/'
rd = lambda p: open(p, encoding='utf-8').read()
def lstr(s):
    l = 1
    while ']' + '=' * l + ']' in s or '[' + '=' * l + '[' in s: l += 1
    return '[' + '=' * l + '[\n' + s + ']' + '=' * l + ']'
def bundle(driver, out, prefix=''):
    o = ['REAL_CLOCK = os.clock', rd(R + '/research/renderer/bullet/mock_client.luau'), 'B = { task = task, warn = warn, signal = NEW_SIGNAL, game = game, FRAME = FRAME }', rd(GUI + 'gui_mock.luau'), rd(D + '/glue.luau')]
    def mod(parent, name, path, src):
        o.append('MODSRC["%s"] = %s\nmakeModule(%s, "%s", "%s")' % (path, lstr(rd(src)), parent, name, path))
    for f in sorted(os.listdir(SH)):
        if f.endswith('.luau'): mod('SHARED_FOLDER', f[:-5], 'Shared/' + f[:-5], SH + f)
    for n in ('FxTier', 'Vfx', 'Effects', 'MonsterMotion', 'CreatureRig', 'EggShow', 'Cinematic'): mod('CLIENT', n, n, CL + n + '.luau')
    for f in sorted(os.listdir(CL + 'UI')):
        if f.endswith('.luau') and f not in ('init.luau', 'Thumbs.luau'): mod('CLIENT_UI', f[:-5], 'UI/' + f[:-5], CL + 'UI/' + f)
    o += [rd(GUI + 'stubs.luau'), prefix, rd(D + '/play.luau'), rd(driver)]
    open(out, 'w').write('\n'.join(o))
if __name__ == '__main__': bundle(*sys.argv[1:4])
