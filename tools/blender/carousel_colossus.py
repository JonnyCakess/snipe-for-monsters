import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_b import *
k=Kit('S088_Carousel Colossus',pitch=.66,stud_seg=7)
G,GD,RED,WH,INK,EYE,BONE='#ffc21a','#5a300a','#d8202c','#fff1dc','#1a0a10','#ff4a1c','#f0e2b6'
# legs: striped, bent, with clawed hooves
k.tube([(1.35,.1,2.6),(1.85,-.15,1.75),(1.75,.1,.9),(1.75,.05,.35)],[.95,.82,.66,.8],G,seg=12,mirror=True)
k.tube([(1.84,-.13,1.72),(1.78,.03,1.28)],[.95,.86],RED,seg=12,studs=False,mirror=True)
k.blob((1.75,1.9,.85),G,e=.55,nu=14,nv=6,at=(1.8,-.2,.42),mirror=True)
for dx in(-.5,0,.5): cone(k,(1.8+dx,-.95,.4),(1.8+dx*1.25,-1.75,.05),.27,INK,mid=(1.8+dx*1.15,-1.45,.38),mirror=True)
# deck = lower jaw
lathe(k,[(1.3,2.05),(2.7,2.35),(3.3,2.75)],RED,seg=24,studs=False)
lathe(k,[(3.0,2.6),(3.42,2.68),(3.42,3.42),(3.2,3.52),(0,3.52)],G,seg=24)
for i in range(9):
    a=-150+15*i; l=(.9,.55,1.15,.6,.8,.55,1.2,.6,.95)[i]
    cone(k,pol(3.1,a,3.4),pol(3.28,a+3,3.4+l),.27,BONE)
# dark inside with the beast's head pushing out
lathe(k,[(2.35,3.4),(2.45,6.95)],INK,seg=14,studs=False)
k.blob((3.7,2.4,2.9),GD,e=.5,ev=.55,nu=18,nv=8,taper=1.1,at=(0,-1.4,5.1),studs=False)
for x,z,w,h in((0,5.75,1.5,1.0),(-1.0,4.72,1.25,.85),(1.0,4.72,1.25,.85)):
    r=(0,(-20 if x>0 else 20 if x<0 else 0),0); y=-2.52 if x==0 else -2.42
    k.blob((w,.5,h),INK,e=.9,nu=12,nv=4,at=(x,y,z),rot=r,studs=False)
    k.blob((w*.8,.4,h*.66),EYE,e=.95,nu=12,nv=4,at=(x,y-.14,z-.03),rot=r,studs=False)
    k.blob((w*.42,.3,h*.42),'#ffd23a',e=.95,nu=10,nv=4,at=(x,y-.23,z-.03),rot=r,studs=False)
    k.blob((.13,.2,h*.55),INK,e=1,nu=6,nv=4,at=(x*.98,y-.32,z-.03),studs=False)
k.box((1.5,.75,.42),G,bevel=.1,at=(.72,-2.55,6.5),rot=(0,-24,0),mirror=True,studs=False)
k.box((1.45,.7,.36),G,bevel=.1,at=(1.05,-2.45,5.32),rot=(0,-24,0),mirror=True,studs=False)
# canopy: striped wedges, one torn away, knocked askew
T=(-6,7,0); C=(0,.05,6.8)
P=[(0,.0),(3.75,.0),(3.85,.35),(2.1,1.35),(.45,2.75),(0,2.75)]
for i in range(12):
    if i==9: continue
    lathe(k,P,RED if i%2 else WH,seg=2,a0=i*30-15,a1=i*30+15,loop=True,at=C,rot=T,smooth=False)
lathe(k,[(1.9,.1),(1.5,1.3),(.3,2.4)],INK,seg=10,at=C,rot=T,studs=False)
from mathutils import Euler
M=Euler([rad(a) for a in T]).to_matrix(); q=lambda p: tuple(M@Vector(p)+Vector(C))
k.tube([q(pol(3.8,15*i+262.5,.12)) for i in range(25)][3:23],[.24]*20,G,seg=5,studs=False)
for i in range(18):
    a=-90+20*i+10
    if i in(0,17): continue
    k.blob((.42,.42,.42),'#fff27a' if i%5 else '#4a3a3a',e=1,nu=5,nv=4,at=q(pol(4.02,a,.14)),studs=False)
for i in range(12):   # valance = upper fangs
    a=-172+15*i; l=(.7,1.2,.8,1.5,.75,1.0,.7,1.55,.85,1.25,.8,.7)[i]
    cone(k,q(pol(3.45,a,.1)),q(pol(3.3,a,-l)),.36,BONE)
cone(k,q((0,0,2.6)),q((.9,-.1,4.1)),.42,G,mid=q((.1,0,3.5)),seg=8)
k.blob((.8,.8,.6),G,e=.9,nu=10,nv=6,at=q((0,0,2.85)),studs=False)
# brass poles, two of them bent open
for a in(-20,200,35,145,90):
    k.tube([pol(3.0,a,3.4),pol(3.0,a,6.95)],[.2,.2],G,seg=6,studs=False)
k.tube([(1.75,-2.5,3.4),(2.45,-2.75,4.6),(2.2,-2.7,5.9),(2.0,-2.5,7.0)],[.18]*4,G,seg=6,studs=False,mirror=True)
# long arms from between the poles, gripping claws
k.tube([(2.0,-.4,5.0),(3.6,-.3,5.2),(4.5,-.9,4.2),(4.35,-1.9,3.2)],[.7,.62,.52,.6],G,seg=12,mirror=True)
k.tube([(4.05,-.6,4.75),(4.42,-.85,4.32)],[.72,.7],RED,seg=12,studs=False,mirror=True)
k.blob((1.25,1.3,1.0),G,e=.5,nu=12,nv=6,at=(4.35,-2.1,2.9),mirror=True)
for dx in(-.45,0,.45): cone(k,(4.35+dx,-2.6,2.85),(4.25+dx*1.2,-3.25,1.65),.23,INK,mid=(4.35+dx*1.2,-3.2,2.55),mirror=True)
# broken carousel horses behind, tail of ribbons
for s in(1,-1):
    x=2.75*s
    k.blob((.95,1.7,.95),WH,e=.75,nu=8,nv=6,at=(x,1.55,4.7),rot=(-14,0,0),studs=False)
    k.tube([(x,.95,4.9),(x*1.03,.55,5.5),(x*1.05,.1,5.45),(x*1.06,-.35,5.1)],[.42,.36,.36,.24],WH,seg=8,studs=False)
    k.blob((.62,.2,.2),EYE,e=1,nu=8,nv=4,at=(x*1.05,.12,5.55),studs=False)
    for y in(1.0,2.1): cone(k,(x,y,4.4),(x*1.02,y-.55,3.6),.2,WH,tip=.12)
for i,(c,x) in enumerate(((RED,-.5),(WH,0),(RED,.5))):
    k.tube([(x*.5,2.6,3.0),(x*1.2,3.7,3.3),(x*2,4.3,2.2),(x*2.6,4.1,1.0),(x*3,4.6,.5)],[.4,.36,.32,.22,.02],c,seg=8,studs=False)
glow(k,[[(-3.0,2.8),(-2.6,3.0),(-2.5,2.75),(-2.0,3.15)],[(1.0,3.3),(1.3,3.0),(1.1,2.85),(1.6,2.7)]],INK,r=.07)
k.nostuds((0,-2.7,4.95),1.9)
done(k)
