import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# hollow armour riding a twister; its shield is cracked along a lightning line and the crack bites
k=zsetup('S125_Nimbus_Knight',pitch=.78)
A,A2,A3,C,C2,E='#b3bdff','#7a86d6','#3b4486','#49e2ff','#e9fdff','#ff7a1f'
# funnel: tilted rings that shrink to a drill point
for i,(z,r,x) in enumerate(((.55,.75,.25),(1.25,1.15,-.1),(2.0,1.55,.3),(2.8,1.95,-.1),(3.6,2.35,.15))):
    hb.lathe(k,[(r*.45,-.55),(r*.98,-.12),(r*1.08,.12),(r*.8,.42),(0,.45)],(SLATE,STORM)[i%2],seg=14,mod=lambda a,j:1+.07*(int(a/26)%2),at=(x,.3,z),rot=(8*(-1)**i,9*(-1)**(i//2),i*31),smooth=False,only=('-y','+y','-x','+x','+z'))
k.tube([(.3,.3,.6),(.1,.2,-.15)],[.5,.02],INK,seg=6,studs=False,smooth=False)
cloud(k,[(2.0,.2,.5,1.7,1.5,1.0),(-1.9,.9,.6,1.9,1.6,1.2),(-1.2,-1.2,.4,1.1,1.0,.8),(1.0,1.9,.5,1.6,1.4,1.0)],cols=(HAZE,STORM,SLATE),seed=4,nu=7,nv=4,studs=False)
cloud(k,[(0,.3,4.6,5.0,4.0,1.9)],cols=(HAZE,STORM,SLATE),seed=9,nu=11,nv=5)
for a in (-60,-15,30,75,125,170,215): c,s=cos(rad(a)),sin(rad(a)); lath(k,(c*1.9,.3+s*1.5,5.9),(c*2.9,.3+s*2.4,3.7),1.7,.25,[A2,A3],side=(-s,c,0),neck=.7,tip=0,root=.8)
# cuirass
k.blob((4.2,3.0,3.8),A,e=.5,ev=.55,nu=18,nv=8,taper=1.25,at=(0,.2,7.3)); b=Surf(k.parts[-1])
k.tube([(0,.2,5.7),(0,.2,6.2)],[2.05,1.95],GOLD2,seg=10,studs=False,smooth=False)
decal(k,b,poly(0,0,[(-.9,8.9),(-.2,8.7),(-.75,7.7),(-.1,7.75),(-1.2,5.9),(-1.55,7.3),(-1.05,7.3)],sub=2),INK,lift=.05); k.tube([b.at(x,z)[0]+Vector((0,-.12,0)) for x,z in ((-.6,8.7),(-.5,8.2),(-1.0,7.5),(-.55,7.5),(-1.15,6.4))],[.05,.17,.15,.17,.03],C,seg=4,studs=False,smooth=False)
# pauldrons: stacked blades, storm boiling out of the left one
for s in (1,-1):
    for j,(z,w) in enumerate(((9.3,1.0),(8.55,.88),(7.85,.76))): k.blob((2.9*w,3.2*w,1.3),(A,A2,A3)[j],e=.5,ev=.6,nu=12,nv=5,at=(s*(3.0+.12*j),.2,z),rot=(0,s*-16,0))
    k.cone((s*3.5,.2,9.7),(s*4.5,.6,11.8),.5,GOLD,mid=(s*4.3,.3,10.6),seg=5,smooth=False)
# lance arm: twisted lightning rod held upright
limb(k,[(-3.2,.1,8.0,.7),(-3.9,-.4,6.7,.62),(-3.9,-2.0,6.4,.6)],4,SLATE,seg=8,studs=False); k.blob((1.5,1.9,1.5),A,e=.5,nu=10,nv=5,at=(-3.9,-1.5,6.5)); k.blob((1.3,1.2,1.3),A3,e=.6,nu=8,nv=4,at=(-3.9,-2.5,6.5),studs=False)
k.tube([(-3.9,-2.6,3.2),(-3.9,-2.6,9.3)],[.28,.24],BRONZE,seg=6,studs=False); k.tube([(-3.9,-2.6,7.2),(-3.9,-2.6,7.7),(-3.9,-2.6,8.0)],[.3,1.0,.3],GOLD2,seg=8,studs=False,smooth=False)
bolt(k,(-3.9,-2.6,9.1),(-3.7,-2.6,14.4),.52,[C,C,C,C2,C2],amp=.12,steps=3); k.cone((-3.9,-2.6,3.4),(-3.9,-2.6,2.0),.34,GOLD2,seg=5,smooth=False)
ribbon(k,[(-3.95,-2.5,8.9),(-4.9,-2.0,9.5),(-5.8,-1.2,9.1),(-6.9,-.6,9.7)],1.9,[A3,A2],n=5,flutter=.15)
# cape in rags
for x,l,w in ((-1.5,5.2,1.6),(0,6.0,1.7),(1.5,4.9,1.6)): ribbon(k,[(x,1.6,9.0),(x*1.25,2.6,7.0),(x*1.4,2.7,5.0),(x*1.7,3.9,9.0-l)],w,[A3,A3,SLATE],side=(1,0,0),n=5,flutter=.12)
# shield with the biting crack
limb(k,[(3.2,.1,8.0,.7),(3.7,-.8,6.8,.6),(2.8,-2.3,6.2,.6)],4,SLATE,seg=8,studs=False)
n=len(k.parts)
def half(L,x,z,r,g=1): k.slab([(a+0,b) for a,b in L],.6,A2,bevel=.1,at=(x,0,z),rot=(0,r,0),only=('-y','+y'))
Z=[(-2.55,.9),(-1.3,.05),(-.95,.6),(.35,-.5),(.75,.05),(2.35,-1.15)]                              # the crack, left to right
half([(-2.5,2.9),(0,3.5),(2.5,2.9)][::-1]+[(-2.55,.9)][:0]+[(-2.55,1.0)]+Z[1:-1]+[(2.4,-1.0)],0,.42,4)
half([(-2.45,.55)]+[(x,z-.15) for x,z in Z[1:-1]]+[(2.25,-1.3),(1.5,-2.7),(0,-4.1),(-1.5,-2.7),(-2.35,-.6)][:5],-.1,-.5,-4)
k.slab([(-2.3,1.5),(2.3,1.0),(2.2,-1.7),(1.2,-3.0),(-1.3,-2.8),(-2.3,-.6)],.3,INK,bevel=0,at=(0,.3,0),studs=False)
for (x0,z0),(x1,z1) in zip(Z,Z[1:]):
    m=2 if abs(x1-x0)>1 else 0
    for i in range(m):
        t=(i+.5)/m; x,z=x0+(x1-x0)*t,z0+(z1-z0)*t; k.cone((x,-.1,z+.55),(x+.05,-.42,z-.45-.25*(i%2)),.25,WHITE,seg=4,smooth=False); k.cone((x+.3,-.1,z-.85),(x+.3,-.4,z+.05+.2*(i%2)),.22,WHITE,seg=4,smooth=False)
for s in (1,-1): i=len(k.parts); flat(k,[(-1.05,-.42),(.1,-.35),(1.05,.35),(.9,.62),(-.1,.32),(-.95,-.1)],-.42,INK,flip=s,at=(s*1.15,2.35)); flat(k,[(-.75,-.28),(.1,-.2),(.8,.35),(-.05,.16)],-.54,E,flip=s,at=(s*1.15,2.35))
for x,z in ((-2.05,2.4),(2.05,2.4),(0,3.35),(0,-3.6)): k.cone((x,-.2,z),(x,-.95,z),.32,GOLD,seg=5,smooth=False)
k.group(n,T(2.3,-3.1,6.2,rx=-6,rz=-6,s=.95))
# helm: sugarloaf with a beak visor
n=len(k.parts)
k.blob((2.9,2.9,3.3),A,e=.65,ev=.6,nu=16,nv=8,taper=.75)
k.slab([(-1.35,.6),(0,.15),(1.35,.6),(1.2,-.15),(0,-.6),(-1.2,-.15)],.4,INK,bevel=0,at=(0,-1.4,.15),studs=False)
for s in (1,-1): flat(k,[(-.46,-.3),(.5,.02),(.62,.42),(-.3,.12)],-1.72,E,flip=s,at=(s*.62,.22))
V=[(-1.35,-1.25,-.05),(0,-1.5,-.5),(1.35,-1.25,-.05),(1.1,-1.0,-1.7),(0,-1.5,-2.0),(-1.1,-1.0,-1.7),(0,-3.1,-1.35),(0,-.2,-.9)]
k.mesh(V,[(0,1,6),(1,2,6),(2,3,6),(3,4,6),(4,5,6),(5,0,6),(1,0,7),(2,1,7),(3,2,7),(4,3,7),(5,4,7),(0,5,7)],A3,studs=False,smooth=False)
for s in (1,-1):
    for x,z in ((.35,-.95),(.62,-1.25),(.72,-.8)): k.tube([(s*x,-1.5,z),(s*(x+.12),-2.75+x*1.45,z)],[.12,.12],INK,seg=5,studs=False,smooth=False)
    k.slab([(s*x,z) for x,z in [(0,-.35),(1.55,.2),(1.7,.75),(.9,.75),(0,.5)]][::s],.6,A3,bevel=.1,at=(0,-1.4,.55),rot=(0,0,s*12),studs=False); k.tube([(s*1.3,.1,.5),(s*2.2,.6,.9),(s*2.5,1.2,2.2)],[.42,.34,.012],GOLD,seg=5,studs=False,smooth=False)
for j,(y,z,l) in enumerate(((-.7,1.5,1.5),(0,1.6,2.0),(.7,1.4,2.2))): ribbon(k,[(0,y,z-.3),(.1,y+.4,z+l*.6),(.3,y+1.6,z+l),(.5,y+3.0,z+l*.8)],1.0,[A3,E if 0 else SLATE],side=(0,.7,1),n=4,th=.3)
k.group(n,T(0,-.6,10.9,rx=8,rz=8,s=1.2))
k.nostuds((0,-2.2,10.9),1.6); k.nostuds((2.2,-3.8,8.3),1.5); k.glow(E,C); zdone(k)
