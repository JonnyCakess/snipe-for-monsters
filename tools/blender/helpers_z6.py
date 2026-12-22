"""helpers_z6: bone, sandstone and obsidian pieces for the desert zone 6 (on top of helpers_zone / helpers_z3)"""
from helpers_z3 import *
def pit(a,e): return (cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e)))      # direction: a = compass angle (-90 = front), e = up
def blade(k,sf,x,z,pts,glow,ink,s=1,tilt=0,rim=1.35,slit=(.13,.5),sx=0,mirror=True,lift=.06,bulge=.08,sub=2):
    """eye of any shape draped on a round front: socket, iris, slit. pts run round (0,0)"""
    decal(k,sf,poly(x,z,pts,tilt,s*rim,sub),ink,lift=lift,mirror=mirror); decal(k,sf,poly(x,z,pts,tilt,s,sub),glow,lift=lift+.08,bulge=bulge,mirror=mirror)
    if slit: decal(k,sf,oval(x+sx,z,slit[0],slit[1],7,tilt=tilt*.4),ink,lift=lift+.13+bulge,mirror=mirror)
def plate(k,sf,o,d,w,l,col,th=.2,raise_=.45,down=(0,.35,-1),sink=.1,**kw):
    """pointed armour scale: root on the surface, tip runs towards `down` and stands off by raise_ (pangolin back)"""
    p,n=sf.out(o,d); t=Vector(down); t=(t-n*t.dot(n)).normalized(); u=n.cross(t).normalized(); q=lambda a,b,h:p+u*a*w/2+t*b*l+n*h
    top=[q(-.55,-.3,.02),q(.55,-.3,.02),q(1,.3,.1+raise_*.45),q(0,1,raise_),q(-1,.3,.1+raise_*.45)]; ridge=q(0,.25,th+raise_*.6)
    V=top+[ridge]+[v-n*(th+sink) for v in top]; F=[(i,(i+1)%5,5) for i in range(5)]+[(i,i+6,(i+1)%5+6,(i+1)%5) for i in range(5)]+[(10,9,8,7,6)]
    kw.setdefault('studs',False); return k.mesh(V,F,col,smooth=False,**kw)
def shards(k,sf,o,L,col,seg=4,back=(0,.5,.2),sink=.25):
    """obsidian spines: L = [(direction, length, radius)]"""
    for d,l,r in L: p,n=sf.out(o,d); k.crystal(p-n*sink,p+n*l+Vector(back)*l,r,col,seg=seg,neck=.42,flare=1.15)
