import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S113_Glitchbit',pitch=.82)
C,C2,MG,HOT,GL,W='#00d8ea','#0a8ea6','#ff2bd6','#ff3326','#c8f6ff','#f2fbff'
# a smashed picture tube that walks: three odd legs under a junk box, a spine of cables, a face in the broken glass
k.box((3.5,3.0,2.3),IRON2,bevel=.25,at=(0,.5,4.7)); k.box((3.0,.3,.9),INK,bevel=0,at=(0,-1.0,5.05),studs=False)
for x,c in ((-1.05,HOT),(-.35,GL),(.35,TAR),(1.05,GL)): k.box((.4,.3,.4),c,bevel=0,at=(x,-1.15,5.05),studs=False)
panel(k,T(1.86,.5,4.9,rz=90,rx=0),[(-1.2,-1.1),(1.3,-.8),(1.1,1.0),(-1.0,1.2)],.3,C,riv=((-.9,.8),(.85,.7),(1.0,-.5)))
panel(k,T(-1.86,.6,4.6,rz=-90),[(-1.1,-.9),(1.3,-1.0),(1.4,.9),(-.8,1.1)],.3,RUST2,riv=((-.7,.75),(1.05,.6)))
# legs: scaffold pipe / hydraulic ram / coil spring
k.tube([(-1.5,-.2,4.6),(-4.0,-1.7,6.1)],[.48,.42],DULL,seg=7,studs=False,smooth=False); k.tube([(-4.0,-1.7,6.1),(-4.7,-2.4,.8)],[.5,.36],C,seg=8,smooth=False); bolt(k,(-4.0,-1.7,6.1),(.5,-1,0),.72,1.1,RUST,TAR)
k.tube([(1.5,-.2,4.4),(3.9,-1.4,5.2)],[.55,.5],TAR,seg=7,studs=False,smooth=False); piston(k,(3.9,-1.4,5.2),(4.6,-2.4,.7),.62,C2); bolt(k,(3.9,-1.4,5.2),(.6,-1,0),.75,1.2,STEEL,RUST)
k.tube([(0,1.6,4.6),(.2,3.9,5.4)],[.5,.45],TAR,seg=7,studs=False,smooth=False); bolt(k,(.2,3.9,5.4),(1,0,0),.7,1.1,RUST2,TAR); spring(k,[(.2,3.9,5.2),(.1,4.5,2.8),(0,4.6,.7)],.5,5,.15,STEEL,per=7)
for x,y,a in ((-4.7,-2.4,-120),(4.6,-2.4,-62),(0,4.6,90)):
    k.blob((1.5,1.5,.9),TAR,e=.7,nu=8,nv=4,at=(x,y,.5),studs=False)
    for d in (-48,0,48): u=Vector((cos(rad(a+d)),sin(rad(a+d)),0)); c=Vector((x,y,.5)); k.tube([c+u*.4,c+u*1.05+Vector((0,0,.25)),c+u*1.8-Vector((0,0,.47))],[.3,.24,.015],STEEL,seg=4,studs=False,smooth=False)
# spine of cables
Pn=curve([(0,.9,5.4),(0,2.0,6.8),(0,1.9,8.2),(0,1.0,9.6)],10)
k.tube(Pn,[.55]*11,INK,seg=7,studs=False)
for ph,c in ((0,TAR),(120,C2),(240,RUST)): k.tube(twist(Pn,.52,1.3,ph),[.3]*11,c,seg=5,studs=False)
n=len(k.parts)
# the set: housing, tube neck behind, torn bezel in front
k.box((6.6,2.6,5.0),C,bevel=.3,at=(0,.4,0)); k.blob((4.6,2.8,3.6),TAR,e=.45,nu=12,nv=5,at=(0,2.2,0),studs=False); k.box((5.9,.5,4.3),INK,bevel=0,at=(0,-.95,0),studs=False)
F=-1.35
for o,c in (([(-3.5,2.65),(-1.0,2.75),(-.5,2.1),(-2.75,1.95),(-2.8,.2),(-2.65,-1.0),(-3.45,-1.4)],C),([(-.9,2.75),(3.0,2.6),(3.45,1.2),(3.4,-1.3),(2.7,-.9),(2.8,.8),(2.6,1.9),(-.4,2.1)],C),
            ([(-3.4,-1.5),(-2.65,-1.1),(-2.2,-2.3),(-.3,-2.9),(-.45,-3.7),(-2.8,-3.1)],C2),([(3.4,-1.4),(2.75,-1.0),(2.3,-2.1),(.0,-2.8),(-.2,-3.6),(2.9,-2.9)],C)):
    k.slab(o,.9,c,bevel=.1,at=(0,F,0))
# glass splinters: top row bites down, the jagged rest is the lower jaw
for x,z,X,Z,w in ((-.25,2.0,.0,1.15,.3),(.45,2.0,.42,1.5,.2)): shard(k,(x,F-.05,z),(X,F-.2,Z),w,.16,GL)
for i,(x,l) in enumerate(((-2.45,1.0),(-1.75,1.5),(-1.0,.95),(-.3,1.7),(.45,1.1),(1.15,1.6),(1.85,.9),(2.45,1.2))): shard(k,(x,F-.05,-.45),(x+(.12,-.15)[i%2],F-.35,-.5-l),.36,.2,(W,GL)[i%2])
for i,(x,l) in enumerate(((-2.1,.8),(-1.35,1.1),(-.55,.75),(.1,1.2),(.9,.8),(1.6,1.15),(2.2,.7))): zb=-2.35-.5*(1-abs(x)/2.3); shard(k,(x,F-.15,zb-.1),(x-(.15,-.1)[i%2],F-.5,zb+l),.34,.2,(GL,W)[i%2])
k.box((5.6,.35,.42),C2,bevel=.08,at=(0,F+.05,-.35),rot=(0,2,0),studs=False)          # snapped shelf bar = upper lip
# eyes: scan lines that lost their hold, one line slips sideways
k.box((5.0,.4,1.6),INK,bevel=0,at=(0,-.9,-2.6),studs=False)
for s in (1,-1):                                                # every line whole, only the top ones slip a step to the right
    for j,(a,b,o) in enumerate(((.35,1.75,0),(.35,2.35,0),(.95,2.6,.14),(1.75,2.6,.14))):
        z=.12+.4*j; k.box((b-a,.26,.42),HOT,bevel=0,at=(s*(a+b)/2+o,F+.05,z),studs=False)
        if j<3: k.box((.26,.2,.42),INK,bevel=0,at=(s*(1.3+.07*j)+o,F-.06,z),studs=False)
k.box((.3,.22,.4),GL,bevel=0,at=(2.62,F+.09,.52),studs=False); k.box((.4,.22,.2),MG,bevel=0,at=(-2.62,F+.09,1.0),studs=False)
sf=Surf(k.parts[n]); chips(k,sf,(0,.4,0),[((1,-.1,-.35),.75),((-1,.1,.4),.7),((-1,.2,-.5),.95),((-.5,-.05,1),.7),((.3,.2,1),.55)],RUST); chips(k,sf,(0,.4,0),[((-1,-.05,-.1),.5),((1,.3,.1),.6)],GRIME,seed=9)
# one corner is falling apart into blocks
q=random.Random(4); cells={}
for i in range(4):
    for j in range(3):
        for l in range(4):
            if i+l>=3+(j==0) and q.random()<.8: cells[i,j,l]=q.choice((C,C,C2,MG,TAR,GL))
vox(k,cells,.72,org=(1.35,-1.0,.62),studs=False)
for p in ((4.3,-.3,2.6),(3.7,.4,3.7),(2.6,-.6,3.75)): vox(k,{(0,0,0):q.choice((C,MG,GL))},.55,org=p,studs=False)
for z in (-.9,0,.9): k.box((3.3,.3,.4),IRON2,bevel=0,at=(0,3.55,z),studs=False)
# aerials
for P in ([(-1.2,.6,2.4),(-2.2,.7,4.2),(-1.9,.6,5.0),(-3.4,.4,5.9)],[(-.6,.6,2.4),(.5,.8,4.6)]): neon(k,P,.11,STEEL)
k.blob((.5,.5,.5),HOT,e=1,nu=6,nv=4,at=(-3.4,.4,5.9),studs=False); k.blob((1.9,1.3,.8),TAR,e=.8,nu=8,nv=4,at=(-.9,.6,2.5),studs=False)
k.group(n,T(0,-.3,9.6,rx=8,ry=-7,rz=5))
neon(k,[(-1.0,-1.12,4.35),(-1.4,-1.12,3.75),(1.3,-1.12,3.75)],.09,MG)
# arms: mains leads with bare prongs
cable(k,[(-3.2,.6,8.4),(-4.7,-.2,6.9),(-5.5,-1.6,7.6),(-5.5,-2.6,8.4)],.24,TAR,n=9); grab(k,Matrix.Translation((-5.5,-2.6,8.4))@orient((-.25,-.45,.9)),3,2.3,.3,STEEL,palm=C2,open_=.4,pr=.55)
cable(k,[(3.2,.5,7.6),(4.6,-.6,6.6),(4.3,-2.4,6.9),(3.4,-3.8,6.3)],.24,TAR,n=9); grab(k,Matrix.Translation((3.4,-3.8,6.3))@orient((.35,-.7,-.7)),3,2.0,.28,STEEL,palm=RUST,open_=.42,pr=.55)
for a in ([(-2.0,1.6,7.8),(-2.4,1.5,5.0),(-1.6,2.2,3.0)],[(1.6,2.0,8.0),(2.2,2.4,5.6),(1.6,2.4,3.6)],[(.6,2.6,8.2),(.8,3.4,6.6),(1.0,3.0,5.9)]): cable(k,a,.16,(INK,RUST,MG)[int(a[0][0]*2)%3],n=6)
k.nostuds((0,-2.0,9.4),2.3); k.glow(HOT,MG); zdone(k,spots=([C2,'#4fe9f2',RUST2],.22,lambda c,src:src==C))
