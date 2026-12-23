#!/usr/bin/env python3
"""Offline Roblox GUI preview renderer (SFM UI).

usage: python3 gui_render.py --scene scene_shop.luau --vw 1280 --vh 720 --out PREFIX [--snap rich|empty]
                             [--pages] [--scroll Y ...] [--src SRC_DIR]
Pipeline: bundle (mock + module sources + scene) -> /tmp/luau/luau -> JSON-lines GUI tree ->
          layout (UDim2, AnchorPoint, UIScale, UIPadding, UIListLayout, UIGridLayout, AutomaticSize, AutomaticCanvasSize,
          UIAspectRatioConstraint, UITextSizeConstraint/TextScaled) -> raster with PIL at SSx supersampling
          (rounded corners, UIStroke border/text, UIGradient colour+transparency+rotation, nested Rotation, ZIndex
          Sibling order, ClipsDescendants, ScrollingFrame canvas + scrollbar, RichText <font color>) -> PNG.
Writes OUT_<n>.png per scroll position (or OUT.png for a single one).
"""
import sys, os, json, math, re, subprocess, argparse
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter

D = os.path.dirname(os.path.abspath(__file__))
LUAU = '/tmp/luau/luau'
FONT_PATH = '/usr/share/fonts/truetype/google-fonts/ofl/montserrat/Montserrat[wght].ttf'
FONT_VAR = 'ExtraBold'
# v19: SFM_GUI_FONT=/path.ttf draws with another font (FredokaOne-Regular.ttf next to this file = the game's real font)
if os.environ.get('SFM_GUI_FONT'):
    FONT_PATH, FONT_VAR = os.environ['SFM_GUI_FONT'], None
SS = 3

# ----------------------------------------------------------------------------------------------- bundle + run
def bundle(src, scene, vw, vh, snap, rebuild):
    ui = os.path.join(src, 'StarterPlayer/StarterPlayerScripts/Client/UI')
    shared = os.path.join(src, 'ReplicatedStorage/Shared')
    out = [open(os.path.join(D, '..', 'mock.luau')).read(), open(os.path.join(D, 'gui_mock.luau')).read()]

    def lstr(s):
        lvl = 1
        while ('[' + '=' * lvl + '[') in s or (']' + '=' * lvl + ']') in s:
            lvl += 1
        return '[' + '=' * lvl + '[\n' + s + ']' + '=' * lvl + ']'
    out.append('MODSRC = MODSRC or {}')
    out.append('MODSRC["Shared/Config"] = ' + lstr(open(os.path.join(shared, 'Config.luau')).read()))
    out.append('makeModule(SHARED_FOLDER, "Config", "Shared/Config")')
    # every shared model builder (3D items and monsters inside ViewportFrames)
    for fn in sorted(os.listdir(shared)):
        if fn.endswith('.luau') and fn != 'Config.luau':
            out.append('MODSRC["Shared/%s"] = %s' % (fn[:-5], lstr(open(os.path.join(shared, fn)).read())))
            out.append('makeModule(SHARED_FOLDER, "%s", "Shared/%s")' % (fn[:-5], fn[:-5]))
    out.append('MODSRC["FxTier"] = ' + lstr(open(os.path.join(ui, '..', 'FxTier.luau')).read()))
    out.append('makeModule(CLIENT, "FxTier", "FxTier")')
    real3d = os.environ.get('SFM_THUMBS') == '1'  # draw the real monsters in the thumbnails (slower)
    skip = {'init.luau'} if real3d else {'init.luau', 'Thumbs.luau'}
    if real3d:
        out.append('REAL_THUMBS = true')
    for fn in sorted(os.listdir(ui)):
        if not fn.endswith('.luau') or fn in skip:
            continue
        name = fn[:-5]
        out.append('MODSRC["UI/%s"] = %s' % (name, lstr(open(os.path.join(ui, fn)).read())))
        out.append('makeModule(CLIENT_UI, "%s", "UI/%s")' % (name, name))
    out.append(open(os.path.join(D, 'stubs.luau')).read())
    out.append('SCENE = { vw = %d, vh = %d, snap = "%s", rebuild = %s }' % (vw, vh, snap, 'true' if rebuild else 'false'))
    out.append(open(os.path.join(D, scene)).read())
    path = '/tmp/sfm_gui_bundle_%d.luau' % os.getpid()
    open(path, 'w').write('\n'.join(out))
    return path


def run(path):
    r = subprocess.run([LUAU, path], capture_output=True, text=True)
    if r.returncode != 0 or '#BEGIN' not in r.stdout:
        sys.stderr.write(r.stdout[-4000:] + '\n' + r.stderr[-4000:] + '\n')
        raise SystemExit('luau run failed')
    for line in r.stdout.splitlines():
        if line.startswith('WARN') or line.startswith('#TOAST') or line.startswith('#SIG') or 'error' in line.lower():
            if not line.startswith('{'):
                print('  luau:', line[:300])
    return r.stdout

# ----------------------------------------------------------------------------------------------- tree
class N:
    __slots__ = ('id', 'cls', 'p', 'kids', 'parent', 'comp', 'rect', 'S', 'M', 'clip', 'canvas', 'order', 'textlines', 'scrollY',
                 'contentRect', 'vp', 'vcam')

def parse(text):
    nodes = {}
    extra = {}
    order = 0
    for line in text.splitlines():
        if line.startswith('#EXTRA '):
            extra = json.loads(line[7:])
            continue
        if not line.startswith('{"id"'):
            continue
        d = json.loads(line)
        n = N()
        n.id, n.cls, n.p = d['id'], d['cls'], d['p']
        n.kids, n.comp, n.parent = [], {}, None
        n.order = order; order += 1
        n.scrollY = 0
        nodes[n.id] = n
        if d['pid'] in nodes:
            par = nodes[d['pid']]
            n.parent = par
            par.kids.append(n)
    root = next(iter(nodes.values()))
    COMP = ('UICorner', 'UIStroke', 'UIGradient', 'UIListLayout', 'UIGridLayout', 'UIPadding', 'UIScale', 'UITextSizeConstraint',
            'UIAspectRatioConstraint', 'UISizeConstraint', 'UIShadow')
    for n in nodes.values():
        n.vp = None
        if n.cls == 'ViewportFrame':  # its 3D content is drawn by viewport_layer
            n.vp = []
            stack = list(n.kids)
            while stack:
                k = stack.pop()
                if k.cls in ('Part', 'WedgePart'):
                    n.vp.append(k)
                stack.extend(k.kids)
            n.vp.sort(key=lambda k: k.id)
            n.vcam = next((k for k in n.kids if k.cls == 'Camera'), None)
            n.kids = [k for k in n.kids if k.cls not in ('Camera', 'WorldModel', 'Model')]
    for n in nodes.values():
        guis = []
        for k in n.kids:
            if k.cls in COMP:
                if k.cls in ('UIStroke', 'UIShadow'):
                    n.comp.setdefault(k.cls, []).append(k)
                else:
                    n.comp.setdefault(k.cls, k)
            else:
                guis.append(k)
        n.kids = guis
    return root, nodes, extra


GUI = {'Frame', 'TextLabel', 'TextButton', 'TextBox', 'ImageLabel', 'ImageButton', 'ScrollingFrame', 'ViewportFrame', 'CanvasGroup'}
TEXT = {'TextLabel', 'TextButton', 'TextBox'}

def g(n, k, d=None):
    v = n.p.get(k, d)
    return v

def u2(n, k, d=(0, 0, 0, 0)):
    v = n.p.get(k)
    return v['v'] if v else list(d)

def ud(n, k, d=(0, 0)):
    v = n.p.get(k)
    return v['v'] if v else list(d)

def v2(n, k, d=(0, 0)):
    v = n.p.get(k)
    return v['v'] if v else list(d)

def c3(n, k, d=(1, 1, 1)):
    v = n.p.get(k)
    return v['v'] if v else list(d)

# ----------------------------------------------------------------------------------------------- fonts / text
_fonts = {}
def font(px):
    px = max(1, int(round(px)))
    f = _fonts.get(px)
    if f is None:
        f = ImageFont.truetype(FONT_PATH, px)
        if FONT_VAR:
            f.set_variation_by_name(FONT_VAR)
        _fonts[px] = f
    return f

LINE_H = 1.2  # line box height / font size (FredokaOne ~1.21)

def strip_rich(s):
    return re.sub(r'<[^>]+>', '', s).replace('&lt;', '<').replace('&gt;', '>').replace('&amp;', '&')

def rich_runs(s, base):
    """-> list of (text, colour or None)"""
    runs = []
    stack = [None]
    pos = 0
    for m in re.finditer(r'<(/?)(\w+)([^>]*)>', s):
        if m.start() > pos:
            runs.append((s[pos:m.start()], stack[-1]))
        pos = m.end()
        close, tag, attrs = m.group(1), m.group(2).lower(), m.group(3)
        if tag == 'font':
            if close:
                if len(stack) > 1: stack.pop()
            else:
                cm = re.search(r'color\s*=\s*"#?([0-9a-fA-F]{6})"', attrs)
                stack.append(tuple(int(cm.group(1)[i:i + 2], 16) / 255 for i in (0, 2, 4)) if cm else stack[-1])
    if pos < len(s):
        runs.append((s[pos:], stack[-1]))
    return [(t.replace('&lt;', '<').replace('&gt;', '>').replace('&amp;', '&'), c) for t, c in runs]

def text_w(s, px):
    if not s:
        return 0
    return font(px).getlength(s)

def wrap(s, px, w):
    lines = []
    for para in s.split('\n'):
        words = para.split(' ')
        cur = ''
        for wd in words:
            t = wd if not cur else cur + ' ' + wd
            if text_w(t, px) <= w or not cur:
                cur = t
            else:
                lines.append(cur)
                cur = wd
        lines.append(cur)
    return lines

def fit_text(s, w, h, maxpx, minpx, wrap_ok):
    """largest px <= maxpx so text fits w x h. -> (px, lines)"""
    lo, hi = max(1, int(minpx)), max(1, int(maxpx))
    def ok(px):
        lines = wrap(s, px, w) if wrap_ok else [s]
        if len(lines) * px * LINE_H > h + 0.5:
            return None
        for ln in lines:
            if text_w(ln, px) > w + 0.5:
                return None
        return lines
    best = (lo, wrap(s, lo, w) if wrap_ok else [s])
    while lo <= hi:
        mid = (lo + hi) // 2
        r = ok(mid)
        if r is not None:
            best = (mid, r)
            lo = mid + 1
        else:
            hi = mid - 1
    return best

# ----------------------------------------------------------------------------------------------- layout
def corner_r(n, w, h, S):
    c = n.comp.get('UICorner')
    if not c:
        return 0
    sc, off = ud(c, 'CornerRadius', (0, 8))
    r = sc * min(w, h) + off * S
    return max(0, min(r, min(w, h) / 2))

def pad_of(n, w, h, S):
    p = n.comp.get('UIPadding')
    if not p:
        return 0, 0, 0, 0
    def P(k, base):
        sc, off = ud(p, k)
        return sc * base + off * S
    return P('PaddingLeft', w), P('PaddingTop', h), P('PaddingRight', w), P('PaddingBottom', h)

def scale_of(n):
    s = n.comp.get('UIScale')
    return g(s, 'Scale', 1) if s else 1

def base_size(n, pw, ph, pS):
    xs, xo, ys, yo = u2(n, 'Size', (0, 100, 0, 100))
    S = pS * scale_of(n)
    w = (xs * pw + xo * pS) * scale_of(n)
    h = (ys * ph + yo * pS) * scale_of(n)
    a = n.comp.get('UIAspectRatioConstraint')
    if a:
        ar = g(a, 'AspectRatio', 1) or 1
        at = g(a, 'AspectType', 'FitWithinMaxSize')
        dom = g(a, 'DominantAxis', 'Width')
        if at == 'ScaleWithParentSize':
            if dom == 'Width':
                h = w / ar
            else:
                w = h * ar
        else:
            if w / max(h, 1e-6) > ar:
                w = h * ar
            else:
                h = w / ar
    return w, h, S

def auto_size(n, w, h, S):
    """AutomaticSize X/Y: grow to content."""
    mode = g(n, 'AutomaticSize', 'None')
    if mode == 'None':
        return w, h
    ax = mode in ('X', 'XY')
    ay = mode in ('Y', 'XY')
    pl, pt, pr, pb = pad_of(n, w, h, S)
    cw, ch = 0, 0
    if n.cls in TEXT and not g(n, 'TextScaled', False):
        txt = strip_rich(g(n, 'Text', '')) if g(n, 'RichText', False) else g(n, 'Text', '')
        px = g(n, 'TextSize', 14) * S
        cw = text_w(txt, px)
        ch = px * LINE_H
    sizes = []
    lay = n.comp.get('UIListLayout')
    for k in n.kids:
        if not g(k, 'Visible', True):
            continue
        kw, kh, kS = base_size(k, w - pl - pr, h - pt - pb, S)
        kw, kh = auto_size(k, kw, kh, kS)
        sizes.append((k, kw, kh))
    if lay:
        padsc, padoff = ud(lay, 'Padding')
        horiz = g(lay, 'FillDirection', 'Vertical') == 'Horizontal'
        if horiz:
            tot = sum(s[1] for s in sizes) + max(0, len(sizes) - 1) * (padsc * w + padoff * S)
            cw = max(cw, tot); ch = max([ch] + [s[2] for s in sizes])
        else:
            tot = sum(s[2] for s in sizes) + max(0, len(sizes) - 1) * (padsc * h + padoff * S)
            ch = max(ch, tot); cw = max([cw] + [s[1] for s in sizes])
    else:
        for k, kw, kh in sizes:
            xs, xo, ys, yo = u2(k, 'Position')
            ax_, ay_ = v2(k, 'AnchorPoint')
            cw = max(cw, xo * S + kw * (1 - ax_))
            ch = max(ch, yo * S + kh * (1 - ay_))
    if ax:
        w = max(w, cw + pl + pr)
    if ay:
        h = max(h, ch + pt + pb)
    return w, h


def layout(n, rect, S):
    """n.rect = (x, y, w, h) absolute unrotated; lay out children."""
    n.rect = rect
    n.S = S
    x, y, w, h = rect
    pl, pt, pr, pb = pad_of(n, w, h, S)
    cx, cy, cw, ch = x + pl, y + pt, w - pl - pr, h - pt - pb
    scroll = n.cls == 'ScrollingFrame'
    if scroll:
        sbw = 0
        if g(n, 'VerticalScrollBarInset', 'None') in ('ScrollBar', 'Always'):
            sbw = g(n, 'ScrollBarThickness', 12) * S
        cvs = u2(n, 'CanvasSize', (0, 0, 2, 0))
        canvas_w = cvs[0] * w + cvs[1] * S
        canvas_h = cvs[2] * h + cvs[3] * S
        if g(n, 'AutomaticCanvasSize', 'None') in ('Y', 'XY'):
            canvas_h = 0
        canvas_w = max(canvas_w, w - sbw) if cvs[0] or cvs[1] else w - sbw
        # first pass: lay out in an unbounded canvas to measure
        pl, pt, pr, pb = pad_of(n, canvas_w, max(canvas_h, h), S)
        cx, cy, cw, ch = x + pl, y + pt, canvas_w - pl - pr, max(canvas_h, h) - pt - pb
    place_children(n, cx, cy, cw, ch, S)
    if scroll:
        bottom = y
        for k in n.kids:
            if g(k, 'Visible', True):
                bottom = max(bottom, subtree_bottom(k))
        auto_h = bottom - y + pb
        if g(n, 'AutomaticCanvasSize', 'None') in ('Y', 'XY'):
            canvas_h = max(canvas_h, auto_h)
        n.canvas = (canvas_w, max(canvas_h, h))
        n.contentRect = (x, y, canvas_w, canvas_h)

def subtree_bottom(n):
    b = n.rect[1] + n.rect[3]
    if n.cls != 'ScrollingFrame' and not g(n, 'ClipsDescendants', False):
        for k in n.kids:
            if g(k, 'Visible', True):
                b = max(b, subtree_bottom(k))
    return b

def sorted_kids(n, lay):
    ks = [k for k in n.kids]
    if lay is not None and g(lay, 'SortOrder', 'LayoutOrder') == 'LayoutOrder':
        ks.sort(key=lambda k: (g(k, 'LayoutOrder', 0), k.order))
    elif lay is not None and g(lay, 'SortOrder') == 'Name':
        ks.sort(key=lambda k: (str(g(k, 'Name', '')), k.order))
    return ks

def place_children(n, cx, cy, cw, ch, S):
    lay = n.comp.get('UIListLayout')
    grid = n.comp.get('UIGridLayout')
    if grid is not None:
        cs = u2(grid, 'CellSize', (0, 100, 0, 100)); cp = u2(grid, 'CellPadding', (0, 5, 0, 5))
        cellw, cellh = cs[0] * cw + cs[1] * S, cs[2] * ch + cs[3] * S
        padx, pady = cp[0] * cw + cp[1] * S, cp[2] * ch + cp[3] * S
        ks = [k for k in sorted_kids(n, grid) if g(k, 'Visible', True)]
        maxc = int(g(grid, 'FillDirectionMaxCells', 0) or 0)
        per = max(1, int((cw + padx + 1e-6) // (cellw + padx))) if cellw + padx > 0 else 1
        if maxc > 0:
            per = min(per, maxc)
        rows = (len(ks) + per - 1) // per
        ha = g(grid, 'HorizontalAlignment', 'Left'); va = g(grid, 'VerticalAlignment', 'Top')
        usedw = min(len(ks), per) * cellw + max(0, min(len(ks), per) - 1) * padx
        usedh = rows * cellh + max(0, rows - 1) * pady
        ox = cx + (0 if ha == 'Left' else (cw - usedw) / 2 if ha == 'Center' else cw - usedw)
        oy = cy + (0 if va == 'Top' else (ch - usedh) / 2 if va == 'Center' else ch - usedh)
        for i, k in enumerate(ks):
            r, c = divmod(i, per)
            kS = S * scale_of(k)
            layout(k, (ox + c * (cellw + padx), oy + r * (cellh + pady), cellw, cellh), kS)
        for k in n.kids:
            if not g(k, 'Visible', True):
                k.rect = (cx, cy, 0, 0); k.S = S
        return
    if lay is not None:
        horiz = g(lay, 'FillDirection', 'Vertical') == 'Horizontal'
        padsc, padoff = ud(lay, 'Padding')
        gap = padsc * (cw if horiz else ch) + padoff * S
        ks = [k for k in sorted_kids(n, lay) if g(k, 'Visible', True)]
        sizes = []
        for k in ks:
            kw, kh, kS = base_size(k, cw, ch, S)
            kw, kh = auto_size(k, kw, kh, kS)
            sizes.append((kw, kh, kS))
        ha = g(lay, 'HorizontalAlignment', 'Left'); va = g(lay, 'VerticalAlignment', 'Top')
        if horiz:
            tot = sum(s[0] for s in sizes) + gap * max(0, len(sizes) - 1)
            px = cx + (0 if ha == 'Left' else (cw - tot) / 2 if ha == 'Center' else cw - tot)
            for k, (kw, kh, kS) in zip(ks, sizes):
                py = cy + (0 if va == 'Top' else (ch - kh) / 2 if va == 'Center' else ch - kh)
                layout(k, (px, py, kw, kh), kS)
                px += kw + gap
        else:
            tot = sum(s[1] for s in sizes) + gap * max(0, len(sizes) - 1)
            py = cy + (0 if va == 'Top' else (ch - tot) / 2 if va == 'Center' else ch - tot)
            for k, (kw, kh, kS) in zip(ks, sizes):
                px = cx + (0 if ha == 'Left' else (cw - kw) / 2 if ha == 'Center' else cw - kw)
                layout(k, (px, py, kw, kh), kS)
                py += kh + gap
        for k in n.kids:
            if not g(k, 'Visible', True):
                k.rect = (cx, cy, 0, 0); k.S = S
        return
    for k in n.kids:
        kw, kh, kS = base_size(k, cw, ch, S)
        kw, kh = auto_size(k, kw, kh, kS)
        xs, xo, ys, yo = u2(k, 'Position')
        ax, ay = v2(k, 'AnchorPoint')
        px = cx + xs * cw + xo * S
        py = cy + ys * ch + yo * S
        layout(k, (px - ax * kw, py - ay * kh, kw, kh), kS)

# ----------------------------------------------------------------------------------------------- raster helpers
def seq_eval(kps, t):
    """kps: list of [time, v...] -> numpy eval over t array"""
    t = np.clip(t, 0, 1)
    times = np.array([k[0] for k in kps], dtype=np.float32)
    vals = np.array([k[1:] for k in kps], dtype=np.float32)
    out = np.empty(t.shape + (vals.shape[1],), dtype=np.float32)
    for c in range(vals.shape[1]):
        out[..., c] = np.interp(t, times, vals[:, c])
    return out

def grad_field(gr, W, H, ox, oy, w, h):
    """t parameter over a W x H layer whose element box is at (ox, oy, w, h)."""
    # v19: pixel geometry. The gradient line keeps its true angle and its end points snap to the element's edges
    # (docs: UIGradient.Rotation; measured on the header stripes of an in-game screenshot: length = h / |sin|).
    rot = math.radians(g(gr, 'Rotation', 0) or 0)
    off = v2(gr, 'Offset', (0, 0))
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    c, sn = math.cos(rot), math.sin(rot)
    L = max(1e-6, min(w / max(abs(c), 1e-6), h / max(abs(sn), 1e-6)))
    u = xs + 0.5 - ox - w * (0.5 + off[0])
    v = ys + 0.5 - oy - h * (0.5 + off[1])
    return 0.5 + (u * c + v * sn) / L

def apply_grad(rgb, alpha, gr, W, H, ox, oy, w, h):
    if gr is None or g(gr, 'Enabled', True) is False:
        return rgb, alpha
    t = grad_field(gr, W, H, ox, oy, w, h)
    cs = gr.p.get('Color')
    if cs:
        col = seq_eval(cs['v'], t)
        rgb = rgb * col
    ns = gr.p.get('Transparency')
    if ns:
        tr = seq_eval(ns['v'], t)[..., 0]
        alpha = alpha * (1 - tr)
    return rgb, alpha

def rr_mask(W, H, box, r):
    m = Image.new('L', (W, H), 0)
    x0, y0, x1, y1 = box
    if x1 - x0 < 0.5 or y1 - y0 < 0.5:
        return m
    d = ImageDraw.Draw(m)
    r = max(0, min(r, (x1 - x0) / 2, (y1 - y0) / 2))
    if r >= 1:
        d.rounded_rectangle([x0, y0, x1 - 1, y1 - 1], radius=r, fill=255)
    else:
        d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=255)
    return m

CORNERS = ('TopLeftRadius', 'TopRightRadius', 'BottomRightRadius', 'BottomLeftRadius')
def corner_rs(n, w, h, S):
    """(tl, tr, br, bl) px when the UICorner uses per-corner radii, else None"""
    c = n.comp.get('UICorner')
    if not c or not any(k in c.p for k in CORNERS):
        return None
    base = ud(c, 'CornerRadius', (0, 8))
    out = []
    for k in CORNERS:
        sc, off = ud(c, k, base)
        out.append(max(0, min(sc * min(w, h) + off * S, min(w, h) / 2)))
    return tuple(out)

def sdf_mask(W, H, box, rs):
    """antialiased rounded box, one radius per corner (tl, tr, br, bl) -> float array 0..1"""
    x0, y0, x1, y1 = box
    if x1 - x0 < 0.5 or y1 - y0 < 0.5:
        return np.zeros((H, W), np.float32)
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    px, py = xs + 0.5 - (x0 + x1) / 2, ys + 0.5 - (y0 + y1) / 2
    rs = [max(0, min(v, (x1 - x0) / 2, (y1 - y0) / 2)) for v in rs]
    r = np.where(py < 0, np.where(px < 0, rs[0], rs[1]), np.where(px < 0, rs[3], rs[2])).astype(np.float32)
    qx, qy = np.abs(px) - (x1 - x0) / 2 + r, np.abs(py) - (y1 - y0) / 2 + r
    d = np.minimum(np.maximum(qx, qy), 0) + np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - r
    return np.clip(0.5 - d, 0, 1)

def stroke_span(s, w, h, S):
    """(inner edge, outer edge) of a border stroke, px relative to the element border (+ = outside)"""
    m = min(w, h)
    t = g(s, 'Thickness', 1) * (m if g(s, 'StrokeSizingMode', 'FixedSize') == 'ScaledSize' else S)
    o = ud(s, 'BorderOffset', (0, 0))
    b = o[0] * m + o[1] * S
    pos = g(s, 'BorderStrokePosition', 'Outer')
    a = {'Outer': 0, 'Center': -t / 2, 'Inner': -t}.get(pos, 0)
    return b + a, b + a + t

# ----------------------------------------------------------------------------------------------- draw
class Ctx:
    pass

def affine_mul(A, B):
    return A @ B

def rot_about(cx, cy, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    T1 = np.array([[1, 0, -cx], [0, 1, -cy], [0, 0, 1]], dtype=np.float64)
    R = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], dtype=np.float64)
    T2 = np.array([[1, 0, cx], [0, 1, cy], [0, 0, 1]], dtype=np.float64)
    return T2 @ R @ T1

def node_layer(n):
    """render the node's own visuals (background, border strokes, text) into a local RGBA layer.
    -> (Image, ox, oy) where (ox, oy) is the layer's top-left in absolute unrotated SS coords, or None."""
    x, y, w, h = [v * SS for v in n.rect]
    S = n.S * SS
    if w < 0.5 or h < 0.5:
        return None
    strokes = [s for s in n.comp.get('UIStroke', []) if g(s, 'Enabled', True) is not False]
    is_text = n.cls in TEXT
    border = []
    tstroke = []
    for s in strokes:
        mode = g(s, 'ApplyStrokeMode', 'Contextual')
        if mode == 'Border' or not is_text:
            border.append(s)
        else:
            tstroke.append(s)
    m = 2
    for s in border:
        m = max(m, stroke_span(s, w, h, S)[1] + 2)
    shadows = [s for s in n.comp.get('UIShadow', []) if g(s, 'Enabled', True) is not False]
    for s in shadows:
        bl = ud(s, 'BlurRadius', (0, 0)); so = u2(s, 'Offset'); sp = u2(s, 'Spread')
        m = max(m, (bl[0] * min(w, h) + bl[1] * S) * 1.6 + 2
                + max(abs(so[0] * w + so[1] * S) + sp[0] * w + sp[1] * S, abs(so[2] * h + so[3] * S) + sp[2] * h + sp[3] * S))
    for s in tstroke:
        m = max(m, g(s, 'Thickness', 1) * S + 2)
    m = int(math.ceil(m))
    W, H = int(math.ceil(w + 2 * m)), int(math.ceil(h + 2 * m))
    if W * H > 9000 * 9000:
        return None
    ox, oy = math.floor(x) - m, math.floor(y) - m
    bx0, by0 = x - ox, y - oy
    box = (bx0, by0, bx0 + w, by0 + h)
    r = corner_r(n, w, h, S)
    rs4 = corner_rs(n, w, h, S)
    layer = np.zeros((H, W, 4), dtype=np.float32)
    gr = n.comp.get('UIGradient')

    def comp(rgb, a):
        # alpha-over onto layer (premultiplied math)
        a = a[..., None]
        layer[..., :3] = rgb * a + layer[..., :3] * (1 - a)
        layer[..., 3:4] = a + layer[..., 3:4] * (1 - a)

    bt = g(n, 'BackgroundTransparency', 0)
    drew = False
    # v19 UIShadow (released subset: Color, Transparency, BlurRadius, Offset, Spread, ZIndex): the element's shape, blurred
    # like a CSS box-shadow (sigma = BlurRadius / 2, an assumption), always under the element
    for s in sorted(shadows, key=lambda s: g(s, 'ZIndex', 0) or 0):
        bl = ud(s, 'BlurRadius', (0, 0)); so = u2(s, 'Offset'); sp = u2(s, 'Spread')
        dx, dy = so[0] * w + so[1] * S, so[2] * h + so[3] * S
        ex, ey = (sp[0] * w + sp[1] * S) / 2, (sp[2] * h + sp[3] * S) / 2
        sm = sdf_mask(W, H, (box[0] + dx - ex, box[1] + dy - ey, box[2] + dx + ex, box[3] + dy + ey), rs4 or (r, r, r, r))
        sig = max(0, bl[0] * min(w, h) + bl[1] * S) / 2
        if sig > 0.3:
            sm = np.asarray(Image.fromarray((sm * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(sig)), np.float32) / 255
        comp(np.broadcast_to(np.array(c3(s, 'Color', (0, 0, 0)), np.float32), (H, W, 3)), sm * (1 - (g(s, 'Transparency', 0) or 0)))
        drew = True

    def fancy_stroke(s):
        # v19: BorderStrokePosition / BorderOffset / StrokeSizingMode / per-corner radii, concentric corners
        a0, a1 = stroke_span(s, w, h, S)
        rr = rs4 or (r, r, r, r)
        def shape(e):
            return sdf_mask(W, H, (box[0] - e, box[1] - e, box[2] + e, box[3] + e), [max(0, v + e) if v > 0 else 0 for v in rr])
        a = np.clip(shape(a1) - shape(a0), 0, 1) * (1 - (g(s, 'Transparency', 0) or 0))
        rgb = np.broadcast_to(np.array(c3(s, 'Color', (0, 0, 0)), np.float32), (H, W, 3)).astype(np.float32)
        sg = s.comp.get('UIGradient')
        if sg is not None:
            rgb, a = apply_grad(rgb, a, sg, W, H, bx0 - a1, by0 - a1, w + 2 * a1, h + 2 * a1)
        comp(rgb, a)

    border.sort(key=lambda s: g(s, 'ZIndex', 1) or 0)
    late = []
    # border strokes (outside the edge)
    for s in border:
        t = g(s, 'Thickness', 1) * S
        if t <= 0:
            continue
        if g(s, 'BorderStrokePosition', 'Outer') != 'Outer' or 'BorderOffset' in s.p and any(ud(s, 'BorderOffset')):
            late.append(s)  # drawn over the background
            continue
        if rs4 or g(s, 'StrokeSizingMode', 'FixedSize') == 'ScaledSize':
            fancy_stroke(s)
            drew = True
            continue
        outer = rr_mask(W, H, (box[0] - t, box[1] - t, box[2] + t, box[3] + t), r + t if r > 0 else 0)
        inner = rr_mask(W, H, box, r)
        ring = np.asarray(ImageChops.subtract(outer, inner), dtype=np.float32) / 255
        a = ring * (1 - (g(s, 'Transparency', 0) or 0))
        col = np.array(c3(s, 'Color', (0, 0, 0)), dtype=np.float32)
        rgb = np.broadcast_to(col, (H, W, 3)).astype(np.float32)
        sg = s.comp.get('UIGradient')
        if sg is not None:
            rgb, a = apply_grad(rgb, a, sg, W, H, bx0 - t, by0 - t, w + 2 * t, h + 2 * t)
        comp(rgb, a)
        drew = True
    if bt < 1 and n.cls not in ('ScrollingFrame',) or (n.cls == 'ScrollingFrame' and bt < 1):
        mask = sdf_mask(W, H, box, rs4) if rs4 else np.asarray(rr_mask(W, H, box, r), dtype=np.float32) / 255
        col = np.array(c3(n, 'BackgroundColor3', (0.64, 0.64, 0.65)), dtype=np.float32)
        rgb = np.broadcast_to(col, (H, W, 3)).astype(np.float32)
        a = mask * (1 - bt)
        rgb, a = apply_grad(rgb, a, gr, W, H, bx0, by0, w, h)
        comp(rgb, a)
        drew = True
    for s in late:
        fancy_stroke(s)
        drew = True
    if n.cls == 'ViewportFrame' and n.vp and n.vcam is not None:
        rgb, a = viewport_layer(n, int(round(w)), int(round(h)))
        full = np.zeros((H, W, 4), np.float32)
        ix, iy = int(round(bx0)), int(round(by0))
        hh, ww = min(H - iy, a.shape[0]), min(W - ix, a.shape[1])
        full[iy:iy + hh, ix:ix + ww, :3] = rgb[:hh, :ww]
        full[iy:iy + hh, ix:ix + ww, 3] = a[:hh, :ww]
        comp(full[..., :3], full[..., 3])
        drew = True
    elif n.cls == 'ViewportFrame' and g(n, 'ThumbColor'):
        draw_thumb(layer, n, box, W, H, comp)
        drew = True
    if is_text:
        if draw_text(layer, n, box, S, tstroke, gr, W, H, comp):
            drew = True
    if not drew:
        return None
    al = layer[..., 3:4]
    layer[..., :3] = np.where(al > 1e-6, layer[..., :3] / np.maximum(al, 1e-6), 0)
    img = Image.fromarray((np.clip(layer, 0, 1) * 255).astype(np.uint8), 'RGBA')
    return img, ox, oy

_world = None
_vpcache = {}
def viewport_layer(n, w, h):
    """a ViewportFrame's parts seen by its own Camera, through the world renderer's rasterizer. The light is an estimate
    of Roblox's viewport light (Ambient + LightColor along LightDirection, no shadows). -> (rgb, alpha)"""
    global _world
    if (n.id, w, h) in _vpcache:
        return _vpcache[(n.id, w, h)]
    if _world is None:
        sys.path.insert(0, os.path.join(D, '..'))
        import render as _r
        _world = _r
    R = _world
    R.TRIS = []
    for k in n.vp:
        p = R.Part()
        s = k.p.get('Size'); cf = k.p.get('CFrame')
        if not s or not cf:
            continue
        p.cls, p.shape, p.mesh = k.cls, str(k.p.get('Shape', '')), None
        p.cf, p.size = np.array(cf['v']), np.array(s['v'])
        p.color = c3(k, 'Color', (0.64, 0.64, 0.65)); p.tr = float(k.p.get('Transparency', 0) or 0); p.mat = str(k.p.get('Material', ''))
        p.surf = {f: str(k.p.get(f + 'Surface', '')) for f in R.FACES}
        R.add_part(p)
    import struct
    c = np.array(g(n.vcam, 'CFrame')['v'])
    tan = math.tan(math.radians(g(n.vcam, 'FieldOfView', 70)) / 2)
    ld = g(n, 'LightDirection')['v'] if g(n, 'LightDirection') else [-1, -1, -1]
    amb = [v / 0.5 for v in c3(n, 'Ambient', (0.78, 0.78, 0.78))]
    key = [v / 0.62 * 0.45 for v in c3(n, 'LightColor', (0.55, 0.55, 0.55))]
    arr = np.array(R.TRIS, dtype=np.float32)
    pid = os.getpid()
    out = []
    for bgc in (0.0, 1.0):  # black and white backdrop -> alpha
        fn, pn = '/tmp/sfm_vp_%d.bin' % pid, '/tmp/sfm_vp_%d.ppm' % pid
        with open(fn, 'wb') as f:
            f.write(struct.pack('<26f', w, h, *c[0:3], *c[3:6], *c[6:9], *(-c[9:12]), tan, *[-v for v in ld], *[bgc] * 6, 1400.0, 0.0))
            f.write(struct.pack('<f12f', 7777.0, *key, *amb, 1e6, 0.0, 0, 0, 0, 0.0))
            f.write(struct.pack('<i', len(R.TRIS)))
            f.write(arr.tobytes())
        subprocess.check_call([os.path.join(D, '..', 'raster'), fn, pn])
        out.append(np.asarray(Image.open(pn), np.float32) / 255)
    a = np.clip(1 - (out[1] - out[0]).mean(axis=2), 0, 1)
    rgb = np.clip(out[0] / np.maximum(a, 1e-3)[..., None], 0, 1)
    ic = np.array(c3(n, 'ImageColor3', (1, 1, 1)), np.float32)
    _vpcache[(n.id, w, h)] = (rgb * ic, a * (1 - (g(n, 'ImageTransparency', 0) or 0)))
    return _vpcache[(n.id, w, h)]

def draw_thumb(layer, n, box, W, H, comp):
    """placeholder monster (the real thumb is a ViewportFrame 3D render): body blob + belly + eyes in species colours"""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    c1 = np.array(g(n, 'ThumbColor')['v'], dtype=np.float32)
    c2 = np.array((g(n, 'ThumbColor2') or g(n, 'ThumbColor'))['v'], dtype=np.float32)
    im = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(im)
    sh = Image.new('L', (W, H), 0)
    ds = ImageDraw.Draw(sh)
    ds.ellipse([x0 + w * 0.2, y0 + h * 0.80, x0 + w * 0.8, y0 + h * 0.92], fill=90)
    comp(np.zeros((H, W, 3), np.float32), np.asarray(sh, np.float32) / 255)
    ink = Image.new('L', (W, H), 0)
    di = ImageDraw.Draw(ink)
    lw = max(2, w * 0.035)
    di.rounded_rectangle([x0 + w * 0.22 - lw, y0 + h * 0.26 - lw, x0 + w * 0.78 + lw, y0 + h * 0.86 + lw], radius=w * 0.2, fill=255)
    di.rectangle([x0 + w * 0.28 - lw, y0 + h * 0.12 - lw, x0 + w * 0.38 + lw, y0 + h * 0.3], fill=255)
    di.rectangle([x0 + w * 0.62 - lw, y0 + h * 0.12 - lw, x0 + w * 0.72 + lw, y0 + h * 0.3], fill=255)
    comp(np.broadcast_to(np.array([0.08, 0.08, 0.1], np.float32), (H, W, 3)), np.asarray(ink, np.float32) / 255)
    d.rounded_rectangle([x0 + w * 0.22, y0 + h * 0.26, x0 + w * 0.78, y0 + h * 0.86], radius=w * 0.18, fill=255)
    d.rectangle([x0 + w * 0.28, y0 + h * 0.12, x0 + w * 0.38, y0 + h * 0.3], fill=255)
    d.rectangle([x0 + w * 0.62, y0 + h * 0.12, x0 + w * 0.72, y0 + h * 0.3], fill=255)
    a = np.asarray(im, np.float32) / 255
    ys = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    rgb = c1 * (1 - ys) + c1 * 0.7 * ys
    comp(np.broadcast_to(rgb, (H, W, 3)).astype(np.float32), a)
    belly = Image.new('L', (W, H), 0)
    ImageDraw.Draw(belly).ellipse([x0 + w * 0.36, y0 + h * 0.56, x0 + w * 0.64, y0 + h * 0.82], fill=255)
    comp(np.broadcast_to(c2, (H, W, 3)).astype(np.float32), np.asarray(belly, np.float32) / 255)
    eyes = Image.new('L', (W, H), 0)
    de = ImageDraw.Draw(eyes)
    for ex in (0.38, 0.62):
        de.ellipse([x0 + w * (ex - 0.07), y0 + h * 0.36, x0 + w * (ex + 0.07), y0 + h * 0.5], fill=255)
    comp(np.ones((H, W, 3), np.float32), np.asarray(eyes, np.float32) / 255)
    pup = Image.new('L', (W, H), 0)
    dp = ImageDraw.Draw(pup)
    for ex in (0.39, 0.63):
        dp.ellipse([x0 + w * (ex - 0.035), y0 + h * 0.4, x0 + w * (ex + 0.035), y0 + h * 0.48], fill=255)
    comp(np.zeros((H, W, 3), np.float32), np.asarray(pup, np.float32) / 255)

def draw_text(layer, n, box, S, tstroke, gr, W, H, comp):
    txt = g(n, 'Text', '') or ''
    col = c3(n, 'TextColor3', (0, 0, 0))
    tt = g(n, 'TextTransparency', 0) or 0
    if n.cls == 'TextBox' and not txt:
        txt = g(n, 'PlaceholderText', '') or ''
        col = c3(n, 'PlaceholderColor3', (0.7, 0.7, 0.7))
    if not txt or tt >= 1:
        return False
    rich = bool(g(n, 'RichText', False))
    plain = strip_rich(txt) if rich else txt
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    pl, pt, pr, pb = [v * SS for v in pad_of(n, n.rect[2], n.rect[3], n.S)]
    ix0, iy0, iw, ih = x0 + pl, y0 + pt, w - pl - pr, h - pt - pb
    if g(n, 'TextScaled', False):
        tc = n.comp.get('UITextSizeConstraint')
        mx = (g(tc, 'MaxTextSize', 100) if tc else 100) * S
        mn = (g(tc, 'MinTextSize', 1) if tc else 1) * S
        px, lines = fit_text(plain, iw, ih, mx, mn, True)
    else:
        px = (g(n, 'TextSize', 14) or 14) * S
        tc = n.comp.get('UITextSizeConstraint')
        lines = wrap(plain, px, iw) if g(n, 'TextWrapped', False) else plain.split('\n')
    f = font(px)
    lh = px * LINE_H
    asc, desc = f.getmetrics()
    xa = g(n, 'TextXAlignment', 'Center'); ya = g(n, 'TextYAlignment', 'Center')
    tot = lh * len(lines)
    ty = iy0 + (0 if ya == 'Top' else (ih - tot) / 2 if ya == 'Center' else ih - tot)
    fill_m = Image.new('L', (W, H), 0)
    df = ImageDraw.Draw(fill_m)
    st = tstroke[0] if tstroke else None
    sw = int(round(g(st, 'Thickness', 1) * S)) if st else 0
    str_m = Image.new('L', (W, H), 0) if sw > 0 else None
    ds = ImageDraw.Draw(str_m) if str_m else None
    # rich colours: per-run colour mask list
    runs = rich_runs(txt, col) if rich else None
    colour_masks = []  # (colour, mask)
    for i, ln in enumerate(lines):
        lw = f.getlength(ln)
        lx = ix0 + (0 if xa == 'Left' else (iw - lw) / 2 if xa == 'Center' else iw - lw)
        ly = ty + i * lh + (lh - (asc + desc)) / 2
        if ds:
            ds.text((lx, ly), ln, font=f, fill=255, stroke_width=sw, stroke_fill=255)
        df.text((lx, ly), ln, font=f, fill=255)
    if str_m is not None:
        a = np.asarray(str_m, np.float32) / 255 * (1 - (g(st, 'Transparency', 0) or 0)) * (1 - tt)
        comp(np.broadcast_to(np.array(c3(st, 'Color', (0, 0, 0)), np.float32), (H, W, 3)), a)
    a = np.asarray(fill_m, np.float32) / 255 * (1 - tt)
    if rich and runs and any(c is not None for _, c in runs) and len(lines) == 1:
        # colour per glyph run along the single line
        rgb = np.empty((H, W, 3), np.float32)
        rgb[:] = np.array(col, np.float32)
        ln = lines[0]
        lw = f.getlength(ln)
        lx = ix0 + (0 if xa == 'Left' else (iw - lw) / 2 if xa == 'Center' else iw - lw)
        cur = 0.0
        for t, c in runs:
            tw = f.getlength(t)
            if c is not None:
                xa0, xa1 = int(max(0, lx + cur)), int(min(W, lx + cur + tw + 1))
                rgb[:, xa0:xa1] = np.array(c, np.float32)
            cur += tw
    else:
        rgb = np.broadcast_to(np.array(col, np.float32), (H, W, 3)).astype(np.float32)
    if gr is not None:
        rgb, a = apply_grad(rgb, a, gr, W, H, x0, y0, w, h)
    comp(rgb, a)
    return True


def render(root, nodes, scroll_id, scroll_y, vw, vh, bg):
    CW, CH = vw * SS, vh * SS
    canvas = bg.resize((CW, CH), Image.LANCZOS).convert('RGBA') if bg is not None else Image.new('RGBA', (CW, CH), (90, 140, 90, 255))
    I = np.eye(3)

    def visit(n, M, clip, dy):
        if n.cls not in GUI and n.cls not in ('ScreenGui', 'Folder'):
            return
        if not g(n, 'Visible', True):
            return
        x, y, w, h = n.rect
        rot = g(n, 'Rotation', 0) or 0
        Mn = M
        # translate by scroll offset of ancestors (dy) handled by the T matrix in M
        if rot:
            cx, cy = (x + w / 2) * SS, (y + h / 2) * SS
            Mn = M @ rot_about(cx, cy, rot)
        if n.cls in GUI:
            res = node_layer(n)
            if res is not None:
                img, ox, oy = res
                composite(canvas, img, ox, oy, Mn, clip)
        kclip = clip
        if g(n, 'ClipsDescendants', False) or n.cls == 'ScrollingFrame':
            # clip rect in final coords (axis aligned bbox of the transformed rect)
            pts = np.array([[x * SS, y * SS, 1], [(x + w) * SS, y * SS, 1], [x * SS, (y + h) * SS, 1], [(x + w) * SS, (y + h) * SS, 1]]).T
            tp = Mn @ pts
            r = (tp[0].min(), tp[1].min(), tp[0].max(), tp[1].max())
            kclip = r if clip is None else (max(r[0], clip[0]), max(r[1], clip[1]), min(r[2], clip[2]), min(r[3], clip[3]))
        KM = Mn
        if n.cls == 'ScrollingFrame' and n.id == scroll_id:
            T = np.array([[1, 0, 0], [0, 1, -scroll_y * SS], [0, 0, 1]], dtype=np.float64)
            KM = Mn @ T
        kids = sorted(n.kids, key=lambda k: (g(k, 'ZIndex', 1), k.order))
        for k in kids:
            visit(k, KM, kclip, dy)
        if n.cls == 'ScrollingFrame':
            draw_scrollbar(canvas, n, Mn, clip, scroll_y if n.id == scroll_id else 0)

    visit(root, I, (0, 0, CW, CH), 0)
    return canvas.resize((vw, vh), Image.LANCZOS)

def draw_scrollbar(canvas, n, M, clip, sy):
    th = (g(n, 'ScrollBarThickness', 12) or 0) * n.S
    if th <= 0 or not hasattr(n, 'canvas') or n.canvas is None:
        return
    x, y, w, h = n.rect
    ch = n.canvas[1]
    if ch <= h + 1:
        return
    frac = h / ch
    bh = max(th * 2, h * frac)
    by = y + (h - bh) * (sy / max(1, ch - h))
    tr = g(n, 'ScrollBarImageTransparency', 0) or 0
    col = c3(n, 'ScrollBarImageColor3', (0, 0, 0))
    W, H = int(th * SS + 4), int(bh * SS + 4)
    m = rr_mask(W, H, (2, 2, 2 + th * SS, 2 + bh * SS), th * SS / 2)
    a = np.asarray(m, np.float32) / 255 * (1 - tr)
    arr = np.zeros((H, W, 4), np.float32)
    arr[..., :3] = col
    arr[..., 3] = a
    img = Image.fromarray((arr * 255).astype(np.uint8), 'RGBA')
    composite(canvas, img, int((x + w - th) * SS) - 2, int(by * SS) - 2, M, clip)

def composite(canvas, img, ox, oy, M, clip):
    W, H = img.size
    # full transform: final = M @ (local + offset)
    T = M @ np.array([[1, 0, ox], [0, 1, oy], [0, 0, 1]], dtype=np.float64)
    pure = abs(T[0, 1]) < 1e-9 and abs(T[1, 0]) < 1e-9 and abs(T[0, 0] - 1) < 1e-9 and abs(T[1, 1] - 1) < 1e-9
    if pure:
        dx, dy = int(round(T[0, 2])), int(round(T[1, 2]))
        region = img
        bx0, by0 = dx, dy
    else:
        pts = np.array([[0, 0, 1], [W, 0, 1], [0, H, 1], [W, H, 1]]).T
        tp = T @ pts
        bx0, by0 = int(math.floor(tp[0].min())), int(math.floor(tp[1].min()))
        bx1, by1 = int(math.ceil(tp[0].max())), int(math.ceil(tp[1].max()))
        bw, bh = bx1 - bx0, by1 - by0
        if bw <= 0 or bh <= 0 or bw * bh > 12000 * 12000:
            return
        Tg = np.array([[1, 0, bx0], [0, 1, by0], [0, 0, 1]], dtype=np.float64)
        inv = np.linalg.inv(T) @ Tg
        region = img.transform((bw, bh), Image.AFFINE, data=(inv[0, 0], inv[0, 1], inv[0, 2], inv[1, 0], inv[1, 1], inv[1, 2]),
                               resample=Image.BILINEAR)
    # clip
    CW, CH = canvas.size
    cx0, cy0, cx1, cy1 = (0, 0, CW, CH) if clip is None else clip
    cx0, cy0 = max(cx0, 0), max(cy0, 0)
    cx1, cy1 = min(cx1, CW), min(cy1, CH)
    rx0, ry0 = max(bx0, int(math.floor(cx0))), max(by0, int(math.floor(cy0)))
    rx1, ry1 = min(bx0 + region.size[0], int(math.ceil(cx1))), min(by0 + region.size[1], int(math.ceil(cy1)))
    if rx1 <= rx0 or ry1 <= ry0:
        return
    crop = region.crop((rx0 - bx0, ry0 - by0, rx1 - bx0, ry1 - by0))
    canvas.alpha_composite(crop, (rx0, ry0))

# ----------------------------------------------------------------------------------------------- main
def section_marks(root, nodes):
    """(name, y) of the shop sections (for page picking / reporting)"""
    return []

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--scene', default='scene_shop.luau')
    ap.add_argument('--vw', type=int, default=1280)
    ap.add_argument('--vh', type=int, default=720)
    ap.add_argument('--snap', default='rich')
    ap.add_argument('--out', required=True)
    ap.add_argument('--pages', action='store_true')
    ap.add_argument('--scroll', type=float, nargs='*')
    ap.add_argument('--src', default='/home/claude/sfm/src')
    ap.add_argument('--bg', default=os.path.join(D, 'bg.png'))
    ap.add_argument('--rebuild', action='store_true')
    ap.add_argument('--dump', default=None)
    a = ap.parse_args()
    path = bundle(a.src, a.scene, a.vw, a.vh, a.snap, a.rebuild)
    out = run(path)
    if a.dump:
        open(a.dump, 'w').write(out)
    root, nodes, extra = parse(out)
    root.p['Size'] = {'t': 'UDim2', 'v': [0, a.vw, 0, a.vh]}
    layout(root, (0, 0, a.vw, a.vh), 1)
    sid = extra.get('scroll', 0)
    sc = nodes.get(sid)
    ys = [0.0]
    if sc is not None and hasattr(sc, 'canvas'):
        maxy = max(0.0, sc.canvas[1] - sc.rect[3])
        if a.scroll:
            ys = [min(maxy, s * sc.S) for s in a.scroll]
        elif a.pages:
            step = sc.rect[3] * 0.86
            ys = []
            y = 0.0
            while True:
                ys.append(min(y, maxy))
                if y >= maxy:
                    break
                y += step
        print('  canvas %.0f x %.0f px, window %.0f px, scroll positions %s' % (sc.canvas[0], sc.canvas[1], sc.rect[3], [round(v) for v in ys]))
    bg = Image.open(a.bg).convert('RGB') if a.bg and os.path.exists(a.bg) else None
    for i, y in enumerate(ys):
        img = render(root, nodes, sid, y, a.vw, a.vh, bg)
        fn = a.out + ('_%d.png' % (i + 1) if len(ys) > 1 else '.png')
        img.convert('RGB').save(fn)
        print('  wrote', fn)

if __name__ == '__main__':
    main()
