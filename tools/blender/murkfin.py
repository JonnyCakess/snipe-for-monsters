import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S028_Murkfin',pitch=.66)
B,D,DD,L,INK,GL,BONE='#c4e538','#6f8a1a','#2f4a2a','#f0fbb0','#141c08','#ff3a2a','#f7f3dc'; FIN='#1f8f86'
# ambush fish that learned to walk: flat shovel head, long tail, torn sail
k.blob((5.7,4.8,2.9),B,e=.75,ev=.75,nu=24,nv=9,at=(0,-1.0,3.55),rot=(-5,0,0)); hd=Surf(k.parts[-1])
limb(k,[(0,-1.0,3.2,1.6),(0,1.2,2.6,2.1),(.1,3.1,1.8,1.65),(.7,5.0,1.2,1.1),(2.1,6.4,1.6,.75),(3.7,6.9,3.3,.42)],11,B,seg=14); body=Surf(k.parts[-1])
# gape as wide as the head, jutting lower jaw full of needles
k.blob((5.3,3.6,1.7),INK,e=.75,nu=18,nv=6,at=(0,-1.45,2.5),studs=False)
k.blob((5.9,4.6,1.3),D,e=.75,ev=.8,nu=22,nv=6,at=(0,-1.35,1.6),rot=(-3,0,0)); jw=Surf(k.parts[-1])
for x,l in ((-2.3,1.2),(-1.75,.75),(-1.2,1.55),(-.6,.8),(0,1.15),(.6,1.7),(1.15,.75),(1.75,1.35),(2.35,.9)):
    p,m=jw.at(x,1.75); k.cone((p.x*.97,p.y+.2,1.95),(p.x*1.06,p.y-.42,2.15+l),.2,BONE,mid=(p.x*1.05,p.y-.12,2.1+l*.5),seg=5)
for x,l in ((.3,.7),(.95,.95),(1.55,.6),(2.1,.85)):
    p,m=hd.at(x,2.95); k.cone((p.x,p.y+.22,2.85),(p.x*1.02,p.y+.0,2.65-l),.18,BONE,seg=5,mirror=True)
# barbels
for x,y,z,P in ((2.5,-2.3,2.6,[(3.5,-3.3,2.7),(4.3,-3.6,1.6),(4.7,-4.4,.7),(5.3,-4.7,.9)]),(1.1,-3.0,1.2,[(1.4,-4.0,1.1),(1.7,-4.4,.5),(2.2,-5.1,.25)])): limb(k,[(x,y,z,.26)]+[(*p,.17-.05*i) for i,p in enumerate(P)],8,DD,seg=5,studs=False,mirror=True)
# dead stare: eyes sunk in the sides, one flat armoured forehead
k.eye((1.72,-2.62,4.2),(1.85,1.15),GL,INK,yaw=28,tilt=-16,slit=.13)
k.slab([(0,.75),(.45,-.25),(1.3,.02),(2.4,.5),(3.1,1.25),(2.0,1.05),(1.1,1.5),(.5,1.25),(0,2.1),(-.5,1.25),(-1.1,1.5),(-2.0,1.05),(-3.1,1.25),(-2.4,.5),(-1.3,.02),(-.45,-.25)],.55,DD,bevel=.14,at=(0,-2.6,4.68),rot=(-38,0,0),studs=False)
for x,z in ((.45,4.02),): decal(k,hd,poly(x,z,[(-.1,-.22),(.12,-.1),(.16,.2),(-.02,.1)]),INK,lift=.05,mirror=True)
# gill fans flare from the cheeks
c=Vector((2.55,-.6,3.3)); fan(k,c,[c+Vector(v) for v in ((1.0,.5,2.7),(2.0,.4,2.3),(2.6,.3,1.35),(2.75,.3,.3),(2.2,.3,-.7))],FIN,DD,r=.22,notch=.74,mirror=True)
# armour plates down the spine and flanks
for y,z in ((1.2,2.6),(2.4,2.1),(3.5,1.65)):
    for a in (28,62): 
        p,m=body.out((0,y,z),(cos(rad(a)),0,sin(rad(a)))); u=Vector((-sin(rad(a)),0,cos(rad(a)))); w=Vector((0,1,0)); V=[p+m*.02+u*q+w*r for q,r in ((-.5,-.45),(.5,-.45),(.55,.2),(0,.62),(-.55,.2))]; c=sum(V,Vector())/5
        k.mesh(V+[c+m*.42+w*.2]+[c-m*.3],[(i,(i+1)%5,5) for i in range(5)]+[((i+1)%5,i,6) for i in range(5)],DD,studs=False,smooth=False,mirror=True)
# the sail
S=[(-.6,4.6),(-.7,6.6),(.05,6.1),(.45,8.1),(1.0,7.2),(1.75,8.9),(2.1,7.6),(3.0,8.4),(3.05,6.9),(4.0,7.0),(3.8,5.5),(4.9,4.2),(4.6,2.4),(2.0,3.0)]
k.slab([(y,z) for y,z in S],.2,FIN,bevel=0,rot=(0,0,90),studs=False)
for (a,b) in (((-.2,4.4),(-.75,6.9)),((.7,4.5),(.45,8.4)),((1.5,4.6),(1.8,9.25)),((2.4,4.4),(3.1,8.75)),((3.2,3.2),(4.15,7.25)),((4.0,2.7),(5.1,4.3))): k.cone((0,a[0],a[1]),(0,b[0],b[1]),.24,DD,seg=6)
# tail fin
e=Vector((3.6,6.9,3.3)); fan(k,e,[e+Vector(v) for v in ((.3,.2,3.4),(1.5,.5,2.6),(1.9,.6,1.2),(2.0,.6,0),(1.6,.5,-1.0),(.7,.3,-2.1))],FIN,DD,r=.24,notch=.68)
# it drags itself on two thick fin-arms; small keel fins behind
X,Y=3.9,-1.6; limb(k,[(2.1,-.2,2.6,1.05),(3.5,.2,2.9,.85),(4.0,-.5,1.7,.6),(X,Y+.1,.55,.62)],7,B,seg=9,mirror=True)
c=(X,Y,.7); fan(k,c,[(X+cos(rad(a))*2.3,Y+sin(rad(a))*2.3,.05) for a in (-140,-103,-66,-29,8)],FIN,INK,r=.27,notch=.7,mirror=True)
c=Vector((1.3,2.6,2.0)); fan(k,c,[c+Vector(v) for v in ((1.9,-.7,-1.9),(2.5,.3,-1.6),(2.4,1.2,-1.0))],FIN,DD,r=.22,mirror=True)
# muck
runs(k,hd,(0,-1.0,3.55),[(-8,40,-10,1),(188,40,-14,1.1)],D)
for a,e,r in ((20,22,.4),(5,-10,.32),(70,20,.4),(168,18,.42),(182,-8,.3)): patch(k,body,(0,1.2,2.6),pit(a,e),oval(0,0,2*r,2*r,8),DD,lift=.06,bulge=.04)
k.nostuds((0,-3.2,3.9),1.6); k.glow(GL); zdone(k,spots=([D,L],.3))
