"""TITAN-1 step 1: run a monster's Blender build script without baking and save its separate parts.
usage: python3 dump_parts.py script.py OUTDIR   -> OUTDIR/S###_Name.npz (verts, start, tags, seg, groups)"""
import sys,os,runpy,inspect,numpy as np
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]; B=R+'/tools/blender'; sys.path.insert(0,B)
script,out=sys.argv[1],sys.argv[2]; os.environ['FAST']='1'
import legokit,helpers_a
K=legokit.Kit; mesh0,tube0=K.mesh,K.tube; groups=[]; SEG=[0]
def mesh(s,*a,**k):
    n=len(s.parts); r=mesh0(s,*a,**k); t=[]; line=0
    for f in inspect.stack()[1:]:
        if os.path.abspath(f.filename)==SCR: line=f.lineno; break
        if f.function not in('mesh','<module>') and len(t)<4: t.append(f.function)
    for o in s.parts[n:]: o['tag']='/'.join(t)+'#%d'%line; o['seg']=SEG[0]
    return r
def tube(s,pts,rad,col,seg=12,**k):
    SEG[0]=seg
    try: return tube0(s,pts,rad,col,seg=seg,**k)
    finally: SEG[0]=0
K.mesh,K.tube=mesh,tube; K.studs=lambda s,*a,**k:None
class Done(BaseException): pass
def dump(k):
    V=[];st=[0];tg=[];sg=[];col=[]
    for o in k.parts:
        v=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',v); V.append(v.reshape(-1,3)); st.append(st[-1]+len(V[-1])); tg.append(o.get('tag','')); sg.append(o.get('seg',0)); col.append(o.data.materials[0].get('col','') if o.data.materials else '')
    idx={id(o):i for i,o in enumerate(k.parts)}
    T=[]
    for i,o in enumerate(k.parts):
        o.data.calc_loop_triangles(); t=np.empty(len(o.data.loop_triangles)*3,np.int32); o.data.loop_triangles.foreach_get('vertices',t); T.append(t.reshape(-1,3)+st[i])
    np.savez(f'{out}/{k.name}.npz',tri=np.concatenate(T),V=np.concatenate(V),start=np.array(st),tags=np.array(tg),seg=np.array(sg),col=np.array(col),groups=np.array([(a,b,*np.array(M).ravel()) for a,b,M in groups],np.float64).reshape(-1,18))
    print('DUMP',k.name,len(tg),'parts',len(groups),'groups',flush=True); raise Done
setup0=helpers_a.setup
def setup(name,**kw):
    k=setup0(name,**kw); g0=k.group
    def group(start,M,flip=False): groups.append((start if start>=0 else len(k.parts)+start,len(k.parts),M)); return g0(start,M,flip)
    k.group=group; k.done=lambda *a,**q:dump(k); k.recolor=lambda *a,**q:None; k.finish=lambda *a,**q:dump(k); return k
helpers_a.setup=setup; K.finish=lambda s,*a,**k:dump(s)
SCR=os.path.abspath(script)
try: runpy.run_path(SCR,run_name='__main__')
except Done: pass
