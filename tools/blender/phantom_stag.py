import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S094_Phantom_Stag',pitch=.88)
G,GD,GL2,BK,BL,BD,INK,EY,F0,LN,RG,MS='#48d1cc','#1f8f98','#a8fff4','#3b2c28','#6b5140','#241a1c','#0c1a1f','#ff5a1f','#e4fffb','#ffb52e','#5c4a7a','#5f8a3a'
# dead forest stag rearing up: ghost light inside, grave wood grown over it as armour
C=(0,.9,6.4); k.blob((3.5,3.3,4.6),G,e=.75,ev=.75,nu=18,nv=8,taper=1.2,at=C,rot=(24,0,0)); B=Surf(k.parts[-1]); k.blob((3.2,3.4,3.2),G,e=.8,nu=16,nv=7,at=(0,2.6,4.6),rot=(20,0,0)); HP=Surf(k.parts[-1])
# open ribs of root wood across a hollow chest, a heart of light behind them
CH=(0,.9,6.6)
decal(k,B,[(-1.15,8.1),(0,8.5),(1.15,8.1),(1.3,6.9),(.85,5.6),(0,4.9),(-.85,5.6),(-1.3,6.9)][::-1],INK,lift=.07,rings=2,centre=(0,6.8))
HF=[(0,-1.5),(.62,-1.1),(.72,-.35),(.42,.1),(.62,.75),(.22,.5),(.05,1.45),(-.25,.6),(-.62,.95),(-.5,.1),(-.75,-.4),(-.6,-1.1)]
decal(k,B,poly(0,6.75,HF),GL2,lift=.14); decal(k,B,poly(0,6.45,HF,s=.55),F0,lift=.22)
for s in (1,-1):
    for i,(z,l) in enumerate(((8.0,.15),(7.25,.28),(6.5,.18),(5.75,.3))):
        P=[]
        for x in (1.75,1.35,.8,l): a,u=B.at(s*x,z-.35*(1.7-x)); P.append(a+u*(.12+.35*(x<1.5)))
        k.tube(P,[.34,.32,.26,.015],BL if i%2 else BK,seg=5,studs=False,smooth=False)
# bark plates on the back like a broken shell
for i,(a,e,w,l,c) in enumerate(((90,58,2.5,2.2,BK),(52,40,2.1,2.3,BL),(128,40,2.1,2.3,BL),(90,18,2.6,2.5,BK),(28,20,1.7,2.0,BK),(152,20,1.7,2.0,BK))): plate(k,B,C,pit(a,e),w,l,c,th=.3,raise_=.8,down=(0,.5,-1))
for i,(a,e,w,l,c) in enumerate(((90,55,2.4,2.2,BL),(35,35,1.9,2.0,BK),(145,35,1.9,2.0,BK))): plate(k,HP,(0,2.6,4.6),pit(a,e),w,l,c,th=.3,raise_=.8,down=(0,.8,-1))
branch(k,(.4,2.6,8.2),(.35,.7,.8),1.5,.26,BK,depth=1,seed=4); branch(k,(-.5,2.4,8.4),(-.5,.5,.9),1.3,.24,BK,depth=1,seed=7); branch(k,(.1,4.0,6.0),(.1,1,.5),1.3,.24,BK,depth=1,seed=9)
U=1.5; k.group(0,T(0,0,U))
# hind legs carry all of it
def hoof(h,d,s=1.0,c=BD):
    d=Vector(d).normalized(); sd=d.cross(Vector((0,.2,1))).normalized() if abs(d.z)<.9 else Vector((1,0,0))
    for u in (1,-1): k.tube([h+sd*u*.16*s-d*.25*s,h+sd*u*.3*s+d*.25*s,h+sd*u*.36*s+d*1.25*s],[.3*s,.36*s,.015],c,seg=5,studs=False,smooth=False)
for s in (1,-1):
    P,Q=curve([(s*1.1,2.4,6.3,1.4),(s*2.0,.5,4.9,1.2),(s*2.2,2.7,2.9,.5),(s*2.2,1.7,.75,.42)],9); o=k.tube(P,Q,G,seg=9); tone(k,o,BK,lambda c,n:c.z<3.2)
    for a in (40,220): k.tube(twist(P[4:],[r*1.02 for r in Q[4:]],.6,a),[.1,.2,.2,.2,.18,.12],BL,seg=4,studs=False,smooth=False)
    k.cone((s*2.2,2.6,2.9),(s*2.4,4.1,3.7),.3,BK,seg=4,smooth=False)
    hb.lathe(k,[(.5,.8),(.62,.35),(.78,0),(0,0)],BD,seg=8,at=(s*2.2,1.45,0),sy=1.2,studs=False,smooth=False)
    for u in (1,-1): k.tube([(s*2.2+u*.3,1.0,.4),(s*2.2+u*.42,.0,.45),(s*2.2+u*.6,-.9,.04)],[.36,.3,.015],BD,seg=5,studs=False,smooth=False)
m0=len(k.parts)
# forelegs strike
for s,P_,d in ((1,[(1.4,-.2,7.6,1.0),(2.9,-1.4,7.7,.72),(3.3,-3.2,8.7,.48),(3.2,-3.9,7.4,.4)],(-.05,-.75,-.9)),(-1,[(-1.4,-.2,7.6,1.0),(-2.7,-1.6,6.9,.72),(-3.0,-3.5,6.9,.48),(-2.8,-3.8,5.5,.4)],(.05,-.7,-.9))):
    P,Q=curve(P_,8); o=k.tube(P,Q,G,seg=9); h=P[5]; tone(k,o,BK,lambda c,n,h=h:c.y<h.y+.25); hoof(P[-1],d,1.35)
    k.tube(twist(P[4:],[r*1.02 for r in Q[4:]],.7,60),[.1,.2,.2,.18,.1],BL,seg=4,studs=False,smooth=False); k.cone(tuple(P[5]),tuple(P[5]+Vector((s*.5,.3,1.1))),.26,BK,seg=4,smooth=False)
# neck and head
N_=curve([(0,.2,8.0,1.5),(0,-.5,9.4,1.15),(0,-1.2,10.6,1.05)],4); k.tube(*N_,G,seg=11)
n=len(k.parts)
k.blob((3.2,2.6,2.6),G,e=.65,nu=16,nv=8,at=(0,0,.25)); hd=Surf(k.parts[-1])
hb.lathe(k,[(1.1,-.4),(.92,.7),(.72,1.5),(.78,2.2),(.58,2.65),(0,2.7)],G,seg=14,sy=.8,rot=(122,0,0),at=(0,-.4,.15),studs=False); sn=Surf(k.parts[-1]); f=Vector((0,-sin(rad(58)),-cos(rad(58))))
E_=[(-.72,-.4),(.0,-.6),(.62,-.2),(.72,.4),(.05,.18),(-.55,.0)]
geye(k,hd,(0,0,.25),(.62,-1.0,.12),[(-.85,-.4),(-.2,-.6),(.45,-.45),(.85,-.05),(1.0,.5),(.3,.25),(-.3,.02)],EY,INK,s=.86)
decal(k,hd,poly(0,.95,[(0,-.62),(.34,0),(0,.6),(-.34,0)],sub=2),INK,lift=.17); decal(k,hd,poly(0,.95,[(0,-.42),(.2,0),(0,.42),(-.2,0)]),EY,lift=.25,bulge=.06)
for s in (1,-1): patch(k,sn,Vector((s*.35,-.4,.15))+f*2.2,(s*.3,-.6,.75),[(-.12,-.34),(.12,-.3),(.2,.2),(-.02,.42)],INK,lift=.05)
# lower jaw of split bark, thorn teeth outside the lips
i=len(k.parts); k.tube([(0,.3,0),(0,-1.2,.05),(0,-2.4,.0),(0,-3.0,.25)],[.85,.72,.52,.1],BK,seg=7,studs=False,smooth=False); k.group(i,T(0,-.1,-1.05,rx=52))
k.blob((1.4,2.6,1.0),INK,e=.8,nu=8,nv=5,at=(0,-1.0,-1.05),rot=(40,0,0),studs=False)
for l,L,t in ((.7,.7,.95),(1.2,1.15,.85),(1.7,.7,.75),(2.15,1.35,.68)):
    a=Vector((t,-.4,-.35))+f*l; k.cone(tuple(a),tuple(a+Vector((.12,-.1,-L))),.2,F0,seg=4,mirror=True,smooth=False)
j=Vector((0,-sin(rad(38)),-cos(rad(38))))
for l,L,t in ((1.0,.7,.72),(1.7,1.0,.6),(2.5,.8,.35)):
    a=Vector((t,-.1,-.8))+j*l; k.cone(tuple(a),tuple(a+Vector((.18,-.3,L))),.18,F0,seg=4,mirror=True,smooth=False)
# brow = bark that runs up into two dead trees
for s in (1,-1):
    k.tube([(s*.1,-1.4,.55),(s*.9,-1.4,1.3),(s*1.35,-.5,1.75),(s*1.3,.1,2.0)],[.12,.28,.42,.5],BK,seg=6,studs=False,smooth=False)
    leaf(k,[(s*1.2,.2,.9),(s*2.3,.3,1.0),(s*3.1,.0,.4)],1.0,GD,side=(0,.6,1),studs=False)
    A=curve([(s*1.1,.0,1.6,.52),(s*2.1,.5,3.1,.44),(s*3.6,.2,4.0,.36),(s*4.3,-.7,5.4,.26),(s*3.9,-1.3,6.8,.02)],9); k.tube(*A,BK if s>0 else BK,seg=6,studs=False,smooth=False)
    for q_,d,l,sd in ((2,(s*.2,-.5,1),1.5,3),(4,(s*1,-.2,.15),1.5,5),(5,(s*-.45,-.1,1),1.6,8),(7,(s*1,.1,.6),1.1,2)): branch(k,tuple(A[0][q_]),d,l,A[1][q_]*.75,BK,depth=1,seed=sd,spread=42)
AL=[tuple(q) for q in A[0]]
# a stolen grave lantern and torn ribbon hang in the antlers
M=T(0,-1.8,11.4,rx=-2,ry=4,s=1.12); k.group(n,M)
x,y,z=M@Vector((5.0,.0,4.0)); z-=.1
k.tube([(x,y,z+.3),(x+.1,y,z-.9)],[.06,.06],BD,seg=4,studs=False,smooth=False); hb.lathe(k,[(.05,.55),(.62,.1),(.62,-.05)],BD,seg=6,at=(x+.1,y,z-1.4),smooth=False,studs=False); hb.lathe(k,[(.42,0),(.52,-.6),(.38,-1.15)],LN,seg=6,at=(x+.1,y,z-1.4),smooth=False,studs=False); hb.lathe(k,[(.55,-1.1),(.55,-1.28),(.0,-1.6)],BD,seg=6,at=(x+.1,y,z-1.4),smooth=False,studs=False)
x,y,z=M@Vector((-3.6,.2,3.9)); rag(k,(x-.8,y-.1,z-.1),(x+1.0,y+.1,z-.4),3.0,RG,m=4,rows=3,out=(-.4,.5,0),seed=5)
# mane and tail: ghost light tearing loose
for i in range(4): t=i/3; p=N_[0][0].lerp(N_[0][-1],t); flame(k,p+Vector((0,.75,-.2)),2.0+.5*(i%2),.62,[G,GL2,G,GD],lean=(.5*(-1)**i,1.7),seg=5)
k.tube(*curve([(0,4.0,4.4,.7),(.3,5.2,5.2,.75),(-.3,6.0,6.6,.5),(.2,6.6,8.2,.02)],7),G,seg=7,studs=False)
k.group(m0,T(0,0,U)); k.nostuds((0,-3.2,12.9),2.6); k.nostuds((0,-1.4,8.3),1.6); k.glow(EY,GL2,LN); zdone(k,spots=([GL2,GD],.3))
