"""helpers_z3: curves for the jelly / vine monsters of zone 3 (on top of helpers_zone)"""
from helpers_zone import *
def curve(P,n):
    """smooth path (Catmull-Rom) through points, n+1 samples; points may carry a radius as 4th number -> (points, radii)"""
    P=[Vector(p) if len(p)<4 else p for p in P]; m=len(P[0]); P=[list(p) for p in P]; P=[[2*a-b for a,b in zip(P[0],P[1])]]+P+[[2*a-b for a,b in zip(P[-1],P[-2])]]; o=[]
    for i in range(n+1):
        f=i/n*(len(P)-3); j=min(int(f),len(P)-4); f-=j; a,b,c,d=P[j:j+4]
        o.append([.5*(2*b[q]+(c[q]-a[q])*f+(2*a[q]-5*b[q]+4*c[q]-d[q])*f*f+(3*b[q]-a[q]-3*c[q]+d[q])*f**3) for q in range(m)])
    return ([Vector(p[:3]) for p in o],[max(.015,p[3]) for p in o]) if m==4 else [Vector(p) for p in o]
def limb(k,P,n,col,seg=9,**kw):
    p,r=curve(P,n); return k.tube(p,r,col,seg=seg,**kw)
def twist(path,R,turns,phase=0):
    """helix round a path (list of Vectors); R number or list: vines on a rope, coil springs"""
    n=len(path); o=[]; up=Vector((1,0,0))
    for i,p in enumerate(path):
        t=(path[min(i+1,n-1)]-path[max(i-1,0)]).normalized(); up=(up-t*up.dot(t)).normalized(); b=t.cross(up); a=2*pi*turns*i/(n-1)+rad(phase); r=R[i] if isinstance(R,(list,tuple)) else R
        o.append(p+(up*cos(a)+b*sin(a))*r)
    return o
def drip(k,p,l,r,col,seg=6,out=(0,0,0),**kw):
    """hanging jelly drop: neck, bead, point"""
    p=Vector(p); o=Vector(out); d=Vector((0,0,-1)); k.tube([p,p+o+d*l*.45,p+o+d*l*.78,p+o+d*l],[r,r*.5,r*.68,r*.12],col,seg=seg,studs=False,**kw)
