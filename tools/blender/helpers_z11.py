"""helpers_z11: toy and fairground parts for zone 11 (on top of helpers_z7): coil springs, gears, wind-up keys, ball joints, stitches, pins, popcorn, bells, tin teeth"""
from helpers_z7 import *
from helpers_z8 import bands, sharkteeth
from helpers_z9 import lamp, needle
def orient(d,up=(0,0,1)):
    """matrix that turns local +z towards d (local x stays level)"""
    z=Vector(d).normalized(); x=Vector(up).cross(z)
    if x.length<.05: x=Vector((1,0,0))
    x.normalize(); y=z.cross(x); return Matrix((x,y,z)).transposed().to_4x4()
def spring(k,path,R_,turns,r,col,per=9,seg=4,phase=0,ends=True,**kw):
    """coil spring round a path (list of control points)"""
    P=twist(curve(path,int(per*turns)),R_,turns,phase); k.tube(P,[r]*len(P),col,seg=seg,studs=False,smooth=False,**kw); return P
def gear(k,r,n,th,col,M,tooth=.34,hub=None,sharp=.35,skew=0,**kw):
    """cog wheel, axis = local y, pointed teeth; M places it"""
    i=len(k.parts); O=[]
    for j in range(n):
        a=360*j/n; w=360/n
        for da,q in ((-.5,r-tooth),(-.24,r-tooth),(-.24*sharp+skew,r),(.24*sharp+skew,r),(.24,r-tooth)): O.append((q*sin(rad(a+da*w)),q*cos(rad(a+da*w))))
    k.slab(O,th,col,bevel=0,studs=False,**kw)
    if hub: k.blob((r*.7,th*1.5,r*.7),hub,e=1,nu=8,nv=4,studs=False)
    k.group(i,M)
def key(k,a,d,l,r,col,dark,w=.3,up=(0,0,1),s=1.3):
    """wind-up key: shaft from a along d, bow of two rings"""
    a=Vector(a); d=Vector(d).normalized(); i=len(k.parts)
    k.tube([(0,0,-.4),(0,0,l)],[r,r],dark,seg=8,studs=False); k.tube([(0,0,l*.28),(0,0,l*.5)],[r*1.6,r*1.6],col,seg=8,studs=False)
    for q in (1,-1): k.tube([(q*(s*.95+s*cos(rad(t))),0,l+s*.35+s*.92*sin(rad(t))) for t in range(0,361,30)],[w]*13,col,seg=6,studs=False,smooth=False)
    k.blob((s*.95,w*2.6,s*1.7),col,e=.6,nu=8,nv=5,at=(0,0,l+s*.3),studs=False); k.group(i,Matrix.Translation(a)@orient(d,up))
def jointed(k,P,R_,col,ball,seg=8,br=1.12,studs=False,taper=.8,nu=8,nv=5,**kw):
    """doll limb: straight bones between ball joints"""
    P=[Vector(p) for p in P]
    for i,(a,b) in enumerate(zip(P,P[1:])):
        d=(b-a).normalized(); k.tube([a+d*R_[i]*.6,a+(b-a)*.35,b-d*R_[i+1]*.6],[R_[i]*taper,(R_[i]+R_[i+1])/2,R_[i+1]*taper],col,seg=seg,studs=studs,**kw)
    for p,r in zip(P,R_): k.blob((2*r*br,)*3,ball,e=1,nu=nu,nv=nv,at=p,studs=False,**kw)
def stitch(k,sf,pts,col,w=.35,r=.07,n=8,lift=.09,cross=True,seg=4,lean=.35,**kw):
    """thread stitches across a line of (x,z) points on the front of a surface"""
    P=curve([(x,0,z) for x,z in pts],n)
    for i,p in enumerate(P):
        t=(P[min(i+1,n)]-P[max(i-1,0)]).normalized(); u=Vector((-t.z,0,t.x)); L=[]
        for q in ((1,-1) if cross else ((1,) if i%2 else (-1,))):
            e=[]
            for s in (-1,0,1): h=p+u*w*s+t*w*lean*s*q; l,m=sf.at(h.x,h.z); e.append(l+m*(lift if s==0 else lift*.35))
            k.tube(e,[r*.7,r,r*.7],col,seg=seg,studs=False,smooth=False,**kw)
def pin(k,a,b,r,head,steel='#c9d3de',hr=.34,seg=4,**kw):
    """dressmaker's pin from its head a to its point b"""
    a,b=Vector(a),Vector(b); k.tube([a,a.lerp(b,.7),b],[r,r*.85,.012],steel,seg=seg,studs=False,**kw); k.blob((2*hr,)*3,head,e=1,nu=7,nv=3,at=a,studs=False,**kw)
def corn(k,at,r,cols,seed=1,hull='#e59a2b',n=3,nu=7,nv=4):
    """one popped kernel: lobes round a brown hull"""
    q=random.Random(seed); at=Vector(at); a0=q.uniform(0,360)
    for i in range(n):
        a=rad(a0+360*i/n); d=Vector((cos(a),sin(a)*.8,q.uniform(-.2,.7)))*r*.55; s=r*q.uniform(1.0,1.35); k.blob((s,s,s*.9),cols[i%len(cols)],e=.95,nu=nu,nv=nv,at=at+d,rot=(q.uniform(-30,30),q.uniform(-30,30),0),studs=False)
    if hull: k.blob((r*.5,r*.5,r*.4),hull,e=1,nu=5,nv=3,at=at+Vector((0,-r*.45,r*.2)),studs=False)
def line(k,sf,pts,col,r=.05,lift=.3,seg=4,**kw):
    """crack / seam on the front of a surface, pts (x,z)"""
    P=[]
    for x,z in pts: l,n=sf.at(x,z); P.append(l+n*lift*r)
    k.tube(P,[r*.3]+[r]*(len(P)-2)+[r*.3],col,seg=seg,studs=False,smooth=False,**kw)
def drawn(k,sf,o,dirs,col,r=.05,lift=.3,seg=4,**kw):
    """crack in any direction: one surface point per direction"""
    P=[]
    for d in dirs: l,n=sf.out(o,d); P.append(l+n*lift*r)
    k.tube(P,[r*.3]+[r]*(len(P)-2)+[r*.3],col,seg=seg,studs=False,smooth=False,**kw)
def chips(k,sf,o,L,col,seed=5,lift=.045,**kw):
    """flakes of paint gone: L = [(direction, size)]"""
    q=random.Random(seed)
    for d,s in L: n=q.choice((5,6,7)); patch(k,sf,o,d,[(s*q.uniform(.45,1)*cos(2*pi*i/n),s*q.uniform(.45,1)*sin(2*pi*i/n)) for i in range(n)],col,lift=lift,**kw)
