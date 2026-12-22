"""helpers_z4: slime pieces for zone 4 (on top of helpers_zone / helpers_z3): opaque goo that reads as wet through drips, puddles, strings and swallowed junk"""
from helpers_z3 import *
def pit(a,e): return (cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e)))      # direction: a = compass angle (-90 = front), e = up
def puddle(k,r,col,h=.5,at=(0,0,0),seg=26,ph=0,amp=1,sy=1,**kw):
    """lobed slime pool with a rounded edge"""
    m=lambda a,i:1+amp*(.09*sin(rad(3*a+ph))+.07*sin(rad(5*a+2*ph+40)))
    kw.setdefault('studs',False); return hb.lathe(k,[(0,0),(r*.97,0),(r,h*.3),(r*.9,h*.72),(r*.6,h),(0,h*1.1)],col,seg=seg,mod=m,sy=sy,at=at,**kw)
def runs(k,sf,origin,L,col,r=.26,seg=6,**kw):
    """slime running down a surface: L = [(angle, top elevation, bottom elevation, radius factor)], ends in a fat bead"""
    for a,e0,e1,q in L:
        P=[]
        for i in range(5): l,n=sf.out(origin,pit(a,e0+(e1-e0)*i/4)); P.append(l+n*r*q*.15)
        l,n=sf.out(origin,pit(a,e1)); P.append(l+n*r*q*.25-Vector((0,0,r*q*.7)))
        k.tube(P,[r*q*x for x in (.45,1.0,.8,1.0,1.35,.35)],col,seg=seg,studs=False,**kw)
def string(k,a,b,r,col,seg=5,sag=0,**kw):
    """thread of slime between two points, thin in the middle"""
    a,b=Vector(a),Vector(b); m=(a+b)/2+Vector((0,0,-sag)); k.tube([a,a.lerp(m,.55),m,b.lerp(m,.55),b],[r,r*.45,r*.32,r*.45,r],col,seg=seg,studs=False,**kw)
def fishbone(k,M,s,col,ink,n=5):
    """picked-clean fish: skull, spine, ribs, tail; lies along +x in the xz plane, M places it"""
    i=len(k.parts); k.tube([(-1.5*s,0,0),(1.5*s,0,0)],[.1*s,.08*s],col,seg=4,studs=False)
    k.slab([(-1.45*s,-.5*s),(-2.0*s,-.45*s),(-2.7*s,-.08*s),(-2.0*s,.5*s),(-1.45*s,.45*s)],.34*s,col,bevel=.06*s,studs=False); k.blob((.3*s,.42*s,.3*s),ink,e=1,nu=6,nv=4,at=(-1.95*s,0,.1*s),studs=False)
    for j in range(n-1): x=(-1.0+.55*j)*s; h=(.72-.12*j)*s; k.tube([(x+.18*s,0,-h),(x,0,0),(x+.18*s,0,h)],[.03*s,.09*s,.03*s],col,seg=4,studs=False)
    k.slab([(1.4*s,0),(2.1*s,.6*s),(1.85*s,0),(2.1*s,-.6*s)],.14*s,col,bevel=0,studs=False); k.group(i,M)
def fan(k,c,tips,mem,bone,r=.2,notch=.72,th=.16,root=.1,**kw):
    """webbed fin / frog foot: spines from c to every tip, a torn membrane between neighbours"""
    c=Vector(c); T_=[Vector(t) for t in tips]
    for p,q in zip(T_,T_[1:]):
        n=(p-c).cross(q-c).normalized()*th/2; m=c+((p+q)/2-c)*notch; V=[c,c.lerp(p,.93),m,c.lerp(q,.93)]; V=[v+n for v in V]+[v-n for v in V]
        k.mesh(V,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],mem,studs=False,smooth=False,**kw)
    for p in T_: k.tube([c,c.lerp(p,.6),p],[r,r*.75,.015],bone,seg=5,studs=False,**kw)
