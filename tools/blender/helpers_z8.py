"""helpers_z8: reef pieces for zone 8 (on top of helpers_zone / helpers_z3): razor coral, barnacles, foam, webbed fins, shark teeth, bands round a limb"""
from helpers_z6 import *
from helpers_z4 import fan, runs, string, puddle
def coral(k,at,d,l,r,col,tip,depth=2,seed=1,split=2,spread=38,seg=5,flat=None,**kw):
    """razor coral: forked branches with pale sharp tips. flat = normal of the plane the fan lies in (sea-fan / antler), None = bush"""
    rnd=random.Random(seed)
    def go(a,d,l,r,n):
        b=a+d*l
        if n==0:
            m=a+d*l*.45; k.tube([a,m],[r,r*.8],col,seg=seg,studs=False,smooth=False,**kw); k.tube([m-d*.03,b],[r*.84,.015],tip,seg=seg,studs=False,smooth=False,**kw); return
        k.tube([a,b],[r,r*.76],col,seg=seg,studs=False,smooth=False,**kw)
        for i in range(split):
            w=(i/(split-1)-.5)*2 if split>1 else 0; ax=Vector(flat).normalized() if flat else Matrix.Rotation(rnd.uniform(0,2*pi),3,d)@d.orthogonal().normalized()
            q=(Matrix.Rotation(rad(w*spread*rnd.uniform(.75,1.2)),3,ax)@d).normalized(); go(b-d*r*.3,q,l*rnd.uniform(.68,.92),r*.72,n-1)
    go(Vector(at),Vector(d).normalized(),l,r,depth)
def barnacle(k,sf,o,L,col,ink,seg=6,**kw):
    """barnacles on a surface: L = [(direction, radius, height)]; little volcanoes with a dark hole"""
    for d,r,h in L:
        p,n=sf.out(o,d); q=n.to_track_quat('Z','Y').to_matrix().to_4x4(); i=len(k.parts)
        hb.lathe(k,[(r,-.12),(r*.58,h),(r*.36,h)],col,seg=seg,studs=False,smooth=False,mod=lambda a,j:1+(.12 if int(a/60)%2 else -.05)*(j<1),**kw); k.tube([(0,0,h-.1),(0,0,h+.03)],[r*.44,r*.38],ink,seg=seg,studs=False)
        k.group(i,Matrix.Translation(p)@q)
def sharkteeth(k,rows,col,th=.13,**kw):
    """flat triangular teeth: rows = [(root point, tip point, half width, outward normal)]"""
    for a,b,w,n in rows:
        a,b,n=Vector(a),Vector(b),Vector(n).normalized(); u=(b-a).cross(n).normalized()*w; m=a.lerp(b,.4); h=n*th
        k.mesh([a-u,a+u,b,a.lerp(b,.3)+h,a.lerp(b,.3)-h],[(0,2,3),(2,1,3),(1,0,3),(2,0,4),(1,2,4),(0,1,4)],col,studs=False,smooth=False,**kw)
def bands(k,p,r,idx,col,w=.28,lift=.09,seg=10,**kw):
    """rings round a tube: p,r from curve(); idx = sample numbers (may be fractions)"""
    n=len(p)-1
    for i in idx:
        j=min(int(i),n-1); f=i-j; c=p[j].lerp(p[j+1],f); t=(p[j+1]-p[j]).normalized(); q=r[j]+(r[j+1]-r[j])*f
        k.tube([c-t*w,c,c+t*w],[q+lift*.2,q+lift*1.8,q+lift*.2],col,seg=seg,studs=False,smooth=False,**kw)
def foam(k,L,col,nu=8,nv=5,**kw):
    for x,y,z,r in L: k.blob((2*r,2*r,2*r),col,e=1,nu=nu,nv=nv,at=(x,y,z),studs=False,**kw)
