#!/usr/bin/env python3
"""v16 dice renderer / checker (runs the real UI/Dice.Play on a simulated clock).

strip: python3 run.py strip NAME '{"tiers":[1,2],"vals":[5,3],"times":[0.1,0.2]}' [--vw 1280 --vh 720 --cols 4 --w 480 --crop x0,y0,x1,y1]
       -> research/renders/v16_dice_NAME.png, one cell per time ("times": [a, b, n] with "span": true = n even steps)
check: python3 run.py check '{"tiers":[..],"vals":[..],"skip":..}'
The 3D scene is rasterised by vpf.c with ViewportFrame lighting (ambient + one light, no shadows)."""
import sys, os, json, argparse, subprocess
import numpy as np
from PIL import Image, ImageDraw
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..', 'gui'))
import gui_render as G
OUT = os.path.join(D, '..', '..', 'renders')
SRC = '/home/claude/sfm/src'
VPF = '/tmp/vpf'

def lua_cfg(cfg):
    def v(x):
        if isinstance(x, bool): return 'true' if x else 'false'
        if isinstance(x, (int, float)): return repr(x)
        if isinstance(x, list): return '{' + ','.join(v(i) for i in x) + '}'
        if x is None: return 'nil'
        return json.dumps(x)
    return 'DCFG = {' + ','.join('%s=%s' % (k, v(x)) for k, x in cfg.items()) + '}\n'

def run_scene(cfg, vw=1280, vh=720, src=SRC):
    scene = '/tmp/v16dice_scene_%d.luau' % os.getpid()
    open(scene, 'w').write(lua_cfg(cfg) + open(os.path.join(D, 'scene_dice.luau')).read())
    path = G.bundle(src, scene, vw, vh, 'rich', False)
    r = subprocess.run([G.LUAU, path], capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stdout[-1500:] + r.stderr[-2500:])
    return r.stdout

def frames(out):
    cur, res = None, []
    for l in out.splitlines():
        if l.startswith('#FRAME'): cur = []
        elif l == '#ENDFRAME': res.append(cur); cur = None
        elif cur is not None: cur.append(l)
    return res

def draw(lines, vw, vh, bg):
    k = next((i for i, l in enumerate(lines) if l.startswith('#VPF')), None)
    root, nodes, extra = G.parse('\n'.join(lines[:k]))
    root.p['Size'] = {'t': 'UDim2', 'v': [0, vw, 0, vh]}
    G.layout(root, (0, 0, vw, vh), 1)
    orig = G.node_layer
    vid = int(lines[k].split()[1]) if k is not None else -1
    def node_layer(n):
        if n.id == vid:
            x, y, w, h = [v * G.SS for v in n.rect]
            W, H = int(round(w)), int(round(h))
            r = subprocess.run([VPF], input=('%d %d 2\n' % (W, H) + '\n'.join(lines[k + 1:])).encode(), capture_output=True)
            img = np.frombuffer(r.stdout, np.float32).reshape(H, W, 4)
            return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), 'RGBA'), int(round(x)), int(round(y))
        return orig(n)
    G.node_layer = node_layer
    try: return G.render(root, nodes, 0, 0, vw, vh, bg).convert('RGB')
    finally: G.node_layer = orig

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('mode'); ap.add_argument('a'); ap.add_argument('b', nargs='?')
    ap.add_argument('--vw', type=int, default=1280); ap.add_argument('--vh', type=int, default=720)
    ap.add_argument('--cols', type=int, default=4); ap.add_argument('--w', type=int, default=480); ap.add_argument('--crop')
    a = ap.parse_args()
    if not os.path.exists(VPF) or os.path.getmtime(VPF) < os.path.getmtime(D + '/vpf.c'):
        subprocess.check_call(['gcc', '-O2', '-o', VPF, D + '/vpf.c', '-lm'])
    if a.mode == 'check':
        print('\n'.join(l for l in run_scene(json.loads(a.a), a.vw, a.vh).splitlines() if l.startswith('#') or 'WARN' in l)); return
    cfg = json.loads(a.b)
    if cfg.pop('span', False):
        t0, t1, n = cfg['times']; cfg['times'] = [round(t0 + (t1 - t0) * i / (n - 1), 4) for i in range(int(n))]
    out = run_scene(cfg, a.vw, a.vh)
    for l in out.splitlines():
        if 'WARN' in l or '[UI]' in l: print(l[:300])
    bg = Image.open(os.path.join(D, '..', 'gui', 'bg.png')).convert('RGB').resize((a.vw, a.vh))
    cells = []
    for i, f in enumerate(frames(out)):
        im = draw(f, a.vw, a.vh, bg)
        if a.crop: im = im.crop([int(v) for v in a.crop.split(',')])
        im = im.resize((a.w, round(im.height * a.w / im.width)), Image.LANCZOS)
        ImageDraw.Draw(im).text((6, 4), '%.2f s' % cfg['times'][i], fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
        cells.append(im)
    rows = -(-len(cells) // a.cols); ch = cells[0].height
    sheet = Image.new('RGB', (a.cols * (a.w + 4) - 4, rows * (ch + 4) - 4), (20, 20, 26))
    for i, c in enumerate(cells): sheet.paste(c, (i % a.cols * (a.w + 4), i // a.cols * (ch + 4)))
    fn = os.path.abspath(os.path.join(OUT, 'v16_dice_%s.png' % a.a)); sheet.save(fn); print('wrote', fn, len(cells))

if __name__ == '__main__':
    main()
