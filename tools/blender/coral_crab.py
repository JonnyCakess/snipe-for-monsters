import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S058_Coral_Crab',pitch=.74)
B,D,DD,L,INK,GL,BONE,CO='#ff7a59','#c23a2c','#5e1624','#ffd2b0','#1f0710','#35f0ff','#fff0d8','#ff9f7a'
# a crab that stands up: tall shield of a carapace, razor coral growing out of it, one claw grown into a coral maul
prof=[(0,-3.0),(1.35,-2.85),(1.95,-1.6),(2.55,.2),(2.9,1.7),(2.6,2.7),(1.5,3.3),(0,3.5)]
hb.lathe(k,prof,B,seg=22,sy=.68,at=(0,.3,5.6),rot=(6,0,0)); body=Surf(k.parts[-1]); O=(0,.3,5.6)
# carapace rim: broken thorns all the way round
for a,l in ((-22,.9),(2,1.3),(24,1.1),(44,1.7),(63,1.2)):
    d=(cos(rad(a)),-.12,sin(rad(a))*1.15); thorns(k,body,O,[d,(-d[0],d[1],d[2])],l,.42,D,seg=5,bend=(0,-.12,.15),smooth=False)
# face: sunk between shell folds. shutter mouth: two toothed doors that slide sideways
decal(k,body,poly(0,5.0,[(-1.75,1.05),(-.8,1.25),(0,1.1),(.8,1.25),(1.75,1.05),(1.6,-.3),(1.15,-1.55),(0,-1.85),(-1.15,-1.55),(-1.6,-.3)],sub=2),INK,lift=.08,rings=3)
for s in (1,-1):
    o=[(s*1.7,1.0),(s*.55,.98),(s*.2,.72),(s*.62,.45),(s*.12,.12),(s*.6,-.15),(s*.1,-.52),(s*.55,-.8),(s*.16,-1.15),(s*.42,-1.62),(s*1.1,-1.42),(s*1.5,-.3)]
    decal(k,body,poly(-s*.0,5.0,[(x+s*.06,z) for x,z in (o if s>0 else o[::-1])]),BONE,lift=.3,bulge=.12,centre=(s*1.0,5.0))
    for z,w in ((5.45,.9),(4.75,.9),(4.1,.72)): decal(k,body,poly(s*1.2,z,[(-w*.35,.07),(w*.4,.13),(w*.4,-.05),(-w*.35,-.05)]),DD,lift=.44)
# one eye in a turret, coral brow
k.eye((0,-1.72,7.12),(2.5,1.25),GL,INK,mirror=False,slit=.13,rim=1.28,nu=18,pit=2)
for s,q in ((1,1),(-1,.82)): k.tube([(s*.05,-2.35,7.5),(s*.9,-2.3,7.95),(s*1.8,-1.7,8.65),(s*2.3,-1.2,8.65+.9*q)],[.24,.42,.36,.03],DD,seg=5,studs=False,smooth=False)
k.tube([(-1.5,-1.75,6.35),(0,-2.2,6.1),(1.5,-1.75,6.35)],[.1,.26,.1],D,seg=6,studs=False)
# coral antlers
coral(k,(1.0,.5,8.5),(.5,.12,1),1.45,.42,CO,BONE,depth=3,seed=4,flat=(0,1,.1),spread=32)
coral(k,(-.8,.6,8.6),(-.55,.15,1),1.2,.38,CO,BONE,depth=2,seed=7,flat=(0,1,.1),spread=36)
coral(k,(.1,1.9,7.4),(.1,1,.9),1.0,.34,D,BONE,depth=2,seed=9,spread=34)
# four walking legs on dagger tips
for (x0,y0),(x1,y1,z1),(x2,y2) in (((1.3,-.6),(3.0,-1.6,3.7),(3.3,-2.7)),((1.4,.8),(3.2,1.7,3.9),(3.8,2.9))):
    k.tube([(x0,y0,3.5),(x1*.72,y1*.75,3.9),(x1,y1,z1)],[.62,.6,.52],B,seg=8,mirror=True); k.cone((x1*.98,y1*.98,z1+.5),(x1*1.18,y1*1.12,z1+1.15),.34,D,seg=5,smooth=False,mirror=True)
    k.tube([(x1,y1,z1+.1),((x1+x2)/2+.18,(y1+y2)/2,1.9),(x2,y2,.02)],[.5,.42,.02],DD,seg=6,studs=False,smooth=False,mirror=True)
# small arm: scissor pincer held low
k.tube([(-2.2,-.2,6.2),(-3.5,-.5,5.7),(-3.6,-1.6,4.7)],[.55,.5,.45],B,seg=8)
k.blob((1.25,1.3,1.5),D,e=.7,nu=12,nv=6,at=(-3.6,-1.9,4.4))
for x,z in ((-4.0,3.4),(-3.2,3.6)): k.tube([(x*.5-1.8,-2.2,4.2),(x+(-.35 if x<-3.6 else .3),-2.9,3.9),(-3.62+(x+3.6)*.3,-3.3,2.7)],[.42,.36,.02],BONE,seg=5,studs=False,smooth=False)
# the maul: a claw twice the size of its owner's face
k.tube([(2.2,-.2,6.3),(3.7,-.1,6.1),(4.3,-1.2,5.6)],[.7,.7,.7],B,seg=9)
n=len(k.parts)
k.blob((3.3,2.4,3.6),D,e=.68,nu=18,nv=8,at=(0,0,0)); cl=Surf(k.parts[-1])
k.tube([(-.75,0,1.3),(-1.25,-.1,2.7),(-.75,-.2,4.1),(.15,-.3,4.9)],[.95,.85,.55,.03],D,seg=8,smooth=False)
k.tube([(1.0,0,1.2),(1.6,-.1,2.3),(1.45,-.2,3.4),(.95,-.3,4.2)],[.72,.62,.4,.03],B,seg=8,smooth=False)
for z,l in ((1.75,.7),(2.45,1.0),(3.2,.75)): k.cone((-.55,-.15,z),(-.45+l,-.25,z+.15),.28,BONE,seg=4,smooth=False)
for z,l in ((2.0,.6),(2.75,.7)): k.cone((1.15,-.15,z),(1.05-l,-.25,z+.1),.24,BONE,seg=4,smooth=False)
for a,e,l,q in ((-10,20,1.1,.36),(0,-22,1.0,.36),(25,0,1.2,.36)): p,m=cl.out((0,0,0),pit(a,e)); k.cone(tuple(p-m*.2),tuple(p+m*l),q,BONE,seg=5,smooth=False)
barnacle(k,cl,(0,0,0),[(pit(-60,20),.5,.5),(pit(-112,-24),.34,.4)],L,'#a05a48')
k.group(n,T(4.5,-1.9,5.4,rx=14,ry=8,rz=-6))
barnacle(k,body,O,[(pit(75,0),.5,.5),(pit(100,25),.4,.4)],L,'#a05a48')
k.nostuds((0,-2,6.9),1.6); k.nostuds((0,-1.6,4.9),1.7); k.glow(GL); zdone(k,spots=([L,D],.25))
