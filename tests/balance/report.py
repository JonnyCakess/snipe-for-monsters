#!/usr/bin/env python3
"""Runs the economy simulation (the numbers before v16 and today's Config), prints the milestone table, walls and skips, and writes
research/balance_v16.csv + research/balance_v16.png
(balance.csv / balance.png: the first simulation, with the proposal of that day). HOURS / SEEDS by environment."""
import os, subprocess, collections, statistics as st
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.join(D, '..', '..')
LUAU = os.environ.get('LUAU', '/tmp/luau/luau'); HOURS = os.environ.get('HOURS', '160'); SEEDS = os.environ.get('SEEDS', '5')
# prices and ranges up to v15
OLD = '{ range = { 0, 25, 750, 3000, 15000, 50000, 200000, 750000, 2.5e+06, 1e+07, 4e+07, 2e+08, 7.5e+08, 3e+09, 1.5e+10, 7.5e+10, 3e+11, 2e+12 }, gun = { 0, 30, 2000, 25000, 300000, 1.5e+06, 2e+07, 3e+08, 3e+09, 4e+10, 5e+11, 6e+12, 7.5e+13, 7.5e+14, 6e+15, 4e+16, 3e+17, 1.5e+18, 6e+18, 2e+19, 3e+20 }, dummy = { 0, 1500, 5000, 15000, 60000, 250000, 1e+06, 4e+06, 1.5e+07, 6e+07, 2.5e+08, 1e+09, 4e+09, 1.5e+10, 6e+10, 2.5e+11, 1e+12, 3e+12, 1e+13, 5e+13, 2e+14, 1e+15, 5e+15 }, pen = { 20000, 4e+07, 5e+10, 3e+13, 1e+16 } }'
WHO = ['speedrun', 'sensible', 'casual', 'passes']

def run(propose):
    cfg = open(R + '/src/ReplicatedStorage/Shared/Config.luau').read().replace('export type', 'type')
    src = 'SOURCES={}\n' + open(D + '/../eggs/mock_server.luau').read() + '\nMOD_CONFIG=(function()\n' + cfg + '\nend)()\n'
    src += 'HOURS=%s SEEDS=%s PROPOSE=%s\n' % (HOURS, SEEDS, propose) + open(D + '/sim.luau').read()
    open('/tmp/sfm_balance.luau', 'w').write(src)
    out = subprocess.run([LUAU, '/tmp/sfm_balance.luau'], capture_output=True, text=True, check=True).stdout.splitlines()
    ev = collections.defaultdict(lambda: collections.defaultdict(list)); per = collections.defaultdict(list); state = collections.defaultdict(list)
    for l in out:
        f = l.split(',')
        if f[0] == 'ev':
            ev[(f[4], int(f[5]), f[6])][f[1]].append(float(f[3]))
            per[(f[1], f[2])].append((float(f[3]), f[4] + ' ' + f[6]))
        elif f[0] == 'st':
            state[(f[1], int(f[3]))].append([float(x) for x in f[4:]])
        else:
            raise SystemExit(l)
    return ev, per, state

def fmt(s):
    return '-' if s is None else ('%.0fm' % (s / 60) if s < 5400 else '%.1fh' % (s / 3600))

rows = ['config,kind,index,name,' + ','.join(w + '_s,' + w + '_runs' for w in WHO)]
data = {}
for label, prop in (('before', OLD), ('now', 'nil')):
    ev, per, state = run(prop)
    data[label] = ev
    print('\n== %s   median active time, (runs that got it)' % label)
    for k in sorted(ev):
        line = []; cells = []
        for w in WHO:
            v = ev[k][w]; m = st.median(v) if v else None
            line.append('%14s' % ('%s (%d)' % (fmt(m), len(v)))); cells.append('%s,%d' % ('' if m is None else int(m), len(v)))
        print('%-32s' % (k[0] + ' ' + k[2]), *line); rows.append('%s,%s,%d,%s,%s' % (label, k[0], k[1], k[2], ','.join(cells)))
    for w in WHO:
        gaps = []; within = []; before17 = []
        for s in range(1, int(SEEDS) + 1):
            e = sorted(x for x in per[(w, str(s))] if x[1].split()[0] in ('zone', 'gun', 'dummy', 'pen'))
            g = max(((b[0] - a[0], a[1], b[1]) for a, b in zip(e, e[1:])), default=(0, '', ''))
            z17 = next((t for t, n in e if n == 'zone Rune Ruins'), 1e12)
            before17.append(max((b[0] - a[0] for a, b in zip(e, e[1:]) if b[0] <= z17), default=0))
            gaps.append(g); within.append(sum(1 for a, b in zip(e, e[1:]) if b[0] - a[0] < 30) / max(1, len(e) - 1))
        g = sorted(gaps)[len(gaps) // 2]
        bought = sum(len(ev[k][w]) for k in ev if k[0] in ('gun', 'dummy')) / int(SEEDS)
        s1 = state.get((w, 3600)); c1 = st.median(x[8] for x in s1) if s1 else 0
        print('%-9s longest wait before zone 17: %s (worst run %s); in all: %s (%s -> %s); %d%% of new things come within 30 s of the last one; %.0f of 42 guns+dummies ever bought; %.0f catches in hour 1'
              % (w, fmt(st.median(before17)), fmt(max(before17)), fmt(g[0]), g[1], g[2], 100 * st.mean(within), bought, c1))
open(R + '/research/balance_v16.csv', 'w').write('\n'.join(rows) + '\n')

import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
INK, SUB, GRID, SURF = '#191919', '#666666', '#e6e6e6', '#ffffff'
COL = {'sensible': '#257de0', 'casual': '#f47230', 'passes': '#00b894'}
NAME = {'sensible': 'Sensible player', 'casual': 'Weak player', 'passes': 'Sensible + 3 passes'}
fig, axs = plt.subplots(1, 2, figsize=(13, 5.6), sharey=True, facecolor=SURF)
for ax, (label, title) in zip(axs, (('before', 'Before (v15)'), ('now', 'Now (v16)'))):
    ax.set_facecolor(SURF)
    for w in ('sensible', 'casual', 'passes'):
        pts = sorted((k[1], st.median(v[w])) for k, v in data[label].items() if k[0] == 'zone' and v[w])
        xs = [t / 60 for _, t in pts]; ys = [z for z, _ in pts]
        ax.plot(xs, ys, color=COL[w], lw=2, marker='o', ms=5, mec=SURF, mew=1, label=NAME[w])
    ax.set_xscale('log'); ax.set_xlim(0.8, 90000); ax.set_ylim(1, 19)
    ax.set_xticks([1, 10, 60, 600, 6000]); ax.set_xticklabels(['1 min', '10 min', '1 h', '10 h', '100 h'], color=SUB); ax.minorticks_off()
    ax.set_yticks(range(2, 19, 2)); ax.tick_params(colors=SUB, length=0); ax.grid(color=GRID, lw=0.8); ax.set_axisbelow(True)
    for s in ax.spines.values(): s.set_visible(False)
    ax.set_title(title, loc='left', color=INK, fontsize=12, fontweight='bold'); ax.set_xlabel('Active play time (log scale)', color=SUB)
axs[0].set_ylabel('Zone unlocked (18 = last)', color=SUB); axs[0].legend(frameon=False, loc='lower right', labelcolor=INK, fontsize=9)
fig.suptitle('When each zone opens (simulated, median of %s runs)' % SEEDS, x=0.06, ha='left', color=INK, fontsize=14, fontweight='bold')
fig.tight_layout(); fig.savefig(R + '/research/balance_v16.png', dpi=110)
