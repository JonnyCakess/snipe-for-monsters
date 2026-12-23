"""helpers_zone: pieces for the ordinary (non-boss) monsters of zones 1..18. Sits on helpers_a (k.cone/eye/glow/cull/done...) and helpers_b (hb.lathe...).
from helpers_zone import *;  k=zsetup('S001_Blobbit');  ... build ...;  zdone(k)
House rules: front = -Y, up = +Z, <= 6000 triangles, studs on big surfaces, never on the face. Notes: research/BLENDER_STYLE.md"""
import math, random, os
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import helpers_a, helpers_b as hb
from helpers_a import setup, T, R
sin,cos,pi,rad=math.sin,math.cos,math.pi,math.radians
BUDGET=6000
def zsetup(name,pitch=.66,tol=.32,**kw): return setup(name,pitch=pitch,tol=tol,**kw)

class Surf:
    """ray access to a group of finished parts. at(x,z): point+normal seen from the front. out(origin,dir): outermost point along a ray from inside"""
    def __init__(s,parts):
        V=[];F=[]
        for o in (parts if isinstance(parts,(list,tuple)) else [parts]):
            n=len(V); V+=[v.co.copy() for v in o.data.vertices]; F+=[[n+i for i in f.vertices] for f in o.data.polygons]
        s.t=BVHTree.FromPolygons(V,F)
    def at(s,x,z,d=(0,1,0)):
        d=Vector(d); l,n,_,_=s.t.ray_cast(Vector((x,0,z))-d*50 if abs(d.y)>.5 else Vector((-50*d.x,x,z)),d)
        if l is None:                                              # off the edge: closest point
            l,n,_,_=s.t.find_nearest(Vector((x,-3,z)))
        return l,(n if n.dot(d)<0 else -n)
    def out(s,o,d):
        d=Vector(d).normalized(); l,n,_,_=s.t.ray_cast(Vector(o)+d*40,-d); return l,(n if n.dot(d)>0 else -n)

def star(o,m=None):
    """centre for a fan of triangles: the middle of the outline, or, if some edge cannot be seen from there (faces would fold inside out), the point that sees all"""
    n=len(o); m=m or (sum(p[0] for p in o)/n,sum(p[1] for p in o)/n); s=1 if sum(o[i-1][0]*o[i][1]-o[i][0]*o[i-1][1] for i in range(n))>0 else -1
    def see(x,z): return min(s*((b[0]-a[0])*(z-a[1])-(b[1]-a[1])*(x-a[0]))/(math.hypot(b[0]-a[0],b[1]-a[1])+1e-9) for a,b in zip(o,o[1:]+o[:1]))
    if see(*m)>0: return m
    X=[p[0] for p in o]; Z=[p[1] for p in o]; q=max(((min(X)+(max(X)-min(X))*i/40,min(Z)+(max(Z)-min(Z))*j/40) for i in range(41) for j in range(41)),key=lambda p:see(*p))
    return q if see(*q)>0 else m
def mouthstrip(k,sf,w,top,bot,col,lift=.05,n=12,rows=3,deep=.14,**kw):
    """decal() for a bent grin between top(t) and bot(t): rows of quads, so nothing folds in the corners"""
    V=[];F=[]; m=n+1; T_=[-1+2*i/n for i in range(m)]
    for h in (lift,-deep):
        for j in range(rows+1):
            for t in T_: z=bot(t)+(max(top(t),bot(t)+.02)-bot(t))*j/rows; l,nr=sf.at(w*t,z); V.append(l+nr*h)
    q=m*(rows+1)
    for j in range(rows):
        for i in range(n): a=j*m+i; F.append((a,a+1,a+m+1,a+m))
    L=list(range(m))+[j*m+n for j in range(1,rows+1)]+[rows*m+i for i in range(n-1,-1,-1)]+[j*m for j in range(rows-1,0,-1)]
    F+=[(b,a,q+a,q+b) for a,b in zip(L,L[1:]+L[:1])]; F.append(tuple(q+a for a in L[::-1])); return k.mesh(V,F,col,studs=False,**kw)
def decal(k,sf,outline,col,lift=.05,bulge=0,rings=2,deep=.14,mirror=False,centre=None):
    """flat shape [(x,z)] draped over the front of a surface: mouths, eyes of ANY shape, spots, cracks. Stack them: lift .05, .09, .13 (never equal, else black patches)"""
    n=len(outline); safe=getattr(k,'safe',0)             # k.safe=1: no folded faces (centre that sees every corner; points that miss the body slide back onto it)
    cx,cz=centre or (star(outline) if safe else (sum(p[0] for p in outline)/n,sum(p[1] for p in outline)/n)); V=[];F=[]
    if safe:
        hits=lambda x,z:sf.t.ray_cast(Vector((x,-50,z)),Vector((0,1,0)))[0] is not None
        def pull(x,z):
            q=1.0
            while q>.1 and not hits(cx+(x-cx)*q,cz+(z-cz)*q): q-=.02
            q-=.02*(q<1); return cx+(x-cx)*q,cz+(z-cz)*q
        outline=[pull(x,z) for x,z in outline]
    def pt(x,z,h): l,nr=sf.at(x,z); return l+nr*h
    V.append(pt(cx,cz,lift+bulge))
    for r in range(1,rings+1):
        q=r/rings
        for x,z in outline: V.append(pt(cx+(x-cx)*q,cz+(z-cz)*q,lift+bulge*(1-q*q)))
    for x,z in outline: V.append(pt(x,z,-deep))
    V.append(pt(cx,cz,-deep)); e=len(V)-1
    for i in range(n):
        j=(i+1)%n; F.append((0,1+i,1+j))
        for r in range(rings): a=1+r*n; F.append((a+i,a+n+i,a+n+j,a+j))
        F.append((1+rings*n+i,e,1+rings*n+j))
    return k.mesh(V,F,col,studs=False,mirror=mirror)
def oval(cx,cz,w,h,n=14,tilt=0,p=1.0):
    t=rad(tilt); o=[]
    for i in range(n):
        a=2*pi*(i+.5)/n; f=lambda c:math.copysign(abs(c)**p,c); x,z=f(cos(a))*w/2,f(sin(a))*h/2
        o.append((cx+x*cos(t)-z*sin(t),cz+x*sin(t)+z*cos(t)))
    return o
def poly(cx,cz,pts,tilt=0,s=1,sub=1):
    """polygon round (cx,cz); sub>1 splits the edges so that it bends with the surface"""
    t=rad(tilt); P=[(cx+s*(x*cos(t)-z*sin(t)),cz+s*(x*sin(t)+z*cos(t))) for x,z in pts]; o=[]
    for (a,b),(c,d) in zip(P,P[1:]+P[:1]): o+=[(a+(c-a)*i/sub,b+(d-b)*i/sub) for i in range(sub)]
    return o
def grin(w,top,bot,n=12):
    """outline between two curves top(t), bot(t), t=-1..1 (x=w*t)"""
    return [(w*(-1+2*i/n),top(-1+2*i/n)) for i in range(n+1)]+[(w*(1-2*i/n),bot(1-2*i/n)) for i in range(1,n)]
def teeth(k,sf,pts,lens,col,down=True,r=.2,out=.12,lean=0,seg=5,base=.1,curl=0,**kw):
    """row of fangs rooted ON a surface at (x,z) points; lens cycles; out = how far the tips stand off; curl>0 bends them"""
    for i,(x,z) in enumerate(pts):
        L=lens[i%len(lens)]; s=-1 if down else 1; p,n=sf.at(x,z); a=p+n*.02-Vector((0,0,s*base)); tip=p+n*out+Vector((lean*x,0,s*L))
        m=(a+tip)/2+n*curl if curl else None
        rr=min(r,L*.42) if L<.5 else r
        k.cone(tuple(a),tuple(tip),rr,col,mid=tuple(m) if m else None,seg=seg,**kw)
def seye(k,sf,x,z,size,glow,ink,mirror=True,sink=.0,yaw=None,**kw):
    """k.eye placed on the surface, turned the way the surface looks"""
    p,n=sf.at(x,z); y=math.degrees(math.atan2(n.x,-n.y)) if yaw is None else yaw
    k.eye(tuple(p-n*sink),size,glow,ink,yaw=y*.8,pit=math.degrees(math.asin(max(-1,min(1,n.z))))*.7,mirror=mirror,**kw)
def wrap(k,sf,origin,dirs,col,r=.14,lift=.2,seg=6,taper=True,**kw):
    """band / stripe / vein laid over a body: one surface point per direction"""
    P=[]
    for d in dirs: l,n=sf.out(origin,d); P.append(l+n*r*lift)
    k.tube(P,[r*.25 if taper and i in(0,len(P)-1) else r for i in range(len(P))],col,seg=seg,studs=False,**kw)
def thorns(k,sf,origin,dirs,l,r,col,seg=5,bend=(0,0,0),sink=.12,**kw):
    """spikes, quills, fur tufts that stand on a surface (l, r: number or list)"""
    for i,d in enumerate(dirs):
        p,n=sf.out(origin,d); L=l[i%len(l)] if isinstance(l,(list,tuple)) else l; q=r[i%len(r)] if isinstance(r,(list,tuple)) else r
        k.cone(tuple(p-n*sink),tuple(p+n*L+Vector(bend)*L),q,col,seg=seg,**kw)
def clawfoot(k,at,size,col,claw,n=3,l=.7,r=.18,yaw=0,lift=.0,mirror=True,studs=True,spread=1.2,e=.6,nu=14,nv=6):
    """paw/foot with n claws towards -Y (turned by yaw degrees)"""
    x,y,z=at; w,d,h=size; k.blob(size,col,e=e,nu=nu,nv=nv,at=at,rot=(0,0,yaw),mirror=mirror,studs=studs); c,s=cos(rad(yaw)),sin(rad(yaw))
    for i in range(n):
        u=(i/(n-1)-.5 if n>1 else 0)*w*.74
        q=lambda a,b,g:(x+a*c-b*s,y+a*s+b*c,z+g)
        k.cone(q(u,-d*.36,h*.02),q(u*spread,-d*.5-l,-h*.5+.02+lift),r,claw,mid=q(u*(1+spread)/2,-d*.5-l*.45,h*.12),seg=5,mirror=mirror)
def leaf(k,pts,w,col,th=.12,nu=2,nv=5,droop=0,side=None,cup=.18,shape=None,studs=True,**kw):
    """pointed leaf / petal / blade along a path of points. side = direction of its width"""
    P=[Vector(p) for p in pts]; side=Vector(side or (1,0,0)).normalized(); shape=shape or (lambda v:sin(pi*min(1,v*.92+.08))**.7)
    def at(v): f=v*(len(P)-1); i=min(int(f),len(P)-2); f-=i; return P[i].lerp(P[i+1],f)
    def fn(u,v):
        d=(at(min(1,v+.05))-at(max(0,v-.05))).normalized(); up=side.cross(d); q=(u-.5)*2
        return at(v)+side*(q*w/2*max(.03,shape(v)))+up*(cup*w*q*q)
    return hb.sheet(k,fn,nu,nv,th,col,studs=studs,smooth=False,**kw)
def tufts(k,pts,out,l,r,cols,seg=5,**kw):
    """ragged fringe (moss, fur, leaves) hanging from points; out = centre it flares away from"""
    for i,p in enumerate(pts):
        p=Vector(p); d=p-Vector(out); d.z=0; d=d.normalized(); L=l[i%len(l)]
        k.cone(tuple(p-d*r*.3),tuple(p+d*r*.7-Vector((0,0,L))),r,cols[i%len(cols)],mid=tuple(p+d*r*.6-Vector((0,0,L*.35))),seg=seg,smooth=False,**kw)
def patch(k,sf,origin,d,outline,col,lift=.05,bulge=0,rings=1,deep=.12,up=(0,0,1),**kw):
    """decal() for ANY direction: flat shape [(x,y)] round (0,0), laid where the ray origin->d leaves the surface (warts on a cap, pits, back spots)"""
    p,nr=sf.out(origin,d); u=Vector(up).cross(nr)
    if u.length<.05: u=Vector((1,0,0))
    u.normalize(); w=nr.cross(u); n=len(outline); V=[];F=[]
    def pt(x,y,h):
        q=p+u*x+w*y; l,m,_,_=sf.t.ray_cast(q+nr*1.5,-nr,4)
        if l is None: l,m,_,_=sf.t.find_nearest(q)
        return l+(m if m.dot(nr)>0 else -m)*h
    cx,cy=star(outline,(0,0)) if getattr(k,'safe',0) else (0,0); V.append(pt(cx,cy,lift+bulge))
    for r in range(1,rings+1): V+=[pt(cx+(x-cx)*r/rings,cy+(y-cy)*r/rings,lift+bulge*(1-(r/rings)**2)) for x,y in outline]
    V+=[pt(x,y,-deep) for x,y in outline]+[pt(cx,cy,-deep)]; e=len(V)-1
    for i in range(n):
        j=(i+1)%n; F.append((0,1+i,1+j)); F.append((1+rings*n+i,e,1+rings*n+j))
        for r in range(rings): a=1+r*n; F.append((a+i,a+n+i,a+n+j,a+j))
    return k.mesh(V,F,col,**{'studs':False,**kw})
def zdone(k,views=((-28,10),(0,5),(148,16)) if not os.environ.get("SIDE") else ((-28,10),(0,5),(90,8),(148,16)),light=.7,spots=None):
    """studs, cull, bake, export, pictures. spots=(colours,share): that share of the studs gets another colour"""
    for o in k.parts:                                              # inside-out parts bake black; no studs on undersides
        import bmesh
        b=bmesh.new(); b.from_mesh(o.data)
        if not o.get('shell') and b.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(b,faces=b.faces); b.to_mesh(o.data)
        b.free()
        if o['studs'] and not len(o['only']): o['only']=['+x','-x','+y','-y','+z']
    k.studs()
    if spots: k.recolor(*spots)
    if os.environ.get('TOP'):
        for o in sorted(k.parts,key=lambda o:-len(o.data.polygons))[:14]: print('TOP',o.data.materials[0]['col'],o.name,len(o.data.polygons))
    k.done(views=views,light=light); n=len(k.obj.data.polygons)
    print('BUDGET',k.name,n,'OK' if n<=BUDGET else '!!! OVER %d'%BUDGET)
