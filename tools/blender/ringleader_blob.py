import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z11 import *
k=zsetup('S086_Ringleader_Blob',pitch=1.07)
B,BM,BL,RE,RD,GO,GD,INK,GL,W,FL,FY='#1f1a22','#3a2f42','#57475f','#e02a35','#8a1220','#ffc21a','#a86c08','#0a070c','#2dffb3','#fff0d6','#ff6a14','#ffd93a'
# tar body: swells out of a coat it burst long ago
hb.lathe(k,[(0,.9),(2.6,1.0),(3.5,1.7),(3.75,2.9),(3.4,4.4),(2.7,5.8),(2.1,6.8),(0,7.4)],B,seg=18,sy=.92,studs=False); bd=Surf(k.parts[-1])
# coat: open in front
ct=hb.lathe(k,[(3.75,1.9),(4.0,2.9),(3.66,4.5),(2.95,5.95),(2.2,7.0),(1.9,6.95),(2.5,5.7),(3.2,4.3),(3.5,2.9),(3.3,1.9)],RE,seg=16,sy=.93,a0=-48,a1=228,loop=True); cs=Surf(k.parts[-1])
# belly mouth between the lapels
M_=[(-1.0,6.3),(-1.55,5.4),(-2.05,4.3),(-2.35,3.2),(-2.1,2.2),(-1.2,1.7),(0,1.55),(1.2,1.7),(2.1,2.2),(2.35,3.2),(2.05,4.3),(1.55,5.4),(1.0,6.3),(0,6.0)]
decal(k,bd,M_,INK,lift=.05,rings=2); decal(k,bd,[(-.9,5.0),(-1.3,3.4),(-.9,2.3),(0,2.05),(.9,2.3),(1.3,3.4),(.9,5.0),(0,5.4)],'#5c0f3a',lift=.1,rings=2)
for s in (1,-1):
    E=[(1.02,6.5),(1.72,5.4),(2.3,4.2),(2.62,3.0),(2.45,1.9)]; Q=[bd.at(s*x,z) for x,z in E]; k.tube([a+b*.3 for a,b in Q],[.2,.3,.32,.32,.12],GO,seg=5,studs=False,smooth=False)
    for i,(x,z,l) in enumerate(((1.4,5.75,1.2),(1.85,4.95,1.7),(2.2,4.1,1.75),(2.42,3.25,2.2),(2.35,2.4,1.5))):
        z+=-.22 if s>0 else .15; p,m=bd.at(s*x,z); q,o=bd.at(s*(x-l),z-.25); k.tube([p+m*.12,p.lerp(q,.5)+(m+o)*.42,q+o*.32],[.32,.24,.012],W,seg=4,studs=False,smooth=False)
    # torn lapel
    p=[bd.at(s*x,z) for x,z in ((1.15,6.55),(2.0,5.6),(2.5,4.6))]; V=[p[0][0]+p[0][1]*.45,p[1][0]+p[1][1]*.4,p[2][0]+p[2][1]*.35]
    a,b,c=V; t1=b+Vector((s*1.15,-.1,.75)); t2=(b+c)/2+Vector((s*.95,-.05,-.05)); th=Vector((0,.25,0)); q=[a,b,c,t2,t1]; k.mesh(q+[v+th for v in q],[(0,1,2,3,4),(9,8,7,6,5)]+[(i,i+5,(i+1)%5+5,(i+1)%5) for i in range(5)],RD,studs=False,smooth=False)
# coat tails and fringe
for s in (1,-1): leaf(k,[(s*1.5,3.3,2.6),(s*2.2,4.2,1.6),(s*2.9,5.3,.35)],2.2,RE,side=(1,s*-.4,0),nu=1,nv=3,th=.3,shape=lambda v:1-.55*v if v<.99 else .1)
# four tar feet
for a in (-52,232,40,140):
    d=Vector((cos(rad(a)),sin(rad(a)),0)); p,r=curve([tuple(d*2.0)[:2]+(1.9,1.15),tuple(d*3.7)[:2]+(1.3,.95),tuple(d*4.6)[:2]+(.55,.62),tuple(d*5.5)[:2]+(.4,.45)],5); k.tube(p,r,BM,seg=8)
    for u in (-38,0,38): e=Vector((cos(rad(a+u)),sin(rad(a+u)),0)); k.tube([d*5.2+e*.3+Vector((0,0,.4)),d*5.2+e*.95+Vector((0,0,.5)),d*5.2+e*1.7+Vector((0,0,.03))],[.28,.23,.012],GO,seg=4,studs=False,smooth=False)
# epaulettes
for s in (1,-1):
    k.blob((2.0,2.1,.8),GO,e=.9,nu=10,nv=4,at=(s*2.55,-.1,6.75),rot=(0,s*24,0),studs=False)
    for i in range(6): a=rad(-100+36*i) if s>0 else rad(280-36*i); q=Vector((s*2.62+.92*cos(a),-.1+.98*sin(a),6.7-.38*s*cos(a))); k.cone(tuple(q),tuple(q+Vector((.16*cos(a),.16*sin(a),-.85))),.2,GD,seg=4)
# head
n=len(k.parts)
hb.lathe(k,[(0,-1.9),(1.5,-1.75),(2.3,-1.1),(2.55,-.1),(2.4,1.0),(1.9,1.8),(0,2.2)],B,seg=18,sy=.92); hd=Surf(k.parts[-1])
E=[(-1.05,.72),(-1.0,-.05),(-.45,-.5),(.4,-.55),(1.0,-.3),(.35,.12)]
for s,q,x in ((-1,1.0,-1.12),(1,.82,1.08)):
    pts=[(-s*-px*q if s<0 else -px*q,z*q) for px,z in E]; pts=[(px*q*(1 if s<0 else -1),z*q) for px,z in E]
    decal(k,hd,poly(x,.35,pts,0,1.22,2),BL,lift=.05); decal(k,hd,poly(x,.35,pts,0,.98,2),GL,lift=.13,bulge=.09); decal(k,hd,oval(x,.2,.16,.8*q,7),INK,lift=.29)
# moustache of tusks, waxed upwards
for s,P in ((-1,[(-.12,-2.42,-.75,.42),(-1.3,-2.75,-1.25,.5),(-2.7,-2.4,-1.0,.36),(-3.5,-1.9,.1,.24),(-3.0,-1.7,1.1,.02)]),(1,[(.12,-2.42,-.75,.42),(1.3,-2.75,-1.3,.5),(2.7,-2.4,-1.25,.36),(3.8,-2.0,-.5,.24),(4.0,-1.9,.8,.02)])): p,r=curve(P,7); k.tube(p,r,W,seg=6,studs=False,smooth=False); bands(k,p,r,[1.3],GO,w=.16,lift=.05,seg=6)
k.blob((.75,.6,.6),GO,e=.9,nu=8,nv=4,at=(0,-2.5,-.75),studs=False)
# monocle ring on the big eye, cracked
c=[hd.at(-1.12+1.25*cos(rad(a)),.3+1.0*sin(rad(a))) for a in range(-40,281,40)]; k.tube([p+m*.22 for p,m in c],[.12]*len(c),GO,seg=4,studs=False,smooth=False); p,m=c[-1]; k.tube([p+m*.2,p+Vector((-.2,-.3,-1.2)),Vector((-1.7,-2.1,-2.6))],[.05]*3,GO,seg=4,studs=False)
# top hat: brim is the brow, the lid has been forced from inside
h0=len(k.parts); hb.lathe(k,[(1.7,-.1),(3.1,-.22),(3.45,.0),(3.1,.14),(1.75,.2)],BM,seg=16,mod=lambda a,i:1+(.0 if i in(0,4) else .05*sin(rad(3*a))),studs=False,loop=True,a0=0,a1=360)
hb.lathe(k,[(1.75,0),(1.72,.9),(1.85,2.0),(2.15,3.1),(1.8,3.0),(0,2.7)],B,seg=16); k.tube([(1.8*cos(rad(a)),1.8*sin(rad(a)),.5) for a in range(0,361,24)],[.36]*16,RE,seg=4,studs=False,smooth=False)
for i in range(9): a=rad(-150+15*i+15); d=Vector((cos(a),sin(a),0)); sharkteeth(k,[(d*2.0+Vector((0,0,3.0)),d*2.05+Vector((0,0,3.55+.45*(i%2))),.3,d)],W)
i=len(k.parts); hb.lathe(k,[(0,-.15),(2.1,-.15),(2.15,.15),(0,.25)],B,seg=14,studs=True); k.group(i,T(0,2.0,3.35)@T(rx=-52)@T(0,-2.0,0))
limb(k,[(0,.2,2.6,.75),(.1,.0,3.8,.6),(.35,-.7,4.7,.55),(.4,-1.2,4.75,.3)],4,BM,seg=7,studs=False); k.blob((1.6,1.35,1.35),INK,e=1,nu=8,nv=5,at=(.4,-1.15,4.85),studs=False); k.blob((1.25,.9,1.05),GL,e=1,nu=8,nv=4,at=(.4,-1.55,4.88),studs=False); k.blob((.2,.4,.85),INK,e=1,nu=6,nv=4,at=(.4,-1.93,4.88),studs=False)
k.group(h0,T(.1,.2,1.35,rx=-3,ry=9))
k.group(n,T(0,-.75,8.4,rx=8))
# arms: whip and burning hoop
def hand(h,f,sd):
    k.blob((1.35,1.35,1.25),BM,e=.9,nu=8,nv=4,at=h,studs=False)
    for u in (-1,-.33,.33,1): b=h+sd*u*.45; k.tube([b,b+f*.85+sd*u*.2,b+f*1.15+Vector((0,-.55,-.35))],[.29,.24,.012],GO,seg=4,studs=False,smooth=False)
for s,P in ((-1,[(-2.4,.0,6.3,.85),(-4.4,-.3,6.0,.85),(-5.3,-1.3,7.2,.65),(-5.5,-2.0,8.4,.55)]),(1,[(2.4,.0,6.3,.85),(4.3,-.3,5.6,.85),(5.0,-1.4,4.9,.65),(5.2,-2.6,4.9,.55)])):
    p,r=curve(P,6); k.tube(p[:5],r[:5],RE,seg=9); k.tube(p[4:],r[4:],BM,seg=7,studs=False); bands(k,p,r,[4],GO,w=.3,lift=.14,seg=8)
hand(Vector((-5.5,-2.0,8.5)),Vector((.2,-.6,.8)).normalized(),Vector((1,.2,0))); hand(Vector((5.2,-2.6,4.9)),Vector((0,-1,.2)).normalized(),Vector((0,.2,1)))
C=Vector((5.7,-3.2,5.0-2.4)); R0=2.35; C=Vector((5.6,-3.3,4.9+R0-.1)); X=Vector((cos(rad(35)),-sin(rad(35)),0)); Z=Vector((0,0,1)); at=lambda a,r:C+(X*cos(rad(a))+Z*sin(rad(a)))*r
k.tube([at(a,R0) for a in range(0,361,24)],[.27]*16,GO,seg=5,studs=False,smooth=False)
for i in range(18):
    a=20*i+6
    if 250<a<292: continue
    l=(1.0,1.6,.8,1.35)[i%4]; k.cone(tuple(at(a,R0)),tuple(at(a+14,R0+l)),.42,(FL,FY)[i%2],mid=tuple(at(a+2,R0+l*.5)),seg=4,smooth=False)
p,r=curve([(-5.5,-2.9,7.6,.24),(-5.4,-2.4,9.6,.24),(-6.0,-1.6,11.4,.18),(-7.6,-.8,12.0,.15),(-8.6,-1.0,10.4,.13),(-7.9,-1.8,8.6,.11),(-8.8,-2.4,6.8,.1),(-9.2,-2.8,5.4,.07)],16); k.tube(p,r,RD,seg=4,studs=False,smooth=False); k.crystal(tuple(p[-1]+Vector((0,0,.2))),tuple(p[-1]-Vector((.1,.1,1.1))),.24,GO,seg=4,neck=.3)
k.nostuds((0,-3.2,8.4),2.4); k.nostuds((0,-3.4,4),2.3); k.glow(GL,FY); zdone(k,spots=([RD],.25))
