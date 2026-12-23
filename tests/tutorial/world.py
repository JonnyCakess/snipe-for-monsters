#!/usr/bin/env python3
"""the real plot row (PlotService + Decor) for the tutorial tests and pictures.
usage: world.py <dump.txt> <walls.luau>   dump = research/renderer format, walls = every part a player bumps into + the step's objects"""
import os, sys, subprocess
D = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(D + '/../../research/renderer')
dump, walls = sys.argv[1:3]
b = '/tmp/sfm_tut_world_%d.luau' % os.getpid()
subprocess.check_call(['python3', R + '/bundle.py'], env=dict(os.environ, SFM_BUNDLE=b))
t = open(b).read()
t = t.replace('local ids = {}\nlocal nid = 0', 'pcall(PS.SetTutorialSign, 3, true)\npcall(PS.SetSignAfford, 3, true, false)\nlocal ids = {}\nlocal nid = 0', 1)
t += '''
for _, o in ipairs(COUNTS.inst) do local pr = rawget(o, "_props") if pr.CanCollide == true then print("K|" .. ids[o]) end end
'''
open(b, 'w').write(t)
with open(dump, 'w') as f: subprocess.check_call([os.environ.get('LUAU', '/tmp/luau/luau'), b], stdout=f)
os.remove(b)
P, K = {}, []
for l in open(dump):
    t = l.rstrip('\n').split('|')
    if t[0] == 'P': P[t[1]] = t
    elif t[0] == 'K': K.append(t[1])
out = ['WALLS = {']
for i in K:
    if i not in P: continue
    t = P[i]; c = [float(x) for x in t[5].split(',')]
    if c[2] < -40: continue
    out.append('{%s,%s,%s,%s},' % (t[5], t[6], t[7], t[8]))
out.append('}\nSPOTS = {')
for t in P.values():
    path, name = t[14].rsplit(':', 1)
    if name.startswith(('Obj', 'Prompt_', 'SignPanel_')) and (path.startswith('Plots/Plot') or name == 'Prompt_Quests'):
        plot = next((q[4:] for q in path.split('/') if q.startswith('Plot') and q[4:].isdigit()), '0')
        out.append('{"%s",%s,{%s},{%s,%s,%s}},' % (name, plot, t[5], t[6], t[7], t[8]))
out.append('}')
open(walls, 'w').write('\n'.join(out))
print(len(K), 'walls,', dump)
