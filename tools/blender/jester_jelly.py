import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S082_Jester_Jelly',pitch=.97)
P_,PD,PL,VI,VD,WD,WE,INK,GL,BR,ST,TE='#ff4fd8','#b81f95','#ff9bea','#5a2bd0','#33157e','#a8703c','#5e3a1e','#1c0a26','#c8ff2e','#e8b23a','#aab4c2','#fff0d2'
# the box it was locked in: planks burst apart, lid torn off its hinge
def plank(x,z,w,h,dep,rot,col,jag=0,i=0):                       # board with a splintered end
    n=len(k.parts); O=[(-w/2,-h/2),(w/2,-h/2)]
    O+=[(w/2,h/2),(w*.22,h/2+jag*.3),(w*.1,h/2-jag*.4),(-w*.18,h/2+jag),(-w*.32,h/2-jag*.1),(-w/2,h/2+jag*.5)] if jag else [(w/2,h/2),(-w/2,h/2)]
    k.slab(O,.36,col,bevel=0,studs=True); k.group(n,T(0,0,0,rz=rot)@T(x,-dep,z))
W2=2.75
for side in range(4):
    for j in range(3):
        jag=((.5,.0,.9),(.7,.3,.0),(.0,.6,.4),(.4,.0,.7))[side][j]; h=(3.5,2.9,3.2,3.6)[(side+j)%4]
        plank((j-1)*1.76,.35+h/2,1.72,h,W2-.05*(j==1),side*90+((-3,2,4,-2)[(side*2+j)%4] if j!=1 else 0),(VI,P_,VI)[j] if side%2==0 else (P_,VI,P_)[j],jag)
    n=len(k.parts); k.box((5.9,.5,.62),WD,bevel=0,at=(0,-W2-.12,.55),studs=False); k.group(n,T(rz=90*side))
k.box((5.0,5.0,.3),INK,bevel=0,at=(0,0,2.9),studs=False)
for a in (45,135,225,315): d=Vector((cos(rad(a)),sin(rad(a)),0))*3.75; k.box((.62,.62,3.4),WD,bevel=0,at=d+Vector((0,0,1.85)),rot=(0,(-4 if a%180==45 else 5),0),studs=False)
n=len(k.parts); k.box((5.6,.4,5.2),VI,bevel=.08); k.box((3.4,.5,3.0),P_,bevel=0,studs=False)
k.group(n,T(.5,3.6,5.0,rx=-28,ry=14)); 
# crank
k.tube([(2.9,.3,1.8),(3.7,.3,1.8),(3.8,.3,3.0),(4.6,.3,3.05)],[.2,.2,.18,.18],ST,seg=6,studs=False,smooth=False); k.blob((1.0,.8,.8),BR,e=.8,nu=8,nv=5,at=(4.9,.3,3.05),studs=False)
# spring and jelly body
C=[(0,.4,2.9),(.35,.7,4.6),(-.1,.2,6.6)]
spring(k,C,1.75,2.6,.24,ST,per=8,seg=4); limb(k,[(0,.4,2.7,1.5),(.35,.7,4.6,1.15),(-.1,.1,7.0,1.3)],4,PD,seg=10,studs=False)
# ruff of torn collar points
n=len(k.parts)
for i in range(10):
    a=rad(36*i+8); d=Vector((cos(a),sin(a),0)); L=2.75+.35*(i%2); leaf(k,[d*.7+Vector((0,0,.15)),d*(L*.65)+Vector((0,0,.1)),d*L-Vector((0,0,.75))],1.55,(VI,GL,PL)[0 if i%2 else 2],side=(-d.y,d.x,0),nu=1,nv=2,th=.16,studs=False); q=d*L-Vector((0,0,.85));
    if i%2: k.blob((.5,.5,.5),BR,e=1,nu=5,nv=3,at=q,studs=False)
k.group(n,T(-.1,.05,6.7,rx=8))
# head
n=len(k.parts)
hb.lathe(k,[(0,-2.3),(1.3,-2.15),(2.3,-1.5),(2.75,-.5),(2.75,.6),(2.55,1.5),(1.9,2.4),(0,2.7)],P_,seg=20,sy=.9); hd=Surf(k.parts[-1])
# mouth sewn shut, thread tearing: it opens on one side
G=[(-2.15,.1),(-1.5,-.62),(-.7,-1.0),(.1,-.95),(.9,-.55),(1.75,.45),(2.3,.62),(2.2,-.5),(1.6,-1.45),(.6,-1.85),(-.4,-1.55),(-1.3,-1.05)]
decal(k,hd,poly(0,0,G,sub=1),INK,lift=.05,rings=3,centre=(.6,-1.1))
teeth(k,hd,[(-.1,-.98),(.55,-.75),(1.15,-.3),(1.75,.3)],[.6,.95,.7,.9],TE,r=.24,out=.22); teeth(k,hd,[(.15,-1.72),(.85,-1.7),(1.5,-1.4),(2.0,-.75)],[.55,.8,.6,.8],TE,down=False,r=.24,out=.25)
stitch(k,hd,[(-2.05,-.05),(-1.4,-.8),(-.7,-1.22),(-.1,-1.25)],TE,w=.46,r=.085,n=3)
for (a,b),(c,d) in (((.45,-.8),(.35,-2.3)),((1.3,-.15),(1.75,-1.75))):
    p,m=hd.at(a,b); q,o=hd.at(c,d); k.tube([p-m*.05,p+m*.35,(p+q)/2+(m+o)*.32+Vector((.2,0,-.1)),q+o*.05],[.06,.09,.07,.05],TE,seg=4,studs=False,smooth=False)
# eyes: greasepaint diamond and crescent, no two alike
decal(k,hd,poly(-1.15,.7,[(-1.15,.55),(-.3,1.25),(.85,-.35),(-.1,-1.15)],0,1.15,3),VD,lift=.05,rings=2); decal(k,hd,poly(-1.15,.7,[(-1.05,.62),(-.7,-.25),(.1,-.62),(.72,-.4),(0,.12)],0,1.12,2),GL,lift=.13,bulge=.08); decal(k,hd,oval(-1.32,.62,.17,.82,7,8),INK,lift=.27)
decal(k,hd,poly(1.15,.78,[(1.3,.95),(.1,.4),(-.9,-.42),(0,-.85),(1.0,-.35)],0,1.15,2),VD,lift=.06,rings=2); decal(k,hd,poly(1.15,.76,[(1.12,.72),(.1,.2),(-.75,-.4),(.05,-.66),(.85,-.25)],0,1.1,2),GL,lift=.14,bulge=.08); decal(k,hd,oval(1.35,.7,.17,.75,7,-8),INK,lift=.27)
k.cone((0,-2.35,.05),(0,-3.5,-.25),.42,VI,mid=(0,-3.0,.2),seg=7)
# hat: three horns that bite, bells turned into heads
k.tube([(2.62*cos(rad(a)),2.38*sin(rad(a)),1.72+.12*sin(rad(3*a))) for a in range(0,361,24)],[.3]*16,BR,seg=6,studs=False,smooth=False)
hb.lathe(k,[(2.5,1.6),(2.2,2.3),(1.3,2.9),(0,3.1)],VI,seg=16,sy=.92)
def horn(P,c1,c2,n=7):
    p,r=curve(P,n); i=len(k.parts); k.tube(p,r,c1,seg=8); bands(k,p,r,[2.2,4.6],c2,w=.35,lift=.05,seg=8); return p[-1],(p[-1]-p[-2]).normalized()
HP=len(k.parts)
for P,c1,c2,s in (([(-1.0,.1,1.9,1.35),(-2.4,.1,3.3,1.05),(-4.0,-.4,3.4,.7),(-4.7,-1.1,2.1,.36)],P_,VI,1.0),([(1.0,.1,1.9,1.35),(2.3,.2,3.5,1.05),(3.9,-.1,4.2,.7),(5.0,-.8,3.4,.36)],VI,P_,1.1),([(0,.4,2.2,1.3),(-.3,.7,4.0,1.0),(.5,.5,5.3,.68),(1.6,-.3,5.5,.36)],PL,VI,.95)):
    e,d=horn(P,c1,c2); q=(d+Vector((0,-.55,-.35))).normalized(); M=Matrix.Translation(e+q*.55)@Matrix((Vector((0,0,1)).cross(-q).normalized(),-q,(-q).cross(Vector((0,0,1)).cross(-q)).normalized())).transposed().to_4x4(); i=len(k.parts)
    for u in (1,-1):                                            # split bell: two jaws
        k.blob((1.5,1.5,1.4),BR,e=1,nu=9,nv=3,z0=.12,at=(0,0,0),rot=(-24*u if u>0 else 180-24*u*-1,0,0),studs=False)
        for x,l in ((-.42,.42),(0,.55),(.42,.42)): k.cone((x,-.55,.18*u),(x*.9,-.85,.18*u-l*u*.9),.15,TE,seg=4)
    k.blob((.9,.9,.9),INK,e=1,nu=7,nv=4,studs=False)
    k.group(i,M@Matrix.Scale(s,4))
k.group(HP,T(0,0,.5)); k.group(n,T(-.1,-.75,8.7,rx=6,ry=-7,s=1.08))
# jelly arms haul it out over the edge
for s,P,cl in ((-1,[(-1.0,.0,6.2,.75),(-3.0,-.8,6.3,.62),(-4.0,-2.2,5.0,.55),(-3.1,-3.4,3.9,.6)],(.1,-.5,-1)),(1,[(1.0,.0,6.2,.75),(3.3,-.4,6.9,.62),(4.6,-1.8,6.4,.52),(4.9,-3.4,7.0,.55)],(-.1,-1,.5))):
    p,r=curve(P,7); k.tube(p,r,P_,seg=9); bands(k,p,r,[5.5],GL if 0 else VI,w=.3,lift=.12,seg=9); h=p[-1]; f=Vector(cl).normalized(); sd=f.cross(Vector((0,.4,1))).normalized(); k.blob((1.35,1.3,1.2),PD,e=.9,nu=9,nv=6,at=h,studs=False)
    for u in (-1,-.33,.33,1): b=h+sd*u*.5+f*.2; k.tube([b,b+f*.95+sd*u*.45+Vector((0,-.25,.35 if s>0 else .12)),b+f*2.1+sd*u*.6+Vector((0,-.1,-.5 if s>0 else 0))],[.27,.22,.012],INK,seg=5,studs=False,smooth=False)
# jelly runs down the boards
for x,l in ((-1.6,1.7),(.2,1.1),(1.5,2.1)): drip(k,(x,-3.05,3.7),l,.36,P_,out=(0,-.12,0))
k.nostuds((-.1,-3.4,9.0),2.8); k.glow(GL); zdone(k,spots=([PL],.2))
