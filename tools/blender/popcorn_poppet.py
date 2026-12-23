import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S083_Popcorn_Poppet',pitch=.93)
C,CS,CD,RE,RD,Y,BU,INK,GL,W,HU='#fff4dc','#e6cfa4','#c4a672','#d92b2b','#8f1420','#ffd24a','#f0a21c','#2a1014','#ff5a1a','#ffffff','#7a3d14'
# striped tub, tipped forward, torn rim
n=len(k.parts)
tub=hb.lathe(k,[(0,-2.0),(1.95,-2.0),(2.15,-1.6),(2.9,1.7),(3.0,1.95),(2.7,1.8),(0,1.5)],C,seg=28); ts=Surf(k.parts[-1])
tone(k,tub,RE,lambda c,n: int((math.degrees(math.atan2(c.y,c.x))+720+6)//(360/14))%2==0 and abs(n.z)<.6)
L=[]
for i in range(14):
    if i in (4,9): continue
    a=rad(360/14*(i+.27)); d=Vector((cos(a),sin(a),0)); t=Vector((-d.y,d.x,0)); L.append((i,d,t))
for i,d,t in L: sharkteeth(k,[(d*2.88+Vector((0,0,1.8)),d*(3.35+.15*(i%3))+Vector((0,0,(2.75,2.4,3.0)[i%3])),.62,d)],(RE,C)[(i+1)%2],th=.16)
k.group(n,T(0,0,3.75,rx=9)@Matrix.Diagonal((1.32,1.25,.88,1)))
# under the tub: four doll arms, hands for feet
for s,P in ((1,[(2.3,-1.0,2.9),(5.3,-2.0,5.0),(7.3,-3.6,2.3),(7.0,-4.3,.55)]),(-1,[(-2.3,-1.0,2.9),(-5.5,-1.5,5.3),(-7.9,-2.5,2.5),(-7.6,-3.3,.55)]),(1,[(2.2,1.2,2.9),(4.9,3.0,5.1),(7.0,4.2,2.3),(6.7,4.0,.55)]),(-1,[(-2.2,1.2,2.9),(-4.8,3.3,4.9),(-6.5,5.0,2.3),(-6.2,4.9,.55)])):
    jointed(k,P,[.62,.7,.56,.42],C,CD,seg=7,nu=7,nv=4); h=Vector(P[-1]); f=Vector((s*.25,-1,0)).normalized(); k.blob((1.4,1.45,.7),C,e=.8,nu=8,nv=4,at=h+f*.3-Vector((0,0,.12)),rot=(0,0,math.degrees(math.atan2(f.x,-f.y))),studs=False)
    for u in (-45,-15,15,45,): d=Vector((f.x*cos(rad(u))-f.y*sin(rad(u)),f.x*sin(rad(u))+f.y*cos(rad(u)),0)); q=h+f*.3; k.tube([q+d*.45,q+d*1.4+Vector((0,0,.4)),q+d*2.4-Vector((0,0,.5))],[.26,.22,.012],INK,seg=4,studs=False,smooth=False)
# popcorn boiling over the edge
COL=[C,Y,'#fff9ec']
k.blob((7.1,6.3,2.4),Y,e=.9,nu=14,nv=5,at=(0,-.2,5.4),studs=False)
q=random.Random(4)
for i in range(11):
    a=rad(-90+360/11*i+q.uniform(-8,8)); corn(k,(3.15*cos(a),2.85*sin(a)-.2,5.75+q.uniform(-.1,.35)-.22*-sin(a)),q.uniform(1.1,1.4),COL,seed=i,nu=6,nv=3,hull=None)
# porcelain head
n=len(k.parts)
hb.lathe(k,[(0,-2.5),(.8,-2.45),(1.6,-1.95),(2.2,-1.0),(2.45,.1),(2.4,1.0),(2.15,1.55),(0,1.45)],C,seg=22,sy=.93); hd=Surf(k.parts[-1])
for i in range(16):                                             # broken edge of the skull
    a=rad(22.5*i+5); d=Vector((cos(a),sin(a)*.93,0)); h=(.75,.25,1.05,.45,.9)[i%5]*(1.25 if d.y>0 else .8); sharkteeth(k,[(d*2.12+Vector((0,0,1.35)),d*2.2+Vector((.15*(-1)**i,0,1.45+h)),.55,d)],C,th=.12)
k.blob((3.9,3.6,2.2),Y,e=.9,nu=14,nv=5,at=(0,.1,1.6),studs=False)
for x,y,z,r in ((-.9,-1.2,2.4,1.0),(.8,-1.2,2.5,1.05),(1.6,-.2,2.4,.95),(-1.7,.1,2.5,1.0),(.1,-.3,3.3,1.3),(1.0,.8,3.1,1.1),(-1.0,.9,3.2,1.1),(.1,1.5,2.5,1.0)): corn(k,(x,y,z),r,COL,seed=int(x*10+z*7),nu=7,nv=3)
# eyes: one lit glass eye under a heavy lid, one knocked in
E=[(-1.0,.42),(-.85,-.25),(-.2,-.62),(.5,-.5),(.95,-.05),(.2,.18)]
decal(k,hd,poly(-1.05,.35,E,-4,1.3,2),INK,lift=.05,rings=2); decal(k,hd,poly(-1.05,.35,E,-4,1.0,2),GL,lift=.14,bulge=.12,rings=2); decal(k,hd,oval(-1.05,.18,.19,.8,7,6),INK,lift=.33)
H=[(-.55,.35),(-1.0,-.1),(-.55,-.4),(-.35,-.95),(.15,-.6),(.6,-.85),(.7,-.25),(1.2,.1),(.75,.4),(.7,.95),(.1,.62),(-.35,.85)]
decal(k,hd,poly(1.1,.35,H,0,1.0,1),INK,lift=.06,rings=2); p,m=hd.at(1.08,.28); k.blob((.62,.3,.62),GL,e=1,nu=8,nv=4,at=p+m*.08,studs=False); k.blob((.16,.2,.5),INK,e=1,nu=6,nv=3,at=p+m*.22,studs=False)
for A in ([(1.7,.55),(2.05,.85),(1.95,1.3)],[(1.1,-.5),(1.35,-.95),(1.15,-1.35)],[(.6,.7),(.25,1.0),(.3,1.4)],[(-.75,1.4),(-.95,1.05),(-.6,.85),(-.8,.62)],[(-1.9,-.3),(-1.6,-.65),(-1.75,-1.0)]): line(k,hd,A,INK,.07)
for x in (1.62,-1.62): decal(k,hd,oval(x,-.62,.72,.6,9),'#ef6a5c',lift=.04)
# painted brow, much too calm on one side
line(k,hd,[(-1.95,1.12),(-1.2,.98),(-.35,.42)],RD,.13,lift=.6)
# mouth: a piece of the face is gone, its shards are the teeth, hot butter runs out
M_=[(-1.4,-.85),(-.85,-1.12),(-.4,-.8),(.05,-1.15),(.5,-.85),(.95,-1.05),(1.3,-.75),(1.15,-1.5),(.75,-2.0),(0,-2.22),(-.7,-2.05),(-1.15,-1.55)]
decal(k,hd,poly(0,0,M_,sub=1),INK,lift=.05,rings=2,centre=(0,-1.4))
S_=[]
for x,z,l,w in ((-1.05,-.85,.75,.3),(-.42,-.72,1.05,.32),(.12,-.9,.6,.26),(.55,-.72,1.1,.33),(1.05,-.82,.7,.28)): p,m=hd.at(x,z); S_.append((p+m*.02,p+m*.3+Vector((0,0,-l)),w,m))
for x,z,l,w in ((-.75,-1.98,.7,.28),(-.15,-2.2,.95,.3),(.45,-2.12,.6,.27),(.85,-1.85,.8,.26)): p,m=hd.at(x,z); S_.append((p+m*.02,p+m*.35+Vector((0,0,l)),w,m))
sharkteeth(k,S_,W,th=.16)
for x,l in ((-.45,1.5),(.3,.9),(.62,1.9)): p,m=hd.at(x,-1.85); drip(k,p+m*.12+Vector((0,0,.15)),l,.2,BU,out=(0,-.25,0),seg=5)
k.group(n,T(0,-1.5,8.75,rx=8,ry=9,s=1.12))
# burnt kernels that never popped
k.nostuds((0,-4.0,8.4),2.7); k.glow(GL); zdone(k,spots=([CS],.15))
