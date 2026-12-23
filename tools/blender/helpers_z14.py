"""helpers_z14: blossom, bark, paper and lacquer pieces for zone 14 (on top of helpers_z7 / helpers_z10)"""
from helpers_z7 import *
from helpers_z10 import paint, crackline, lath
BARK,BARK2='#2c2024','#4a363a'
MEAN=[(-1,-.35),(-.1,-.62),(.7,-.3),(1.05,.5),(.2,.42),(-.5,.1)]          # slanted eye for blade(): right side, inner corner low
def petal(k,a,b,w,cols,side=(1,0,0),bow=(0,0,0),th=.1,cup=0,notch=.16,root=.38,wide=.72,split=.3,studs=False,**kw):
    """cherry petal as a blade: notched tip = two points, ridge down the middle, knife edges. cols = colour per row root -> tip (1 to 3). 26 triangles"""
    a,b,o=Vector(a),Vector(b),Vector(bow); d=b-a; L=d.length; e=d/L; u=Vector(side); u=(u-e*u.dot(e)).normalized(); n=u.cross(e); cols=[cols] if isinstance(cols,str) else cols
    P=lambda t:a+d*t+o*4*t*(1-t); V=[]
    for t,q in ((0,root),(wide*.52,.84),(wide,1)): c=P(t); V+=[c-u*w/2*q+n*cup*q*q,c+n*th,c+u*w/2*q+n*cup*q*q,c-n*th]
    N=P(1-notch); V+=[P(1)-u*w*split+n*cup*.4,P(1)+u*w*split+n*cup*.4,N+n*th*.35,N-n*th*.35]
    F=[];mi=[]
    for r in (0,1): F+=[(4*r+i,4*r+(i+1)%4,4*r+4+(i+1)%4,4*r+4+i) for i in range(4)]; mi+=[r]*4
    F+=[(8,9,14,12),(9,10,13,14),(10,11,15,13),(11,8,12,15),(12,14,15),(13,15,14),(3,2,1,0)]; mi+=[2]*6+[0]
    kw.setdefault('smooth',False); i0=len(k.parts); k.mesh(V,F,cols[0],studs=studs,**kw)
    for q in k.parts[i0:]:
        for c in cols[1:]: q.data.materials.append(k.mat(c))
        for f in q.data.polygons: f.material_index=min(mi[f.index],len(cols)-1)
        if studs and len(cols)>1:
            if not hasattr(k,'toned'): k.toned=[]; hook(k)
            k.toned.append(q)
def blossom(k,M,r,cols,heart,n=5,w=.95,lift=.25,**kw):
    """cherry blossom of n blade petals, facing local -y; M places it. 26 triangles a petal + 24"""
    i=len(k.parts)
    for q in range(n): a=rad(90+360*q/n); d=Vector((cos(a),0,sin(a))); petal(k,d*r*.12,d*r+Vector((0,-lift*r,0)),r*w,cols,side=(-sin(a),0,cos(a)),th=r*.07,**kw)
    k.blob((r*.5,r*.4,r*.5),heart,e=1,nu=6,nv=3,at=(0,-r*.08,0),studs=False); k.group(i,M)
def bark(k,P,n,col,seg=7,j=.16,seed=1,**kw):
    """knotty limb: smooth path (radius as 4th number) with bumps, flat faces; returns points, radii"""
    q=random.Random(seed); p,r=curve(P,n); r=[x*(1+(j if i%2 else -j*.6)*q.uniform(.5,1)) for i,x in enumerate(r)]; r[-1]=min(r[-1],P[-1][3]); kw.setdefault('smooth',False); k.tube(p,r,col,seg=seg,**kw); return p,r
def claws(k,c,dirs,l,r,col,h=.3,seg=4,z=None,**kw):
    """hooked claws round a hand or foot: dirs = compass angles (-90 = front)"""
    c=Vector(c)
    for i,a in enumerate(dirs):
        L=l[i%len(l)] if isinstance(l,(list,tuple)) else l; d=Vector((cos(rad(a)),sin(rad(a)),0)); e=c+d*L; e.z=.03 if z is None else c.z+z
        k.tube([c+d*r*.4,c+d*L*.55+Vector((0,0,h)),e],[r,r*.78,.015],col,seg=seg,studs=False,smooth=False,**kw)
def loft(k,S,cols,pick=None,cap=True,**kw):
    """folded paper: sections S=[(y,[(x,z),...])] listed for the right half from top to bottom, mirrored; every quad creased into 2 triangles. pick(r,i,side)->colour index"""
    V=[];F=[];mi=[]; m=len(S[0][1]); R_=[]
    for y,p in S: R_=[(x,y,z) for x,z in p]+[(-x,y,z) for x,z in p[::-1]]; V+=R_
    n=2*m
    for r in range(len(S)-1):
        for i in range(n):
            a,b,c,d=r*n+i,r*n+(i+1)%n,(r+1)*n+(i+1)%n,(r+1)*n+i; j=min(i,n-2-i) if i<n-1 else m; right=i<m; t=((a,b,c),(a,c,d)) if (r+j)%2==(0 if right else 1) else ((a,b,d),(b,c,d))
            for q,f in enumerate(t): F.append(f); mi.append(pick(r,j,q) if pick else 0)
    if cap: F+=[tuple(range(n)),tuple((len(S)-1)*n+i for i in range(n))]; mi+=[0,0]
    from helpers_b import _clean
    kw.setdefault('smooth',False); o=k.mesh(V,F,cols[0],**kw)
    for c in cols[1:]: o.data.materials.append(k.mat(c))
    o.data.polygons.foreach_set('material_index',mi)
    if len(cols)>1:
        if not hasattr(k,'toned'): k.toned=[]; hook(k)
        k.toned.append(o)
    return o
def arcs(c,r0,r1,a0,a1,c2=None,n=10,jag=0):
    """crescent outline: outer arc round c, inner arc round c2; points where they are asked to end"""
    c2=c2 or c; o=[]
    for i in range(n+1): a=rad(a0+(a1-a0)*i/n); q=r0*(1-(jag if i%2 and 0<i<n else 0)); o.append((c[0]+q*cos(a),c[1]+q*sin(a)))
    for i in range(1,n): a=rad(a1+(a0-a1)*i/n); o.append((c2[0]+r1*cos(a),c2[1]+r1*sin(a)))
    return o
def handstuds(k,o,r=.26,h=.16,test=None,seg=6,most=99,mn=.9):
    """studs set by hand on the facet centres of a finished part (grid finds none on faceted curves); test(centre,normal) chooses; 22 triangles each"""
    n=0
    for f in list(o.data.polygons):
        if len(f.vertices)!=4 or n>=most: continue
        c,m=f.center.copy(),f.normal.copy(); v=[o.data.vertices[i].co for i in f.vertices]
        if min((v[i]-v[i-1]).length for i in range(4))<mn or (test and not test(c,m)): continue
        k.tube([c-m*.08,c+m*h],[r,r],o.data.materials[f.material_index]['col'],seg=seg,studs=False); n+=1; k.nstud+=1
    return n
def moon(c,r,w,a0,a1,sx=1,n=12,jag=0,flip=1,p=.75):
    """crescent outline whose two ends run out to points: outer arc round c, width w in the middle"""
    A=[a0+(a1-a0)*i/n for i in range(n+1)]; P=lambda a,q:(flip*(c[0]+sx*q*cos(rad(a))),c[1]+q*sin(rad(a)))
    o=[P(a,r*(1-(jag if i%2 and 0<i<n else 0))) for i,a in enumerate(A)]+[P(A[i],r-w*sin(pi*i/n)**p) for i in range(n-1,0,-1)]
    return o if flip>0 else o[::-1]
