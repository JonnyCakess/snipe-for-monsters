import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S053_Glacier_Gnasher',pitch=.96)
B,D,DD,L,INK,GL,ICE,ID,W,CL='#2f6bff','#1b3fae','#122464','#bfe4ff','#060d26','#ff2e4d','#b8ecff','#5fb7ee','#f6fcff','#0c1430'
# leopard seal the size of a hill, rearing up with a glacier on its back
P,Q=curve([(0,6.6,.75,.45),(0,5.2,1.1,1.05),(0,3.2,1.9,1.95),(0,1.0,2.9,2.6),(0,-.8,4.7,2.45),(0,-1.6,6.7,1.75),(0,-2.1,8.0,1.4)],14); o=k.tube(P,Q,B,seg=14); bd=Surf(o)
def belly(c,n):
    i=min(range(len(P)),key=lambda j:(P[j]-c).length); return abs(c.x)<Q[i]*.72 and (n.y<-.35 or n.z<-.55)
tone(k,o,L,belly)
for i in (6,7,8,9,10):                                                                         # throat folds
    t=(P[i+1]-P[i-1]).normalized(); u=t.cross(Vector((1,0,0))); u=u if u.y<0 else -u; r=Q[i]; k.tube([P[i]+u*(r*cos(rad(a))+.03)+Vector((r*sin(rad(a)),0,0)) for a in (-44,-22,0,22,44)],[.05,.13,.16,.13,.05],ID,seg=4,studs=False,smooth=False)
for j,(i,a,s) in enumerate(((5,20,.55),(6,-15,.7),(7,15,.5),(8,-10,.62),(9,22,.45),(10,-5,.5))):   # leopard blotches
    for q in (1,-1): c=P[i]; patch(k,bd,c,(q*cos(rad(a)),.35,sin(rad(a))),[(-.9*s,-.4*s),(0,-.75*s),(.85*s,-.3*s),(.6*s,.55*s),(-.3*s,.8*s)],DD,lift=.05)
# glacier: leaning blocks split by crevasses
for x,y,z,sx,sy,sz,rx,ry,c in ((0,2.9,5.2,2.5,1.7,3.7,-24,3,ICE),(1.7,2.4,4.2,1.8,1.5,3.0,-20,30,ID),(-1.7,2.5,4.3,1.8,1.6,3.2,-24,-27,ID),(.3,4.4,3.5,1.9,1.4,2.8,-38,8,ID),(-1.3,4.5,2.9,1.4,1.3,2.0,-38,-20,ICE),(1.5,4.4,2.8,1.3,1.2,1.8,-36,24,ICE),(0,1.2,7.6,1.6,1.3,2.8,-20,-5,ID)): k.box((sx,sy,sz),c,bevel=.3,at=(x,y,z),rot=(rx,ry,0),studs=True)
for x,y,z,l,r in ((.5,3.4,6.5,2.6,.6),(-.6,3.1,6.6,1.7,.5),(2.4,2.9,5.2,1.9,.5),(-2.5,3.0,5.4,2.1,.52),(.4,5.3,4.4,1.7,.45),(0,1.7,8.6,1.8,.45)): k.crystal((x,y,z-.4),(x*1.35,y+.55*l,z+l),r,W if l>2 else ICE,seg=5,neck=.4)
crust(k,1.7,.6,W,(0,3.5,7.0),rot=(-24,3,0),seed=9,seg=11,sy=.7)
# flippers with frostbitten claws
for s in (1,-1):
    limb(k,[(s*1.9,-.9,4.5,1.25),(s*3.6,-1.3,3.4,1.05),(s*4.6,-2.1,1.5,.9),(s*4.7,-2.8,.6,.72)],6,B,seg=10)
    n=len(k.parts); k.slab([(s*x,z) for x,z in [(-1.0,1.5),(-1.5,-.4),(-1.45,-1.9),(-.75,-1.5),(-.35,-2.4),(.2,-1.75),(.75,-2.5),(1.05,-1.55),(1.75,-1.8),(1.5,-.2),(.9,1.5)]][::s],.75,D,bevel=.18,only=('+y','-y'))
    for x,z in ((-1.4,-1.7),(-.35,-2.2),(.72,-2.3),(1.65,-1.65)): k.tube([(s*x,-.0,z+.35),(s*x*1.12,.25,z-.45),(s*x*1.2,-.35,z-1.2)],[.32,.3,.015],CL,seg=5,studs=False,smooth=False)
    k.group(n,T(s*4.7,-2.6,.55,rx=-78,rz=s*18)); k.crystal((s*3.6,-1.0,3.7),(s*4.7,-.1,5.0),.45,ICE,seg=4,neck=.4)
for s in (1,-1): fan(k,(s*.2,6.2,.8),[(s*.4,8.4,1.7),(s*1.6,8.5,1.5),(s*2.8,7.8,1.1),(s*2.8,6.6,.6)],D,DD,r=.32,th=.3)
# head: flat skull, gape as wide as a crevasse
n=len(k.parts)
k.blob((3.9,4.0,2.6),B,e=.8,ev=.75,nu=20,nv=8,at=(0,.2,.75)); hd=Surf(k.parts[-1])
k.blob((3.1,3.3,1.5),B,e=.72,ev=.7,nu=16,nv=6,at=(0,-2.0,.45),studs=True); sn=Surf(k.parts[-1])
k.blob((3.2,3.0,2.9),INK,e=.8,nu=14,nv=6,at=(0,-.7,-.9),studs=False)
for s in (1,-1): k.blob((.42,.34,.3),INK,e=.9,nu=7,nv=4,at=(s*.42,-3.42,.95),rot=(0,s*25,0),studs=False)
for x,y,l in ((.42,-3.45,.75),(1.05,-3.1,1.55),(1.42,-2.0,1.15)): trident(k,(x,y,-.02),(x*1.04,y-.12,-.1-l),.27,W,side=(1,.15,0) if x<.5 else (.35,1,0)); trident(k,(-x,y,-.02),(-x*1.04,y-.12,-.1-l),.27,W,side=(1,-.15,0) if x<.5 else (-.35,1,0))
i=len(k.parts); k.blob((3.2,4.0,1.0),L,e=.72,nu=16,nv=5,at=(0,-1.9,-.25),studs=False); k.blob((2.5,3.2,.36),DD,e=.75,nu=12,nv=4,at=(0,-1.75,.2),studs=False)
k.tube([(0,.2,.3),(0,-1.4,.62),(0,-2.6,.55),(0,-3.4,1.0)],[.62,.66,.5,.1],ID,seg=7,studs=False)
for x,y,l in ((.5,-3.65,.7),(1.12,-3.2,1.35),(1.44,-2.1,1.0)):
    for s in (1,-1): trident(k,(s*x,y,.1),(s*x*1.06,y-.1,.2+l),.25,W,side=(1,.15*s,0) if x<.6 else (.35*s,1,0))
for x,y,l in ((-.9,-2.9,1.5),(-.2,-3.6,2.1),(.6,-3.4,1.3),(1.3,-2.2,1.6),(-1.35,-1.7,1.2)): icicle(k,(x,y,-.5),l,.3,ICE,lean=(0,.0),seg=4)
k.group(i,T(0,-.1,-1.3,rx=46))
E_=[(-.72,-.18),(-.2,-.5),(.45,-.38),(.8,.15),(.55,.42),(-.1,.25)]
blade(k,hd,1.08,1.3,E_,GL,INK,s=.9,rim=1.4,tilt=12,slit=(.14,.55))
for s in (1,-1):
    k.slab([(s*x,z) for x,z in [(-1.05,-.3),(.2,-.18),(1.45,.55),(1.1,.95),(.3,.75),(-.2,1.15),(-.95,.4)]][::s],1.0,ICE,bevel=.12,at=(s*1.15,-1.45,1.72),rot=(-14,0,s*20),studs=False)    # ice ledge over each eye
    for j,(z,l) in enumerate(((.7,2.3),(.45,2.6),(.2,2.1))): k.tube([(s*1.2,-2.75,z),(s*(1.3+l*.6),-3.1,z+.15-.2*j),(s*(1.4+l),-2.7,z-.5-.35*j)],[.1,.08,.01],W,seg=4,studs=False)
    k.crystal((s*1.5,.9,1.2),(s*3.0,2.2,2.5),.55,ICE,seg=5,neck=.4); k.crystal((s*1.6,.8,.4),(s*3.0,2.0,.7),.45,ID,seg=5,neck=.4)
for y,l in ((-.7,1.1),(.2,1.6),(1.1,1.9)): k.crystal((0,y,1.6),(0,y+.6,1.9+l),.4,ICE if l>1.5 else ID,seg=4,neck=.4)
k.group(n,T(0,-2.7,8.5,rx=6,s=1.12))
k.nostuds((0,-4.9,8.8),2.3); k.glow(GL); zdone(k,spots=([D,ID],.22))
