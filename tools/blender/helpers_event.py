"""winter event monsters (S145-S150): shared bits"""
import sys, math; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from legokit import Kit
R = __file__.rsplit('/tools/', 1)[0]
INK, BONE, ICE, SNOW, RED, DRED, GREEN, GOLD = '#0a0a12', '#efe6cc', '#6ff0ff', '#eef6ff', '#d0202e', '#7d0f1c', '#1f8a44', '#ffc52e'
class E:
    def __init__(s, name, pitch=.62): s.k = Kit(name, pitch=pitch); s.name = name
    def cone(s, a, b, r, col, mid=None, seg=7, **kw):
        pts = [a] + ([mid] if mid else []) + [b]; rad = [r] + ([r * .62] if mid else []) + [.015]
        s.k.tube(pts, rad, col, seg=seg, studs=False, **kw)
    # slanted angry glowing eye with a dark socket and a slit, mirrored
    def eye(s, x, y, z, w=1.0, h=.55, glow='#ff3b2e', tilt=22, slit=True):
        k = s.k
        k.blob((w * 1.4, .4, h * 1.9), INK, e=.9, nu=16, nv=8, at=(x, y, z), rot=(0, -tilt, 0), studs=False, mirror=True)
        k.blob((w, .26, h), glow, e=.95, nu=14, nv=8, at=(x, y - .16, z), rot=(0, -tilt, 0), studs=False, mirror=True)
        if slit: k.blob((.15, .12, h * .9), INK, e=1, nu=8, nv=6, at=(x - .04, y - .29, z), rot=(0, -10, 0), studs=False, mirror=True)
        k.nostuds((x, y, z), w * .8); k.nostuds((-x, y, z), w * .8)
    # rows of jagged teeth: up = hanging from the top edge, dn = standing on the bottom edge
    def teeth(s, w, y, top, bot, n=7, l=.6, r=.2, col=BONE, curve=0):
        for i in range(n):
            t = (i / (n - 1) - .5) * 2; x = t * w / 2; yy = y + curve * t * t; q = l * (1 if i % 2 else .62) * (1.15 if i in (1, n - 2) else 1)
            s.cone((x, yy, top), (x * .98, yy - .16, top - q), r, col)
            if i < n - 1: x2 = x + w / (n - 1) / 2; q2 = l * (.6 if i % 2 else .95); s.cone((x2, yy - .06, bot), (x2, yy - .2, bot + q2), r, col)
    # candy cane stripes: a tube in short alternating pieces
    def candy(s, P, r, a='#f7f3ee', b=RED, n=3, seg=9, **kw):
        Q = []
        for i in range(len(P) - 1):
            for j in range(n): t = j / n; Q.append(tuple(P[i][q] + (P[i + 1][q] - P[i][q]) * t for q in range(3)))
        Q.append(P[-1])
        for i in range(len(Q) - 1):
            d = [Q[i + 1][q] - Q[i][q] for q in range(3)]; e = tuple(Q[i + 1][q] + d[q] * .12 for q in range(3))
            s.k.tube([Q[i], e], [r, r], a if i % 2 else b, seg=seg, studs=False, **kw)
    def done(s, light=.65, views=((-28, 8), (0, 4), (148, 12))):
        s.k.studs(); s.k.finish(R + '/models/monsters', light=light); s.k.shots(R + '/research/renders/blender/%s.png' % s.name, views=views, res=480, samples=24)
