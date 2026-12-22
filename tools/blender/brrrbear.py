import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z7 import *
k=zsetup('S051_Brrrbear',pitch=.86)
B,D,DD,L,INK,GL,ICE,ID,W,CL='#c8b6ff','#8a6fdc','#4a3596','#e9e1ff','#140c2e','#c8ff2e','#bfeaff','#74bfe8','#f7fcff','#171230'
# bear that broke half out of its ice block and drags the rest along
M=T(0,2.3,4.1,rx=-9,ry=7,rz=9)
n=len(k.parts); k.box((6.3,5.4,6.0),ICE,bevel=.75,studs=True); blk=Surf(k.parts[-1])
for x,y,z,sx,sy,sz,rx,ry,c in ((2.6,1.5,2.4,2.4,2.6,2.4,12,24,ICE),(-2.7,-.6,-2.0,2.0,3.0,2.2,-8,16,ID),(-2.4,1.8,2.6,2.0,2.0,2.2,20,-18,ID)): k.box((sx,sy,sz),c,bevel=.4,at=(x,y,z),rot=(rx,ry,10),studs=True)
fishbone(k,T(-3.25,.5,.75,rz=-90,ry=-14),.78,'#fff4dc',INK)                                                            # frozen dinner in the side
for x,z,l,r in ((3.2,-1.4,0,0),):
    patch(k,blk,(0,0,0),(1,.12,.1),[(-1.3,-.9),(-.5,-1.3),(.5,-1.1),(1.2,-.4),(1.0,.5),(.2,.95),(-.9,.7)],'#8fd3f4',lift=.06)
    for u in (-.75,-.05,.65): patch(k,blk,(0,0,0),(1,.12+u*.2,.42),[(-.17,-.45),(.17,-.45),(.0,.5)],'#8fd3f4',lift=.07)              # paw print pressed inside the ice
crust(k,3.0,.8,W,(-.2,.5,3.25),seed=4,seg=14,sy=.85,rot=(4,0,0))
for i in range(9): x=-2.8+.7*i; icicle(k,(x,2.55,-2.5),.7+.5*(i%3),.3,(ID,ICE)[i%2],seg=4)
for x,z,dx,dz,l,r in ((2.4,2.2,.7,.7,2.4,.75),(-2.3,2.0,-.8,.6,2.2,.7),(2.9,.2,1.0,.05,2.0,.65),(-2.9,-.1,-1.0,.0,1.9,.62),(.9,2.8,.25,1.0,2.2,.7),(-.9,2.8,-.3,1.0,1.7,.6),(2.4,-1.9,.8,-.5,1.7,.6),(-2.3,-2.1,-.7,-.4,1.7,.6)):
    k.crystal((x,-2.2,z),(x+dx*l*.55,-2.4-l*.75,z+dz*l*.5),r,(ICE,ID,W)[int(abs(x*10))%3],seg=5,neck=.35)                    # broken edge flares round the bear
k.group(n,M)
# bear
k.blob((5.0,4.9,4.5),B,e=.8,ev=.75,nu=18,nv=8,at=(0,-1.0,4.3)); bd=Surf(k.parts[-1])
for s in (1,-1):
    for a,e0 in ((-25,30),(-2,24)): wrap(k,bd,(0,-1.0,4.3),[(s*cos(rad(a))*cos(rad(e)),sin(rad(a))*cos(rad(e)),sin(rad(e))) for e in (62,42,22,2,-16)],DD,r=.2,lift=.1,seg=4)
for x in (-1.5,-.75,0,.75,1.5): icicle(k,(x,-3.0+abs(x)*.25,2.9),1.0+.6*(abs(x)<1),.45,L if x else W,lean=(0,-.2))
# legs: left paw raised to smash
limb(k,[(1.8,-2.0,4.4,1.35),(2.9,-2.8,3.0,1.15),(2.7,-3.2,1.0,1.0)],5,B,seg=11)
clawfoot(k,(2.7,-3.6,.65),(2.5,2.6,1.3),D,CL,n=4,l=1.1,r=.27,nu=12,nv=5,mirror=False)
limb(k,[(-1.8,-2.0,4.6,1.35),(-3.7,-2.7,4.4,1.15),(-4.4,-4.0,5.6,.95)],5,B,seg=11)
i=len(k.parts); k.blob((2.3,1.3,2.3),D,e=.7,nu=12,nv=6); 
for x,z,r in ((0,-.25,.55),(-.7,.55,.27),(0,.75,.29),(.7,.55,.27)): k.blob((r*2,.3,r*1.7),DD,e=.9,nu=8,nv=4,at=(x,-.62,z),studs=False)
for x in (-.82,-.28,.28,.82): k.tube([(x,-.1,.8),(x*1.25,-.45,1.7),(x*1.35,-1.35,2.15)],[.28,.24,.015],CL,seg=5,studs=False)
k.group(i,T(-4.55,-4.6,6.5,rx=16,ry=-10,rz=12))
for (a,b,z),(c,d,e_),r in (((2.86,-2.8,3.0),(2.8,-2.98,2.6),1.2),((2.76,-3.1,1.9),(2.72,-3.16,1.55),1.09),((-3.45,-2.65,4.42),(-3.8,-2.78,4.5),1.2)): k.tube([(a,b,z),(c,d,e_)],[r,r],DD,seg=11,studs=False)
for s in (1,-1): k.blob((2.1,2.2,1.1),D,e=.65,nu=10,nv=5,at=(s*2.5,2.6,.56),studs=False); [k.cone((s*2.5+u,1.7,.6),(s*2.5+u*1.5,.75,.05),.24,CL,seg=4) for u in (-.6,0,.6)]
for s in (1,-1): k.tube([(s*2.0,2.9,2.4),(s*2.4,2.9,.9)],[1.1,.85],B,seg=9,studs=False)
# head
n=len(k.parts)
k.blob((4.1,3.4,3.5),B,e=.8,ev=.75,nu=20,nv=9,at=(0,.1,.45)); hd=Surf(k.parts[-1])
k.blob((2.7,2.6,2.6),INK,e=.8,nu=12,nv=6,at=(0,-1.15,-.8),studs=False)
k.blob((2.3,2.5,1.25),L,e=.7,ev=.7,nu=14,nv=6,at=(0,-1.95,.2),rot=(-10,0,0),studs=False)
k.slab([(-.62,.34),(.62,.34),(.4,-.1),(0,-.36),(-.4,-.1)],.5,INK,bevel=.08,at=(0,-3.2,.62),rot=(-12,0,0),studs=False)
for s in (1,-1): k.tube([(s*.25,-3.12,1.02),(s*.55,-2.5,1.13),(s*.42,-1.75,1.1)],[.1,.12,.03],D,seg=4,studs=False)
i=len(k.parts); k.blob((2.35,2.8,.85),B,e=.7,nu=14,nv=5,at=(0,-1.45,-.35),studs=False); k.blob((1.75,2.2,.3),DD,e=.75,nu=10,nv=4,at=(0,-1.45,.03),studs=False)
for x,y,l in ((.95,-1.0,.7),(.95,-1.65,.6),(.78,-2.3,1.0),(.27,-2.72,.55)): k.cone((x,y,-.1),(x*1.08,y-.15,.1+l),.2,W,seg=4,smooth=False,mirror=True)
for x,y,l in ((-.8,-1.3,.9),(0,-2.2,1.2),(.7,-1.8,1.0)): icicle(k,(x,y,-.55),l,.24,ICE,seg=4)
k.group(i,T(0,-.15,-.85,rx=40))
for x,y,l,r in ((.3,-3.0,.6,.18),(1.05,-1.7,.6,.2),(1.1,-1.2,.7,.2)): k.cone((x,y,-.15),(x*1.05,y-.1,-.3-l),r,W,seg=4,smooth=False,mirror=True)
k.tube([(.78,-2.6,.05),(1.05,-2.95,-.8),(1.0,-2.9,-2.1)],[.3,.26,.015],ICE,seg=5,studs=False,smooth=False,mirror=True)                                            # sabres
# frozen breath
for x,z,l,r,c in ((0,-.05,2.9,.42,W),(-.5,-.25,2.2,.36,ICE),(.52,-.3,2.4,.36,ICE),(-.25,-.65,1.9,.34,ID),(.3,-.75,2.0,.32,W),(.05,.2,1.8,.3,ID)): k.crystal((x*.5,-1.6,-.65+z*.3),(x*2.4,-2.3-l*.95,-.75+z*1.7),r,c,seg=4,neck=.55)
E_=[(-.7,-.02),(-.35,-.36),(.3,-.34),(.78,.12),(.72,.48),(0,.3)]
blade(k,hd,1.08,1.05,E_,GL,INK,s=.98,rim=1.35,tilt=14,slit=(.13,.52))
# rime swept up over the brows, torn ears
for s in (1,-1):
    for x,z,l,c in ((.35,1.45,1.0,D),(.85,1.72,1.4,D),(1.4,1.95,1.5,DD),(1.85,1.75,1.1,D)): p,m=hd.at(s*x,z); k.cone(tuple(p+m*.05-Vector((s*.28,-.1,.22))),tuple(p+Vector((s*l*.7,-.45,l*.62))),.34,c,seg=4,smooth=False)
    k.slab([(s*x,z) for x,z in ([(-.6,-.5),(.6,-.5),(.95,.7),(.35,.45),(.1,1.15),(-.25,.55),(-.6,.75)] if s>0 else [(-.6,-.5),(.6,-.5),(.8,.6),(.2,1.3),(-.5,.9)])][::s],.5,D,bevel=.1,at=(s*1.65,.4,2.1),rot=(-6,s*18,s*10),studs=False)
for x,l in ((-.45,1.3),(.15,1.9),(.6,1.1)): k.crystal((x,.3,1.9),(x*1.8,.9,2.0+l),.36,ICE if l>1.2 else ID,seg=4,neck=.4)
for x,z in ((1.75,.1),(1.8,-.6)): k.cone((x,-.4,z),(x+1.1,.3,z-.7),.42,L,seg=4,smooth=False,mirror=True)
k.group(n,T(.1,-3.9,6.2,rx=3,rz=-6,s=1.12))
k.nostuds((0,-6,6.6),1.8); k.glow(GL); zdone(k,spots=([L,D],.3))
