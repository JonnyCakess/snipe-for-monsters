import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
import random; rn=random.Random(8)
# blind seer grown out of a stalagmite; stone: cream flowstone in folds, gems: smooth opals with play of colour (crown eye and palms)
k=zsetup('S079_Opal_Oracle',pitch=.82)
B,D,DD,L,ROCK,INK,GL,W='#fff4b0','#d8b565','#8d6233','#fffbe2','#43322b','#150d12','#ff4a1c','#f3ffff'
OP=['#7df2e4','#ff8ccb','#8c97ff','#ffc861','#a9ff97','#f3ffff','#5fc4ff']
def opal(r,at,lo=False,sq=(1,1,1)):                                      # uneven facets, colours in patches over a milky base
    import bmesh
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=1 if lo else 3,radius=r)
    if not lo:
        dv=[v for v in b.verts]; rn.shuffle(dv); bmesh.ops.dissolve_verts(b,verts=dv[:46]); bmesh.ops.triangulate(b,faces=b.faces)
    b.verts.index_update(); V=[[c*q for c,q in zip(v.co,sq)] for v in b.verts]; F=[tuple(v.index for v in f.verts) for f in b.faces]; b.free()
    k.mesh(V,F,OP[0],at=at,studs=False,smooth=False); o=k.parts[-1]
    for c in OP[1:]: o.data.materials.append(k.mat(c))
    seeds=[(Vector((rn.gauss(0,1),rn.gauss(0,1),rn.gauss(0,1))).normalized(),i%len(OP)) for i in range(22)]; c0=Vector(at)
    for f in o.data.polygons: d=(f.center-c0).normalized(); f.material_index=max(seeds,key=lambda q:q[0].dot(d)+rn.uniform(-.06,.06))[1] if not lo else rn.randrange(len(OP))
# robe of flowstone, banded, with deep folds
prof=[(0,0),(3.5,0),(3.35,.5),(2.55,1.5),(2.0,2.8),(1.65,4.2),(1.75,5.5),(2.15,6.7),(1.75,7.7),(.9,8.3),(0,8.4)]
o=hb.lathe(k,prof,B,seg=24,mod=lambda a,i:1+(.13-.011*i)*math.copysign(abs(sin(rad(a*4)))**.7,sin(rad(a*4))) if i<8 else 1,sy=.88); robe=Surf(o)
for c in (D,DD,'#ecd58a'): o.data.materials.append(k.mat(c))
for f in o.data.polygons:
    z=f.center.z
    if z<7: f.material_index=(0 if not(.5<z<1.5 or 2.8<z<4.2) else 3) if sin(math.atan2(f.center.y,f.center.x)*4)>0 else 1 if z>1.5 else 2      # folds: light ridges, dark troughs, banded
for i in range(7):                                                      # stalagmites that grow round the foot
    a=360*i/7+12; r=3.5; h=(1.0,1.7,.7)[i%3]
    x,y=r*cos(rad(a)),r*.9*sin(rad(a)); k.tube([(x,y,0),(x,y,h*.5),(x*.98,y*.98,h)],[.5,.32,.03],D if i%2 else DD,seg=6,studs=False,smooth=False)
# mantle: fringe of stalactites from the shoulders
for a in range(0,360,30):
    c,s=cos(rad(a)),sin(rad(a)); p,m=robe.out((0,0,7.0),(c,s,0)); l=(1.9,1.1,2.4,1.4)[(a//30)%4]; k.tube([p+Vector((-c*.3,-s*.3,.35)),p+Vector((c*.12,s*.12,-l*.35)),p+Vector((c*.14,s*.14,-l))],[.5,.33,.02],(L,D,B)[(a//30)%3],seg=5,studs=False,smooth=False)
for i,(a,e) in enumerate(((-90,2.5),)):                    # opals set in the folds
    p,m=robe.out((0,0,e),(cos(rad(a)),sin(rad(a)),0)); j=len(k.parts); k.blob((1.7,.6,1.7),ROCK,e=1,nu=8,nv=4,studs=False); opal(.68,(0,-.12,0),True); k.group(j,T(*p,rz=a+90,rx=-6))
# arms: two raise their palms, two reach
def hand(M,eye):
    i=len(k.parts); k.blob((1.5,.65,1.5),B,e=.75,nu=12,nv=5,studs=False)
    for a,l in ((-46,1.5),(-20,2.0),(4,2.15),(28,1.8)): u=Vector((sin(rad(a)),0,cos(rad(a)))); j=len(k.parts); k.tube([u*.5,u*(.55+l*.62)+Vector((0,.05,0)),u*(.9+l*1.15)+Vector((0,-.8,0))],[.27,.23,.02],D,seg=5,studs=False,smooth=False); paint(k,j,[D,ROCK],5)
    k.tube([(.5,0,-.2),(1.25,-.2,.15),(1.55,-.7,.75)],[.28,.22,.02],D,seg=5,studs=False,smooth=False)
    if eye:
        k.blob((1.12,.4,.95),INK,e=1,nu=8,nv=4,at=(0,-.2,0),studs=False); opal(.4,(0,-.3,0),True,(1.1,.7,.9)); k.blob((.15,.2,.62),INK,e=1,nu=6,nv=4,at=(0,-.56,0),studs=False)
    k.group(i,M)
for s in (1,-1):
    up=.0 if s>0 else .7
    limb(k,[(s*1.7,0,7.2,.72),(s*3.5,.3,6.9+up*.3,.5),(s*3.9,-.7,8.7+up,.38)],5,B,seg=8); 
    i=len(k.parts); hand(T(0,0,0),True)
    if s<0: k.group(i,Matrix.Scale(-1,4,(1,0,0)))
    k.group(i,T(s*4.0,-.95,9.5+up,rx=8,ry=s*12,rz=s*10,s=1.1))
    limb(k,[(s*1.5,-.4,6.0,.6),(s*3.0,-1.0,4.9,.45),(s*2.9,-2.9,4.9,.34)],5,D,seg=7,studs=False)
    i=len(k.parts); hand(T(0,0,0),False)
    if s<0: k.group(i,Matrix.Scale(-1,4,(1,0,0)))
    k.group(i,T(s*2.8,-3.4,5.1,rx=58,ry=0,rz=s*-10,s=1.0))
# head: smooth skull, blindfold of slate, barred mouth where stalactites have met stalagmites
n=len(k.parts)
k.blob((2.5,2.6,4.2),B,e=.85,ev=.8,nu=16,nv=8,at=(0,0,.2),taper=1.45,studs=False); hd=Surf(k.parts[-1])
BF=grin(1.42,lambda t:.95-.12*abs(t)+.16*t*t,lambda t:.12+.2*abs(t),12); k_=len(k.parts)
decal(k,hd,BF,ROCK,lift=.16,rings=3)
crackline(k,hd,[(-1.1,.75),(-.6,.5),(-.75,.3)],GL,r=.06,lift=4); crackline(k,hd,[(.3,.85),(.55,.55),(.95,.62),(1.1,.4)],GL,r=.06,lift=4)
M_=[(-1.0,-.1),(-.45,-.28),(0,-.16),(.45,-.28),(1.0,-.1),(1.12,-.95),(.7,-1.75),(-.7,-1.75),(-1.12,-.95)]
decal(k,hd,poly(0,0,M_,sub=2),INK,lift=.07,rings=3); decal(k,hd,poly(0,-.98,[(-.72,.4),(.72,.4),(.45,-.42),(-.45,-.42)],sub=2),GL,lift=.13,rings=2)
for x,j in ((-.78,0),(-.4,1),(0,0),(.4,1),(.78,0)):
    a,m=hd.at(x,-.12); b,q=hd.at(x*.85,-1.78); c=a.lerp(b,.5 if not j else .45)-Vector((0,.22,0))
    if j: k.tube([a+m*.05,c+Vector((0,-.08,.12)),c+Vector((0,-.1,-.32))],[.2,.12,.015],L,seg=5,studs=False,smooth=False)
    else: k.tube([a+m*.05,c,b+q*.05],[.23,.08,.24],L,seg=5,studs=False,smooth=False)
for x,l in ((-.7,.9),(-.25,1.5),(.2,1.9),(.65,1.1)): p,m=hd.at(x,-1.72); k.cone(p,p+Vector((0,-.12,-l)),.27,D if l<1.2 else B,seg=5,smooth=False)      # stalactite beard
# crown: slate claws hold the seeing opal
C=Vector((0,-.1,3.95)); opal(1.8,C)
k.tube([(0,0,1.9),(0,0,2.45)],[1.2,1.0],ROCK,seg=10,studs=False,smooth=False)
for a in (-45,0,45,135,180,225):
    c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*1.0,s*1.0,2.0),(c*1.95,s*1.95,2.9),(c*2.15,s*2.15,4.0),(c*1.7,s*1.7,(5.2 if abs(s)<.1 else 4.6 if s<0 else 6.0))],[.4,.34,.24,.02],ROCK,seg=5,studs=False,smooth=False)
k.blob((2.35,.6,1.9),INK,e=.95,nu=12,nv=5,at=C+Vector((0,-1.6,0)),studs=False); k.blob((1.85,.5,1.4),GL,e=.95,nu=12,nv=5,at=C+Vector((0,-1.75,0)),studs=False); k.blob((.25,.2,1.25),INK,e=1,nu=6,nv=5,at=C+Vector((0,-2.0,0)),studs=False)
# feelers of a cave cricket
for s in (1,-1): limb(k,[(s*1.2,.1,1.6,.2),(s*2.5,-.4,3.6,.16),(s*3.8,-.2,4.3,.12),(s*4.6,.6,3.2,.1),(s*4.5,1.2,2.0,.02)],9,DD,seg=5,studs=False)
k.group(n,T(0,-.85,9.5,rx=7,s=1.14))
k.nostuds((0,-3,9.4),1.8); k.glow(GL); zdone(k,spots=([L,D],.3))
