#!/usr/bin/env python3
"""v24: 512x512 badge pictures (Roblox cuts them to a circle) of the real monster models (tools/render_monster.py). usage: make_badges.py OUTDIR"""
import sys, glob, os, math, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/..'); out = sys.argv[1]
S = 1024; C = S // 2
FONT = R + '/research/renderer/gui/FredokaOne-Regular.ttf'
def cut(s):
    f = '/tmp/mr/%03d.png' % s
    if not os.path.exists(f): os.makedirs('/tmp/mr', exist_ok=True); subprocess.check_call([sys.executable, R + '/tools/render_monster.py', f, glob.glob(R + '/models/monsters/S%03d_*.glb' % s)[0], '760'])
    im = Image.open(f).convert('RGBA'); return im.crop(im.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox())
def badge(name, s, top, bot, rim, extra=None):
    im = Image.new('RGB', (S, S), tuple(bot)); d = ImageDraw.Draw(im)
    for y in range(S):
        k = y / S; d.line((0, y, S, y), fill=tuple(int(a + (b - a) * k) for a, b in zip(top, bot)))
    ray = Image.new('L', (S, S), 0); r = ImageDraw.Draw(ray)
    for i in range(14):
        a = i * math.tau / 14; r.polygon([(C, C), (C + 900 * math.cos(a), C + 900 * math.sin(a)), (C + 900 * math.cos(a + .22), C + 900 * math.sin(a + .22))], fill=42)
    im.paste((255, 255, 255), (0, 0), ray)
    m = cut(s); k = min(740 / m.width, 760 / m.height); m = m.resize((int(m.width * k), int(m.height * k)), Image.LANCZOS)
    x, y = C - m.width // 2, C - m.height // 2 + (0 if not extra else -70)
    al = Image.new('L', (S, S), 0); al.paste(m.getchannel('A'), (x, y))
    im.paste((18, 20, 60), (0, 0), al.filter(ImageFilter.MaxFilter(23)))   # dark outline
    im.paste(m, (x, y), m)
    d = ImageDraw.Draw(im)
    if extra:
        f = ImageFont.truetype(FONT, 150); d.text((C, 800), extra, font=f, fill='white', stroke_width=20, stroke_fill=(18, 20, 60), anchor='mm')
    d.ellipse((6, 6, S - 7, S - 7), outline=(18, 20, 60), width=58); d.ellipse((16, 16, S - 17, S - 17), outline=tuple(rim), width=36)
    im.resize((512, 512), Image.LANCZOS).save(f'{out}/{name}.png')
os.makedirs(out, exist_ok=True)
badge('1_First_Catch', 2, (130, 220, 90), (40, 140, 60), (255, 206, 60))
badge('2_Boss_Slayer', 8, (255, 110, 90), (150, 20, 50), (255, 206, 60))
badge('3_Zone_Master', 72, (90, 200, 255), (30, 80, 200), (255, 206, 60))
badge('4_Into_the_Void', 144, (150, 80, 230), (40, 14, 90), (255, 206, 60))
badge('5_7_Days_Strong', 88, (255, 210, 90), (240, 120, 30), (255, 255, 255), '7 DAYS')
