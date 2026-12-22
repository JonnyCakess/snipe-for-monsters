#!/usr/bin/env python3
"""SPEC8 dump check (PLOTS-owned folders: Plots/*, SFMWorld/Row).
usage: python3 check_v8.py [--refresh] [--dump /tmp/sfm_dump.txt]
  --refresh  re-runs the luau mock dump first (bundle.py -> /tmp/luau/luau), same as render.py
Reports:
  1. checker SurfaceGuis (name 'Checker' or a frame with a striped UIGradient), per top-level folder: must be 0
  2. visible parts in the PLOTS folders whose material is not Plastic or that have a face that is not Studs,
     grouped by justification (neon line / lamps / ring dashes, decal face, ...); anything unjustified = FAIL
  3. sign facing table: every sign on/around the plots, its readable-face world normal, where the reader stands
     (intended viewer direction = direction from the sign toward the reader), OK / WRONG
exit code 0 = all checks pass
"""
import sys, os, math, subprocess
import numpy as np

D = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[1:]
DUMP = '/tmp/sfm_dump.txt'
if '--dump' in args:
    DUMP = args[args.index('--dump') + 1]
if '--refresh' in args:
    subprocess.check_call(['python3', os.path.join(D, 'bundle.py')])
    with open(DUMP, 'w') as f:
        subprocess.check_call(['/tmp/luau/luau', '/tmp/sfm_render_bundle.luau'], stdout=f)

fl = lambda s: [float(x) for x in s.split(',')]
name, parent, kind = {}, {}, {}
parts, guis, frames, grads, bbs = {}, [], {}, {}, []
for line in open(DUMP):
    line = line.rstrip('\n')
    if len(line) < 2 or line[1] != '|':
        continue
    t = line.split('|')
    k = t[0]
    if k == 'O':
        i = int(t[1]); parent[i] = int(t[2]); kind[i] = t[3]; name[i] = t[4] if len(t) > 4 else '?'
    elif k == 'P':
        i = int(t[1]); parent[i] = int(t[2]); kind[i] = t[3]
        name[i] = t[14].split(':')[-1]
        cf = np.array(fl(t[5]))
        parts[i] = dict(id=i, cls=t[3], shape=t[4], pos=cf[0:3], X=cf[3:6], Y=cf[6:9], Z=cf[9:12],
                        size=np.array([float(t[6]), float(t[7]), float(t[8])]), tr=float(t[10]), mat=t[11],
                        surf={'Top': t[12], 'Front': t[13], 'Bottom': t[15], 'Back': t[16], 'Left': t[17], 'Right': t[18]})
    elif k == 'S':
        guis.append(dict(id=int(t[1]), part=int(t[2]), face=t[3].split('.')[-1], enabled=t[6] == 'true',
                         name=t[7], parented=t[8] == 'true'))
    elif k == 'F':
        i = int(t[1]); frames[i] = dict(pid=int(t[2]), cls=t[3], text=t[9]); parent[i] = int(t[2])
    elif k == 'U':
        kp = t[3].split(';') if t[3] else []
        grads[int(t[2])] = len(kp)
    elif k == 'B':
        bbs.append(dict(id=int(t[1]), part=int(t[2]), enabled=t[11] == 'true'))


def chain(i):
    out = []
    n = parent.get(i, 0)
    while n:
        out.append(name.get(n, '?'))
        n = parent.get(n, 0)
    return list(reversed(out))


def top_group(i):
    c = chain(i)
    if not c:
        return '(root)'
    if c[0] == 'Plots':
        return 'Plots'
    if c[0] == 'SFMWorld' and len(c) > 1:
        return 'SFMWorld/' + c[1]
    return c[0]


MINE = ('Plots', 'SFMWorld/Row')
fails = 0

# ------------------------------------------------------------------ 1. checker SurfaceGuis
print('== 1. checker SurfaceGuis (parented + enabled) ==')
per = {}
for g in guis:
    if not g['parented'] or not g['enabled']:
        continue
    striped = any(frames.get(fid, {}).get('pid') == g['id'] and grads.get(fid, 0) >= 4 for fid in frames)
    if g['name'] == 'Checker' or striped:
        grp = top_group(g['part'])
        per[grp] = per.get(grp, 0) + 1
if not per:
    print('  0 checker SurfaceGuis in the whole dump')
for grp, n in sorted(per.items()):
    mine = grp in MINE
    print('  %-22s %4d  %s' % (grp, n, 'FAIL (PLOTS folder)' if mine else '(not a PLOTS folder)'))
    if mine:
        fails += 1
mine_checkers = sum(n for g, n in per.items() if g in MINE)
print('  PLOTS folders: %d checker SurfaceGuis -> %s' % (mine_checkers, 'OK' if mine_checkers == 0 else 'FAIL'))

# ------------------------------------------------------------------ 2. Studs / Plastic
print('\n== 2. visible parts in PLOTS folders that are not Plastic + Studs on all six faces ==')
FACES = ('Top', 'Bottom', 'Front', 'Back', 'Left', 'Right')
counts = {}
just = {}
bad = []
monster = 0
for i, p in parts.items():
    grp = top_group(i)
    if grp not in MINE:
        continue
    counts[grp] = counts.get(grp, 0) + 1
    # monsters (pen pets, training dummy) are built by MonsterBuilder / ModelKit (MONSTERS agent): counted apart
    anc = []
    n_ = parent.get(i, 0)
    while n_:
        anc.append(n_); n_ = parent.get(n_, 0)
    if any(name.get(a) == 'PenMonsters' or (kind.get(a) == 'Model' and name.get(a) not in ('BountyHunter', 'Shopkeeper', 'Noob') and not str(name.get(a)).startswith('Plot')) for a in anc):
        monster += 1
        continue
    if p['tr'] >= 0.99:
        continue  # invisible (prompt holders, anchors, edge blocker, spawn)
    nonstud = [f for f in FACES if 'Studs' not in p['surf'][f]]
    plastic = p['mat'].endswith('.Plastic')
    if plastic and not nonstud:
        continue
    nm = name[i]
    if 'Neon' in p['mat']:
        reason = 'Neon glow (ledge edge line / lamp bulbs / training ring dashes): intentional'
    elif nm == 'Head' and nonstud == ['Front'] and plastic:
        reason = 'NPC head: Front face smooth under the face decal'
    elif 'Cylinder' in p['shape'] or 'Ball' in p['shape']:
        reason = 'round part (Studs surface not applicable)'
    else:
        reason = None
    key = reason or 'UNJUSTIFIED'
    just.setdefault(key, []).append('%s (%s, non-stud faces: %s)' % ('/'.join(chain(i)[-2:]) + ':' + nm, p['mat'].split('.')[-1], ','.join(nonstud) or '-'))
    if not reason:
        fails += 1
for grp, n in counts.items():
    print('  %-14s %5d parts' % (grp, n))
print('  (%d monster parts inside PLOTS folders skipped: MonsterBuilder/ModelKit, MONSTERS agent)' % monster)
for k, lst in just.items():
    print('  [%s] %d part(s)' % (k, len(lst)))
    seen = {}
    for s in lst:
        base = s.split(' (')[0].split(':')[-1] + ' (' + s.split(' (', 1)[1]
        seen[base] = seen.get(base, 0) + 1
    for s, n in sorted(seen.items()):
        print('      %3dx %s' % (n, s))
if 'UNJUSTIFIED' not in just:
    print('  -> OK: every other visible part is Plastic with Studs on all six faces')

# ------------------------------------------------------------------ 3. sign facing table
print('\n== 3. sign facing table (world; plots unrotated, spawn faces -Z toward the lane) ==')
FACE_N = {'Front': ('Z', -1), 'Back': ('Z', 1), 'Right': ('X', 1), 'Left': ('X', -1), 'Top': ('Y', 1), 'Bottom': ('Y', -1)}


def vec_name(v):
    v = np.array(v, float)
    a = int(np.argmax(np.abs(v)))
    if abs(v[a]) > 0.98:
        return ('+' if v[a] > 0 else '-') + 'XYZ'[a]
    return '(%.2f,%.2f,%.2f)' % tuple(v)


rows = []


def add(sign, i, pos, nrm, want, note=''):
    global fails
    if nrm is None:
        ok = 'OK'
        ns = 'camera-facing billboard'
    else:
        d = float(np.dot(nrm, want))
        ok = 'OK' if d > 0.95 else 'WRONG'
        ns = vec_name(nrm)
        if ok != 'OK':
            fails += 1
    rows.append((sign, '/'.join(c for c in chain(i) if c not in ('Plots',))[:22], '(%.0f,%.1f,%.0f)' % tuple(pos), ns,
                 vec_name(want) if want is not None else 'any', ok, note))


# SurfaceGui text signs: readable side = outward normal of the gui face; text is upright and not mirrored when the
# part's UpVector is +Y and the face is vertical (Roblox draws Front/Back/Left/Right guis readable from outside)
# v8: the plot faces the lane: flat plot signs read from -Z (ledge / open grass); they are DOUBLE-SIDED, the Back
# face repeats the text for players coming from the spawn (+Z)
MZ, PZ = np.array([0, 0, -1.0]), np.array([0, 0, 1.0])
WANT = {('SignPanel_BuyDummySign', 'Front'): (MZ, 'dummy sign, main face: read from the ledge / open grass'),
        ('SignPanel_BuyDummySign', 'Back'): (PZ, 'dummy sign, 2nd face: read from the spawn'),
        ('SignPanel_BuyCapSign', 'Front'): (MZ, 'capacity sign, main face: read from the ledge / open grass'),
        ('SignPanel_BuyCapSign', 'Back'): (PZ, 'capacity sign, 2nd face: read from the spawn'),
        ('LeaderboardPanel', 'Front'): (PZ, 'shared boards right of the lane: read from the strip / plots (looking -Z)')}
faces_of = {}
for g in guis:
    p = parts.get(g['part'])
    if p is None or not g['parented'] or not g['enabled']:
        continue
    grp = top_group(g['part'])
    if grp not in MINE:
        continue
    nm = name[g['part']]
    ax, sg = FACE_N[g['face']]
    nrm = p[ax] * sg
    upright = float(np.dot(p['Y'], [0, 1, 0])) > 0.99 and g['face'] not in ('Top', 'Bottom')
    want, note = WANT.get((nm, g['face']), (None, 'unknown text sign / face'))
    faces_of.setdefault(g['part'], set()).add(g['face'])
    if want is None:
        fails += 1
        rows.append((nm, top_group(g['part']), '', vec_name(nrm), '?', 'UNKNOWN', note))
        continue
    add(nm.replace('SignPanel_', '') + ' [gui %s]' % g['face'], g['part'], p['pos'], nrm, want,
        note + ('' if upright else ' NOT UPRIGHT'))
    if not upright:
        fails += 1

for pid_, fs in faces_of.items():
    if name[pid_].startswith('SignPanel_') and fs != {'Front', 'Back'}:
        fails += 1
        rows.append((name[pid_], '/'.join(chain(pid_)[-2:]), '', ','.join(sorted(fs)), 'Front+Back', 'NOT DOUBLE-SIDED', ''))

# stalls + chest: the front is where the prompt sits (prompt holder relative to the stall's SignHolder / chest base)
by_parent = {}
for i in parts:
    by_parent.setdefault(parent[i], []).append(i)
for fid, fname in list(name.items()):
    if kind.get(fid) != 'Folder' or fname not in ('GunShop', 'SellBooth', 'Chest'):
        continue
    kids = by_parent.get(fid, [])
    pr = [i for i in kids if name[i].startswith('Prompt_')]
    hold = [i for i in kids if name[i] == 'SignHolder']
    if not pr:
        continue
    if hold:
        c = parts[hold[0]]['pos']
    else:
        c = np.mean([parts[i]['pos'] for i in kids if not name[i].startswith('Prompt_')], axis=0)
    d = parts[pr[0]]['pos'] - c
    d[1] = 0
    d /= np.linalg.norm(d)
    add(fname + ' front (counter)', fid, c, d, MZ, 'faces the ledge / open grass (shop front)')
    if hold:
        add(fname + ' title', hold[0], parts[hold[0]]['pos'], None, None, '"Gun Shop"/"SELL" BillboardGui')

# NPC faces (head Front = face decal)
for i, p in parts.items():
    if name[i] != 'Head' or top_group(i) not in MINE:
        continue
    npc = name.get(parent[i], '?')
    if npc not in ('BountyHunter', 'Shopkeeper', 'Noob'):
        continue  # e.g. the training dummy's head (ModelKit, faces +Z with eyes on its +Z side): not a sign / NPC
    want = PZ if npc == 'BountyHunter' else MZ
    add(npc + ' face', i, p['pos'], -p['Z'], want, 'Bounty Hunter faces the plots' if npc == 'BountyHunter' else 'faces the customers (-Z)')

# quest notice board (papers on the readable side of the board)
notes = [i for i in parts if name[i] == 'QuestNote']
board = [i for i in parts if name[i] == 'QuestBoard']
if notes and board:
    b = parts[board[0]]
    d = np.mean([parts[i]['pos'] for i in notes], axis=0) - b['pos']
    d[1] = 0
    d /= np.linalg.norm(d)
    add('Bounty quest board (notes side)', board[0], b['pos'], d, np.array([0, 0, 1.0]), 'read from the plots (+Z side)')

# billboards in PLOTS folders
bbn = {}
for b in bbs:
    grp = top_group(b['part']) if b['part'] in parent else '?'
    if grp not in MINE:
        continue
    key = name.get(b['part'], '?')
    bbn[key] = bbn.get(key, 0) + 1
for key, n in sorted(bbn.items()):
    rows.append(('%dx BillboardGui on %s' % (n, key), '', '', 'camera-facing', 'any', 'OK', 'never mirrored'))

w = [max(len(str(r[k])) for r in rows + [('sign', 'where', 'pos', 'readable normal', 'viewer side', 'status', 'note')]) for k in range(7)]
hdr = ('sign', 'where', 'pos', 'readable normal', 'viewer side', 'status', 'note')
print('  ' + ' | '.join(str(hdr[k]).ljust(w[k]) for k in range(7)))
for r in rows:
    print('  ' + ' | '.join(str(r[k]).ljust(w[k]) for k in range(7)))

# ------------------------------------------------------------------ 4. v9 compact layout clearances
print('\n== 4. v9 layout clearances (world AABBs of visible / colliding parts) ==')
BYv = 12.0
# v9d: plot-local spots READ FROM Config.luau (Config.Layout), so the check follows every layout edit
import re as _re
_CFG = open(os.path.join(os.environ.get('SFM_SRC', '/home/claude/sfm/src/'), 'ReplicatedStorage/Shared/Config.luau')).read()
def _lv(key):
    m = _re.search(r'\b' + key + r'\s*=\s*Vector3\.new\(([^)]*)\)', _CFG)
    return tuple(float(x) for x in m.group(1).split(','))
def _ln(key):
    return float(_re.search(r'\b' + key + r'\s*=\s*([-0-9.]+)', _CFG).group(1))
TRAIN_PAD, TRAIN_R, DUMMY = _lv('TrainPad'), _ln('TrainZoneRadius'), _lv('Dummy')
TRAIN_CAM, TRAIN_LOOK, DUMMY_SIGN_L = _lv('TrainCam'), _lv('TrainLook'), _lv('DummySign')
PITCH, ROWHALF = _ln('PlotPitch'), _ln('RowHalf')
HALF = PITCH / 2
_m = _re.search(r'PlotFrontCFrame\(i: number\): CFrame\s*return Config\.PlotOrigin\(i\) \* CFrame\.new\(([-0-9.]+), [^,]+, ([-0-9.]+)\)', _CFG)
FRONT_L = (float(_m.group(1)), float(_m.group(2)))
_m = _re.search(r'PlotSpawnCFrame\(i: number\): CFrame\s*return Config\.PlotOrigin\(i\) \* CFrame\.new\(([-0-9.]+), [^,]+, ([-0-9.]+)\)', _CFG)
SPAWN_L = (float(_m.group(1)), float(_m.group(2)))
_ps = open(os.path.join(os.environ.get('SFM_SRC', '/home/claude/sfm/src/'), 'ServerScriptService/Server/PlotService.luau')).read()
_m = _re.search(r'local BOUNTY_POS = V3\(([-0-9.]+), BY, ([-0-9.]+)\)', _ps)
BH = (float(_m.group(1)), float(_m.group(2)))
STRIP = (-40.0, 40.0, 0.0, 8.0)            # x0, x1, z0, z1 (world)
HUNTER = (BH[0] - 4.9, BH[0] + 12.3, BH[1] - 1, BH[1] + 2.5)  # Monster Hunter + lamps (x +-4.5) + quest board (x +9 +-3.2)
print('  layout: pitch %g, row half %g, pad %s r%g, dummy %s, dummy sign %s, cam %s -> %s, front %s, spawn %s, hunter %s'
      % (PITCH, ROWHALF, TRAIN_PAD, TRAIN_R, DUMMY, DUMMY_SIGN_L, TRAIN_CAM, TRAIN_LOOK, FRONT_L, SPAWN_L, BH))
def rect_dist(a, b):
    dx = max(b[0] - a[1], a[0] - b[1], 0); dz = max(b[2] - a[3], a[2] - b[3], 0)
    return math.hypot(dx, dz)
def aabb(p):
    h = np.abs(p['X']) * p['size'][0] / 2 + np.abs(p['Y']) * p['size'][1] / 2 + np.abs(p['Z']) * p['size'][2] / 2
    return p['pos'] - h, p['pos'] + h
solid = []
for i, p in parts.items():
    if p['tr'] >= 0.99 or name[i].startswith('Prompt_'):
        continue
    if top_group(i) not in MINE:
        continue
    lo, hi = aabb(p)
    if hi[1] <= BYv + 0.3:  # ground / floor strips
        continue
    if lo[1] < BYv - 1 and hi[1] > 40:  # cliffs are checked as points-inside below
        pass
    solid.append((i, lo, hi))
def near(pt, r, ylo=BYv + 0.3, yhi=BYv + 7):
    out = []
    for i, lo, hi in solid:
        if hi[1] < ylo or lo[1] > yhi:
            continue
        dx = max(lo[0] - pt[0], 0, pt[0] - hi[0]); dz = max(lo[2] - pt[2], 0, pt[2] - hi[2])
        if math.hypot(dx, dz) < r:
            out.append('/'.join(chain(i)[-2:]) + ':' + name[i])
    return out
def inside(pt):
    return ['/'.join(chain(i)[-2:]) + ':' + name[i] for i, lo, hi in solid if np.all(pt > lo) and np.all(pt < hi)]
def chk(label, bad):
    global fails
    print('  %-46s %s' % (label, 'OK' if not bad else 'FAIL ' + ', '.join(sorted(set(bad))[:6])))
    if bad:
        fails += 1
origins = {}
for line in open(DUMP):
    if line.startswith('W|'):
        t = line.strip().split('|'); origins[int(t[1])] = np.array(fl(t[2])[:3])
for k, o in sorted(origins.items()):
    fs = o + np.array([FRONT_L[0], BYv, FRONT_L[1]])  # Config.PlotFrontCFrame (feet)
    on_strip = -40 <= fs[0] <= 40 and 0 <= fs[2] <= 8
    chk('plot %d front spot (%.0f,%.0f) clear 6 studs, off strip' % (k, fs[0], fs[2]), near(fs, 6) + (['ON STRIP'] if on_strip else []))
    sp = o + np.array([SPAWN_L[0], BYv, SPAWN_L[1]])  # Config.PlotSpawnCFrame
    chk('plot %d spawn (%.0f,%.0f) clear 3 studs' % (k, sp[0], sp[2]), near(sp, 3))
    tp = o + np.array(TRAIN_PAD)
    chk('plot %d train pad clear 3 studs' % k, near(tp, 3, BYv + 3.5))  # (the table at 2.9..3.25 is non-colliding)
    for lbl, v in (('train cam', TRAIN_CAM), ('train look', TRAIN_LOOK)):
        chk('plot %d %s not inside a part' % (k, lbl), inside(o + np.array(v, float)))
# v9b: the training area in front of each plot vs the yellow strip, the Monster Hunter, the landing spot, neighbours
for k, o in sorted(origins.items()):
    ox, oz = o[0], o[2]
    pad = (ox + TRAIN_PAD[0] - TRAIN_R - 1, ox + TRAIN_PAD[0] + TRAIN_R + 1, oz + TRAIN_PAD[2] - TRAIN_R - 1, oz + TRAIN_PAD[2] + TRAIN_R + 1)
    dum = (ox + DUMMY[0] - 2.8, ox + DUMMY[0] + 2.8, oz + DUMMY[2] - 2.8, oz + DUMMY[2] + 2.8)
    sig = (ox + DUMMY_SIGN_L[0] - 5.4, ox + DUMMY_SIGN_L[0] + 5.4, oz + DUMMY_SIGN_L[2] - 0.7, oz + DUMMY_SIGN_L[2] + 0.7)
    land = (ox + FRONT_L[0] - 0.01, ox + FRONT_L[0] + 0.01, oz + FRONT_L[1] - 0.01, oz + FRONT_L[1] + 0.01)
    for nm, r_ in (('training ring', pad), ('dummy pedestal', dum), ('dummy sign', sig)):
        ds, dh, dl = rect_dist(r_, STRIP), rect_dist(r_, HUNTER), rect_dist(r_, land)
        inside_plot = r_[0] >= ox - HALF and r_[1] <= ox + HALF
        bad = []
        if ds <= 0: bad.append('ON STRIP')
        if dh < 6: bad.append('hunter %.1f' % dh)
        if dl < 6: bad.append('landing spot %.1f' % dl)
        if not inside_plot: bad.append('crosses into the neighbour seam')
        if r_[2] < 8.5: bad.append('too close to the ledge (z %.1f)' % r_[2])
        chk('plot %d %s (strip %.1f, hunter %.1f, landing %.1f)' % (k, nm, ds, dh, dl), bad)
    # the dummy is on the lane side of the pad, facing it
    chk('plot %d dummy further -Z than the pad' % k, [] if DUMMY[2] < TRAIN_PAD[2] - 8 else ['dummy not in front'])
# v14: the 3 egg spots inside each pen (Config.EggSpots, nest radius 3.4 with its ring): inside the pen (x +-35.5,
# z 16..56), clear of every plot part, of the walk-in opening (x -5..5) and of each other
EGGS = [tuple(float(x) for x in m) for m in _re.findall(r'Vector3\.new\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\)', _re.search(r'Config\.EggSpots = \{(.*?)\}', _CFG).group(1))]
NEST = 3.4
chk('3 egg spots in Config.EggSpots', [] if len(EGGS) == 3 else ['%d' % len(EGGS)])
for k, o in sorted(origins.items()):
    for j, e in enumerate(EGGS):
        bad = [n for n in near(o + np.array([e[0], BYv, e[2]]), NEST) if 'PenMonsters' not in n]
        if not (-HALF + 2 + NEST < e[0] < HALF - 2 - NEST and 16.8 + NEST < e[2] < 55 - NEST): bad.append('outside the pen')
        if abs(e[0]) < 5 + NEST - 0.4: bad.append('blocks the opening')
        for q in EGGS[:j]:
            if math.hypot(e[0] - q[0], e[2] - q[2]) < 2 * NEST: bad.append('spots overlap')
        chk('plot %d egg spot %d (%g,%g) clear %.1f studs' % (k, j + 1, e[0], e[2], NEST), bad)
bh = np.array([BH[0], BYv, BH[1]])
chk('Monster Hunter (%g,%g) clear of plot parts (5 studs)' % BH, [n for n in near(bh, 5) if not (n.startswith('SFMWorld/Row') or n.startswith('Row/'))])
# v9d: every plot object stays inside its own x range and never overlaps a neighbour's objects
# (objects = parts of Plots/PlotN above the ground, in front of the back cliff; the plateau ground / back cliff are
# continuous across the seams by design; the shared seam fence straddles x = +-HALF by its post half-width)
objs = {}
for i, p in parts.items():
    c = chain(i)
    if len(c) < 2 or c[0] != 'Plots' or not c[1].startswith('Plot') or p['tr'] >= 0.99 or name[i] in ('PlateauBody', 'PlateauTop'):
        continue
    if any(name.get(a) == 'PenMonsters' for a in [parent.get(i)]):
        continue
    lo, hi = aabb(p)
    k = int(c[1][4:])
    if hi[1] <= BYv + 0.3 or lo[1] < BYv - 1 or k not in origins:
        continue
    if lo[2] > origins[k][2] + _ln('PlotDeep') - 40 - 0.5:  # back cliff and its trees
        continue
    objs.setdefault(k, []).append((i, lo, hi))
for k in sorted(objs):
    cx = origins[k][0]
    lo_x, hi_x = (cx - HALF - 0.8 if k > 1 else -ROWHALF), (cx + HALF + 0.8 if k < len(origins) else ROWHALF)
    out_ = ['/'.join(chain(i)[-2:]) + ':' + name[i] + ' x %.1f..%.1f' % (lo[0], hi[0]) for i, lo, hi in objs[k] if lo[0] < lo_x or hi[0] > hi_x]
    chk('plot %d objects inside x %.1f..%.1f' % (k, lo_x, hi_x), out_)
    if k + 1 in objs:
        ov = []
        for i, lo, hi in objs[k]:
            for j, lo2, hi2 in objs[k + 1]:
                if np.all(lo + 0.05 < hi2) and np.all(lo2 + 0.05 < hi):
                    ov.append(name[i] + '/' + name[j])
        chk('plot %d objects vs plot %d objects: no overlap' % (k, k + 1), ov)
print('\nRESULT: %s (%d failure(s))' % ('PASS' if fails == 0 else 'FAIL', fails))
sys.exit(0 if fails == 0 else 1)
