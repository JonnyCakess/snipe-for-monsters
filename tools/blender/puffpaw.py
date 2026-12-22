import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S003_Puffpaw',pitch=.66)
B,D,L,INK,GL,BONE='#ff8fb1','#b83a6a','#ffd0de','#2a0a18','#7dff5a','#fff2dc'
# puffed-up hissing furball, low and wide, on two huge mitts
k.blob((4.9,4.0,3.7),B,e=.8,ev=.8,nu=22,nv=11,at=(0,.45,2.75)); body=Surf(k.parts[-1])
# fur standing on end all round
D1=[]
for el,n,o in ((8,11,.5),(38,9,0),(68,5,.5)):
    for i in range(n):
        a=-60+300*(i+o)/n
        D1.append((cos(rad(a))*cos(rad(el)),sin(rad(a))*cos(rad(el)),sin(rad(el))))
D1=[d for d in D1 if not(d[1]<-.35 and d[2]<.75)]
thorns(k,body,(0,.45,2.75),D1,[.95,.7,.85],[.42,.36],D,seg=5,bend=(0,.35,.25),smooth=False)
# round mad eyes with pinprick slits
seye(k,body,.98,3.25,(1.15,1.05),GL,INK,tilt=-10,slit=.1,rim=1.3)
for s in (1,): k.slab([(-.1,.05),(.35,.5),(1.75,1.15),(1.45,.55),(1.6,.35),(1.0,.05),(.3,-.28)],.5,D,bevel=.08,at=(.12,-1.75,3.6),rot=(-12,0,14),studs=False,mirror=True)
# hissing mouth: narrow, tall, two sabres
decal(k,body,poly(0,1.95,[(-.95,.62),(0,.38),(.95,.62),(1.05,.1),(.7,-.75),(0,-1.0),(-.7,-.75),(-1.05,.1)],sub=2),INK,lift=.06,rings=3)
decal(k,body,oval(0,1.45,1.0,.75,10),'#e0456f',lift=.11,bulge=.08)
decal(k,body,poly(0,2.62,[(-.3,.18),(.3,.18),(0,-.22)],sub=2),INK,lift=.1,bulge=.1)
teeth(k,body,[(-.68,2.5),(.68,2.5)],[1.35],BONE,r=.24,out=.42,seg=6,curl=.16)
teeth(k,body,[(-.25,2.4),(.25,2.4)],[.35],BONE,r=.15); teeth(k,body,[(-.5,1.2),(.5,1.2)],[.6],BONE,down=False,r=.19,out=.2)
for z,dz in ((2.2,.35),(1.95,-.1)): p,n=body.at(1.35,z); k.tube([tuple(p),tuple(p+Vector((.8,-.45,dz))),tuple(p+Vector((1.7,-.35,dz*1.3-.15)))],[.07,.055,.015],INK,seg=4,studs=False,mirror=True)
# torn ears laid back
k.slab([(-.5,0),(.55,0),(.8,.9),(.55,.95),(.65,2.1),(.1,1.5),(-.3,1.6)],.38,B,bevel=.08,at=(1.45,.0,4.0),studs=True,rot=(-14,34,0),mirror=True)
k.slab([(-.22,.1),(.35,.1),(.42,1.5),(.02,1.15)],.12,D,bevel=0,at=(1.45,-.21,4.0),rot=(-14,34,0),mirror=True,studs=False)
# oversized paws: one planted, one raised to swat
def arm(P,hand,rx,c):
    i=len(k.parts); k.tube(P,[.85,.72,.8],B,seg=10)
    j=len(k.parts); k.blob((1.95,1.75,1.35),B,e=.65,nu=16,nv=8)
    for u in (-.62,0,.62): k.cone((u,-.6,.1),(u*1.35,-1.75,c),.24,INK,mid=(u*1.2,-1.25,.06),seg=6)
    k.group(j,T(*hand,rx=rx))
arm([(1.9,-.1,2.6),(2.95,-.5,2.0),(3.0,-1.2,.9)],(3.0,-1.5,.68),0,-.5)
arm([(-1.9,-.1,2.9),(-3.0,-.6,3.3),(-3.2,-1.3,4.1)],(-3.25,-1.65,4.5),-48,-.28)
# hind feet and whip tail with a spiked puff
clawfoot(k,(1.25,.6,.42),(1.35,1.9,.84),B,INK,l=.5,r=.17)
k.tube([(1.2,.8,1.6),(1.25,.8,.6)],[.85,.7],B,seg=9,mirror=True,studs=False)
k.tube([(.3,2.1,2.0),(1.0,3.2,1.9),(2.1,3.7,2.7),(2.6,3.5,3.8)],[.5,.34,.28,.3],B,seg=7,studs=False)
k.blob((1.1,1.1,1.1),D,e=1,nu=10,nv=6,at=(2.65,3.45,4.1),studs=False); tb=Surf(k.parts[-1])
thorns(k,tb,(2.65,3.45,4.1),[(1,0,.2),(-1,0,.2),(0,1,.2),(0,-1,.2),(0,0,1),(.7,.7,.8),(-.7,-.7,.8)],.6,.25,D,smooth=False)
k.glow(GL); k.nostuds((0,-1.6,2.6),1.6)
zdone(k,spots=([D],.38))
