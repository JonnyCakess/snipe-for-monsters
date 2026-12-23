#!/usr/bin/env python3
"""v18: the bars round the money icon (Vfx.CashPop), before / after -> research/renders/v18_vfx_cash.png"""
import os, subprocess, math
from PIL import Image, ImageDraw
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); C = R + '/src/StarterPlayer/StarterPlayerScripts/Client/'
rd = lambda p: open(p).read()
o = ['SOURCES = {}'] + ['SOURCES["%s"] = [=====[\n%s]=====]' % (n, rd(p)) for n, p in (('Config', R + '/src/ReplicatedStorage/Shared/Config.luau'), ('FxTier', C + 'FxTier.luau'), ('Vfx', C + 'Vfx.luau'))]
o += [rd(R + '/research/renderer/bullet/mock_client.luau'), """local Cl = Instance.new("Folder") MODULE(SHARED, "Config", "Config") MODULE(Cl, "FxTier", "FxTier") MODULE(Cl, "Vfx", "Vfx")
local V, g = require(Cl.Vfx), Instance.new("Frame") V.CashPop(g, 60, 60, 8, 5e6)
for i = 1, 24 do FRAME() if i % 4 == 0 then for _, f in ipairs(g:GetChildren()) do if f.Visible then local c = f.BackgroundColor3
print(table.concat({ i // 4, f.Position.xo, f.Position.yo, f.Size.xo, f.Size.yo, f.Rotation, c.R, c.G, c.B }, ",")) end end end end"""]
open('/tmp/vfx_cash.luau', 'w').write('\n'.join(o))
rows = [[float(x) for x in l.split(',')] for l in subprocess.run(['/tmp/luau/luau', '/tmp/vfx_cash.luau'], capture_output=True, text=True).stdout.splitlines() if l.count(',') == 8]
k = 3; im = Image.new('RGB', (6 * 120 * k, 240 * k), (60, 150, 60)); d = ImageDraw.Draw(im)
def rect(cx, cy, w, h, a, col, pad):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); w, h = w / 2 + pad, h / 2 + pad
    d.polygon([((cx + x * c - y * s) * k, (cy + x * s + y * c) * k) for x, y in ((-w, -h), (w, -h), (w, h), (-w, h))], fill=col)
for i in range(1, 7):
    for y0 in (0, 120):
        ox = (i - 1) * 120
        if y0:
            for r in rows:
                if r[0] == i: rect(ox + r[1], y0 + r[2], r[3], r[4], r[5], (17, 12, 26), 2)
            for r in rows:
                if r[0] == i: rect(ox + r[1], y0 + r[2], r[3], r[4], r[5], tuple(int(c * 255) for c in r[6:]), 0)
        z = 1 + 0.25 * max(0, 1 - i / 4); rect(ox + 60, y0 + 60, 26 * z, 16 * z, -8, (20, 60, 20), 2); rect(ox + 60, y0 + 60, 26 * z, 16 * z, -8, (110, 220, 90), 0)
        d.text((ox * k + 8, y0 * k + 6), ('after' if y0 else 'before') + ' %.2f' % (i * 4 / 60), fill=(255, 255, 255))
im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(R + '/research/renders/v18_vfx_cash.png')
