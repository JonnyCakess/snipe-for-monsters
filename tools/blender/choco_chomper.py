import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S036_Choco_Chomper',pitch=.95)
B,D,DD,L,INK,GL,CAR,BONE,FOIL,SIL='#8b4a2b','#5e2d18','#3a1a0e','#b26a3f','#1c0a05','#ffc21a','#ff9410','#fff0d2','#d3203f','#ffd86b'
# a chocolate hare that somebody started to eat: crouched, hollow, full of hot caramel
k.blob((4.0,5.0,4.0),B,e=.7,ev=.6,nu=18,nv=8,at=(0,1.5,3.2),rot=(-8,0,0)); body=Surf(k.parts[-1])
k.blob((3.1,2.6,3.5),B,e=.7,ev=.65,nu=18,nv=8,at=(0,-1.1,3.6)); ch=Surf(k.parts[-1])
# chocolate-bar armour, one square is broken off
def tile(th,c,size,col,studs=True,lift=.16,bev=.17):
    th=rad(th); p,m=body.out((c*1.0,1.5,3.2),(c*.13,-cos(th),sin(th))); x=Vector((1,0,0)); x=(x-m*x.dot(m)).normalized(); y=m.cross(x); q=len(k.parts); k.box(size,col,bevel=bev,studs=False)
    if studs: k.tube([(0,0,.2),(0,0,.42)],[.29,.28],col,seg=8,studs=False,smooth=False)
    M=Matrix((x,y,m)).transposed().to_4x4(); M.translation=p+m*lift; k.group(q,M)
for r,th in enumerate((68,92,118,146)):
    for c in (-1,0,1):
        if (r,c) in ((0,-1),(1,0)): continue
        tile(th,c,(1.16,1.0 if r in(1,) else 1.08,.55),D)
tile(92,0,(1.1,1.0,.24),CAR,False,.06,.05)
# haunches still wrapped in foil, long feet
k.blob((1.9,3.5,3.3),FOIL,e=.75,ev=.65,nu=14,nv=7,at=(2.0,2.2,2.3),rot=(-12,0,0),mirror=True); th_=Surf(k.parts[-2])
for i in range(6):
    a=rad(20+27*i); p,m=th_.out((2.0,2.2,2.3),(.35,cos(a),sin(a))); d=Vector((-.1,cos(a),sin(a))); k.cone(tuple(p-d*.35),tuple(p+d*(.55+.35*(i%2))+Vector((.25,0,0))),.36,SIL,seg=4,smooth=False,mirror=True)
k.blob((1.35,4.0,.9),D,e=.6,nu=14,nv=5,at=(2.25,-.1,.45),mirror=True)
for u in (-.42,0,.42): k.cone((2.25+u,-1.7,.5),(2.27+u*1.4,-2.95,.03),.23,BONE,mid=(2.26+u*1.2,-2.4,.6),seg=5,mirror=True)
# thin forelegs
k.tube([(1.15,-1.2,4.2),(1.75,-1.7,2.6),(1.3,-2.6,1.5),(1.35,-2.95,.6)],[.9,.66,.48,.5],B,seg=9,mirror=True)
clawfoot(k,(1.35,-3.2,.35),(1.15,1.2,.7),D,BONE,n=3,l=.6,r=.19,mirror=True,nu=10,nv=5,studs=False)
k.blob((1.3,1.2,1.2),L,e=.85,nu=10,nv=6,at=(0,4.3,3.0))
# head
n=len(k.parts)
k.blob((3.2,3.1,2.9),B,e=.72,ev=.7,nu=20,nv=9,taper=.95); hd=Surf(k.parts[-1])
for s in (1,-1):
    E1=[(-.72,-.28),(-.3,.3),(.35,.55),(.92,.62),(.72,-.05),(.2,-.45),(-.35,-.5)]; E1=[(s*x,z) for x,z in E1][::s]
    decal(k,hd,poly(s*.72,.42,E1,s=.98,sub=2),INK,lift=.05,rings=2); decal(k,hd,poly(s*.72,.42,E1,s=.72,sub=2),GL,lift=.12,bulge=.1,rings=2); decal(k,hd,oval(s*.74,.44,.16,.66,8),INK,lift=.27)
    k.box((1.02,.5,.42),D,bevel=.1,at=(s*.62,-1.5,1.07),rot=(0,-s*24,s*6),studs=False); k.box((.95,.5,.42),D,bevel=.1,at=(s*1.48,-1.12,1.53),rot=(0,-s*30,s*32),studs=False)
# split muzzle: two cheek lobes, four chisels, cheeks torn open
k.blob((1.35,1.3,1.0),L,e=.8,nu=12,nv=6,at=(.62,-1.45,-.52),rot=(0,14,0),mirror=True,studs=False); k.slab([(-.34,.2),(.34,.2),(0,-.3)],.4,INK,bevel=.06,at=(0,-2.02,-.05),studs=False)
k.blob((2.8,2.0,1.9),INK,e=.75,nu=12,nv=6,at=(0,-.5,-1.35),studs=False); k.blob((1.5,1.2,.7),CAR,e=.9,nu=12,nv=5,at=(0,-.75,-1.7),studs=False)
for x in (.36,): k.mesh([(x-.31,-1.75,-.7),(x+.31,-1.72,-.7),(x+.31,-1.4,-.7),(x-.31,-1.4,-.7),(x-.3,-2.02,-2.15),(x+.24,-1.98,-1.95),(x+.24,-1.8,-1.95),(x-.3,-1.82,-2.15)],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],BONE,studs=False,smooth=False,mirror=True)
for x,y,l in ((.95,-1.6,.6),(1.25,-1.15,.75),(1.4,-.6,.55)): k.cone((x,y,-.7),(x*1.04,y-.08,-.75-l),.24,BONE,seg=4,smooth=False,mirror=True)
i=len(k.parts); k.blob((2.7,2.3,1.0),B,e=.65,ev=.7,nu=18,nv=7,at=(0,-.95,0)); k.blob((2.15,1.8,.35),INK,e=.7,nu=12,nv=4,at=(0,-.95,.42),studs=False)
k.mesh([(-.28+.3,-1.95,.2),(.28+.3,-1.95,.2),(.28+.3,-1.65,.2),(-.28+.3,-1.65,.2),(-.2+.3,-2.12,1.2),(.24+.3,-2.12,1.32),(.24+.3,-1.95,1.32),(-.2+.3,-1.95,1.2)],[(3,2,1,0),(4,5,6,7),(1,5,4,0),(2,6,5,1),(3,7,6,2),(0,4,7,3)],BONE,studs=False,smooth=False,mirror=True)
for x,y,l in ((.85,-1.75,.55),(1.12,-1.25,.75)): k.cone((x,y,.3),(x*1.04,y-.08,.45+l),.22,BONE,seg=4,smooth=False,mirror=True)
k.group(i,T(0,-.2,-2.45,rx=12))
for x,y,z,l,r in ((-1.0,-1.8,-2.05,1.7,.2),(.75,-2.15,-2.4,1.1,.17),(.0,-2.3,-2.5,.75,.13)): drip(k,(x,y,z),l,r,CAR)
for x in (-.72,.95): k.tube([(x,-1.55,-.8),(x*.95,-1.6,-1.45),(x,-1.85,-2.2)],[.14,.06,.13],CAR,seg=5,studs=False)
# ears: one whole, one bitten off with hot filling
ear=[(-.5,0),(-.85,1.2),(-.9,2.6),(-.55,3.9),(0,4.6),(.55,3.9),(.9,2.6),(.85,1.2),(.5,0)]
i=len(k.parts); k.slab(ear[::-1],.62,B,bevel=.14); k.slab([(x*.6,.35+z*.82) for x,z in ear[::-1]],.3,D,bevel=.05,at=(0,-.24,0),studs=False); k.group(i,T(.85,.35,1.1,rx=-14,ry=16))
bit=[(-.5,0),(-.85,1.2),(-.9,2.35),(-.62,2.05),(-.42,1.75),(-.1,1.95),(.05,1.6),(.4,1.55),(.55,1.95),(.88,1.75),(.85,1.0),(.5,0)]
i=len(k.parts); k.slab(bit[::-1],.72,B,bevel=.1); k.slab([(x*.8,z-.02+(.22 if z>1.5 else .05)) for x,z in bit[::-1]],.4,CAR,bevel=.06,studs=False); drip(k,(-.1,-.32,1.75),1.5,.2,CAR); drip(k,(.62,-.34,1.8),.85,.15,CAR); k.group(i,T(-.85,.35,1.1,rx=-8,ry=-24))
k.group(n,T(0,-2.3,6.2,rx=6,s=1.1))
hb.glow(k,[[(.4,4.75),(.15,4.1),(.55,3.5),(.2,2.8),(.45,2.2)],[(.55,3.5),(1.1,3.2)]],CAR,r=.12)
hb.glow(k,[[(.2,4.3),(.7,3.7),(.3,3.1)],[(.7,3.7),(1.3,3.5)]],CAR,r=.12,side='+x'); hb.glow(k,[[(-.4,4.2),(.3,3.8),(.1,3.0)]],CAR,r=.12,side='-x')
k.nostuds((0,-4.6,6.6),1.7); k.nostuds((0,-3.2,3.6),1.3); k.glow(GL,CAR); zdone(k)
