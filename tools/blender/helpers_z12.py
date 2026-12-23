"""helpers_z12: graveyard pieces for zone 12 (on top of helpers_z7): torn cloth, wrought iron, dead branches, ghost flames, tombstones, lanterns"""
from helpers_z7 import *
from helpers_z4 import runs
from helpers_z10 import paint, crackline
def flame(k,at,h,r,cols,lean=(0,0),seg=6,wig=.25,**kw):
    """ghost flame painted ring by ring, cols from the root to the tip (light -> dark), about 50 triangles"""
    a=Vector(at); n=len(k.parts); L=Vector((lean[0],lean[1],0)); s=Vector((r*wig*2,0,0)); kw.setdefault('smooth',False)
    k.tube([a,a+Vector((0,0,h*.13))+L*.03-s*.2,a+Vector((0,0,h*.4))+L*.2+s*.55,a+Vector((0,0,h*.7))+L*.5-s*.5,a+Vector((0,0,h))+L+s*.4],[r*.62,r*.95,r*.8,r*.4,.015],cols[0],seg=seg,studs=False,**kw); paint(k,n,cols,seg)
def rag(k,a,b,l,col,m=5,rows=3,out=(0,0,0),jag=.45,th=.13,wave=.18,seed=1,curl=0,**kw):
    """torn cloth hanging from the edge a..b (a path of 2+ points); l = length, out = where the bottom drifts to; ragged lower edge. 100 to 130 triangles"""
    q=random.Random(seed); P=curve([a,b] if not isinstance(a,list) else a,m); o=Vector(out); V=[];F=[]; w=m+1; L=[l*(1-(jag*q.uniform(.6,1.1) if i%2 else jag*q.uniform(0,.3))) for i in range(w)]
    for s in (1,-1):
        for j in range(rows+1):
            v=j/rows
            for i,p in enumerate(P):
                t=(P[min(i+1,m)]-P[max(i-1,0)]); n=Vector((-t.y,t.x,0)); n=n.normalized() if n.length>1e-4 else Vector((0,-1,0))
                V.append(p+Vector((0,0,-L[i]*v))+o*v*v+n*(wave*sin(i*2.1+v*2.5+seed)*(.3+v)+s*th/2*(1-.6*(v==1))))
    c=(rows+1)*w
    for j in range(rows):
        for i in range(m): x=j*w+i; F+=[(x,x+1,x+1+w,x+w),(c+x,c+x+w,c+x+1+w,c+x+1)]
        for x in (j*w,j*w+m): F.append((x,x+w,c+x+w,c+x))
    for i in range(m): F+=[(i,i+1,c+i+1,c+i),(rows*w+i,rows*w+i+1,c+rows*w+i+1,c+rows*w+i)]
    kw.setdefault('studs',False); return k.mesh(V,F,col,smooth=False,**kw)
def spear(k,a,b,r,col,head=.32,seg=4,tip=None,**kw):
    """fence bar with a spear head"""
    a,b=Vector(a),Vector(b); d=b-a; u=d.normalized(); L=d.length; h=min(head*3,L*.5); n=len(k.parts)
    k.tube([a,b-u*h,b-u*h*.96,b-u*h*.62,b],[r,r,r*1.25,r*2.3,.012],col,seg=seg,studs=False,smooth=False,**kw)
    if tip: paint(k,n,[col,col,tip,tip],seg)
def branch(k,a,d,l,r,col,depth=2,seed=1,up=(0,0,.35),spread=50,seg=5,tip=None,keep=.62,**kw):
    """dead branch: crooked, forks, thorny ends. up = pull on every joint"""
    q=random.Random(seed); U=Vector(up)
    def go(a,d,l,r,n):
        ax=d.orthogonal().normalized(); ax=Matrix.Rotation(q.uniform(0,6.28),3,d)@ax
        m=a+d*l*.5+ax*l*.09; d2=(d+U+ax*-.25).normalized(); b=m+d2*l*.55
        k.tube([a,m,b],[r,r*.8,r*keep if n else .015],col if n or not tip else tip,seg=seg if n>=depth-1 else 4,studs=False,smooth=False,**kw)
        if n:
            for s in (1,-1): e=(Matrix.Rotation(rad(s*spread*q.uniform(.55,1.05)),3,ax)@d2).normalized(); go(b-d2*r*.3 if s>0 else m.lerp(b,q.uniform(.4,.95)),e,l*q.uniform(.62,.9),r*keep,n-1)
    go(Vector(a),Vector(d).normalized(),l,r,depth)
def gnarl(k,P,n,col,seg=7,j=.16,seed=1,**kw):
    """knotty limb: limb() with bumps in the radius, flat faces"""
    q=random.Random(seed); p,r=curve(P,n); r=[x*(1+(j if i%2 else -j*.6)*q.uniform(.5,1)) for i,x in enumerate(r)]; kw.setdefault('smooth',False); k.tube(p,r,col,seg=seg,**kw); return p,r
def talons(k,f,dirs,l,r,col,h=.25,drop=None,seg=4,**kw):
    """hooked claws round a foot or hand centre f; dirs = unit vectors on the ground plane"""
    f=Vector(f)
    for d in dirs: d=Vector(d); k.tube([f+d*r*.6,f+d*l*.5+Vector((0,0,h)),f+d*l-Vector((0,0,f.z-.03 if drop is None else drop))],[r,r*.8,.015],col,seg=seg,studs=False,smooth=False,**kw)
def fanout(yaw,angles): return [(sin(rad(yaw+a)),-cos(rad(yaw+a)),0) for a in angles]
def gourd(k,prof,col,dark,lobes=8,d=.13,w=6,sx=1,sy=1,**kw):
    """pumpkin ribs: lathe with narrow dark grooves between fat lobes (4 columns per lobe). prof = [(r,z)] without the poles"""
    A=[]; 
    for i in range(lobes): A+=[(360*i/lobes,1-d),(360*i/lobes+w,1-d*.12),(360*(i+.5)/lobes,1.0),(360*(i+1)/lobes-w,1-d*.12)]
    m=len(A); V=[(r*q*cos(rad(a))*sx,r*q*sin(rad(a))*sy,z) for r,z in prof for a,q in A]; F=[];mi=[]
    for j in range(len(prof)-1):
        for i in range(m): i2=(i+1)%m; F.append((j*m+i,j*m+i2,(j+1)*m+i2,(j+1)*m+i)); mi.append(int(i%4 in(0,3)))
    F+=[tuple(range(m))[::-1],tuple((len(prof)-1)*m+i for i in range(m))]; mi+=[1,1]
    o=k.mesh(V,F,col,**kw); o.data.materials.append(k.mat(dark)); o.data.polygons.foreach_set('material_index',mi)
    if not hasattr(k,'toned'): k.toned=[]; hook(k)
    k.toned.append(o); return o
def geye(k,sf,o,d,pts,glow,ink,s=1,rim=1.32,slit=(.12,-.1,.2,.78),brow=None,col=None,r=.3):
    """pair of slanted eyes on the SIDES of a long head: pts for the right eye (inner corner = -x), laid with patch() along d, so nothing tears on a slope. brow = [(x,y,height)] in the same plane"""
    for q in (1,-1):
        v=Vector((q*d[0],d[1],d[2])); p,n=sf.out(o,v); u=Vector((0,0,1)).cross(n).normalized(); w=n.cross(u); e=[(q*x*s,y*s) for x,y in pts][::q]
        patch(k,sf,o,v,poly(0,0,e,s=rim,sub=2),ink,lift=.1,rings=2); patch(k,sf,o,v,e,glow,lift=.2,bulge=.08); patch(k,sf,o,v,oval(q*slit[0]*s,slit[1]*s,slit[2]*s,slit[3]*s,7),ink,lift=.34)
        if brow: k.tube([p+u*q*x*s+w*y*s+n*h for x,y,h in brow],[r*.4]+[r]*(len(brow)-2)+[r*.35],col,seg=5,studs=False,smooth=False)
