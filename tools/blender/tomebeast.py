import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S134_Tomebeast',pitch=.74)
P1,P2,P3,DK,INK,EY,AU,AD,PA,PB,PC,TO,IR='#a64dff','#7a2fd0','#4a1a86','#2a1150','#120820','#b8ff2a','#f0b428','#8f5f10','#f3e4bb','#d8bf86','#a98b52','#fbf6e4','#5a5870'
# grimoire on the prowl: the body is an open book lying face down, the head a second one whose covers are the jaws
# --- body: tent of two covers over a swollen page block, spine bands along the ridge
def cover(s):
    n=len(k.parts); k.slab([(-3.6,-3.9),(3.7,-3.6),(3.7,.05),(-3.6,.05)],.62,P1 if s>0 else P1,bevel=.1); C=Surf(k.parts[-1])
    for x,z,a in ((-3.2,-3.45,0),(3.25,-3.15,90)): k.slab([(-.7,-.75),(.95,-.75),(.3,-.1),(-.05,.25),(-.7,.95)] if a==0 else [(-.95,-.75),(.7,-.75),(.7,.95),(.05,.25),(-.3,-.1)],.86,AU,bevel=.06,at=(x,0,z),studs=False)
    rune(k,C,(0,0,-1.9),(0,-1,0),2 if s>0 else 3,1.15,AU,r=.15); 
    for q in ((-2.2,-.6),(2.2,-.6)): rune(k,C,(q[0],0,q[1]-.3),(0,-1,0),1 if q[0]<0 else 4,.4,AU,r=.08)
    return n
for s in (1,-1): n=cover(s); k.group(n,T(s*.35,1.6,6.2)@Matrix.Rotation(rad(s*90),4,'Z')@T(0,0,0,rx=-39))
k.blob((5.0,6.7,3.3),PB,e=.7,ev=.8,nu=14,nv=6,at=(0,1.6,3.6),studs=False)
for j,(y,h) in enumerate(((-1.4,1.0),(.1,1.5),(1.6,1.8),(3.1,1.4),(4.6,.9))):
    k.tube([(-.85,y,5.75),(-.5,y,6.45),(0,y,6.7),(.5,y,6.45),(.85,y,5.75)],[.42,.5,.52,.5,.42],P3,seg=6,studs=False,smooth=False); k.crystal((0,y,6.7),(0,y+.55,7.0+h),.42,AU if j%2 else AD,seg=4,neck=.3)
k.box((2.0,6.5,1.7),DK,bevel=0,at=(0,1.65,4.75),studs=False); k.tube([(0,-2.1,5.75),(0,5.45,5.75)],[.85,.85],P2,seg=8,studs=False,smooth=False)
q=random.Random(4)
for s in (1,-1):                                              # loose pages hang out under the covers
    for i in range(6): y=-1.6+1.25*i; page(k,(s*2.35,y,3.7),(s*(3.0+.3*(i%2)),y+q.uniform(-.2,.4),1.5+q.uniform(-.4,.5)),1.35,(PA,PB)[i%2],side=(0,1,.1*(i%3-1)),curl=.35*s,seed=i+7*(s>0),n=2)
# --- legs: bound in ink-dark leather, brass claws
for s in (1,-1):
    for y,x,fy in ((-1.2,3.5,-2.6+(.7 if s<0 else -.3)),(3.9,3.3,3.4)):
        k.tube(*curve([(s*1.7,y,3.7,1.1),(s*x,y-.1,3.5,1.0),(s*(x+.45),(y+fy)/2+.5,1.9,.68),(s*(x+.35),fy,.65,.8)],6),P3,seg=8); k.tube([(s*(x+.45),fy+.45,1.2),(s*(x+.4),fy+.2,1.6)],[.86,.84],AU,seg=8,studs=False,smooth=False)
        for a in (-34,0,34): d=Vector((sin(rad(a+s*10)),-cos(rad(a+s*10)),0)); f=Vector((s*(x+.35),fy,.62)); hook3(k,f+d*.35,Vector((f.x,f.y,.03))+d*1.95,(0,0,.5),.34,AU,n=3,seg=5,cols=[AU,AD,INK])
# --- mane of torn pages
for ring,(rr,y,L,N) in enumerate(((1.5,-1.7,2.7,11),(1.15,-2.5,2.0,9))):
    for i in range(N):
        a=rad(-50+280*i/(N-1)); u=Vector((cos(a),0,sin(a))); b=Vector((0,y,4.9))+u*rr; l=L*(1.0+.18*(-1)**i); page(k,b,b+u*l+Vector((0,.95 if ring==0 else .25,0)),1.25,(PA,PB,PA)[i%3] if ring==0 else (PB,PA)[i%2],side=(-sin(a),0,cos(a)),curl=.25,jag=.35,seed=30+i+20*ring,n=2,tip=PC if (i+ring)%3==0 else None)
k.tube([(0,.4,4.9),(0,-2.6,4.8),(0,-3.4,4.7)],[1.5,1.15,.9],P3,seg=8,studs=False,smooth=False)
# --- head book; hinge at the back, built with the hinge at the origin, front -Y
n=len(k.parts)
def plate_(outline,z,th,c,**q):                               # cover lying flat: outline (x,y)
    i=len(k.parts); k.slab([(x,y) for x,y in outline],th,c,**q); k.group(i,Matrix.Translation((0,0,z))@Matrix.Rotation(rad(-90),4,'X')@Matrix.Scale(-1,4,(0,1,0))@Matrix.Scale(-1,4,(0,1,0)))
def half(up):
    i=len(k.parts); s=1 if up else -1
    k.box((5.0,4.5,.6),P1 if up else P2,bevel=.1,at=(0,-2.35,s*.95)); C=Surf(k.parts[-1])
    k.box((4.4,3.9,.8),PB,bevel=0,at=(0,-2.1,s*.4),studs=False)
    for z in (.18,.42): k.box((4.48,3.98,.07),PC,bevel=0,at=(0,-2.1,s*z),studs=False)
    for t in (1,-1): stone(k,(1.25,1.25,.86),AU,(t*2.0,-4.1,s*.95),seed=5+t,cuts=0,j=.02,studs=False)
    return i,C
i,C=half(False)
for x,y,l,r_ in ((2.1,-4.3,1.9,.38),(1.3,-4.4,.95,.28),(.45,-4.4,1.35,.3),(-.45,-4.4,.8,.28),(-1.25,-4.4,1.25,.3),(-2.1,-4.3,1.6,.36),(2.25,-3.0,.9,.27),(-2.25,-3.0,.9,.27),(2.25,-1.9,.6,.24),(-2.25,-1.9,.6,.24)): hook3(k,(x,y,-.75),(x*1.03,y-.2,-.5+l),(x*.05,-.2,0),r_,TO,n=2,seg=4)
k.tube(*curve([(.2,-1.0,.15,.3),(.5,-3.0,.55,.5),(.95,-4.6,.5,.5),(1.2,-5.4,.95,.42),(1.25,-5.8,2.0,.36)],6),'#e0285a',seg=4,studs=False,smooth=False)
for t in (1,-1): k.cone((1.25+t*.12,-5.78,1.9),(1.25+t*.42,-5.7,2.9),.26,'#e0285a',seg=4,smooth=False)
for j in range(7): w=(3.4,2.9,3.5,1.6,3.3,3.0,2.2)[j]; k.box((w,.2,.1),INK if j!=3 else '#c02fd8',bevel=0,at=(-1.75+w/2,-.75-.45*j,.06),studs=False)
rune(k,C,(0,-2.4,-.95),(0,0,-1),4,.8,AU,r=.12,up=(0,-1,0)); k.group(i,T(0,.1,-.35,rx=27))
i,C=half(True)
for x,y,l,r_ in ((2.1,-4.35,1.5,.36),(1.35,-4.45,.8,.28),(.55,-4.45,1.7,.34),(-.35,-4.45,.85,.28),(-1.2,-4.45,1.2,.3),(-2.1,-4.35,2.0,.4),(2.25,-3.1,.8,.27),(-2.25,-3.1,.8,.27),(2.25,-1.9,.6,.24),(-2.25,-1.9,.6,.24)): hook3(k,(x,y,.75),(x*1.03,y-.25,.5-l),(x*.05,-.2,0),r_,TO,n=2,seg=4)
# eyes set in the cover, brass lids that run back into horns
for s in (1,-1):
    E_=[(s*a,b) for a,b in [(-1.0,-.5),(.25,-.62),(1.0,-.05),(1.05,.55),(.2,.42),(-.6,.0)]][::s]; o_=(0,-2.4,.5); d_=(s*.62,-.12,1.0)
    kw=dict(up=(0,1,0)); patch(k,C,o_,(s*.75,-.5,.75),poly(0,0,E_,s=1.35,sub=1),INK,lift=.09,**kw); patch(k,C,o_,(s*.75,-.5,.75),poly(0,0,E_),EY,lift=.2,bulge=.12,**kw); patch(k,C,o_,(s*.75,-.5,.75),oval(s*.1,-.02,.2,.85,7),INK,lift=.38,**kw)
    k.tube(*curve([(s*.12,-3.2,1.55,.24),(s*1.0,-2.0,1.8,.36),(s*2.1,-1.25,1.95,.42),(s*3.2,-.6,2.6,.36),(s*3.7,1.0,4.0,.02)],8),AU,seg=5,studs=False,smooth=False)
rune(k,C,(0,-1.15,.9),(0,0,1),0,.62,AU,r=.11,up=(0,1,0)); k.group(i,T(0,.1,.35,rx=-3))
k.tube([(-2.55,.05,0),(2.55,.05,0)],[1.25,1.25],P3,seg=9,studs=False,smooth=False)
for x in (-1.7,0,1.7): k.tube([(x-.16,.05,0),(x+.16,.05,0)],[1.42,1.42],AU,seg=9,studs=False,smooth=False)
k.group(n,T(0,-3.1,5.0,rx=25,rz=-5,s=1.1)); k.group(n,T(0,0,.45))
# --- broken chain
k.tube([(s_*1.0,-2.9,3.4) for s_ in (-1,1)],[.3,.3],IR,seg=5,studs=False)
chain(k,[(-1.9,-1.6,3.4),(-3.6,-2.8,2.6),(-5.3,-3.4,.9),(-5.6,-4.7,.25)],6,.34,IR,w=.12,seg=3); chain(k,[(2.3,4.6,3.0),(2.6,6.2,1.4),(1.8,7.6,.3)],4,.34,IR,w=.12,seg=3)
k.nostuds((0,-6.0,6.6),1.0); k.glow(EY); zdone(k,spots=([P2,'#c98bff'],.25))
