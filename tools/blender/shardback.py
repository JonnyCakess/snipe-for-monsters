import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# armoured snapper; stone: violet slate, crystals: flat selenite swords that cross over its back, one is the guillotine in its mouth
k=zsetup('S075_Shardback',pitch=.7)
B,D,DD,L,ROCK,INK,GL,W='#d0c2ff','#9a86dd','#5b4a94','#ece5ff','#40365f','#171029','#ff6a1f','#fbf8ff'
k.blob((6.4,7.2,3.0),B,e=.78,ev=.6,nu=22,nv=9,at=(0,.9,3.1)); body=Surf(k.parts[-1]); O=(0,.9,3.0)
k.blob((6.0,6.8,1.7),ROCK,e=.75,ev=.7,nu=18,nv=5,at=(0,.9,2.0),studs=False)
# ragged slate rim round the shell
for a in range(-60,241,30): plate(k,body,O,pit(a,-4),1.9,1.5,ROCK if a%60 else DD,raise_=.5,down=(cos(rad(a)),sin(rad(a)),.1))
# crossing swords
for x,y,ang,l,w,ly in ((-.9,-.9,27,5.1,1.05,-.1),(1.0,-.3,-34,5.9,1.15,.0),(-1.1,.7,-9,6.6,1.25,.12),(1.2,1.4,22,5.6,1.1,.22),(-.9,2.0,-40,4.9,1.0,.32),(.8,2.7,-14,4.6,1.0,.5),(-.7,3.2,30,3.6,.9,.62)):
    a=Vector((x,y,3.8)); d=Vector((sin(rad(ang)),ly,cos(rad(ang)))); lath(k,a,a+d*l,w*1.25,.46,[D,B,W],side=(cos(rad(ang)),0,-sin(rad(ang))),tip=.7 if ang>0 else -.7,neck=.84)
for x,y,ang,l in ((2.2,-.6,62,2.8),(2.4,.9,68,3.2),(2.1,2.4,64,2.6)):
    for s in (1,-1): a=Vector((s*x,y,3.7)); d=Vector((s*sin(rad(ang)),.25,cos(rad(ang)))); lath(k,a,a+d*l,1.0,.36,[D,B,W],side=(cos(rad(ang)),0,-s*sin(rad(ang))),tip=.7*s)
# head: wide flat wedge, jaws like a trap
n=len(k.parts)
k.blob((4.0,3.7,2.1),B,e=.7,ev=.65,nu=20,nv=9,at=(0,-.3,.75)); hd=Surf(k.parts[-1])
k.slab([(-1.9,-.45),(-1.65,.55),(-.5,.9),(.5,.9),(1.65,.55),(1.9,-.45),(.9,-.4),(0,-.72),(-.9,-.4)],1.0,DD,bevel=.12,at=(0,-2.0,.4),rot=(-6,0,0),studs=False)          # hooked upper lip
k.blob((3.5,3.2,2.3),INK,e=.6,nu=14,nv=5,at=(0,-.3,-1.0),studs=False)
i=len(k.parts); k.blob((3.9,3.9,1.0),D,e=.6,ev=.6,nu=18,nv=6,studs=False); k.blob((3.0,3.0,.4),INK,e=.65,nu=12,nv=3,at=(0,-.25,.42),studs=False)
for x,y,l in ((.55,-1.75,.75),(1.25,-1.5,1.05),(1.6,-.8,.7)): k.cone((x,y,.25),(x*1.1,y-.2,.5+l*1.25),.36,W,seg=4,smooth=False,mirror=True)
k.group(i,T(0,-.65,-2.15,rx=17))
V=[(-1.45,.5),(1.45,.5),(1.45,-.35),(-1.45,-1.75)]; k.slab(V,.34,W,bevel=.0,at=(0,-1.75,-.35),studs=False); k.slab([(-1.45,-1.35),(1.45,.05),(1.45,-.37),(-1.45,-1.77)],.2,D,bevel=0,at=(0,-1.92,-.35),studs=False)
# eyes under slate lids, set wide
E_=[(-.72,-.08),(-.2,-.4),(.45,-.3),(.75,.3),(.2,.42),(-.4,.22)]
for s in (1,-1): 
    o=[(s*x,z) for x,z in E_][::s]; i=len(k.parts)
    for q,c,y in ((1.3,INK,0),(1.0,GL,-.12)): k.slab([(x*q,z*q) for x,z in o],.5,c,bevel=.08 if c==GL else 0,at=(0,y,0),studs=False)
    k.blob((.17,.2,.72),INK,e=1,nu=6,nv=4,at=(.02*s,-.4,0),studs=False)
    k.slab([(s*x,z) for x,z in ((-1.05,.0),(-.2,.42),(1.15,.55),(1.25,1.0),(.0,.98),(-1.0,.42))][::s],1.3,ROCK,bevel=.08,at=(0,.05,.0),studs=False)
    k.group(i,T(s*1.18,-1.72,1.45,rx=-8,rz=s*20))
lath(k,(0,-1.3,1.6),(0,-2.6,3.3),.8,.4,[DD,D,W],side=(1,0,0),tip=0)
k.group(n,T(0,-3.6,3.6,rx=3))
k.tube([(0,-1.8,2.9),(0,-3.4,3.7)],[1.7,1.5],D,seg=12,studs=False)
# squat pillar legs turned out
for x,y,s_ in ((2.5,-1.5,-.7),(2.5,3.1,.6)):
    limb(k,[(x,y,3.0,1.15),(x+1.15,y+s_*.5,2.4,1.1),(x+1.3,y+s_*.7,.9,1.0)],5,B,seg=10,mirror=True); fx,fy=x+1.3,y+s_*.7-.15
    k.blob((2.2,2.2,.9),ROCK,e=.7,nu=11,nv=4,at=(fx,fy,.45),studs=False,mirror=True)
    for u in (-.65,0,.65): lath(k,(fx+u,fy-.8,.45),(fx+u*1.5+.2,fy-1.9,.06),.55,.4,[DD,L],mirror=True,tip=0)
limb(k,[(0,4.0,2.6,1.0),(0,5.4,2.0,.7),(.4,6.5,1.9,.45)],5,D,seg=8,studs=False)
for a in (0,55,-55): lath(k,(.4,6.3,1.9),(.4+2.1*sin(rad(a)),6.6+1.5*cos(rad(a)),2.5),.7,.35,[DD,D,W],side=(cos(rad(a)),-sin(rad(a)),0),tip=0)
k.nostuds((0,-6,3.6),2.2); k.glow(GL); zdone(k,spots=([L,D],.35))
