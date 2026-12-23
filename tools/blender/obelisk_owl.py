import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z17 import *
k=zsetup('S131_Obelisk_Owl',pitch=.9)
C1,C2,CD,DK,INK,EY,EL,AU,AD='#fff4b0','#e6cf83','#b3924f','#3b3350','#100d1c','#1f8cff','#bfe9ff','#f0a81c','#8a5a12'
# an obelisk that broke into three drums and grew talons: every drum is turned a little further, the top one is the head
O=(0,.4,0)
b1=stone(k,(4.9,4.4,2.7),C2,(0,.4,4.15),(0,0,-7),taper=(.93,.93),seed=4,cuts=2,cut=.22)
b2=stone(k,(4.5,4.0,2.5),C1,(.05,.3,6.75),(0,0,6),taper=(.94,.94),seed=9,cuts=2,cut=.2)
S=Surf([b1,b2]); 
for z,i,x in ((4.35,2,1.95),(4.2,4,-1.95)): rune(k,S,(x,.3,z),(0,-1,0),i,.62,EY,r=.1)
for z,i in ((6.8,1),(4.3,5)):
    for s in (1,-1): rune(k,S,(0,.6,z),(s,0,0),i,.85,EY,r=.11)
rune(k,S,(0,.3,6.7),(0,1,0),5,.9,EY,r=.12); rune(k,S,(0,.3,4.2),(0,1,0),2,.9,EY,r=.12)
k.box((3.9,3.5,.7),DK,bevel=0,at=(0,.35,5.5),studs=False); k.box((3.6,3.2,.7),DK,bevel=0,at=(0,.2,8.05),studs=False)
# breast plates: overlapping slates down the whole front
for j in range(4):
    for i in range(3-j%2): x=(i-(2-j%2)/2)*1.12; k.slab([(-.55,.4),(.55,.4),(.55,-.35),(0,-.95),(-.55,-.35)],.42,(CD,DK,AU)[(i+2*j)%3] if j<3 else DK,bevel=0,at=(x,-2.05-.09*j,4.45+.85*j-.1),rot=(-9,0,0),studs=False)
# head drum
n=len(k.parts)
hd=stone(k,(4.7,4.0,3.7),C1,(0,0,0),(0,0,0),taper=(.86,.86),seed=21,cuts=0,j=.01); H=Surf(hd)
# split tip: two horn spires, the crack runs down to the brow
for s,l,a in ((1,3.7,13),(-1,2.9,-17)): 
    m=len(k.parts); k.mesh([(-.95,-1.3,0),(.95,-1.3,0),(.95,1.3,0),(-.95,1.3,0),(-.6,-.8,l*.62),(.6,-.8,l*.62),(.6,.8,l*.62),(-.6,.8,l*.62),(s*.25,0,l)],[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,8),(5,6,8),(6,7,8),(7,4,8)],C2,smooth=False); tone(k,k.parts[-1],AU,lambda c,q,l=l:c.z>l*.65); q=Surf(k.parts[-1]); rune(k,q,(0,0,l*.33),(0,-1,0),1 if s>0 else 4,.42,EY,r=.085); k.group(m,T(s*1.12,.1,1.7,ry=a))
# carved eye frames: stepped squares, turned to diamonds
for s in (1,-1):
    f=lambda r,t,y,c,**q: k.slab([(r*cos(rad(a+t)),r*sin(rad(a+t))) for a in range(0,360,45)],.4,c,bevel=0,at=(s*1.2,y,.42),rot=(0,0,s*7),studs=False)
    f(1.42,22,-1.9,CD); f(1.2,0,-2.03,DK); f(.98,22,-2.16,INK); f(.84,0,-2.27,EY); f(.46,22,-2.33,EL); k.blob((.26,.3,1.35),INK,e=1,nu=7,nv=5,at=(s*1.17,-2.56,.42),studs=False)
    k.slab([(0,-.15),(1.05,.35),(2.35,1.35),(2.75,2.35),(1.5,1.75),(.2,.75)][::s],1.05,AU,bevel=.09,at=(0,-2.25,.55),studs=False) if s>0 else k.slab([(0,-.15),(-1.05,.35),(-2.35,1.35),(-2.75,2.35),(-1.5,1.75),(-.2,.75)][::-1],1.05,AU,bevel=.09,at=(0,-2.25,.55),studs=False)
crackline(k,H,[(.05,1.8),(-.2,1.3),(.12,.95)],INK,r=.1)
# beak: three talons closing round a stolen light
k.blob((3.0,1.5,2.2),INK,e=.8,nu=10,nv=5,at=(0,-1.75,-1.2),studs=False); k.crystal((0,-2.6,-2.3),(0,-2.75,-.7),.5,EY,seg=6,neck=.5)
hook3(k,(0,-1.7,.25),(0,-3.4,-2.2),(0,-1.45,.75),.86,AU,n=5,seg=6,cols=[AU,AU,AU,AD,INK])
for s in (1,-1): hook3(k,(s*1.5,-1.6,-1.2),(s*.42,-3.7,-2.7),(s*1.05,-.8,-.75),.62,AU,n=4,seg=5,cols=[AU,AU,AD,INK])
k.group(n,T(.1,.1,10.15,rx=9,rz=-13,ry=3,s=1.12))
# wings: stone slabs hung on a slate arm
for s,tilt in ((1,0),(-1,-14)):
    n=len(k.parts)
    k.tube([(0,0,0),(1.6,.1,1.0),(3.0,.1,1.2)],[.75,.62,.5],DK,seg=6,smooth=False,studs=False); stone(k,(1.7,1.9,1.5),C2,(.5,-.1,.55),(0,-28,0),seed=12+s,cuts=2)
    for i,(x,z,l,w,a,c) in enumerate(((3.05,1.25,5.6,1.35,-38,C1),(2.6,.85,5.2,1.35,-17,CD),(1.95,.5,4.7,1.35,3,C1),(1.15,.1,3.9,1.3,20,CD))):
        if s<0 and i==1: l*=.62
        m=len(k.parts); o=[(-w/2,.5),(-w/2,-l*.82),(0,-l),(w/2,-l*.86),(w/2,.5)] if not(s<0 and i==1) else [(-w/2,.5),(-w/2,-l*.8),(-.2,-l*.95),(.1,-l*.7),(w/2,-l),(w/2,.5)]
        k.slab(o,.62,c,bevel=.09,only=('-y','+y','+x','-x')); q=Surf(k.parts[-1]); tone(k,k.parts[-1],AU,lambda c_,nn,l=l:c_.z<-l*.84 and abs(nn.y)<.5)
        if i!=1 or s>0: rune(k,q,(0,0,-l*.5),(0,-1,0),(i+(s<0)*2),.42,EY,r=.085)
        if i in(0,2): rune(k,q,(0,0,-l*.45),(0,1,0),i+1,.42,EY,r=.085)
        k.group(m,T(x,.12+.34*(i%2)-.1,z,ry=a))
    M_=T(s*2.15,.8,7.0,rx=-4,ry=0,rz=s*16)@(Matrix.Scale(-1,4,(1,0,0)) if s<0 else Matrix.Identity(4))@T(0,0,0,ry=-52+tilt)
    k.group(n,M_)
# tail slab
k.slab([(-1.0,1.2),(-1.2,-1.7),(0,-2.4),(1.2,-1.7),(1.0,1.2)],.6,C2,bevel=.09,at=(0,2.85,3.7),rot=(28,0,0))
k.group(0,T(0,0,.95))
# legs and talons on a toppled capital
stone(k,(6.0,4.6,1.1),CD,(0,-.1,.55),(0,0,4),seed=33,cuts=3,cut=.3); stone(k,(5.0,3.8,.6),DK,(0,0,1.35),(0,0,-3),seed=34,cuts=1,studs=False)
for s in (1,-1):
    k.tube([(s*1.35,.5,4.3),(s*1.65,.1,3.1),(s*1.6,-.35,2.0)],[1.15,.95,.62],C2,seg=6,smooth=False,studs=False)
    for a in (-38,0,38): d=Vector((sin(rad(a+s*8)),-cos(rad(a+s*8)),0)); p=Vector((s*1.55,-.35,1.95)); hook3(k,p+d*.1,p+d*(2.6 if a==0 else 2.2)-Vector((0,0,1.0)),(0,0,.75),.5,AU,n=4,seg=5,cols=[AU,AU,AD,INK])
k.nostuds((0,-2.9,11.3),2.4); k.glow(EY); zdone(k,spots=([C2,AU],.2))
