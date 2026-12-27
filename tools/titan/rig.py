"""TITAN-1 step 2: sort the parts of every monster into body regions and find the joints.
usage: python3 rig.py [S001 S002 ...]  reads /tmp/titan/parts/*.npz  writes /tmp/titan/rig/*.json + *.lab.npz
Space here is Blender's: Z up, front = -Y, feet on 0. Corrections per species live in rig_fix.py."""
import sys,os,glob,json,numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rig_fix import FIX
class P: pass
def load(f):
    d=np.load(f); V=d['V'].astype(float); V[:,2]-=V[:,2].min(); st=d['start']; ps=[]
    for i in range(len(st)-1):
        p=P(); p.i=i; p.v=V[st[i]:st[i+1]]; p.fn,l=str(d['tags'][i]).split('#'); p.line=int(l); p.col=str(d['col'][i]); p.lo,p.hi=p.v.min(0),p.v.max(0); p.c=(p.lo+p.hi)/2; p.e=p.hi-p.lo; p.vol=float(np.prod(np.maximum(p.e,.05))); p.lab=None; p.line_=None
        s=int(d['seg'][i])
        if s>2 and len(p.v)%s==0 and len(p.v)//s>=2:
            r=p.v.reshape(-1,s,3); p.line_=r.mean(1); p.rad=np.linalg.norm(r-p.line_[:,None],axis=2).mean(1); p.len=float(np.linalg.norm(np.diff(p.line_,axis=0),axis=1).sum())
        ps.append(p)
    G=[(int(g[0]),int(g[1]),g[2:].reshape(4,4)) for g in d['groups']]
    return ps,G,V
def inside(q,p,m=0): return np.all(np.abs((q-p.c)/(p.e/2+m+1e-6))**2.5*1<1.0001,axis=-1)&(((np.abs((q-p.c)/(p.e/2+m+1e-6)))**2.5).sum(-1)<1.15)
def gap(a,b): # how close two parts are (0 = they touch or cross)
    d=b.tree.query(a.v)[0]; g=np.sort(d)[:max(1,len(d)//4)].mean()
    if inside(a.v,b).any() or inside(b.v,a).any(): g*=.35
    return g
def rig(name):
    ps,G,V=load(f'/tmp/titan/parts/{name}.npz'); fx=FIX.get(name[:4],{}); H=V[:,2].max(); W=np.abs(V[:,0]).max()
    for p in ps: p.tree=cKDTree(p.v)
    flat=lambda p:p.e[2]<.12*max(p.e[0],p.e[1]) or p.hi[2]<.07*H
    solid=[p for p in ps if not flat(p) and abs(p.c[0])<.16*max(p.e[0],1) and p.lo[2]<.8*H]
    core=ps[fx['core']] if 'core' in fx else max(solid or ps,key=lambda p:p.vol*(1 if min(p.e)>.25*max(p.e) else .3)); core.lab='body'
    info=dict(name=name,H=float(H),core=core.i,legs=[],arms=[],wings=[],tail=None,head=None,jaw=None)
    # head: a group that was built around 0 and then put on the neck
    face=('eye','seye','geye','teeth','cyc','decal','patch','sharkteeth','cone','lens','iris')
    best=None
    for gi,(a,b,M) in enumerate(G):
        if a<=core.i<b or b-a<4: continue
        q=ps[a:b]; c=np.mean([p.c for p in q],0); f=sum(any(x in face for x in p.fn.split('/')) for p in q); ey=sum(any(x in('eye','seye','geye','cyc','iris','lens') for x in p.fn.split('/')) for p in q); v=max(p.vol for p in q)
        sc=ey*3+f+ (4 if abs(c[0])<.12*W else -8)+(3 if c[2]>core.c[2] else 0)+(3 if c[1]<core.c[1] else 0)+min(6,8*v/core.vol)
        if v>.04*core.vol and (best is None or sc>best[0]): best=(sc,gi)
    if 'head' in fx: best=(9,fx['head']) if fx['head'] is not None else None
    if best and best[0]>7 and not fx.get('nohead'):
        a,b,M=G[best[1]]
        for p in ps[a:b]: p.lab='head'
        q=np.concatenate([p.v for p in ps[a:b]]); hc=(q.min(0)+q.max(0))/2
        d=core.tree.query(q)[0]; near=q[np.argsort(d)[:max(6,len(q)//30)]].mean(0); info['head']=(near*.6+(hc*.35+core.c*.65)*.4).tolist()
        for gi,(a2,b2,M2) in enumerate(G): # jaw = a smaller group inside the head
            if not fx.get('nojaw') and a<=a2 and b2<b and b2-a2>=3 and gi!=best[1] and gi<best[1]:
                q2=np.concatenate([p.v for p in ps[a2:b2]]); c2=(q2.min(0)+q2.max(0))/2
                if abs(c2[0])<.15*W and c2[2]<hc[2]+.05*H and (q2.max(0)-q2.min(0))[0]>.25*(q.max(0)-q.min(0))[0]:
                    for p in ps[a2:b2]: p.lab='jaw'
                    info['jaw']=[0,float(q2[:,1].max()),float((q2[:,2].min()+q2[:,2].max())/2+.15*(q2[:,2].max()-q2[:,2].min()))]; break
    free=lambda:[p for p in ps if p.lab is None]
    EY=('eye','seye','geye','cyc','iris','lens'); isf=lambda p:any(x in face for x in p.fn.split('/'))
    if info['head'] is None and not fx.get('nohead') and 'head' not in fx:
        bs=[]
        for p in free():
            if p.vol<.05*core.vol or p.vol>1.3*core.vol or abs(p.c[0])>.2*W or min(p.e)<.25*max(p.e) or flat(p): continue
            n=[q for q in free() if q is not p and q.vol<p.vol and np.all(q.c>p.lo-.12*p.e) and np.all(q.c<p.hi+.12*p.e)]
            sc=2*sum(any(x in EY for x in q.fn.split('/')) for q in n)+sum(isf(q) for q in n)+(3 if p.c[2]>core.c[2]+.2*core.e[2] else 0)+(3 if p.c[1]<core.lo[1]+.2*core.e[1] else 0)
            hv=np.concatenate([q.v for q in n+[p]]); out=1-inside(hv,core).mean()
            if sc>=6 and out>.6 and p.vol>.1*core.vol and (p.c[2]>core.c[2]+.25*core.e[2] or p.c[1]<core.c[1]-.3*core.e[1]): bs.append((sc+8*p.vol/core.vol,p,n))
        if bs:
            _,p,n=max(bs,key=lambda x:x[0]); p.lab='head'
            for q in n: q.lab='head'
            d=core.tree.query(p.v)[0]; near=p.v[np.argsort(d)[:max(4,len(p.v)//12)]].mean(0); info['head']=near.tolist()
    # feet: things on the floor, left or right of the middle
    cand=[p for p in free() if p.lo[2]<fx.get('floor',.06)*H and p.hi[2]<fx.get('foot',.36)*H and max(p.e[:2])<.62*2*W and not (flat(p) and p.vol<.0004*core.vol) and (abs(p.c[0])>.06*W or fx.get('mid'))]
    cl=[]
    for p in sorted(cand,key=lambda p:-p.vol):
        for q in cl:
            if (q[0].c[0]*p.c[0]>0) and (gap(p,q[0])<.05*H or (np.all(p.c[:2]>q[0].lo[:2]-.03*H) and np.all(p.c[:2]<q[0].hi[:2]+.03*H))): q.append(p); break
        else: cl.append([p])
    big=max([sum(p.vol for p in q) for q in cl] or [0]); cl=[q for q in cl if sum(p.vol for p in q)>.12*big]
    if fx.get('nolegs'): cl=[]
    if fx.get('drop'): cl=[q for i,q in enumerate(cl) if i not in fx['drop']]
    if fx.get('keep'): cl=[q for i,q in enumerate(cl) if i in fx['keep']]
    info['clusters']=[[round(float(x),2) for x in np.mean([p.c for p in q],0)] for q in cl]
    for q in cl:
        for p in q: p.lab='leg%d'%len(info['legs'])
        f=np.concatenate([p.v for p in q]); fc=(f.min(0)+f.max(0))/2; fh=f[:,2].max(); ln=[]; end=np.array([fc[0],fc[1],fh*.6]); used=set()
        for _ in range(0 if len(info['legs']) in fx.get('stub',()) else 3): # climb: tubes whose low end is on what we have
            o=[]
            for p in free():
                if p.line_ is None or p.len<.06*H or p.rad.max()<.012*H: continue
                l=p.line_ if p.line_[0][2]<p.line_[-1][2] else p.line_[::-1]
                if l[-1][2]-l[0][2]<.04*H or l[-1][2]>core.c[2]+fx.get('hip',.36)*core.e[2] or abs(l[-1][0])>1.15*max(abs(l[0][0]),.5*core.e[0],abs(fc[0])): continue
                d=np.linalg.norm(l[0]-end)
                if d<(.13*H if ln else .17*H+.4*max(f.max(0)[:2]-f.min(0)[:2])) and l[0][0]*fc[0]>-.02*H: o.append((d,p.i,l))
            if not o: break
            d,i,l=min(o,key=lambda x:x[0]); ps[i].lab='leg%d'%len(info['legs']); ln+=list(l); end=l[-1]
            if inside(end,core,-.05*H): break
        if ln: # the joints: hip = where it goes into the body, knee = the sharpest bend
            L=np.array(ln); hip=L[-1]
            for k_ in range(len(L)-1,0,-1):
                if inside(L[k_],core): hip=L[k_]
                else: break
            ank=np.array([fc[0],min(fc[1]+.1*(f[:,1].max()-f[:,1].min()),f[:,1].max()),fh*.75]) if np.linalg.norm(L[0]-fc)>1.5*fh else L[0]
            m=L[1:-1]; m=m[(m[:,2]>ank[2]+.1*(hip[2]-ank[2]))&(m[:,2]<hip[2]-.1*(hip[2]-ank[2]))] if len(m) else m
            if len(m):
                a_=hip-ank; t=np.clip(((m-ank)@a_)/max(1e-6,a_@a_),0,1); o_=np.linalg.norm(m-(ank+t[:,None]*a_),axis=1)+.05*(1-abs(t-.5)*2); knee=m[int(np.argmax(o_))]
            else: knee=(hip+ank)/2
            kind='limb'
        else: # a stub: the foot sits right under the body
            if fh-f[:,2].min()>.26*H: # one tall piece from floor to body: read the joints off slices of it
                z0,dz=f[:,2].min(),fh-f[:,2].min()
                sl=lambda t:f[np.abs(f[:,2]-(z0+t*dz))<=.13*dz]
                hip,ank=sl(.95).mean(0),sl(.12).mean(0); hip[0]=np.sign(hip[0])*min(abs(hip[0]),core.e[0]*.5)
                ms=[sl(t).mean(0) for t in(.4,.5,.6,.7) if len(sl(t))] or [(hip+ank)/2]; knee=max(ms,key=lambda m:np.linalg.norm(m-(hip+ank)/2))
            else:
                hip=np.array([fc[0]*.92,fc[1],max(fh*.95,min(core.lo[2]+.1*core.e[2],fh*1.6))]); ank=np.array([fc[0],fc[1],fh*.45]); knee=(hip+ank)/2
            kind='stub'
        info['legs'].append(dict(hip=hip.tolist(),knee=knee.tolist(),ankle=ank.tolist(),foot=[float(fc[0]),float(fc[1]),0.],lo=f.min(0).tolist(),hi=f.max(0).tolist(),kind=kind))
    # arms and tail: long thick tubes that start in the body
    for p in sorted(free(),key=lambda p:-(p.vol)):
        if p.line_ is None or p.lab or p.len<.2*H or p.rad.max()<.02*H or p.fn.startswith('tube/cone') : continue
        l,r=p.line_,p.rad; din=[np.linalg.norm(np.maximum(0,np.abs(x-core.c)-core.e/2)) for x in(l[0],l[-1])]
        if din[1]<din[0]: l,r=l[::-1],r[::-1]
        if min(din)>.12*H: continue
        d=l[-1]-l[0]
        if abs(l[0][0])<.12*W and l[0][1]>core.c[1]+.12*core.e[1] and l[-1][1]>core.hi[1]-.05*core.e[1] and p.rad.max()>.03*H and info['tail'] is None and not fx.get('notail'):
            p.lab='tail'; info['tail']=l.tolist()
        elif abs(l[0][0])>.12*W and abs(l[-1][0])>abs(l[0][0])*.8 and l[-1][2]<H*.93 and r[-1]>.3*r.max() and len([a for a in info['arms'] if a['s']==np.sign(l[0][0])])<fx.get('arms',1) and l[0][2]>.25*H:
            p.lab='arm%d'%len(info['arms']); info['arms'].append(dict(s=float(np.sign(l[0][0])),pts=l.tolist()))
    # wings: big thin things far out at the sides
    for p in sorted(free(),key=lambda p:-p.vol):
        fs=p.fn.split('/')
        if p.lab or not any(x in fs for x in('fin','leaf','sheet','lath','slab','petal','fan','blade','plate')) : continue
        if abs(p.c[0])>core.e[0]*.42 and p.e[0]>.2*W and p.lo[0]*p.hi[0]>=-.05 and max(p.e)>.3*H and p.c[2]>.3*H and len([w for w in info['wings'] if w['s']==np.sign(p.c[0])])<1:
            s=float(np.sign(p.c[0])); i=int(np.argmin(np.abs(p.v[:,0]))); base=p.v[np.argsort(np.abs(p.v[:,0]))[:max(3,len(p.v)//8)]].mean(0); p.lab='wing%d'%len(info['wings']); info['wings'].append(dict(s=s,root=base.tolist()))
    for k_,v in (fx.get('set') or {}).items():
        for i in v: ps[i].lab=k_
    # everything else goes with what it sits on
    rest=free(); done=[p for p in ps if p.lab]
    seedv={}
    for q in done: seedv[q.lab]=max(seedv.get(q.lab,0),q.vol)
    def ok(p,l):
        if l in('body','head'): return True
        if p.vol>max(1.2*seedv[l],.03*core.vol) or p.vol>.3*core.vol: return False
        if l=='jaw': return p.vol<.6*seedv[l]
        if l.startswith('leg'):
            L=info['legs'][int(l[3:])]; a=np.array([L['hip'],L['knee'],L['ankle'],L['foot']]); d=min(np.linalg.norm(p.c-(a[i]+(a[i+1]-a[i])*t)) for i in range(3) for t in np.linspace(0,1,5)); return p.c[2]<L['hip'][2]+.14*H and d<.17*H+.2*max(p.e)
        return True
    D={p.i:min(((gap(p,q),q.lab) for q in done),key=lambda x:x[0]) for p in rest}
    while D:
        i=min(D,key=lambda j:D[j][0]); g,l=D.pop(i); p=ps[i]; p.lab=l if ok(p,l) else 'body'; l=p.lab
        if l.startswith(('leg','arm')) and p.c[0]*(info['legs'][int(l[3:])]['foot'][0] if l[0]=='l' else info['arms'][int(l[3:])]['s'])<-.02 : p.lab='body'
        if p.e[0]>1.1*W and l!='body' and l!='head' and l!='jaw': p.lab='body'
        for j in D:
            h=gap(ps[j],p)
            if h<D[j][0]: D[j]=(h,p.lab)
    info['labels']=[p.lab for p in ps]
    os.makedirs('/tmp/titan/rig',exist_ok=True); json.dump(info,open(f'/tmp/titan/rig/{name}.json','w'))
    np.savez(f'/tmp/titan/rig/{name}.lab.npz',V=V,own=np.concatenate([np.full(len(p.v),p.i) for p in ps]))
    return info
if __name__=='__main__':
    from multiprocessing import Pool
    N=[os.path.basename(f)[:-4] for f in sorted(glob.glob('/tmp/titan/parts/*.npz'))]
    if len(sys.argv)>1: N=[n for n in N if n[:4] in sys.argv[1:]]
    with Pool(2) as p:
        for i in p.imap(rig,N): print(i['name'],'legs',[l['kind'][0] for l in i['legs']],'arms',len(i['arms']),'wings',len(i['wings']),'tail',i['tail'] is not None,'head',i['head'] is not None,'jaw',i['jaw'] is not None,flush=True)
