import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z9 import *
k=zsetup('S066_Lanternbub',pitch=.74); k.safe=1
B,D,DD,L,INK,GL,BONE,LT='#ffe14d','#d98a14','#3b2350','#fff6b8','#170c24','#22e0ff','#f6f1da','#3fe8ff'
# a crawling lantern: its own ribs grow out of its back and clutch a light stolen from the deep
k.blob((4.3,5.6,3.0),B,e=.75,ev=.75,nu=18,nv=8,at=(0,1.3,3.1),rot=(-4,0,0)); body=Surf(k.parts[-1]); O=(0,1.3,3.1)
for y in (-.2,1.3,2.8): wrap(k,body,(0,y,3.1),[(cos(rad(a)),0,sin(rad(a))) for a in (-25,5,35,62)],DD,r=.26,lift=.05,seg=5,mirror=True)
# the light and its cage
C=Vector((0,1.5,7.0)); k.blob((3.5,3.5,3.7),LT,e=1,nu=14,nv=8,at=C,studs=False); orb=Surf(k.parts[-1])
for y,q in ((-1.45,.8),(-.2,1.05),(1.1,1.05),(2.35,.8)):
    P=[(.35,1.4+y*.7,4.35,.42),(1.75*q+.3,1.45+y*.9,4.75,.4),(2.4*q+.1,1.5+y*1.1,6.5,.36),(2.1*q,1.5+y*1.0,8.3,.27),(.22,1.5+y*.5,9.75-.25*abs(y),.015)]; limb(k,P,7,DD,seg=5,studs=False,mirror=True)
k.tube([(0,-.6,4.45),(0,.6,4.75),(0,2.4,4.75),(0,3.6,4.3)],[.2,.5,.5,.2],DD,seg=6,studs=False)
FISH=[(-1.0,.1),(-.55,.42),(.1,.4),(.55,.12),(1.05,.5),(.9,0),(1.05,-.5),(.55,-.1),(.1,-.36),(-.45,-.3),(-.7,-.12)]          # something is still in there
for a,e,t in ((-96,24,1),(84,16,-1)): patch(k,orb,C,pit(a,e),poly(0,0,[(x*t,y) for x,y in FISH][::t],-16*t,1.05,1),'#14506e',lift=.1,rings=4); patch(k,orb,C,pit(a-8*t,e+7),oval(0,0,.24,.24,5),'#e8ffff',lift=.18)
# head: one broad gate
n=len(k.parts)
hb.lathe(k,[(0,-1.9),(1.5,-1.85),(2.3,-1.35),(2.65,-.4),(2.55,.6),(2.0,1.35),(1.1,1.7),(0,1.75)],B,seg=24,sy=.78); hd=Surf(k.parts[-1])
G=[(-1.95,-1.35),(-1.85,-.6),(-1.35,-.02),(-.6,.24),(0,.3),(.6,.24),(1.35,-.02),(1.85,-.6),(1.95,-1.35),(1.3,-1.42),(.6,-1.5),(0,-1.52),(-.6,-1.5),(-1.3,-1.42)]
decal(k,hd,poly(0,0,G),INK,lift=.06,rings=3,centre=(0,-.7)); decal(k,hd,[(x*.72,(z+.7)*.6-.85) for x,z in G],'#ff8a1a',lift=.12,rings=2)          # light leaks out from behind the bars
q=[hd.at(x*1.05,z+.08) for x,z in G[:9]]; k.tube([a+b*.1 for a,b in q],[.2]+[.27]*7+[.2],D,seg=5,studs=False)
q=[hd.at(x*1.05,z-.05) for x,z in G[8:]+G[:1]]; k.tube([a+b*.1 for a,b in q],[.2]+[.25]*5+[.2],D,seg=5,studs=False)
for i,x in enumerate((-1.5,-1.05,-.6,-.2,.22,.62,1.08,1.52)):       # portcullis of needles, from the roof right down to the chin
    up=.2-.32*x*x*.45; a,m=hd.at(x,up); b,o=hd.at(x*1.02,-1.55 if i%2 else -1.3); needle(k,a+m*.12,b+o*.32+Vector((0,0,-.35*(i%2))),.17,BONE,bow=(0,-.22,0),seg=5)
for x in (-1.28,-.4,.42,1.3): a,m=hd.at(x,-1.45); needle(k,a+m*.05,a+m*.4+Vector((0,0,.75)),.15,BONE,bow=(0,-.1,0))
blade(k,hd,1.1,.84,[(-.9,-.36),(-.1,-.34),(.65,.02),(.85,.36),(.2,.34),(-.55,.06)],GL,INK,s=1.06,rim=1.32,slit=(.17,.8),sx=.04)
for x,y,z,l in ((.7,-.95,1.5,1.0),(1.45,-.6,1.42,1.5),(2.05,-.1,1.1,2.0)): k.crystal((x,y,z-.25),(x*1.3+l*.25,y+.2+l*.4,z+l*.75),.3,DD,seg=4,neck=.45,mirror=True)      # broken lantern hooks
for x,l in ((-.55,1.0),(.15,1.5),(.8,.8)):                          # glowing beard
    limb(k,[(x,-1.1,-1.75,.16),(x*1.2,-1.75,-2.1,.12),(x*1.4,-2.0,-2.0-l*.6,.1)],4,DD,seg=4,studs=False); k.blob((.5,.5,.62),LT,e=1,nu=7,nv=4,at=(x*1.4,-2.0,-2.15-l*.6),studs=False)
k.group(n,T(0,-2.45,4.0,rx=6))
# bowed legs, three-fingered hooks
for A in ([(1.5,-.7,3.0,.95),(3.0,-1.2,3.5,.75),(3.35,-1.9,1.7,.5),(3.2,-2.0,.45,.5)],[(1.5,2.8,3.1,1.0),(3.1,3.5,3.7,.8),(3.3,4.1,1.9,.5),(3.2,3.7,.45,.5)]):
    limb(k,A,6,B,seg=8,mirror=True); p=A[1]; k.crystal((p[0]+.1,p[1],p[2]+.3),(p[0]+.8,p[1]+.5,p[2]+1.5),.34,DD,seg=4,mirror=True)
    clawfoot(k,(A[3][0],A[3][1]-.2,.38),(1.35,1.5,.76),D,INK,n=3,l=.75,r=.2,nu=10,nv=4,studs=False)
for a,e in ((-8,2),(18,-6)): 
    for y in (.55,2.05): p,m=body.out((0,y,3.1),(1,0,.12)); lamp(k,p,m,.27,LT,INK,mirror=True)
# tail: hooked, ends in a kelp blade
T_=[(0,3.6,3.2,.95),(0,5.2,2.6,.62),(0,6.5,3.2,.4),(0,6.9,4.4,.24)]; limb(k,T_,7,B,seg=8)
c=Vector((0,6.75,4.1)); fan(k,c,[c+Vector(v) for v in ((-1.5,.2,1.5),(-.65,.35,2.5),(.65,.35,2.5),(1.5,.2,1.5))],D,DD,r=.2)
k.nostuds((0,-4.4,4.2),2.2); k.glow(GL,LT,'#ff8a1a'); zdone(k,spots=([L,D],.35))
