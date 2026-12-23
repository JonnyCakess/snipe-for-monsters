#!/usr/bin/env python3
"""triangles, parts and an estimate of draw calls of the lane props from every zone's scope place, with DetailLod's Reach. Mesh packs and block versions."""
import os, sys, re, math, numpy as np
import world as W
TAIL = '''MODS.PropKit.%s = %s
local cur local n0 = Instance.new local D = MODS.ZoneDress.Dress
local rows = {}
Instance.new = function(cn) local o = n0(cn) if cur and (cn == "Part" or cn == "WedgePart") then table.insert(rows, o) end return o end
MODS.PropKit.Hook = MESH and function(b, name, cf, s) print("X|" .. b .. "|" .. name .. "|" .. string.format("%%.1f|%%.1f|%%.1f", cf.p.X, cf.p.Y, cf.p.Z) .. "|" .. MODS.PropKit.Find(b, name).kind) end or nil
MODS.ZoneDress.Dress = function(f, b, i) cur = b local r = D(f, b, i) cur = nil return r end
MODS.Decor.BuildValley(Instance.new("Folder"))
for _, o in ipairs(rows) do local p, par = o._props, rawget(o, "_parent") local at = par and rawget(par, "_attrs")
 print(string.format("Q|%%.1f|%%.1f|%%.1f|%%d|%%s|%%s|%%s", p.CFrame.p.X, p.CFrame.p.Y, p.CFrame.p.Z, at and at.Reach or 99999, at and string.format("%%.1f,%%.1f,%%.1f", at.Center.X, at.Center.Y, at.Center.Z) or "", tostring(p.Material), tostring(p.CastShadow))) end'''
KR = {'L': 640, 'M': 420, 'S': 250}
def run(mesh):
    out = W.bundle(('MESH = %s\n' % str(mesh).lower()) + TAIL % ('X_', 'nil'), name='budget')
    Q = [l.split('|') for l in out.splitlines() if l[:2] == 'Q|']; X = [l.split('|') for l in out.splitlines() if l[:2] == 'X|']
    tri = {}
    if mesh:
        for _, b, n, *_r in X:
            k = 'Z%02d_%s' % (int(b), n)
            if k not in tri: tri[k] = len(W.glb(W.R + '/models/props/%s.glb' % k)[0])
    P = np.array([[float(q[1]), float(q[2]), float(q[3])] for q in Q]); reach = np.array([float(q[4]) for q in Q]); C = np.array([[float(x) for x in q[5].split(',')] if q[5] else p for q, p in zip(Q, P)]); neon = np.array(['Neon' in q[6] for q in Q]); sh = np.array([q[7] == 'true' for q in Q])
    print('\n%s: %d parts%s' % ('mesh packs' if mesh else 'block versions', len(Q), ' + %d meshes, %d triangles in all' % (len(X), sum(tri['Z%02d_%s' % (int(x[1]), x[2])] for x in X)) if mesh else ''))
    worst = 0
    for b in (1, 2, 5, 9, 13, 18):
        cam = np.array([0, 12.5, min(-3, -(b - 1) * 110 + 14)]); front = P[:, 2] < cam[2]; vis = front & (np.linalg.norm(C - cam, axis=1) < reach); t = int(vis.sum() * 12); dc = 0; m = 0; mt = 0; kinds = set()
        for x in X:
            p = np.array([float(a) for a in x[3:6]]); 
            if p[2] < cam[2] and np.linalg.norm(p - cam) < KR[x[6]] + 14: m += 1; k = 'Z%02d_%s' % (int(x[1]), x[2]); mt += tri[k]; kinds.add(k)
        # parts: the engine merges anchored plastic parts into clusters (about 1 call per 200 parts); every different mesh = 1 instanced call, + 1 for its shadow
        dc = math.ceil(vis.sum() / 200) + (1 if neon[vis].any() else 0) + len(kinds) + sum(1 for k in kinds if any('Z%02d_%s' % (int(x[1]), x[2]) == k and x[6] != 'S' for x in X))
        worst = max(worst, t + mt); print('  before zone %2d: %4d parts, %3d meshes, %6d triangles (parts %d + meshes %d), about %d draw calls, %d parts with shadow' % (b, vis.sum(), m, t + mt, t, mt, dc, (vis & sh).sum()))
    print('  most triangles: %d' % worst)
run(False)
if len(os.listdir(W.R + '/models/props')) >= 108: run(True)
