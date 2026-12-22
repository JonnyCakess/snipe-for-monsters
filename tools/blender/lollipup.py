import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S034_Lollipup',pitch=.75)
B,D,DD,W,INK,GL,ICE,RED='#7fd8ff','#2b8fd6','#144a86','#ffffff','#061a30','#ff5a1f','#e6faff','#ff3f6c'
# starved hound: deep chest, no waist, high hips
k.blob((2.5,3.2,3.1),B,e=.7,ev=.65,nu=18,nv=8,at=(0,-.2,4.7),rot=(-12,0,0)); k.blob((1.5,3.4,1.5),DD,e=.8,nu=12,nv=6,at=(0,2.3,5.0),studs=False); k.blob((2.2,2.3,2.3),B,e=.7,ev=.65,nu=16,nv=8,at=(0,4.1,4.8),rot=(12,0,0))
cane(k,[(0,1.0,6.0),(0,2.4,5.95),(0,4.0,6.0)],[.36,.36,.36],(W,D),n=6,seg=6)
for i in range(3):                                                # candy-cane ribs round a hollow belly
    y=1.4+.7*i; s=1-.09*i; cane(k,[(0,y,5.95),(1.05*s,y+.05,5.6),(1.2*s,y,4.8),(.75*s,y-.15,4.05+.12*i),(.2,y-.2,3.95+.14*i)],[.2,.2,.19,.15,.04],(W,RED),n=6,seg=4,mirror=True,smooth=False)
# legs: flesh above, cane bones below
k.tube([(1.0,-.7,5.0),(1.5,-.75,3.9),(1.5,-.45,2.9)],[.95,.72,.5],B,seg=10,mirror=True); cane(k,[(1.5,-.45,3.0),(1.55,-.6,1.8),(1.5,-1.1,.5)],[.34,.27,.33],(W,D),n=6,seg=6,mirror=True)
k.tube([(.8,4.2,5.0),(1.45,3.7,3.9),(1.5,3.5,3.0)],[1.05,.8,.48],B,seg=10,mirror=True); cane(k,[(1.5,3.5,3.1),(1.5,4.7,2.2),(1.5,4.3,.5)],[.36,.27,.32],(W,D),n=7,seg=6,mirror=True)
for y in (-1.35,4.05): clawfoot(k,(1.5,y,.36),(1.3,1.6,.72),D,INK,n=3,l=.75,r=.2,nu=12,nv=5)
# back plates: chipped lollipops
def pop(r,M,c1,c2):
    i=len(k.parts); q=[(r*(1 if j not in(3,8) else .72)*cos(rad(30*j)),r*(1 if j not in(3,8) else .72)*sin(rad(30*j))) for j in range(12)]
    k.slab(q,.34,c1,bevel=0,studs=False)
    for f in (-1,1): swirl(k,.12*r,.93*r,f*.17,(c2,),turn=80,arms=3,n=3,th=.05,face=f,fill=.55,keep=lambda x,z:min(math.hypot(x-q[j][0]*1.1,z-q[j][1]*1.1) for j in(3,8))>.3*r)
    k.tube([(0,0,-r*.9),(0,0,-r*1.7)],[.13,.13],W,seg=6,studs=False); k.group(i,M)
for y,z,r,a in ((-.2,7.25,1.0,-10),(1.5,7.45,1.2,6),(3.1,7.2,.95,18),(4.5,6.65,.7,34)): pop(r,T(0,y,z,rx=-a)@T(rz=90),D if r!=.95 else RED,W)
cane(k,[(0,5.0,5.2),(0,6.3,5.3),(0,7.3,6.4),(0,7.0,7.8),(0,6.1,8.0)],[.3,.26,.22,.16,.03],(W,RED),n=9,seg=6)
# stick neck, torn wrapper for a ruff
cane(k,[(0,-.4,5.4),(0,-1.7,6.2),(0,-2.2,7.4)],[.62,.5,.45],(W,W),n=4,seg=8)
for i in range(9):
    a=rad(360*i/9+8); c,s=cos(a),sin(a); q=1+.25*(i%2)
    leaf(k,[(c*.4,-1.35+s*.15,6.0+s*.35),(c*1.1*q,-1.15+s*.25,6.0+s*1.0*q),(c*1.95*q,-.7+.3*s,5.9+s*1.8*q)],1.0,RED if i%3==0 else ICE,side=(-s,0,c),nu=2,nv=3,cup=.3,studs=False,shape=lambda v:(1-v)**.6*.95+.03)
# the head is one big cracked lollipop
n=len(k.parts); R0,H=2.75,1.15
crack=[(-2.68,-.62),(-2.0,-.28),(-1.55,-.8),(-.9,-.42),(-.45,-.95),(.2,-.5),(.75,-1.0),(1.35,-.45),(1.9,-.85),(2.7,-.5)]
arc=lambda a0,a1,m,r=R0:[(r*cos(rad(a0+(a1-a0)*i/m)),r*sin(rad(a0+(a1-a0)*i/m))) for i in range(m+1)]
k.slab(crack+arc(-10,193,16)[1:-1],H,B,bevel=.2,only=('+y','+x','-x','+z'))
kp=lambda x,z:math.hypot(x,z)<2.6 and z>-.42-.25*abs(math.sin(x*2.6))
swirl(k,.55,2.5,-H/2,(D,W),turn=95,arms=8,n=5,th=.07,fill=.52,keep=lambda x,z:kp(x,z-.0))
face=Surf(k.parts[n])
E1=[(-1.5,.55),(-.8,.72),(0,.45),(.8,.72),(1.5,.55),(1.05,-.18),(.45,-.6),(0,-.72),(-.45,-.6),(-1.05,-.18)]
decal(k,face,poly(0,.72,E1,s=1.12),INK,lift=.13,rings=1); decal(k,face,poly(0,.72,E1,s=.85),GL,lift=.2,bulge=.14,rings=2); decal(k,face,oval(0,.72,.24,.95,8),INK,lift=.37)
for s in (1,-1): k.slab([(s*.12,-.15),(s*.5,.3),(s*1.7,.55),(s*2.35,1.25),(s*2.2,.45),(s*1.3,-.1)][::s],.55,DD,bevel=.08,at=(0,-.72,1.28),rot=(10,0,0),studs=False)
# shard ears
for s in (1,-1): k.slab([(s*.75,1.9),(s*1.25,4.3 if s>0 else 3.5),(s*1.75,3.3),(s*2.25,3.6),(s*2.35,1.0)][::s],.5,D,bevel=.1,at=(0,.1,0),rot=(-6,0,0),only=('+y',)); k.slab([(s*1.05,2.3),(s*1.3,3.5 if s>0 else 3.0),(s*1.95,2.1)][::s],.2,DD,bevel=0,at=(0,-.12,0),rot=(-6,0,0),studs=False)
# broken-off jaw, hangs crooked from one side
k.slab(arc(-162,-18,12,2.0)+[(1.6,.5),(-1.6,.5)],.5,INK,bevel=.05,at=(0,.3,-.45),studs=False)
k.slab(arc(-165,-15,10,2.12)+[(1.7,.6),(-1.7,.6)],.3,D,bevel=0,at=(0,.66,-.42),only=('+y',))
for x,z,l in ((-2.3,-.45,.7),(-1.55,-.75,1.15),(-.95,-.5,.6),(-.42,-.9,.8),(.2,-.55,.55),(.75,-.95,1.2),(1.35,-.5,.65),(1.9,-.8,.9)): k.crystal((x,-.12,z+.2),(x*.98,-.3,z-l),.27,ICE,seg=4)
i=len(k.parts); jc=[(-2.55,-.95),(-2.0,-1.25),(-1.4,-.95),(-.8,-1.5),(-.1,-1.15),(.55,-1.55),(1.2,-1.1),(1.8,-1.4),(2.5,-1.1)]
k.slab(jc[::-1]+arc(-159,-24,9)[1:-1],H*.92,B,bevel=.17,only=('+y','-y','+x','-x'))
for x,z,l in ((-1.95,-1.25,.6),(-1.15,-1.25,.95),(-.45,-1.35,.55),(.25,-1.4,.75),(.9,-1.3,.5),(1.5,-1.3,.9),(2.1,-1.3,.5)): k.crystal((x,-.1,z-.15),(x,-.25,z+l),.24,ICE,seg=4)
k.group(i,T(-2.5,0,-1.0)@T(ry=13)@T(2.5,0,.55))
k.group(n,T(0,-2.75,7.5,rx=6))
k.glow(GL); zdone(k)
