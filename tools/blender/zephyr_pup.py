import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# gale hound: a striped windsock on iron hoops for a body, lips blown back off the teeth, everything loose streams behind it
k=zsetup('S122_Zephyr_Pup',pitch=.84)
B,B2,N,N2,W,E,TG,GU='#bfe6ff','#74b4e6','#1c2c52','#34508a','#f6fbff','#ff3a55','#8f3fd0','#7a2350'
S=[(0,-3.0,6.1,1.75),(0,-1.9,6.2,1.95),(0,-.6,6.15,1.65),(0,.7,6.05,1.35),(0,2.0,6.0,1.2),(0,3.2,5.9,1.4),(0,4.3,5.8,1.25)]
p,r=curve(S,9); i=len(k.parts); k.tube(p,r,B,seg=12); paint(k,i,[B,N2,B,W,N2,B,N2,B,B],12); k.toned=getattr(k,'toned',[]); hook(k); k.toned.append(k.parts[-1]); body=Surf(k.parts[-1])
for q in (0,3,6,9): hoop(k,tuple(p[q]),r[q]+.16,r[q]+.16,.34,.3,INK,rot=(90,0,0),seg=12)
# rips in the cloth with the dark inside showing
for a,y,w in ((25,-.9,1.0),(150,1.2,.9),(60,2.6,.8)):
    patch(k,body,(0,y,6.1),(cos(rad(a)),0,sin(rad(a))),[(-w,-.1),(-.2,-.35),(w,-.15),(.5,.1),(w*.8,.4),(-.1,.25),(-w*.8,.35)],INK,lift=.07,rings=2)
# legs at full stretch
for s,dy in ((1,-1.0),(-1,.5)):
    limb(k,[(s*1.3,-2.3,5.7,1.05),(s*1.75,-2.6+dy*.4,3.9,.7),(s*1.6,-3.9+dy,2.3,.42),(s*1.6,-4.6+dy,.6,.42)],5,B,seg=7); clawfoot(k,(s*1.6,-4.9+dy,.4),(1.3,1.6,.8),N,INK,l=.85,r=.22,mirror=False,nu=8,nv=4,studs=False)
    limb(k,[(s*1.1,3.5,5.7,1.3),(s*1.7,3.0-dy*.7,3.8,.95),(s*1.6,5.0-dy*.7,2.6,.45),(s*1.6,5.1-dy*.9,.6,.42)],5,B,seg=7); clawfoot(k,(s*1.6,4.8-dy*.9,.4),(1.3,1.6,.8),N,INK,l=.75,r=.22,mirror=False,nu=8,nv=4,studs=False)
    for z,y,l in ((3.6,-2.5+dy*.4,2.0),(2.5,-3.6+dy,1.7)): ribbon(k,[(s*2.0,y,z),(s*2.4,y+l*.5,z+.35),(s*2.3,y+l,z+.1)],.55,[N2,W],n=3)
    ribbon(k,[(s*1.9,4.4-dy*.7,3.1),(s*2.2,5.5-dy*.7,3.5),(s*2.1,6.6-dy*.7,3.3)],.6,[N2,W],n=3)
# tail: the torn mouth of the sock
for a,l,c,q in ((90,4.6,(B,N2),1.3),(35,3.8,(W,B2),1.1),(150,4.2,(N2,W),1.1),(-30,3.2,(B2,N2),1.0),(215,3.4,(B,W),1.0)):
    x,z=cos(rad(a)),sin(rad(a)); ribbon(k,[(x*1.0,4.1,5.8+z),(x*1.6,4.2+l*.35,6.2+z*1.4),(x*2.0,4.2+l*.7,6.9+z*1.5),(x*2.6,4.2+l,7.2+z*2.2)],q,c,side=(-z,0,x),n=5,flutter=.1)
# neck and head
limb(k,[(0,-2.4,6.4,1.6),(0,-3.7,7.3,1.2),(0,-4.5,7.8,1.15)],4,N2,seg=10)
n=len(k.parts)
k.blob((3.2,3.1,2.7),B,e=.8,ev=.75,nu=16,nv=8); sk=Surf(k.parts[-1])
k.blob((1.75,4.0,1.1),B,e=.6,nu=12,nv=6,at=(0,-2.6,.0),rot=(4,0,0)); k.blob((1.95,4.0,.8),GU,e=.6,nu=12,nv=5,at=(0,-2.4,-.5),rot=(4,0,0),studs=False)       # muzzle, bare gum
j=len(k.parts); k.blob((1.7,4.3,.6),GU,e=.6,nu=12,nv=5,at=(0,-2.0,0),studs=False)
for y,l in ((-.6,.5),(-1.3,.7),(-2.0,.6),(-2.7,.8),(-3.5,1.15)): k.cone((.62,y,.2),(.72,y+.18,.3+l),.25,W,seg=4,smooth=False,mirror=True)
k.blob((1.8,4.2,.6),N,e=.6,nu=12,nv=4,at=(0,-2.0,-.32),studs=False); k.group(j,T(0,-.2,-1.25,rx=24))
for y,l in ((-1.0,.6),(-1.7,.85),(-2.4,.7),(-3.1,.9),(-3.9,1.35)): k.cone((.72,y,-.7),(.84,y+.2,-.85-l*1.1),.27,W,seg=4,smooth=False,mirror=True)
k.cone((0,-4.2,.3),(0,-5.0,.95),.42,N,seg=4,smooth=False)
for s in (1,-1):                                                         # lips peeled off and flapping, ears as pennants
    ribbon(k,[(s*.8,-3.4,.1),(s*1.35,-2.0,-.1),(s*2.1,-.6,.0),(s*2.9,1.1,-.3)],1.0,[B,B2,B],side=(0,.1,1),n=5)
    ribbon(k,[(s*.7,-2.4,-1.7),(s*1.5,-1.2,-1.8),(s*2.3,.4,-2.1)],.6,[N2,B2],side=(0,.1,1),n=3)
    k.tube([(s*.8,.1,1.0),(s*1.5,1.2,2.2),(s*1.9,3.0,2.7),(s*2.6,5.0,3.6 if s>0 else 2.6)],[.65,.6,.4,.015],N,seg=4,studs=False,smooth=False)
    ribbon(k,[(s*1.2,.9,1.6),(s*1.9,2.4,1.6),(s*2.6,4.2,2.0)],.8,[N2,W],n=4)
    k.slab([(s*x,z) for x,z in [(-.2,-.2),(.7,.1),(1.5,.8),(2.3,1.6),(1.0,1.0),(.1,.5)]][::s],.5,N,bevel=.08,at=(s*.3,-1.45,1.02),rot=(-10,0,s*22),studs=False)
for s in (1,-1): k.eye((s*.98,-1.3,.42),(1.45,.66),E,INK,yaw=s*24,tilt=s*-26,pit=8,slit=.15,mirror=False,rim=1.2)
k.eye((0,-1.02,1.3),(.5,1.05),E,INK,pit=42,slit=.24,mirror=False)
i=len(k.parts); k.tube([(0,-1.6,-1.2),(-.4,-3.0,-1.35),(-1.5,-3.3,-1.0),(-2.6,-2.0,-1.3),(-3.4,-.2,-.8),(-4.1,1.2,-1.3)],[.45,.5,.48,.42,.3,.02],TG,seg=6,studs=False)
k.group(n,T(0,-4.7,8.0,rx=6,rz=-7,s=1.32))
k.nostuds((0,-7,8),2.0); k.glow(E); zdone(k)
