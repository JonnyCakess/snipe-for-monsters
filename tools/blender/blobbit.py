import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S001_Blobbit',pitch=.6)
B,D,L,INK,GL,BONE='#9be15d','#4f9a2c','#c9f58f','#0d1c08','#ff4a1c','#f1ecc6'
# slumped slime: one pear-shaped lump thrown forward, puddle skirt with lobes
hb.lathe(k,[(0,.1),(2.3,.15),(2.72,.75),(2.78,1.4),(2.62,2.1),(2.38,2.8),(2.12,3.4),(1.65,3.95),(.95,4.3),(0,4.4)],B,seg=24,sy=.84)
for v in k.parts[-1].data.vertices: v.co.y+=.3-.09*v.co.z**1.4
body=Surf(k.parts[:])
hb.lathe(k,[(0,0),(3.0,0),(3.05,.22),(2.55,.5),(0,.62)],D,seg=28,sy=.88,mod=lambda a,i:1+.11*sin(rad(a*7))+.05*sin(rad(a*3+40)),at=(0,.3,0),studs=False)
# crooked jack-o-lantern grin made of interlocking shards
top=lambda t:1.95+.95*t*t+.12*t; bot=lambda t:.85+1.75*t*t+.18*t
decal(k,body,grin(1.95,top,bot,12),INK,lift=.05,rings=3)
decal(k,body,grin(1.5,lambda t:1.52+.5*t*t,lambda t:1.05+1.0*t*t,8),'#a3270c',lift=.09)
X=[-.8,-.6,-.36,-.12,.12,.36,.6,.8]
teeth(k,body,[(1.95*t,top(t)+.02) for t in X],[.42,.72,.5,.85,.55,.8,.62,.4],BONE,r=.25,out=.2,seg=4)
teeth(k,body,[(1.95*t,bot(t)-.02) for t in (-.72,-.48,-.24,0,.24,.48,.72)],[.5,.42,.62],BONE,down=False,r=.23,out=.16,seg=4)
# cut-out eyes of different size: no brows, the slant does it
E1=[(-.62,.42),(.55,-.22),(.32,-.5),(-.35,-.42)]
for x,z,s in ((-.92,3.34,1.2),(.98,3.27,.9)):
    q=[(a if x<0 else -a,b) for a,b in E1]
    decal(k,body,poly(x,z,q,s=s*1.38,sub=2),INK,lift=.05); decal(k,body,poly(x,z-.03,q,s=s*.98,sub=2),GL,lift=.1,bulge=.05)
    decal(k,body,oval(x-.1*x*s,z-.12,.15*s,.34*s,8),INK,lift=.17)
# slime crest: whipped-up horns
for x,y,l,r,b in ((-1.1,0,1.25,.42,-.35),(0,.0,1.75,.5,.25),(1.1,0,1.0,.4,.45)): k.tube([(x,y,3.75),(x*1.1,y+.1,4.1+l*.45),(x*1.1+b,y+.5,4.05+l)],[r*1.25,r*.7,.03],B,seg=7,studs=False)
# goo arms dragging it along
k.tube([(2.0,-.2,2.0),(3.1,-.7,2.15),(3.35,-1.6,1.3),(3.2,-2.1,.45)],[.75,.58,.45,.55],B,seg=9,mirror=True)
clawfoot(k,(3.15,-2.25,.36),(1.25,1.1,.7),B,INK,l=.75,r=.2)
# dark stripes over the back
for y in (.6,1.25,1.85): wrap(k,body,(0,y,1.6),[(cos(rad(a)),0,sin(rad(a))) for a in range(18,163,18)],D,r=.17,lift=.1)
k.nostuds((-.95,-2,3.3),.75); k.nostuds((.95,-2,3.3),.6)
k.glow(GL); zdone(k)
