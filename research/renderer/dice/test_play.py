#!/usr/bin/env python3
"""v16 end-to-end Dice.Play tests on the simulated clock: all types, counts 1..8, taps at many moments, both sides, FULL / LITE /
OFF, slow frame rates, the UI torn down mid-roll, a broken 3D scene. Checks the landed pips (geometry) against the result, the plate
text, no sinking, no movement after rest, no leftovers, and that it takes no longer than the v12 roll (1.383 s + 0.667 s per die)."""
import sys, random, re
from run import run_scene
def luck(c):
    p = 1
    for v in c['vals']: p *= v
    return c.get('luck') or p * (3 if c.get('lucky') else 1)
cases = []
for t in range(1, 6):
    for skip in (None, 0.02, 0.3, 0.9, 1.4):
        cases.append(dict(tiers=[t] * 6, vals=[1, 2, 3, 4, 5, 6], skip=skip, seed=t * 10 + int((skip or 0) * 10)))
    for v in range(1, 7): cases.append(dict(tiers=[t], vals=[v], seed=v, side=1 if v % 2 else -1))
r = random.Random(16)
for i in range(60):
    n = i % 8 + 1
    c = dict(tiers=[r.randint(1, 5) for _ in range(n)], vals=[r.randint(1, 6) for _ in range(n)], seed=100 + i, side=r.choice([-1, 1]), take=r.randint(1, 99),
             skip=r.choice([None, None, r.uniform(0, 2)]), lucky=r.random() < .3, fx=r.choice(['FULL', 'LITE', 'OFF']), fps=r.choice([60, 60, 30, 20, 144]))
    if c['skip'] and r.random() < .5: c['skip2'] = c['skip'] + 0.2
    if r.random() < .2: c['luck'] = luck({**c, 'luck': None}) * 2
    cases.append(c)
for k in (0.02, 0.2, 0.5, 1.0, 1.3, 1.6): cases.append(dict(tiers=[2, 1, 1], vals=[6, 4, 2], kill=k, seed=5))
cases.append(dict(tiers=[3, 2, 1], vals=[6, 4, 2], broken=True, seed=5))
fails = 0; slow = -9
for c in cases:
    c = {k: v for k, v in c.items() if v is not None}
    try: out = run_scene(c)
    except RuntimeError as e: print('ERROR', c, str(e)[-600:]); fails += 1; continue
    o = dict(re.findall(r'(\w+)=(\S+)', next(l for l in out.splitlines() if l.startswith('#OUT')).replace(' LUCK', '')))
    warns = [l for l in out.splitlines() if 'WARN' in l or l.startswith('#BAD')]
    if 'broken' in c: warns = [w for w in warns if 'broken on purpose' not in w]
    why = []
    if o['status'] != 'dead' or o['left'] != '0' or o['conns'] != '0': why.append('leak / not finished')
    if warns: why.append(str(warns))
    if 'kill' not in c and 'broken' not in c:
        if o['plate'] != 'x{:,}'.format(luck(c)): why.append('plate ' + o['plate'])
        if float(o['low']) < -0.002: why.append('sinks')
        if 'skip' not in c:
            d = float(o['end']) - (1.383 + 0.6667 * len(c['vals'])); 
            if c.get('fps', 60) >= 60: slow = max(slow, d); 
            if c.get('fps', 60) >= 60 and d > 0.01: why.append('longer than before by %.2f' % d)
    if 'kill' in c and float(o['end']) > c['kill'] + 0.1: why.append('goes on after the UI is gone')
    if why: fails += 1; print('FAIL', c, why, o)
print('#PLAY cases=%d fails=%d slowest vs old %+.2f s' % (len(cases), fails, slow))
sys.exit(1 if fails else 0)
