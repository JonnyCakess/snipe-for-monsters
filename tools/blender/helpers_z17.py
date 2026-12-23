"""helpers_z17: ruin pieces for zone 17 (on top of helpers_z16 / z7 / z10 / z13): chipped stone blocks, invented glyph inlays, arch stones, hooked rakes, book pages"""
from helpers_z16 import *
from helpers_z15 import cable, shard
import bmesh
# invented marks only (hooks, cups, brackets and ticks): no real alphabet, no religious sign
GLYPH=[
 [[(-.42,.6),(-.42,-.6),(.35,-.6)],[(-.08,.5),(.42,.5),(.42,-.12),(.0,-.12)]],
 [[(-.45,.62),(0,.18),(.45,.62)],[(0,.18),(0,-.18)],[(-.42,-.15),(-.42,-.6),(.42,-.6),(.42,-.15)]],
 [[(.32,.6),(-.22,.6),(-.5,.0),(-.22,-.6),(.32,-.6)],[(.02,.26),(.45,-.24)]],
 [[(-.42,-.6),(-.42,.2),(.05,.62),(.42,.2),(.02,-.12)],[(.05,-.6),(.45,-.32)]],
 [[(-.4,.6),(.4,.6),(.4,.15)],[(-.4,.2),(-.4,-.2),(.12,-.2),(.12,.18)],[(-.12,-.62),(.42,-.62)]],
 [[(-.35,.6),(-.35,-.1),(0,-.6),(.35,-.1),(.35,.6)],[(0,.5),(0,.02)]]]
def rune(k,sf,o,d,i,s,col,r=.075,lift=.35,sub=1,up=(0,0,1),turn=0,seg=3,**kw):
    """glyph i (size s) inlaid where the ray origin->d leaves the surface; triangular ridges, 6 triangles per stroke piece"""
    p,nr=sf.out(o,d); u=Vector(up).cross(nr)
    if u.length<.05: u=Vector((1,0,0))
    u.normalize(); w=nr.cross(u); c_,s_=cos(rad(turn)),sin(rad(turn))
    for L in GLYPH[i%len(GLYPH)]:
        P=[]
        L=[((a+(c-a)*j/sub),(b+(e-b)*j/sub)) for (a,b),(c,e) in zip(L,L[1:]) for j in range(sub)]+[L[-1]]
        for a,b in L:
            q=p+(u*(a*c_-b*s_)+w*(a*s_+b*c_))*s; l,m,_,_=sf.t.ray_cast(q+nr*1.2,-nr,3)
            if l is None: l=q
            P.append(l+nr*r*lift)
        k.tube(P,[r]*len(P),col,seg=seg,studs=False,smooth=False,**kw)
def stone(k,size,col,at=(0,0,0),rot=(0,0,0),taper=(1,1),cuts=2,seed=1,j=.035,cut=.2,M=None,shear=(0,0),**kw):
    """weathered block: box with a taper, crooked corners and a few corners knocked off; 12 to 30 triangles, flat faces take studs"""
    q=random.Random(seed); b=bmesh.new(); bmesh.ops.create_cube(b,size=1); X,Y,Z=size
    for v in b.verts:
        t=v.co.z+.5; w=1+(taper[0]-1)*t; h=1+(taper[1]-1)*t; m=min(size)
        v.co=Vector((v.co.x*X*w+shear[0]*t+q.uniform(-j,j)*m,v.co.y*Y*h+shear[1]*t+q.uniform(-j,j)*m,v.co.z*Z+q.uniform(-j,j)*m*.6))
    C=[v.co.copy() for v in b.verts]; q.shuffle(C); mid=sum(C,Vector())/8
    for c in C[:cuts]:
        n=Vector((math.copysign(q.uniform(.5,1),c.x-mid.x),math.copysign(q.uniform(.5,1),c.y-mid.y),math.copysign(q.uniform(.5,1),c.z-mid.z))).normalized()
        bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=c-n*min(size)*cut*q.uniform(.7,1.4),plane_no=n,clear_outer=True)
        bmesh.ops.holes_fill(b,edges=[e for e in b.edges if e.is_boundary],sides=0)
    b.verts.index_update(); V=[v.co.copy() for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free()
    n=len(k.parts); kw.setdefault('smooth',False); o=k.mesh(V,F,col,at=at,rot=rot,**kw)
    if M: k.group(n,M)
    return o
def arch(k,c,r0,r1,a0,a1,th,col,n=2,bevel=.1,rot=None,**kw):
    """arch stone: ring piece in the xz plane between two angles, thickness th along y"""
    A=[rad(a0+(a1-a0)*i/n) for i in range(n+1)]; O=[(r1*cos(a),r1*sin(a)) for a in A]+[(r0*cos(a),r0*sin(a)) for a in A[::-1]]
    return k.slab(O[::-1],th,col,bevel=bevel,at=c,**kw)
def lit(k,sf,x,z,pts,glow,ink,s=1,rim=1.32,flip=1,slit=(.1,-.05,.16,.62),lift=.06,sub=2,bulge=.06,tilt=0):
    """one slanted eye (right side for flip=1) draped on a front: socket, iris, slit"""
    e=[(flip*a,b) for a,b in pts][::flip]
    decal(k,sf,poly(flip*x,z,e,flip*tilt,s*rim,sub),ink,lift=lift); decal(k,sf,poly(flip*x,z,e,flip*tilt,s,sub),glow,lift=lift+.09,bulge=bulge)
    decal(k,sf,oval(flip*(x+slit[0]*s),z+slit[1]*s,slit[2]*s,slit[3]*s,7,tilt=-flip*8),ink,lift=lift+.17+bulge)
def hook3(k,a,b,bow,r,col,n=4,seg=5,cols=None,tip=.015,**kw):
    """curved claw / tusk / hook from a to b, belly pushed out by bow"""
    a,b,o=Vector(a),Vector(b),Vector(bow); i=len(k.parts); P=[a+(b-a)*t+o*4*t*(1-t) for t in [j/n for j in range(n+1)]]
    k.tube(P,[max(tip,r*(1-(j/n)**1.6)) for j in range(n+1)],col,seg=seg,studs=False,smooth=False,**kw)
    if cols: paint(k,i,cols,seg)
def page(k,a,b,w,col,side=(1,0,0),curl=.4,jag=.3,th=.07,seed=1,n=3,tip=None,**kw):
    """torn sheet of parchment from the edge a to b, curling; last strip may have its own colour. 8 triangles a step"""
    q=random.Random(seed); a,b=Vector(a),Vector(b); d=b-a; S=Vector(side).normalized(); m=d.normalized().cross(S).normalized(); V=[];F=[]
    for i in range(n+1):
        t=i/n; c=a+d*t+m*curl*(t*t-t*.3)*d.length*.5; h=w/2*(1+.25*t); e=q.uniform(-jag,jag)*w if i==n else 0
        dn=d.normalized(); V+=[c+S*h+dn*e,c+m*th,c-S*h*(1-.35*(i==n))-dn*e*1.4,c-m*th]
        if i: F+=[(4*i-4+j,4*i-4+(j+1)%4,4*i+(j+1)%4,4*i+j) for j in range(4)]
    F+=[(3,2,1,0),(4*n,4*n+1,4*n+2,4*n+3)]; i0=len(k.parts); k.mesh(V,F,col,studs=False,smooth=False,**kw)
    if tip: paint(k,i0,[col]*(n-1)+[tip],4)
def chain(k,P,n,r,col,w=.09,seg=4,ring=6,**kw):
    """n links along a path, every other one turned by 90 degrees (48 triangles a link)"""
    c=curve(P,n); 
    for i in range(n):
        a,b=c[i],c[i+1]; d=(b-a); L=d.length*.66; d.normalize(); u=d.cross(Vector((0,0,1)) if abs(d.z)<.9 else Vector((1,0,0))).normalized(); v=d.cross(u); s=u if i%2 else v; m=(a+b)/2
        k.tube([m+d*L*cos(rad(t))+s*r*sin(rad(t)) for t in range(0,361,360//ring)],[w]*(ring+1),col,seg=seg,studs=False,smooth=False,**kw)
def lens(k,at,size,glow,ink,yaw=0,pit=0,tilt=0,rim=1.3,slit=.16,nu=12,core=None):
    """low-poly k.eye: domes instead of closed balls, about 115 triangles an eye (k.eye takes 340 to 400)"""
    w,h=size; d=min(w,h); i=len(k.parts); p=.93
    def dome(a,b,y,t,c,n):
        f=lambda q:math.copysign(abs(q)**p,q); V=[]
        for r,z in ((1,.0),(1,-t*.35),(.72,-t*.8)): V+=[(a/2*r*f(cos(2*pi*(j+.5)/n)),y+z,b/2*r*f(sin(2*pi*(j+.5)/n))) for j in range(n)]
        V.append((0,y-t,0)); F=[tuple(range(n))]+[(q*n+j,q*n+(j+1)%n,q*n+n+(j+1)%n,q*n+n+j) for q in (0,1) for j in range(n)]+[(2*n+j,2*n+(j+1)%n,3*n) for j in range(n)]
        k.mesh(V,F,c,studs=False)
    dome(w*rim,h*rim*1.12,d*.1,d*.3,ink,nu); dome(w,h,-d*.06,d*.26,glow,nu)
    if core: dome(w*.42,h*.74,-d*.24,d*.14,core,8)
    dome(w*slit,h*.8,-d*(.24 if not core else .33),d*.12,ink,6)
    k.group(i,T(*at,rx=-pit,ry=tilt,rz=yaw))
