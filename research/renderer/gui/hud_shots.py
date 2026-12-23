#!/usr/bin/env python3
"""HUD pictures (scene_hud.luau). usage: hud_shots.py OUT_PREFIX [--src SRC] [--snaps walk,train] [--sizes 1468x764,844x390]
Adds PromptUI / PadSigns / TagDisplay / HunterMark + ProximityPromptService to the normal GUI bundle."""
import os, sys, argparse
D = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault('SFM_GUI_FONT', os.path.join(D, 'FredokaOne-Regular.ttf'))
os.environ.setdefault('SFM_THUMBS', '1')
sys.path.insert(0, D)
import gui_render as G
ap = argparse.ArgumentParser()
ap.add_argument('out'); ap.add_argument('--src', default=os.path.join(D, '../../../src'))
ap.add_argument('--snaps', default='walk,event,train,snipe,far,world'); ap.add_argument('--sizes', default='1468x764,844x390')
a = ap.parse_args()
base = G.bundle
def bundle(src, scene, vw, vh, snap, rebuild):
    p = base(src, scene, vw, vh, snap, rebuild)
    t = open(p).read()
    c = os.path.join(src, 'StarterPlayer/StarterPlayerScripts/Client')
    add = ['SERVICE_PPS = { PromptShown = NEW_SIGNAL(), PromptHidden = NEW_SIGNAL() }',
           'do local g = game.GetService function game:GetService(n) if n == "ProximityPromptService" then return SERVICE_PPS end if n == "TextChatService" then return {} end return g(self, n) end end']
    for n in ('PromptUI', 'TagDisplay', 'HunterMark'):
        add.append('MODSRC["%s"] = [=====[\n%s]=====]\nmakeModule(CLIENT, "%s", "%s")' % (n, open(os.path.join(c, n + '.luau')).read(), n, n))
    if 'Gloss' not in open(os.path.join(c, 'UI/Hud.luau')).read(): add.append('SCENE_BEFORE = true')
    i = t.rindex('SCENE = { vw')
    open(p, 'w').write(t[:i] + '\n'.join(add) + '\n' + t[i:])
    return p
G.bundle = bundle
for z in a.sizes.split(','):
    vw, vh = z.split('x')
    for s in a.snaps.split(','):
        sys.argv = ['x', '--scene', 'scene_hud.luau', '--vw', vw, '--vh', vh, '--snap', s, '--src', a.src, '--out', '%s_%s_%s' % (a.out, s, 'phone' if int(vw) < 900 else 'pc')]
        G.main()
