import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S026_Bogsnort',pitch=.81)
B,D,DD,L,MUD,INK,GL,BONE='#74b856','#3c6f2c','#23451c','#a5d47f','#6b4a2b','#101c0a','#ffe02e','#f2e8c8'
# bog bull-hippo: a barrel on pillars, head hung low, all muzzle and jowls
k.blob((5.0,6.4,4.3),B,e=.75,ev=.7,nu=18,nv=8,at=(0,2.0,3.9),rot=(6,0,0)); body=Surf(k.parts[-1]); O=(0,2.0,3.9)
for y in (1.4,2.6,3.8): wrap(k,body,(0,y,3.9),[(cos(rad(a)),0,sin(rad(a))) for a in (-15,20,60)],DD,r=.26,lift=.4,mirror=True)
k.blob((4.5,5.6,1.7),MUD,e=.75,nu=14,nv=5,at=(0,1.9,2.25),studs=False)
n=len(k.parts)
k.blob((3.5,3.0,2.7),B,e=.75,nu=16,nv=7,at=(0,.2,.4))
k.blob((4.5,2.9,2.1),B,e=.7,ev=.75,nu=20,nv=8,at=(0,-2.0,.05),rot=(-4,0,0)); mz=Surf(k.parts[-1])
# jowls: the mouth is the arch between them
limb(k,[(1.6,-1.2,.2,1.0),(1.75,-2.2,-.75,1.0),(1.8,-2.5,-1.75,.75),(1.75,-2.6,-2.55,.12)],7,B,seg=10,mirror=True)
k.blob((3.0,2.4,2.6),INK,e=.7,nu=12,nv=6,at=(0,-1.5,-1.2),studs=False)
k.blob((2.9,2.8,.8),D,e=.65,nu=14,nv=5,at=(0,-1.9,-2.25),rot=(8,0,0),studs=False)
k.blob((1.3,1.6,.45),'#c4506a',e=.8,nu=10,nv=4,at=(0,-2.2,-1.85),rot=(8,0,0),studs=False)
k.tube([(.72,-2.9,-2.1),(1.0,-3.5,-1.4),(1.0,-3.65,-.5),(.78,-3.6,.15)],[.42,.4,.3,.02],BONE,seg=7,studs=False,mirror=True)
for x,l in ((-.3,.55),(.3,.45)): k.cone((x,-3.1,-2.05),(x,-3.3,-1.75+l),.2,BONE,seg=5)
for x,l in ((0,.6),(.5,.85),(.95,.55)): p,m=mz.out((0,-2.0,.05),(x*.5,-1,-.75)); k.cone((x,p.y+.12,p.z+.1),(x*1.03,p.y-.05,p.z-l),.23,BONE,seg=5,mirror=x>0)
# flared nostrils, running
for s in (1,-1):
    k.tube([(.85*s,-2.7,.35),(1.05*s,-3.25,.6),(1.2*s,-3.62,.72)],[.52,.5,.58],D,seg=10,studs=False); k.tube([(1.17*s,-3.5,.69),(1.23*s,-3.7,.75)],[.4,.4],INK,seg=10,studs=False)
limb(k,[(1.25,-3.7,.5,.2),(1.4,-3.85,-.1,.16),(1.45,-3.8,-.7,.25),(1.45,-3.8,-1.0,.04)],5,'#c6f04e',seg=6,studs=False); limb(k,[(-1.25,-3.7,.5,.2),(-1.4,-3.82,.0,.22),(-1.4,-3.82,-.3,.04)],3,'#c6f04e',seg=6,studs=False)
# close-set eyes on a bony shelf
k.blob((1.5,1.4,1.4),B,e=.85,nu=11,nv=5,at=(.95,-.75,1.65),mirror=True,studs=False)
k.eye((.98,-1.38,1.7),(1.1,.7),GL,INK,yaw=10,tilt=-18,slit=.16)
k.slab([(0,-.25),(.6,.1),(1.9,.75),(2.3,1.25),(1.2,1.0),(0,.42)],1.2,DD,bevel=.12,at=(.02,-1.35,1.95),rot=(-10,0,6),mirror=True,studs=False)
leaf(k,[(1.5,.2,1.5),(2.6,.4,1.8),(3.4,.5,1.1)],1.1,D,side=(0,.6,.8),nv=4,cup=.25,mirror=True,studs=False)
# cattails for horns
for s,q in ((1,1),(-1,.8)):
    k.tube([(1.2*s,.4,1.4),(1.7*s,.3,2.8),(2.4*s,-.1,3.7*q)],[.16,.13,.1],D,seg=5,studs=False)
    a=Vector((2.4*s,-.1,3.7*q)); d=Vector((.45*s,-.25,1)).normalized(); k.tube([a-d*.1,a+d*.15,a+d*1.3,a+d*1.5],[.1,.38,.38,.12],MUD,seg=8,studs=False); k.cone(tuple(a+d*1.45),tuple(a+d*2.1),.1,D,seg=4)
k.group(n,T(0,-1.6,4.15,rx=6))
# muddy neck roll, reeds on the back
limb(k,[(-2.2,-.7,3.4,.4),(-1.7,-.9,5.2,.65),(0,-.9,5.95,.75),(1.7,-.9,5.2,.65),(2.2,-.7,3.4,.4)],8,D,seg=8,studs=False)
for x,y,l,b in ((.5,1.2,2.0,.4),(-.6,1.8,2.5,-.5),(.3,2.8,1.9,.3),(-.9,3.2,1.5,-.6)): z=body.out(O,(x,y-2.0,2))[0].z; leaf(k,[(x,y,z-.3),(x+b*.4,y+.2,z+l*.6),(x+b*1.4,y+.8,z+l)],.7,DD if x>0 else L,side=(.7,.7,0),nv=3,cup=.2,studs=False,shape=lambda v:(1-v)**.6)
for a,e,r in ((-20,30,.5),(30,12,.42),(200,35,.46),(150,8,.5),(75,20,.55),(110,44,.4)): patch(k,body,O,pit(a,e),oval(0,0,2*r,1.7*r,8),L,lift=.08,bulge=.1)
# pillar legs caked in mud
for x,y in ((1.75,-.1),(1.75,4.0)):
    k.tube([(x-.2,y,3.6),(x+.15,y,2.2),(x+.1,y,.9)],[1.25,.98,.86],B,seg=10,mirror=True)
    k.tube([(x+.1,y,1.55),(x+.1,y,1.2),(x+.12,y-.05,.15)],[.9,1.0,1.18],MUD,seg=10,mirror=True)
    for u in (-.62,0,.62): k.box((.55,.8,.62),INK,bevel=0,at=(x+.12+u,y-1.0+abs(u)*.25,.35),studs=False,mirror=True)
for x,y,l in ((1.2,1.2,.9),(-.9,2.2,1.1)): drip(k,(x,y,1.7),l,.3,MUD,seg=5)
limb(k,[(0,5.0,4.6,.35),(.3,5.9,4.7,.2),(.9,6.3,3.9,.14)],4,D,seg=5,studs=False)
for a,b in ((.2,.5),(1.0,.9),(1.7,.3)): k.cone((.85,6.25,4.0),(a,6.4+b*.5,2.5+b*.3),.22,DD,seg=4)
k.nostuds((0,-4.6,4.3),1.9); k.glow(GL); zdone(k)
