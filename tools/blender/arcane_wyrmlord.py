import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S135_Arcane_Wyrmlord',pitch=1.12)
R1,R2,R3,DK,INK,EY,EH,AU,AD,ST,SD,BE,TO='#ff4f6b','#d62a4d','#8c1638','#45102e','#16060f','#25e6ff','#d8fdff','#f2b32a','#96600f','#efe2bd','#b7a67c','#ffd9a0','#fff4d6'
# wingless wyrm that stands on its own coil: three pairs of arms, two rune gates riding on its body, a fan of stone tablets for a mane
P0=[(3.9,-2.6,1.5,.05),(4.5,-.9,.6,.5),(3.6,1.9,.85,.85),(.6,3.3,1.15,1.15),(-2.3,2.2,1.4,1.4),(-2.5,-.4,2.0,1.6),(-.4,-1.0,3.6,1.75),(1.0,.0,5.8,1.75),(.7,1.1,8.2,1.8),(-.3,1.0,10.8,1.95),(-.2,.0,13.2,1.55),(0,-1.2,15.0,1.2)]
p,r=curve(P0,40); bd=k.tube(p,r,R1,seg=8); B=Surf(bd); tone(k,bd,R3,lambda c,n:n.z<-.4)
I=lambda z:min(range(18,41),key=lambda i:abs(p[i].z-z))
# belly shields
for i in range(20,38,3):
    q=p[i]; t=(p[i+1]-p[i-1]).normalized(); f=Vector((0,-1,0)); f=(f-t*f.dot(t)).normalized(); u=t.cross(f); w=r[i]
    k.tube([q+(f*cos(rad(a))+u*sin(rad(a)))*w*1.02+t*(-.28*cos(rad(a*1.3))) for a in (-62,-31,0,31,62)],[.06,.36,.44,.36,.06],BE if i%2 else AU,seg=4,studs=False,smooth=False)
# back spines: broken standing stones
for i in range(9,38,5):
    t=(p[i+1]-p[i-1]).normalized(); b=Vector((0,.15,1)) if i<16 else Vector((0,1,.15)); d=(b-t*b.dot(t)).normalized(); l=1.0+.9*sin(pi*(i-7)/32); gem(k,p[i]+d*r[i]*.8,p[i]+d*(r[i]+l)-t*-.35*l,.5,[DK,AU],cut='quartz',seg=4,neck=.6)
# rune gates: tilted stone rings, held by spikes of light
def gate(i,R_,w,rx,ry,c,j0,a_):
    n=len(k.parts); hoop(k,(0,0,0),R_,R_,w,.62,c,seg=12); o=k.parts[-1]; tone(k,o,AU,lambda c_,m:abs(m.z)>.8); S=Surf(o)
    for j in range(4): rune(k,S,(0,0,0),pit((-90,-135,-45,90)[j],0),j+j0,w*.36,EY,r=.1)
    for a in a_: d=Vector(pit(a,0)); k.crystal(d*(R_-.4),d*(r[i]*.8),.34,EY,seg=4,neck=.3); k.crystal(d*(R_-.1),d*(R_+1.0),.42,DK,seg=4,neck=.3)
    k.group(n,Matrix.Translation(p[i])@T(0,0,0,rx=rx,ry=ry))
gate(I(4.9),3.35,1.25,14,-16,ST,0,(-25,95,205)); gate(I(11.6),3.0,1.05,-12,14,SD,3,(35,150,265))
# three pairs of arms
def arm(s,z,R0,out,hand,L,sc):
    i=I(z); a=p[i]+Vector((s*r[i]*.7,-.2,0)); e=p[i]+Vector((s*out[0],out[1],out[2])); h=p[i]+Vector((s*hand[0],hand[1],hand[2]))
    q,g=curve([tuple(a)+(R0,),tuple(a.lerp(e,.55)+Vector((0,0,.35*sc)))+(R0*.95,),tuple(e)+(R0*.68,),tuple(e.lerp(h,.5))+(R0*.72,),tuple(h)+(R0*.55,)],4); k.tube(q,g,R2,seg=6,studs=sc>.8); k.crystal(e+Vector((0,.1,0)),e+Vector((s*.5,1.3,.5))*sc,R0*.6,DK,seg=4)
    d=(h-e).normalized(); k.tube([h-d*.75*sc,h-d*.25*sc],[R0*.9,R0*.96],AU,seg=6,studs=False,smooth=False); f=Vector((-.25*s,-1,.15)).normalized(); u=Vector((0,0,1)); x=f.cross(u).normalized(); k.blob((1.25*sc,1.2*sc,1.1*sc),R3,e=.7,nu=6,nv=4,at=h,studs=False,smooth=False)
    for v in (-.8,-.05,.7): b=h+u*v*.45*sc+x*(-.1); hook3(k,b,b+f*L+u*v*L*.62,Vector((s*.35,0,.1))*L*.5,.3*sc+.06,DK,n=2,seg=4)
    b=h-x*s*-.3; hook3(k,b,b+f*L*.75+Vector((-s*.75*L,0,-.1)),(0,-.2,.2),.27*sc,DK,n=2,seg=4)
arm(1,10.4,.95,(4.0,.3,.2),(4.6,-2.3,1.9),2.0,1.0); arm(-1,10.4,.95,(3.9,.3,-.4),(4.3,-2.6,.5),2.0,1.0)
arm(1,7.3,.78,(3.3,-.2,-.4),(3.4,-2.6,.5),1.6,.82); arm(-1,7.3,.78,(3.5,-.1,.1),(3.9,-2.4,.0),1.6,.82)
# --- head, level at the origin
n=len(k.parts)
# mane: fan of rune tablets
for j,(a,l,w) in enumerate(((84,4.5,2.1),(40,3.9,1.9),(131,3.4,2.0),(-2,3.0,1.7),(176,3.7,1.7))):
    m=len(k.parts); O_=[(-w*.42,0),(w*.42,0),(w/2,l*.93),(w*.18,l*.8),(-w*.06,l),(-w/2,l*.86)] if j in (2,3) else [(-w*.42,0),(w*.42,0),(w/2,l*.78),(w*.2,l),(-w/2,l*.9)]
    k.slab(O_,.72,(ST,SD)[j%2],bevel=0,only=('+y','-y','+x','-x')); q=Surf(k.parts[-1]); rune(k,q,(0,0,l*.58),(0,-1,0),j,.55,EY,r=.12)
    if j<1: rune(k,q,(0,0,l*.6),(0,1,0),j+2,.55,EY,r=.12)
    k.group(m,T(1.1*cos(rad(a)),1.35+.2*(j%2),.4+1.1*sin(rad(a)),rx=-16,ry=90-a))
hb.rock(k,(3.5,3.3,2.9),R1,(0,.1,.35),e=.62,seed=3,j=.03,nu=12,nv=6,studs=False)
hb.lathe(k,[(0,-1.2),(1.35,-1.1),(1.55,-.2),(1.25,1.2),(1.1,2.3),(.95,3.1),(.45,3.55),(0,3.6)],R1,seg=12,sy=.66,rot=(97,0,0),at=(0,-.7,.3),smooth=False,studs=False); hd=Surf(k.parts[-2:]); tone(k,k.parts[-1],R2,lambda c,m:m.z>.9)
for s in (1,-1): lens(k,(s*1.02,-1.85,1.2),(1.4,.95),EY,INK,yaw=s*24,pit=12,tilt=-s*22,core=EH)
lens(k,(0,-1.5,2.05),(.55,.95),EY,INK,pit=30,slit=.24,rim=1.45,nu=9)
for s in (1,-1):
    stone(k,(1.9,1.0,.5),AU,(s*1.32,-1.75,1.98),(16,-s*30,s*22),seed=6+s,cuts=1,studs=False)
    a_,b_=curve([(s*1.0,-.4,1.5,.62),(s*2.3,.1,2.3,.6),(s*3.3,-.3,3.6,.48),(s*3.2,-1.4,5.0,.33),(s*2.6,-2.3,5.9,.02)],8); m=len(k.parts); k.tube(a_,[q*(1.1 if i%2 else .92) for i,q in enumerate(b_)],DK,seg=5,studs=False,smooth=False); paint(k,m,[AU,DK,DK,AU,DK,DK,AU,AU],5)
    k.cone((s*.42,-3.75,.75),(s*.62,-4.1,1.5),.24,DK,seg=4,smooth=False); patch(k,hd,(0,-3.2,.2),(s*.5,-1,.35),oval(0,0,.36,.22,7,tilt=s*30),INK,lift=.05)
    # caliper tusks sweep out and close in front of the chin
    hook3(k,(s*1.15,-2.2,-.1),(s*.22,-5.0,-1.55),(s*1.75,-.5,-.45),.46,TO,n=5,seg=5,cols=[AU,TO,TO,TO,TO,TO])
    hook3(k,(s*1.35,.1,-.4),(s*2.9,-.9,-1.7),(s*.2,.4,-.3),.4,DK,n=3,seg=5)
    for y,l,x in ((-3.75,.9,.62),(-3.1,.6,.88),(-1.6,.8,1.15),(-1.0,.55,1.2)): k.crystal((s*x,y,-.25),(s*x*1.03,y-.12,-.4-l),.23,TO,seg=4,neck=.3)
# jaw
m=len(k.parts); hb.lathe(k,[(0,-.7),(1.1,-.6),(1.2,.3),(.75,2.7),(.35,3.1),(0,3.15)],R2,seg=10,sy=.5,rot=(92,0,0),at=(0,-.6,-.1),smooth=False,studs=False); k.blob((1.7,3.0,.5),INK,e=.7,nu=8,nv=2,at=(0,-1.9,.42),studs=False)
for s in (1,-1):
    for y,l,x in ((-3.35,1.0,.45),(-2.6,.6,.72),(-1.9,.85,.88)): k.crystal((s*x,y,.2),(s*x*1.05,y-.15,.4+l),.22,TO,seg=4,neck=.3)
for i,(x,y,l) in enumerate(((0,-3.3,1.9),(.45,-2.6,1.3),(-.45,-2.6,1.4))): k.crystal((x,y,-.35),(x*1.5,y-.35,-.5-l),.36,(DK,AU,AU)[i],seg=4,neck=.3)
k.group(m,T(0,.2,-.7,rx=30)); k.blob((2.0,2.0,1.6),INK,e=.8,nu=6,nv=4,at=(0,-1.0,-.75),studs=False); fire(k,(0,-1.4,-.95),2.5,.62,[EH,EY,EY,'#1273b8'],d=(0,-1,-.12),seg=5)
k.group(n,T(.1,-1.7,16.0,rx=9,rz=-7,s=1.28))
# --- cracked plinth under the coil
stone(k,(6.6,6.2,1.0),SD,(0,.6,.0),(0,0,12),seed=44,cuts=4,cut=.4)
k.nostuds((0,-4.5,16),2.5); k.glow(EY); zdone(k,spots=([R2,AU],.2))
