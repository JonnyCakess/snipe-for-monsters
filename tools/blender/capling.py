import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S009_Capling',pitch=.6)
B,D,CR,INK,GL,BONE='#d9a066','#8a5428','#f8e6c0','#1e1008','#9dff2e','#f3e8cc'
# tick-crab: the cap is a carapace, tipped back so that the face glares out of the dark under the brim
n=len(k.parts)
rim=lambda a,i:1+(.035*sin(rad(a*9)) if 3<i<8 else 0)-(.1 if 3<i<8 and abs((a-300+180)%360-180)<8 else 0)
hb.lathe(k,[(0,2.35),(1.1,2.25),(2.1,1.9),(2.85,1.3),(3.3,.6),(3.4,.1),(3.2,-.2),(2.8,0),(0,.25)],B,seg=27,sy=.95,mod=rim); cap=Surf(k.parts[-1])
hb.lathe(k,[(0,-.05),(2.75,-.1),(2.9,.15),(0,.3)],INK,seg=20,sy=.95,studs=False)
for i in range(18): a=rad(20*i+10); k.tube([(cos(a)*1.2,sin(a)*1.14,-.12),(cos(a)*2.85,sin(a)*2.7,-.1)],[.1,.14],CR,seg=4,studs=False)
for a,e,r in ((-62,38,.55),(-128,30,.42),(-95,62,.36),(5,34,.5),(55,45,.62),(118,32,.5),(172,46,.58),(-25,66,.3)):
    d=(cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e))); patch(k,cap,(0,0,-.3),d,oval(0,0,2*r,1.8*r,9),CR,lift=.09,bulge=.06)
for x,y,l in ((0,-.5,.8),(0,.6,1.1),(0,1.6,.9)): p,m=cap.out((0,y,0),(0,.1,1)); k.cone(tuple(p-m*.1),(x,y+.55,p.z+l),.34,D,seg=5,smooth=False)
k.group(n,T(0,.45,2.8,rx=-17))
# body, face
k.blob((4.2,4.4,2.0),D,e=.8,nu=18,nv=7,at=(0,.4,1.95),studs=False); k.blob((3.4,3.6,.8),CR,e=.8,nu=16,nv=5,at=(0,.3,1.0),studs=False)
k.blob((3.5,2.2,1.9),D,e=.75,ev=.8,nu=20,nv=9,at=(0,-1.75,2.05),studs=False); hd=Surf(k.parts[-1])
E1=[(-.72,.42),(-.1,.14),(.62,-.26),(.3,-.44),(-.35,-.36),(-.7,-.02)]
decal(k,hd,poly(-.82,2.36,E1,s=1.12,sub=2),INK,lift=.05,mirror=True); decal(k,hd,poly(-.82,2.34,E1,s=.82,sub=2),GL,lift=.1,bulge=.06,mirror=True); decal(k,hd,oval(-.74,2.3,.12,.36,8),INK,lift=.2,mirror=True)
decal(k,hd,[(-.75,1.72),(0,1.95),(.75,1.72),(.55,1.2),(-.55,1.2)],INK,lift=.05)
teeth(k,hd,[(-.5,1.74),(-.18,1.84),(.18,1.84),(.5,1.74)],[.5,.34,.34,.5],BONE,r=.14,out=.12)
# serrated pincer jaws that close sideways
k.tube([(1.05,-2.0,1.35),(2.15,-3.0,1.4),(2.2,-4.1,1.2),(1.35,-4.95,1.05),(.3,-5.2,1.0)],[.5,.55,.46,.3,.03],D,seg=7,mirror=True,studs=False)
for x,y,l in ((1.8,-3.3,.8),(1.75,-3.95,1.0),(1.3,-4.5,.7),(.85,-4.8,.5)): k.cone((x+.1,y,1.45),(x-l*.85,y+.12,1.65),.24,BONE,seg=5,mirror=True)
# six stabbing legs, knees over the brim
for s,q,f in (((1.5,-1.1,2.0),(3.5,-2.1,3.0),(4.3,-3.1,0)),((1.8,.3,2.0),(4.15,.35,3.2),(5.2,.2,0)),((1.5,1.6,2.0),(3.5,2.9,3.0),(4.3,4.2,0))):
    s,q,f=map(Vector,(s,q,f)); m=q.lerp(f,.55)+Vector((.15,0,0)); k.tube([s,q],[.5,.44],D,seg=7,mirror=True,studs=False); k.tube([q+(q-m)*.12,q.lerp(m,.4),m],[.4,.52,.34],B,seg=8,mirror=True)
    k.cone(tuple(m+(q-m)*.12),tuple(f),.3,INK,seg=6,mirror=True); k.cone(tuple(q),tuple(q+Vector((.3,0,1.0))),.28,BONE,seg=5,mirror=True)
k.nostuds((0,-3,2.2),1.0); k.glow(GL); zdone(k)
