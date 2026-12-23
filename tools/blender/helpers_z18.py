"""helpers_z18: space pieces for the Cosmic Void, zone 18 (on top of helpers_z13 / z14): broken planetary rings, meteor rock, 3D stars, galaxy arms, comet ice, moons"""
from helpers_z13 import *
from helpers_z14 import petal, claws, handstuds, moon, arcs
from helpers_z12 import geye
from helpers_z11 import orient, drawn
from helpers_z8 import bands
from helpers_z10 import geode
from helpers_z9 import lamp, lamps, needle
INK,VOID,ROCK,ROCK2,STAR='#0c0718','#1c1036','#4a3f63','#2f2647','#fff6d8'
if os.environ.get('FLOOR'):                                        # FLOOR=1 with QUICK=1: the game's violet floor instead of the green lawn
    import legokit
    _m=legokit.Kit.mat; legokit.Kit.mat=lambda s,c,g=0:_m(s,'#5a5680' if c=='#7cc86a' else c,g)
def orbit(k,M,bands,a0=0,a1=360,seg=24,seed=1,jag=8,nib=.12,studs=True):
    """flat planetary ring in the local xy plane: bands = [(r0,r1,thickness,colour)] with gaps; an open ring ends in broken steps; nib = crumbled outer edge"""
    q=random.Random(seed); i=len(k.parts); full=a1-a0>=360
    for r0,r1,t,c in bands:
        n=seg if full else max(3,int(seg*(a1-a0)/360)); m=[max(1+(-nib*q.uniform(.3,1) if q.random()<.35 else 0),(r0+.35*(r1-r0))/r1) for _ in range(n+1)]; b0,b1=(a0,a1) if full else (a0+q.uniform(0,jag),a1-q.uniform(0,jag)); w=(b1-b0)/n
        hb.lathe(k,[(r0,-t/2),(r1,-t/2),(r1,t/2),(r0,t/2)],c,seg=n,a0=None if full else b0,a1=None if full else b1,loop=True,smooth=False,studs=studs,mod=lambda a,j:m[int(round((a-(0 if full else b0))/w))%len(m)] if j in(1,2) else 1)
    k.group(i,M)
def twinkle(k,at,r,col,n=(0,-1,0),th=.35,rot=0,q=.22,pts=4):
    """3D star with `pts` points lying across direction n: 4*pts triangles"""
    M=Matrix.Translation(at)@orient(n)@Matrix.Rotation(rad(rot),4,'Z'); V=[]
    for i in range(2*pts): a=pi*i/pts+pi/2; e=r*(q if i%2 else (1 if i%4==0 or pts!=4 else .72)); V.append(M@Vector((e*cos(a),e*sin(a),0)))
    V+=[M@Vector((0,0,r*th)),M@Vector((0,0,-r*th))]; m=2*pts
    k.mesh(V,[(i,(i+1)%m,m) for i in range(m)]+[((i+1)%m,i,m+1) for i in range(m)],col,studs=False,smooth=False)
def arm(k,M,r0,r1,turn,w,cols,a=0,n=9,th=.3,lift=0,rise=0,studs=False,taper=.75):
    """one spiral galaxy arm in the local xy plane, ridge down the middle, colour per step cycling from the core outwards; w = greatest width; pointed end"""
    V=[];F=[];mi=[]; names=list(dict.fromkeys(cols)); P=[]
    for i in range(n+1):
        t=i/n; r=r0+(r1-r0)*t**taper; b=rad(a+turn*t); P.append(Vector((r*cos(b),r*sin(b),lift+rise*t*t)))
    for i,p in enumerate(P):
        d=(P[min(i+1,n)]-P[max(i-1,0)]).normalized(); u=Vector((-d.y,d.x,0)).normalized(); t=i/n; q=w/2*max(.02,sin(pi*min(1,t*.8+.2))**.8); h=th/2*(1-.55*t); V+=[p+u*q,p+Vector((0,0,h)),p-u*q,p-Vector((0,0,h))]
        if i: F+=[(4*i-4+j,4*i-4+(j+1)%4,4*i+(j+1)%4,4*i+j) for j in range(4)]; mi+=[names.index(cols[min(len(cols)-1,int((i-1)/n*len(cols)))])]*4
    F+=[(3,2,1,0),(4*n,4*n+1,4*n+2,4*n+3)]; mi+=[0,mi[-1]]; o=k.mesh([M@v for v in V],F,names[0],studs=studs,smooth=False)
    for c in names[1:]: o.data.materials.append(k.mat(c))
    o.data.polygons.foreach_set('material_index',mi); return o
def meteor(k,size,at,col=ROCK,dark=ROCK2,seed=1,nu=9,nv=6,j=.1,e=.7,**kw):
    """lump of space rock: lit top, dark sides below"""
    hb.rock(k,size,col,at,nu=nu,nv=nv,e=e,seed=seed,j=j,**kw); o=k.parts[-1]; tone(k,o,dark,lambda p,n:n.z<-.25); return o
def crater(k,sf,o,d,r,rim,pit_,n=8,lift=.1,seed=1):
    """impact crater: raised pale ring, dark floor. about 40 triangles"""
    p,m=sf.out(o,d); a=m.orthogonal().normalized(); b=m.cross(a); q=random.Random(seed); g=[q.uniform(.88,1.12) for _ in range(n)]; V=[]
    for f,h in ((1.25,-.08),(1.0,lift*1.6),(.72,lift*.5)): V+=[p+(a*cos(2*pi*i/n)+b*sin(2*pi*i/n))*r*f*g[i]+m*h for i in range(n)]
    V+=[p+m*lift*.35,p-m*.2]; F=[(c*n+i,c*n+(i+1)%n,(c+1)*n+(i+1)%n,(c+1)*n+i) for c in (0,1) for i in range(n)]+[(2*n+i,2*n+(i+1)%n,3*n) for i in range(n)]+[((i+1)%n,i,3*n+1) for i in range(n)]
    x=k.mesh(V,F,rim,studs=False,smooth=False); x.data.materials.append(k.mat(pit_))
    for f in x.data.polygons:
        if 2*n in f.vertices or 3*n in f.vertices or n<=f.index<3*n: f.material_index=1
def trail(k,a,b,r,cols,n=7,spread=.5,seed=1,seg=5,neck=.35,side=None,back=0):
    """comet tail: sheaf of long ice crystals of unequal length that run from a towards b"""
    q=random.Random(seed); a,b=Vector(a),Vector(b); d=b-a; u=d.orthogonal().normalized(); v=d.normalized().cross(u)
    for i in range(n):
        t=2*pi*i/n+q.uniform(-.3,.3); w=(u*cos(t)+v*sin(t)); L=q.uniform(.55,1.0) if i else 1.08; w=w*(0 if i==0 else 1); e=a+w*r*.75+(d+w*d.length*spread*q.uniform(.6,1))*L
        gem(k,a+w*r*.6-d*back,e,r*(1 if i==0 else q.uniform(.5,.8)),cols,seg=seg,neck=neck)
def keel(k,p,r,up,h,col,tip=None,th=.16,jag=.45,i0=0,i1=None,sink=.25,sweep=.35):
    """jagged fin along a tube path (p,r from curve()): up(i,t) = direction, h(q) = height for q 0..1; every other point is short. two colours: skin and rim. 8 triangles a step"""
    i1=len(p)-1 if i1 is None else i1; V=[];F=[];mi=[]; n=i1-i0
    for c,i in enumerate(range(i0,i1+1)):
        t=(p[min(i+1,len(p)-1)]-p[max(i-1,0)]).normalized(); u=up(i,t); u=(u-t*u.dot(t)).normalized(); s=t.cross(u)*th/2; H=h(c/n)*(1 if c%2 else 1-jag); a=p[i]+u*(r[i]-sink); m=a+u*(sink+H*.5)-t*H*sweep*.4; b=a+u*(sink+H)-t*H*sweep; V+=[a+s,a-s,m+s*.7,m-s*.7,b+s*.15,b-s*.15]
        if c: o=6*(c-1); F+=[(o,o+6,o+8,o+2),(o+1,o+3,o+9,o+7),(o+2,o+8,o+10,o+4),(o+3,o+5,o+11,o+9),(o+4,o+10,o+11,o+5),(o,o+1,o+7,o+6)]; mi+=[0,0,1,1,1,0]
    e=6*n; F+=[(0,2,3,1),(2,4,5,3),(e,e+1,e+3,e+2),(e+2,e+3,e+5,e+4)]; mi+=[0,1,0,1]; o=k.mesh(V,F,col,studs=False,smooth=False)
    if tip: o.data.materials.append(k.mat(tip)); o.data.polygons.foreach_set('material_index',mi)
    return o
def iris(k,M,R_,rh,n,cols,ink,glow_,edge=None,th=.16,lift=.12,twist=62,rim=None):
    """camera shutter as a mouth, opening towards local -y: n overlapping blades round a hole of radius rh, lit throat behind. about 12 triangles a blade"""
    i0=len(k.parts); P=lambda r,a,y:Vector((r*cos(rad(a)),y,r*sin(rad(a))))
    k.tube([(0,.5,0),(0,.06,0)],[R_*.98,R_*.98],ink,seg=14,studs=False); 
    if glow_: k.blob((rh*2.3,.3,rh*2.3),glow_,e=1,nu=12,nv=4,at=(0,.0,0),studs=False); k.blob((rh*1.15,.4,rh*1.15),ink,e=1,nu=8,nv=4,at=(0,-.03,0),studs=False)
    for i in range(n):
        a=360*i/n; w=360/n; Q=[P(R_,a,-.02),P(R_,a+w*1.02,-.02),P(R_*.98,a+w*1.7,-lift*.4),P(rh*.6,a+w*1.7+twist,-lift*3.6),P(rh*1.25,a+w*.6+twist*.5,-lift*1.5)]; h=Vector((0,-th/2,0))
        V=[q+h for q in Q]+[q-h for q in Q]; m=len(Q); k.mesh(V,[tuple(range(m)),tuple(range(m,2*m))[::-1]]+[(j,(j+1)%m,m+(j+1)%m,m+j) for j in range(m)],cols[i%len(cols)],studs=False,smooth=False)
        if edge: k.tube([Q[4]+h*1.7,Q[4].lerp(Q[3],.55)+h*2.2,Q[3]+h*1.9],[.05,.15,.015],edge,seg=4,studs=False,smooth=False)
    if rim:
        r0,r1,t,c=rim; V=[];F=[]; m=20
        for r,y in ((r0,.1),(r0,-t),((r0+r1)/2,-t*1.35),(r1,-t*.6),(r1,.3)): V+=[P(r,360*j/m,y) for j in range(m)]
        for b in range(5):
            for j in range(m): F.append((b*m+j,b*m+(j+1)%m,((b+1)%5)*m+(j+1)%m,((b+1)%5)*m+j))
        k.mesh(V,F,c,studs=False,smooth=False)
    k.group(i0,M)
def follow(k,n0):
    """studs on painted parts (gem, paint) made since part n0 take the colour of the ring they stand on"""
    if not hasattr(k,'toned'): k.toned=[]; hook(k)
    k.toned+=k.parts[n0:]
