import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z12 import *
k=zsetup('S093_Candle_Creep',pitch=.78)
W,WD,WL,INK,FE,FL,GL,BR,F0,F1,F2='#ffe9a8','#e0b45c','#fff6d6','#1c1420','#2b2638','#565070','#3f6bff','#c98a2a','#eaf6ff','#57b0ff','#3a3cff'
# chandelier that dropped from a crypt ceiling and learned to crawl: molten body, iron candle-arms for legs
O_=(0,.7,4.0)
hb.lathe(k,[(0,-2.0),(1.5,-1.9),(2.6,-1.2),(2.95,-.2),(2.75,.8),(2.0,1.7),(0,2.1)],W,seg=22,sy=1.08,at=O_,mod=lambda a,i:1+.05*sin(rad(a*4+i*50))); bd=k.parts[-1]; B=Surf(bd); tone(k,bd,WD,lambda c,n:n.z<-.35)
for a,l,r in ((-60,1.5,.4),(-118,2.0,.46),(-20,1.7,.4),(25,1.2,.36),(65,1.9,.44),(110,1.4,.4),(155,2.1,.45),(200,1.5,.38)): p,m=B.out(O_,pit(a,-38)); drip(k,p-m*.25+Vector((0,0,.3)),l,r*1.1,W if a%4 else WD)
# leaning candle: the head
n=len(k.parts)
hb.lathe(k,[(1.15,-3.6),(1.8,-2.55),(1.78,-.5),(1.72,1.0),(1.8,2.2),(1.95,2.9),(1.6,3.15),(1.25,2.75),(0,2.6)],W,seg=22,sy=.95,mod=lambda a,i:1+(.13*sin(rad(a*3+30))+.08*sin(rad(a*7)) if 4<=i<=6 else .02*sin(rad(a*5+i*70)))); hd=k.parts[-1]; H=Surf(hd)
runs(k,H,(0,0,.3),[(-160,62,40,1.1),(-8,58,30,.9),(30,60,10,1.3),(90,60,-5,1.2),(140,60,-25,1.1)],WL,r=.36)
runs(k,H,(0,0,.3),[(-172,55,-28,.95),(5,55,-32,1.1),(60,55,-34,1.2)],WD,r=.32)
# a face that slides down the wax: three eyes, each lower than the last
M=[(-1.45,-.35),(-.9,-.2),(-.35,-.55),(.25,-.62),(.8,-1.05),(1.35,-1.15),(1.75,-1.75),(1.55,-2.45),(1.0,-2.7),(.5,-2.2),(-.1,-2.15),(-.6,-1.55),(-1.15,-1.45),(-1.6,-.95)]
decal(k,H,M[::-1],INK,lift=.07,rings=3,centre=(.1,-1.35))
for (x,z),(x2,z2) in (((-1.15,-.25),(-1.15,-1.45)),((-.05,-.6),(.0,-2.15)),((1.15,-1.1),(1.05,-2.62))): # wax strands that never let go
    P=[H.at(x+(x2-x)*i/4,z+(z2-z)*i/4) for i in range(5)]; k.tube([l+m*(.02 if i in(0,4) else .24) for i,(l,m) in enumerate(P)],[.2,.12,.075,.11,.2],W,seg=5,studs=False)
for (x,z),L in (((-.7,-.3),.85),((-.4,-.5),.55),((.4,-.72),1.0),((.75,-1.0),.6),((1.45,-1.35),.75)): p,m=H.at(x,z); q,u=H.at(x+.03,z-L); k.tube([p-m*.12,p.lerp(q,.45)+m*.32,q+u*.42],[.2,.16,.012],BR,seg=5,studs=False,smooth=False)
for (x,z),L in (((-.75,-1.5),.75),((-.35,-1.9),1.0),((.35,-2.2),.7),((.72,-2.4),1.0),((1.35,-2.6),.8)): p,m=H.at(x,z); q,u=H.at(x-.03,z+L); k.tube([p-m*.12,p.lerp(q,.45)+m*.32,q+u*.42],[.2,.16,.012],BR,seg=5,studs=False,smooth=False)
E_=[(-.75,.42),(-.15,.22),(.55,-.15),(.62,-.45),(.15,-.8),(-.45,-.72),(-.8,-.2)]
for x,z,s,t in ((-.72,1.5,1.12,0),(.92,.05,.74,-4),(1.0,1.45,.5,-6)):
    decal(k,H,poly(x,z,E_,t,s*1.32,2),INK,lift=.09); decal(k,H,poly(x,z,E_,t,s,1),GL,lift=.17,bulge=.08); decal(k,H,oval(x-.05*s,z-.25*s,.18*s,.86*s,7),INK,lift=.31)
    P=[H.at(min(1.5,x+q*s),z+w*s) for q,w in ((-1.0,.9),(-.25,.62),(.45,.24),(.9,-.12))]; k.tube([l+m*.14 for l,m in P]+[P[-1][0]+P[-1][1]*.12-Vector((0,0,.28*s))],[.1*s,.24*s,.26*s,.17*s,.16*s],WL,seg=6,studs=False)
# crater, wick, corpse light
k.tube([(0,0,2.5),(.1,0,3.3),(-.1,-.1,3.7)],[.14,.12,.1],INK,seg=5,studs=False,smooth=False); flame(k,(-.05,-.05,3.0),3.1,.95,[F0,F1,F2,F2],lean=(.3,.9),seg=7)
k.group(n,T(0,-1.35,7.35,rx=13,ry=-5))
# iron arms: up to a drip-pan with a burning stub, then down to a hooked claw
for a,h,l in ((-48,5.6,1.25),(48,5.0,.8),(-132,5.3,.9),(132,5.9,1.3)):
    d=Vector((sin(rad(a)),-cos(rad(a)),0)); c=Vector((0,.7,0)); fr=abs(a)<90; r1=4.3; foot=c+d*(5.7 if fr else 5.3)
    P=[c+d*1.9+Vector((0,0,3.7)),c+d*3.1+Vector((0,0,h-1.5)),c+d*r1+Vector((0,0,h-.35)),c+d*(r1+1.0)+Vector((0,0,h-1.8)),c+d*(r1+.85)+Vector((0,0,1.9)),foot+Vector((0,0,.55))]
    p,r=curve([tuple(q)+(w,) for q,w in zip(P,(.55,.42,.4,.36,.3,.34))],10); k.tube(p,r,FE,seg=6,studs=False,smooth=False)
    t=[c+d*(3.1+.75*sin(rad(u))*(1-u/620))+Vector((0,0,2.75-.75*cos(rad(u))*(1-u/620)+.35)) for u in range(180,541,45)]; k.tube(t,[.22,.21,.2,.19,.18,.16,.14,.12,.05],FE,seg=4,studs=False,smooth=False)
    k.blob((.85,.85,.7),FL,e=.7,nu=6,nv=4,at=p[8],studs=False,smooth=False)
    talons(k,foot+Vector((0,0,.5)),[(Matrix.Rotation(rad(u),3,'Z')@d) for u in (-48,0,48)],1.5,.3,FE,h=.25)
    q=c+d*r1+Vector((0,0,h-.2)); hb.lathe(k,[(.3,0),(.95,.35),(1.05,.6),(0,.5)],FL,seg=8,at=q,studs=False,smooth=False)
    hb.lathe(k,[(.72,.35),(.66,.35+l),(.8,.5+l),(.45,.45+l),(0,.4+l)],W,seg=11,at=q,mod=lambda a,i:1+.06*sin(a),studs=l>1); flame(k,q+Vector((0,0,.4+l)),1.7,.5,[F0,F1,F2,F2],lean=(d.x*.3,.5),seg=5)
    for u,L in ((20,1.0),(230,1.4)): e=Vector((cos(rad(u)),sin(rad(u)),0)); drip(k,q+e*.92+Vector((0,0,.62)),L,.24,W)
k.nostuds((0,-3.4,7.4),2.2); k.glow(GL,F0,F1); zdone(k,spots=([WL,WD],.35))
