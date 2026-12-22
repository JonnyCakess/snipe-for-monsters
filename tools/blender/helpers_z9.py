"""helpers_z9: deep-sea pieces for zone 9 (on top of helpers_z4 / helpers_z6): light organs, two-coloured pouches, needle teeth, rib hoops"""
from helpers_z4 import *
from helpers_z6 import blade,plate,shards
def lamp(k,p,n,r,col,ink,seg=6,h=.45,mirror=False):
    """light organ: glowing bead in a dark collar, 30 triangles"""
    p=Vector(p); n=Vector(n).normalized(); a=n.orthogonal().normalized(); b=n.cross(a); V=[]; o0=len(k.parts)
    for q,z in ((1.5,-.25),(1.35,.16),(1.0,.2)): V+=[p+(a*cos(2*pi*i/seg)+b*sin(2*pi*i/seg))*r*q+n*r*z for i in range(seg)]
    V.append(p+n*r*(.2+h)); F=[(j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i) for j in range(2) for i in range(seg)]+[(2*seg+i,2*seg+(i+1)%seg,3*seg) for i in range(seg)]+[tuple(range(seg))[::-1]]
    k.mesh(V,F,ink,studs=False,smooth=False,mirror=mirror)
    for o in k.parts[o0:]:
        o.data.materials.append(k.mat(col))
        for f in o.data.polygons: f.material_index=int(len(f.vertices)==3)
def lamps(k,sf,o,dirs,r,col,ink,**kw):
    for i,d in enumerate(dirs): p,n=sf.out(o,d); lamp(k,p,n,r[i%len(r)] if isinstance(r,(list,tuple)) else r,col,ink,**kw)
def bowl(k,fn,n,nv,th,out,inn,**kw):
    """open pouch: fn(a,v) a=0..360 round the rim, v=0 rim .. 1 bottom. Outer and inner skin have their own colour"""
    P=[[Vector(fn(360*i/n,j/nv)) for i in range(n)] for j in range(nv)]; bot=Vector(fn(0,1)); V=[];F=[];mi=[]
    def nor(j,i):
        a=P[j][(i+1)%n]-P[j][i-1]; b=(P[j+1][i] if j<nv-1 else bot)-P[max(j-1,0)][i]; return a.cross(b).normalized()
    s=1 if nor(nv//2,0).dot(P[nv//2][0]-sum(P[nv//2],Vector())/n)>0 else -1
    for q in (1,-1):
        for j in range(nv): V+=[P[j][i]+nor(j,i)*s*q*th/2 for i in range(n)]
        V.append(bot+Vector((0,0,-q*th/2)))
    m=n*nv+1; st=kw.pop('studs',True)
    for q in (0,1):                                                 # two parts, so that studs grow on the outside only
        F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(nv-1) for i in range(n)]+[((nv-1)*n+i,(nv-1)*n+(i+1)%n,n*nv) for i in range(n)]
        F=[tuple(x+q*m for x in f) for f in F]+[(i,(i+1)%n,m+(i+1)%n,m+i) for i in range(n)]*(1-q)
        us=sorted({i for f in F for i in f}); mp={u:i for i,u in enumerate(us)}; k.mesh([V[u] for u in us],[tuple(mp[i] for i in f) for f in F],(out,inn)[q],studs=st and not q,**kw)
        o=k.parts[-1]; f=o.data.polygons[nv//2*n]; c=sum((V[i] for i in range(n)),Vector())/n; c.z=f.center.z
        if ((f.center-c).dot(f.normal)>0)==bool(q): o.data.flip_normals()
        o['shell']=1
    return k.parts[-2]
def needle(k,p,tip,r,col,bow=(0,0,0),seg=4,**kw):
    """long thin curved fang"""
    p,tip=Vector(p),Vector(tip); m=p.lerp(tip,.5)+Vector(bow); k.tube([p,m,tip],[r,r*.72,.015],col,seg=seg,studs=False,**kw)
