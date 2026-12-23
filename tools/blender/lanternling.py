import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z14 import *
# crooked branch that hangs a paper lantern where its head should be; the lantern has torn open into a mouth
k=zsetup('S106_Lanternling',pitch=.9)
B,D,DD,INK,GL,F0,F1,W,GO='#ff6b4a','#d23a26','#7c1a1c','#1b0c0e','#ffe93a','#fff6b0','#ffb02e','#f3e2b8','#d9a03a'
C=Vector((0,-1.3,8.6))
P,Q=bark(k,[(0,2.3,4.6,1.05),(.3,3.0,7.0,1.0),(-.2,2.9,10.0,.85),(0,2.0,13.4,.78),(0,.3,14.9,.62),(0,-1.3,14.2,.42)],10,BARK,seg=8)
k.tube([P[-1],C+Vector((0,0,3.6))],[.14,.14],GO,seg=5,studs=False)
for i,(x,y,z) in ((3,(-1.3,.9,1.0)),(5,(1.1,1.0,1.1)),(7,(-.8,.6,1.6)),(8,(.7,.3,1.5))): p=P[i]; k.tube([p,p+Vector((x,y,z))*.55+Vector((0,0,.2)),p+Vector((x,y,z))],[.36,.25,.015],BARK,seg=5,studs=False,smooth=False)
blossom(k,T(-.8,.1,15.0,rx=-25,rz=-15),.75,['#ffb7d5','#ffe6f0'],DD); blossom(k,T(.9,.9,14.5,rx=-10,rz=30),.6,['#ffb7d5','#ffe6f0'],DD)
def skin(rows,col):                                                       # paper bands between dark bamboo hoops
    pr=[]
    for r,z in rows: pr+=[(r-.13,z-.07),(r-.13,z+.07)] if 0 else [(r,z)]
    return pr
# upper half
n=len(k.parts); G=14
R_=[(3.3,0),(3.4,1.05),(3.0,2.05),(2.0,2.95)]
hb.lathe(k,[(2.9,-.05)]+R_,B,seg=G,smooth=False); up=Surf(k.parts[-1]); UP=k.parts[-1]; UP['studs']=False
for r,z in R_[1:3]: hb.lathe(k,[(r-.15,z-.13),(r+.1,z),(r-.15,z+.13)],DD,seg=G,loop=True,studs=False,smooth=False)
hb.lathe(k,[(0,2.85),(2.15,2.85),(2.1,3.3),(1.3,3.6),(0,3.65)],INK,seg=12,studs=False,smooth=False); hb.lathe(k,[(2.08,2.98),(2.26,3.08),(2.08,3.2)],GO,seg=12,loop=True,studs=False)
handstuds(k,UP,test=lambda c,m:not(c.y<-1.5 and abs(c.x)<2.7 and c.z<2.4) and c.z>.1,mn=.8)
E_=[(-1,-.3),(-.55,-.72),(.1,-.5),(.5,-.62),(1.05,.45),(.45,.35),(.05,.6),(-.35,.18)]
for s in (1,-1):
    o=[(s*x,z) for x,z in E_][::s]; j=1 if s>0 else 1.12
    decal(k,up,poly(s*1.35,1.22,o,s*10,1.22*j,2),INK,lift=.13,rings=2); decal(k,up,poly(s*1.35,1.2,o,s*10,.88*j,2),GL,lift=.21,bulge=.08,rings=2); decal(k,up,oval(s*1.3,1.2,.2,.95,7),INK,lift=.36)
hb.lathe(k,[(3.2,-.28),(3.55,-.14),(3.55,.12),(3.2,.2)],INK,seg=G,loop=True,studs=False,smooth=False)
hb.lathe(k,[(0,-.12),(3.25,-.12),(3.1,.1),(0,.1)],'#3a0d10',seg=G,studs=False)
for i in range(15):
    a=-90+(i-7)*17; l=(1.3,.8,1.7,.7,1.1)[i%5]; c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*3.3,s*3.3,-.05),(c*3.35,s*3.35,-l*.5),(c*(3.05),s*3.05,-l-.1)],[.26,.2,.012],W,seg=4,studs=False,smooth=False)
k.group(n,T(*C,rx=-14))
# lower half, hinged at the back
n=len(k.parts)
L_=[(3.3,0),(3.1,-.9),(2.5,-1.7),(1.6,-2.2)]
hb.lathe(k,L_+[(1.3,-2.25)],B,seg=G,smooth=False); k.parts[-1]['studs']=False; handstuds(k,k.parts[-1],test=lambda c,m:c.z>-2.15,mn=.7)
for r,z in L_[1:3]: hb.lathe(k,[(r-.15,z-.13),(r+.1,z),(r-.15,z+.13)],DD,seg=G,loop=True,studs=False,smooth=False)
hb.lathe(k,[(0,-2.75),(1.2,-2.75),(1.8,-2.5),(1.8,-2.15),(0,-2.1)],INK,seg=12,studs=False,smooth=False)
hb.lathe(k,[(3.15,-.2),(3.5,-.12),(3.5,.14),(3.15,.24)],INK,seg=G,loop=True,studs=False,smooth=False)
hb.lathe(k,[(0,-.1),(3.2,-.1),(3.15,.1),(0,.12)],'#3a0d10',seg=G,studs=False)
for i in range(13):
    a=-90+(i-6)*19; l=(.9,1.5,.7,1.2)[i%4]; c,s=cos(rad(a)),sin(rad(a)); k.tube([(c*3.28,s*3.28,.05),(c*3.4,s*3.4,l*.5),(c*3.1,s*3.1,l+.1)],[.26,.2,.012],W,seg=4,studs=False,smooth=False)
for x,y,h,r in ((0,-1.6,3.0,1.15),(-1.6,-1.5,2.2,.8),(1.65,-1.4,2.5,.8),(-.7,.3,3.0,.9),(.9,.4,2.8,.9)): i=len(k.parts); k.tube([(x,y,.0),(x+.1,y,h*.35),(x-.15,y,h*.7),(x+.1,y,h)],[r*.8,r,r*.5,.015],F1,seg=6,studs=False,smooth=False); paint(k,i,[F1,F1,F0],6)
for i in range(5): u=i-2; k.tube([(u*.3,0,-2.6),(u*.42,-.1,-3.5),(u*.35,0,-4.3+.3*abs(u))],[.2,.26,.015],(GO,D)[i%2],seg=4,studs=False,smooth=False)
k.group(n,T(0,2.6,0)); k.group(n,T(0,0,0,rx=27)); k.group(n,T(0,C.y+(-2.6)+5.2-2.6+0.0,C.z-1.1)@T(0,-.1,0))
# arms and legs
for s in (1,-1):
    H=(s*4.1,-2.6,6.6) if s<0 else (s*4.3,-2.2,3.6)
    bark(k,[(s*.3,2.7,10.6,.75),(s*2.6,3.0,10.2,.55),(s*4.4,1.4,8.6 if s<0 else 7.8,.5),(*H,.42)],7,BARK,seg=6,studs=False,seed=3+s)
    h=Vector(H)
    if s>0: 
        for a in (-150,-110,-70,-30): d=Vector((cos(rad(a))*.55,sin(rad(a))*.8,0)); k.tube([h,h+d*1.1+Vector((0,0,-.4)),h+d*1.2+Vector((0,0,-2.2))],[.32,.27,.015],BARK2,seg=4,studs=False,smooth=False)
    else:                                                                 # it holds out a small lantern with one eye
        for a in (-140,-90,-40): d=Vector((cos(rad(a))*.5,sin(rad(a))*.6,0)); k.tube([h,h+d*1.2+Vector((0,0,.25)),h+d*1.0+Vector((0,0,-1.1))],[.3,.24,.015],BARK2,seg=4,studs=False,smooth=False)
        i=len(k.parts); hb.lathe(k,[(0,-1.0),(.55,-1.0),(.95,-.35),(.95,.35),(.55,1.0),(0,1.0)],B,seg=10,studs=False,smooth=False)
        sf=Surf(k.parts[-1]); decal(k,sf,poly(0,0,[(-.7,.2),(0,-.4),(.7,.2),(0,.42)],0,1.05,2),INK,lift=.08); decal(k,sf,poly(0,0,[(-.6,.16),(0,-.32),(.6,.16),(0,.34)],0,.95,2),GL,lift=.16); decal(k,sf,oval(0,0,.13,.6,6),INK,lift=.23)
        for z in (-1.05,1.05): hb.lathe(k,[(0,z-.12),(.62,z-.12),(.62,z+.12),(0,z+.12)],INK,seg=8,studs=False)
        k.tube([(0,0,1.0),(0,0,2.0)],[.08,.08],GO,seg=4,studs=False); k.cone((0,0,-1.1),(0,0,-2.0),.2,GO,seg=4); k.group(i,T(h.x,h.y-.35,h.z-2.0))
bark(k,[(.3,2.3,5.2,1.0),(2.4,1.2,3.6,.75),(1.8,2.7,1.8,.5),(1.9,2.2,.4,.45)],7,BARK,seg=7,studs=False,mirror=True)
claws(k,(1.9,2.0,.45),(-130,-90,-50,90),(2.0,2.4,2.0,1.2),.4,BARK2,mirror=True)
k.nostuds((0,-4.6,9.6),2.3); k.glow(GL,F1,F0); zdone(k,spots=([D,'#ff9a5e'],.35))
