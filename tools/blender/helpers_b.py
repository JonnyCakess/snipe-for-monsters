"""helpers_b: extra shapes for the hero monsters (on top of legokit.Kit)."""
import math, os, legokit, bmesh
from legokit import Kit
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
R=os.path.abspath(__file__).rsplit('/tools/',1)[0]
rad,sin,cos,pi=math.radians,math.sin,math.cos,math.pi
def pol(r,deg,z=0,y0=0,x0=0): a=rad(deg); return (x0+r*cos(a),y0+r*sin(a),z)
def _clean(V,F,d=1e-4):
    b=bmesh.new(); vs=[b.verts.new(v) for v in V]
    for f in F:
        try: b.faces.new([vs[i] for i in f])
        except ValueError: pass
    bmesh.ops.remove_doubles(b,verts=b.verts,dist=d); bmesh.ops.dissolve_degenerate(b,edges=b.edges,dist=d)
    b.verts.index_update(); V=[v.co.copy() for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free(); return V,F
def cone(k,a,b,r,col,mid=None,seg=6,tip=.015,**kw):
    pts=[a]+([mid] if mid else [])+[b]; ra=[r]+([r*.62] if mid else [])+[tip]
    kw.setdefault('studs',False); return k.tube(pts,ra,col,seg=seg,**kw)
# revolve a profile [(r,z)]. loop=False: open profile, end caps. a0/a1: a wedge (profile must then be a loop). mod(angle_deg,i)->radius factor
def lathe(k,prof,col,seg=20,a0=None,a1=None,loop=False,sx=1,sy=1,mod=None,**kw):
    V=[];F=[];n=len(prof); full=a0 is None
    m=seg if full else seg+1; A=[(360*i/seg if full else a0+(a1-a0)*i/seg) for i in range(m)]
    for a in A:
        for i,(r,z) in enumerate(prof):
            q=r*(mod(a,i) if mod else 1); V.append((q*cos(rad(a))*sx,q*sin(rad(a))*sy,z))
    for j in range(seg):
        j2=(j+1)%m
        for i in range(n if loop else n-1): i2=(i+1)%n; F.append((j*n+i,j2*n+i,j2*n+i2,j*n+i2))
    if full and not loop:
        F.append(tuple(j*n for j in range(m))); F.append(tuple(j*n+n-1 for j in range(m)))
    if not full: F.append(tuple(range(n))); F.append(tuple(seg*n+i for i in range(n)))
    V,F=_clean(V,F); return k.mesh(V,F,col,**kw)
# thick curved plate from fn(u,v)->point, u,v in 0..1
def sheet(k,fn,nu,nv,th,col,edge=.5,**kw):
    P=[[Vector(fn(i/nu,j/nv)) for i in range(nu+1)] for j in range(nv+1)]; V=[];F=[]; w=nu+1
    N=[[None]*w for _ in P]
    for j in range(nv+1):
        for i in range(w):
            a=P[j][min(i+1,nu)]-P[j][max(i-1,0)]; b=P[min(j+1,nv)][i]-P[max(j-1,0)][i]; c=a.cross(b)
            if c.length<1e-6: c=N[j-1][i] if j else Vector((0,-1,0))
            N[j][i]=c.normalized()
    for s in (1,-1):
        for j in range(nv+1):
            for i in range(w): V.append(P[j][i]+N[j][i]*th/2*s*(edge if (i in(0,nu) or j in(0,nv)) else 1))
    o=(nv+1)*w
    for j in range(nv):
        for i in range(nu):
            q=(j*w+i,j*w+i+1,(j+1)*w+i+1,(j+1)*w+i); F.append(q); F.append(tuple(o+x for x in q[::-1]))
    B=[i for i in range(w)]+[j*w+nu for j in range(1,nv+1)]+[nv*w+i for i in range(nu-1,-1,-1)]+[j*w for j in range(nv-1,0,-1)]
    for i in range(len(B)): a,b=B[i],B[(i+1)%len(B)]; F.append((a,b,o+b,o+a))
    kw.setdefault('smooth',True); V,F=_clean(V,F); return k.mesh(V,F,col,**kw)
def tree(k):
    V=[];T=[]
    for o in k.parts:
        n=len(V); V+=[v.co.copy() for v in o.data.vertices]; T+=[[n+i for i in f.vertices] for f in o.data.polygons]
    return BVHTree.FromPolygons(V,T)
AX={'-y':((0,1,0),lambda a,b:(a,-50,b)),'+y':((0,-1,0),lambda a,b:(a,50,b)),'-x':((1,0,0),lambda a,b:(-50,a,b)),'+x':((-1,0,0),lambda a,b:(50,a,b)),'+z':((0,0,-1),lambda a,b:(a,b,50))}
def hit(t,side,a,b):
    d,o=AX[side]; l,n,_,_=t.ray_cast(Vector(o(a,b)),Vector(d)); return l,n
# glowing lines laid ON the surface seen from one side. pts are (x,z) for -y/+y, (y,z) for -x/+x
def glow(k,lines,col,r=.08,side='-y',step=.4,seg=5,ends=.4,lift=.35,t=None,maxjump=.6):
    t=t or tree(k)
    for L in lines:
        Q=[]
        for (a,b),(c,d) in zip(L,L[1:]):
            n=max(1,round(math.hypot(c-a,d-b)/step)); Q+=[(a+(c-a)*i/n,b+(d-b)*i/n) for i in range(n)]
        Q.append(L[-1]); run=[]; runs=[]
        for a,b in Q:
            l,n=hit(t,side,a,b)
            if l is None: 
                runs.append(run); run=[]; continue
            p=l+n*r*lift
            if run and (p-run[-1]).length>maxjump+step: runs.append(run); run=[]
            run.append(p)
        runs.append(run)
        for q in runs:
            if len(q)>1: k.tube(q,[r*ends]+[r]*(len(q)-2)+[r*ends],col,seg=seg,studs=False)
def star(n,r1,r2,rot=90): return [((r1 if i%2==0 else r2)*cos(rad(rot+180*i/n)),(r1 if i%2==0 else r2)*sin(rad(rot+180*i/n))) for i in range(2*n)]
def done(k,views=((-28,8),(0,4),(148,12)),light=.7,flat=.74):
    for o in k.parts:                                    # inside-out parts bake black: turn them round
        b=bmesh.new(); b.from_mesh(o.data)
        if b.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(b,faces=b.faces); b.to_mesh(o.data)
        b.free()
    for o in k.parts:                                    # no studs on undersides: nobody sees them
        if o['studs'] and not len(o['only']): o['only']=['+x','-x','+y','-y','+z']
    k.studs(flat)
    if os.environ.get('TOP'):
        from collections import Counter
        c=Counter()
        for q in k.parts: c[q.data.materials[0]['col']+' '+q.name.split('.')[0]+f" {len(q.data.vertices)}v"]+=sum(len(f.vertices)-2 for f in q.data.polygons)
        for a,b in c.most_common(16): print('MODEL top',a,b)
    o=k.finish(R+'/models/monsters',light=light)
    fast=legokit.FAST; legokit.FAST=False
    k.shots(f'{R}/research/renders/blender/{k.name}.png',views=views,res=440 if fast else 480,samples=8 if fast else 24); legokit.FAST=fast
    if len(o.data.polygons)>9000: print('MODEL !!! OVER 9000')
# bend everything made so far (parts[since:]) with fn(Vector)->Vector; call before studs
def warp(k,fn,since=0):
    for o in k.parts[since:]:
        for v in o.data.vertices: v.co=fn(v.co.copy())
        o.data.update()
# lumpy faceted boulder (box-like, flat faces so studs sit well)
def rock(k,size,col,at,rot=(0,0,0),e=.42,seed=1,j=.07,nu=12,nv=6,**kw):
    import random; q=random.Random(seed); n=len(k.parts); kw.setdefault('smooth',False)
    k.blob(size,col,e=e,nu=nu,nv=nv,at=(0,0,0),**{**kw,'mirror':False})
    o=k.parts[n]
    for v in o.data.vertices: v.co=Vector([c*(1+q.uniform(-j,j)) for c in v.co])
    from mathutils import Matrix,Euler
    o.data.transform(Matrix.Translation(at)@Euler([rad(a) for a in rot]).to_matrix().to_4x4())
    if kw.get('mirror'):
        me=o.data; V=[(-v.co.x,v.co.y,v.co.z) for v in me.vertices]; F=[tuple(f.vertices) for f in me.polygons]
        k.mesh(V,F,col,**{a:b for a,b in kw.items() if a!='mirror'})
