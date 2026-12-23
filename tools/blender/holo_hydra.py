import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z15 import *
k=zsetup('S119_Holo_Hydra',pitch=.84)
H1,H2,H3,MG,W,HOT='#7df9ff','#27b9d2','#d8feff','#ff2bd6','#e6ebee','#ff7a1f'
# a crashed projector crawls about and throws snake heads: four of light, cut into scan lines, and one of steel that is real
k.tube([(0,.6,1.0),(0,.6,1.7),(0,.6,2.6),(0,.6,3.1)],[3.0,3.7,3.6,2.7],IRON2,seg=9,studs=False,smooth=False)
for i,(a,c) in enumerate(((-62,H2),(-20,RUST2),(22,H1),(62,H2),(100,DULL),(140,H1),(182,RUST),(222,H2))):
    u=Vector((cos(rad(a)),sin(rad(a)),0)); panel(k,Matrix.Translation(Vector((0,.6,2.15))+u*3.55)@T(rz=a+90)@T(rx=-6+(i%3)*5,ry=(4,-7,2)[i%3]),[(-1.2,-.95),(1.15,-.8),(1.1,.95),(.2,.75),(-1.05,1.0)],.42,c,riv=((-.85,.65),) if i%2 else (),rr=.15)
k.tube([(0,.6,3.0),(0,.6,3.35)],[2.2,2.0],TAR,seg=9,studs=False,smooth=False); k.tube([(0,.6,3.3),(0,.6,3.45)],[1.5,1.4],H3,seg=9,studs=False,smooth=False)
# claw feet, bent under the weight
for s,y,yaw in ((1,-1.8,-50),(-1,-1.6,-130),(1,3.0,42),(-1,3.2,138)):
    a=Vector((s*2.6,y*.55+.6,1.7)); b=Vector((s*4.3,y*1.15,2.5)); c=Vector((s*4.9,y*1.45,.4)); k.tube([a,b],[.5,.42],TAR,seg=6,studs=False,smooth=False); bolt(k,b,(s*.3,-1,0),.52,.9,(RUST,DULL)[s>0],INK); piston(k,b,c,.36,IRON2,seg=6)
    for d in (-42,0,42): u=Vector((cos(rad(yaw+d)),sin(rad(yaw+d)),0)); k.tube([c-u*.1,c+u*.8+Vector((0,0,.2)),c+u*1.5-Vector((0,0,.37))],[.28,.22,.015],W,seg=4,studs=False,smooth=False)
# dead screens for wings
for s in (1,-1):
    i=len(k.parts); O=[(0,-1.0),(2.4,-1.2),(4.0,-.5),(3.3,.0),(4.3,.7),(2.6,1.3),(0,1.1)] if s>0 else [(0,-1.0),(2.0,-1.3),(2.6,-.4),(3.6,-.2),(3.0,1.2),(0,1.1)]
    k.slab([(s*x,z) for x,z in O][::s],.3,TAR,bevel=0,studs=False)
    for x in (.8,1.6,2.4): neon(k,[(s*x,-.17,-.95),(s*x,-.17,.95)],.06,H2)
    neon(k,[(s*.1,-.17,.05),(s*3.0,-.17,.05)],.06,H2); neon(k,[(s*.1,-.17,1.0),(s*2.5,-.17,1.15)],.09,MG)
    k.group(i,T(s*2.6,2.9,3.5,rx=-38,ry=-s*22,rz=s*18))
# necks of light: a wire with rings round it
def neck(P,r,n=7,s=1.0,c0=0):
    p=curve(P,n); k.tube(p,[.26]*len(p),INK,seg=5,studs=False)
    for i in range(1,n):
        t=(p[i+1]-p[i-1]).normalized(); q=r*(1.15-.35*i/n); off=Vector((.22,0,0)) if i%4==2 else Vector((0,0,0)); k.tube([p[i]-t*.17+off,p[i]+t*.17+off],[q,q],MG if i%4==2 else (H1,H2)[(i+c0)%2],seg=7,studs=False,smooth=False)
def wedge(w,back,snout,tip=.22): return [(-w*.55,back),(-w,back*.35),(-w*.92,-.45),(-tip,snout),(tip,snout),(w*.92,-.45),(w,back*.35),(w*.55,back)]
def holo(M,open_=1.0,seed=0,horn=1):
    """snake head in slices; one slice has slipped and shows its false colour"""
    i=len(k.parts); q=random.Random(seed); g=q.choice((1,2))
    up=[(.12,wedge(1.12,1.15,-2.75)),(.42,wedge(1.25,1.3,-2.6,.3)),(.72,wedge(1.25,1.3,-2.2,.38)),(1.02,wedge(1.15,1.2,-1.25,.6)),(1.32,wedge(.85,1.0,-.55,.45))]
    for j,(z,O) in enumerate(up):
        if j==g: O=[(x+.28,y) for x,y in O]
        slices(k,[(z,O)],[MG if j==g else (H3,H1)[j%2]],th=.2,studs=j==4,only=('+z',))
    lo=[(-.18-.75*open_,wedge(.95,1.0,-2.15)),(-.48-.75*open_,wedge(.8,.9,-1.75))]
    slices(k,lo,[H1,H2],th=.24)
    k.blob((1.5,1.7,2.3+.5*open_),INK,e=.8,nu=8,nv=4,at=(0,.25,.1-.4*open_),studs=False)
    for s in (1,-1):
        for x,y,l in ((.98,-.5,.6),(.72,-1.35,1.0),(.42,-2.2,.75)): shard(k,(s*x,y,.05),(s*x*1.05,y-.12,-l),.2,.18,H3,n=(s*.7,-.7,0))
        for x,y,l in ((.6,-1.1,.6),(.3,-1.9,.75)): shard(k,(s*x,y,lo[0][0]+.05),(s*x,y-.15,lo[0][0]+l),.17,.16,H3,n=(s*.7,-.7,0))
        k.slab([(s*x,z) for x,z in ((-.7,-.38),(.75,.12),(.95,.7),(-.55,.0))][::s],.34,INK,bevel=0,at=(s*.86,-1.28,.92),rot=(0,0,s*38),studs=False); k.slab([(s*x,z) for x,z in ((-.52,-.22),(.62,.16),(.72,.46),(-.4,.02))][::s],.2,HOT,bevel=0,at=(s*.93,-1.42,.92),rot=(0,0,s*38),studs=False)
        if horn: shard(k,(s*.7,.4,1.3),(s*(1.3+.3*(s>0)),1.5,2.1+.5*(s>0)),.26,.2,H3,n=(0,-.5,1))
    k.group(i,M)
hs=[((3.0,-.4,3.2),(5.0,-.2,5.0),(6.6,-1.4,4.7),T(7.0,-2.3,4.6,rx=6,rz=24,ry=6,s=1.08),1.0),((-3.0,-.2,3.2),(-5.2,.3,5.6),(-6.4,-1.0,5.6),T(-6.8,-1.9,5.6,rx=8,rz=-22,ry=-8,s=1.08),1.2),
    ((1.8,-1.8,2.6),(3.6,-3.6,3.4),(3.7,-5.0,2.7),T(3.9,-5.8,2.6,rx=0,rz=14,ry=8,s=.95),.9),((-1.8,-1.8,2.6),(-3.4,-3.7,3.5),(-3.9,-5.0,2.7),T(-4.1,-5.7,2.6,rx=-3,rz=-18,ry=-6,s=.95),1.1)]
for i,(a,b,c,M,o) in enumerate(hs): neck([(a[0]*.6,a[1]*.6+.4,3.0),a,b,c],.8-.08*(i>1),n=7,c0=i); holo(M,o,seed=i+2)
# the real one: rusted steel, the lens burns in its throat, half a dish for a hood
Pn=curve([(0,.6,3.2),(0,1.9,4.2),(0,1.2,5.6),(0,-.6,6.0)],7); k.tube(Pn,[.85,.8,.78,.74,.72,.7,.7,.7],TAR,seg=8,studs=False)
for i in (1,2,3,4,5): t=(Pn[i+1]-Pn[i-1]).normalized(); k.tube([Pn[i]-t*.2,Pn[i]+t*.2],[1.12-.03*i]*2,(DULL,RUST,H2)[i%3],seg=8,studs=False,smooth=False)
i=len(k.parts); hb.lathe(k,[(.4,-.1),(1.6,.25),(2.75,1.0),(2.75,1.2),(1.6,.5),(.4,.2)],DULL,seg=9,a0=-32,a1=212,loop=True,studs=True,smooth=False,mod=lambda a,j:1+(.12 if int((a+32)/27)%2 else -.1)*(j in (2,3))); k.parts[-1].data.materials[0]=k.mat(H1); tone(k,k.parts[-1],RUST,lambda c,nn: c.x<-1.2 and c.y>.4)
for a in (15,60,105,150): neon(k,[(.5*cos(rad(a)),.5*sin(rad(a)),.25),(2.6*cos(rad(a)),2.6*sin(rad(a)),1.2)],.09,TAR)
k.group(i,Matrix.Translation((0,.4,6.2))@orient((0,-1,.12)))
n=len(k.parts)
k.box((2.9,2.6,1.7),DULL,bevel=.3,at=(0,0,.75)); k.slab([(-1.1,-.5),(-.9,.5),(.9,.5),(1.1,-.5)],2.4,H2,bevel=.12,at=(0,-1.6,.5),only=('+z','+x','-x')); k.box((1.9,1.6,1.9),INK,bevel=0,at=(0,-.2,-.6),studs=False)
k.tube([(0,-.9,-.45),(0,-1.25,-.45)],[.78,.78],IRON2,seg=9,studs=False,smooth=False); k.tube([(0,-1.2,-.45),(0,-1.36,-.45)],[.58,.5],H3,seg=9,studs=False,smooth=False)
for x,y,l,w in ((-.95,-2.55,1.7,.26),(-.35,-2.7,.7,.2),(.3,-2.7,.85,.2),(.95,-2.55,1.35,.26),(-1.1,-1.5,.8,.22),(1.1,-1.5,.95,.22)): shard(k,(x,y,.1),(x*1.02,y-.1,-l),w,.26,W)
i=len(k.parts); k.slab([(-1.15,-.3),(-1.0,.25),(1.0,.25),(1.15,-.3)],3.1,RUST2,bevel=.1,at=(0,-1.0,0),only=('+x','-x')); 
for x,y,l in ((-.9,-2.35,1.1),(-.3,-2.45,.6),(.35,-2.45,.7),(.9,-2.35,1.3)): shard(k,(x,y,.15),(x,y-.15,.2+l),.22,.24,W)
k.group(i,T(0,.3,-1.45,rx=24))
for s in (1,-1):
    k.eye((s*.98,-1.22,1.12),(1.1,.55),HOT,INK,yaw=s*24,tilt=-s*24,mirror=False,nu=8,slit=.16)
    k.slab([(s*x,z) for x,z in ((-.9,-.45),(.4,-.05),(1.5,.9),(.3,.55),(-.85,.05))][::s],.9,(RUST,IRON2)[s<0],bevel=.06,at=(s*.95,-1.2,1.62),rot=(-8,0,s*14),studs=False)
    piston(k,(s*1.55,.3,.8),(s*1.35,-1.5,-1.5),.2,DULL,W,seg=5)
k.group(n,T(0,-1.8,6.5,rx=8,ry=5,rz=-5))
# leads it tore out of the wall
for P in ([(-1.5,3.8,1.8),(-2.4,5.4,1.6),(-1.6,6.6,.3),(-3.0,7.6,.25)],[(1.0,4.0,1.8),(1.4,5.6,1.8),(2.6,6.4,.3),(2.0,7.6,.25)]): cable(k,P,.2,(TAR,RUST)[P[0][0]>0],n=7); e=Vector(P[-1]); d=(e-Vector(P[-2])).normalized(); k.tube([e-d*.1,e+d*.7],[.38,.34],TAR,seg=6,studs=False,smooth=False); [k.tube([e+d*.6+Vector((x,0,0)),e+d*1.2+Vector((x,0,0))],[.08,.07],W,seg=4,studs=False,smooth=False) for x in (-.15,.15)]
k.nostuds((0,-4.4,7.3),1.5); k.glow(HOT,MG); zdone(k)
