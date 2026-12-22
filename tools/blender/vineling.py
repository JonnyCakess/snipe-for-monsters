import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z3 import *
k=zsetup('S018_Vineling',pitch=.7)
B,D,DD,L,INK,GL,BONE,FL='#5fd35f','#2f8f3a','#174d24','#b8f07a','#061a0c','#ff3fd0','#f3eccb','#b02a8c'
# a running raptor plaited from jungle vines
P,Q=curve([(0,2.2,4.2,.75),(0,1.0,4.5,1.25),(0,-.6,4.75,1.2),(0,-1.9,5.35,.85),(0,-2.7,6.3,.7)],12); k.tube(P,Q,D,seg=10)
for i in range(3): k.tube(twist(P,[r*.98 for r in Q],1.35,120*i),[.2]+[.4]*11+[.25],(B,B,L)[i],seg=6)
# whip tail ends in a leaf barb
A=[(0,1.8,4.25,.85),(0,3.3,4.0,.6),(.7,4.4,4.6,.42),(.6,5.0,5.9,.3),(-.2,4.7,7.3,.2)]; P,Q=curve(A,12); k.tube(P,Q,B,seg=8); k.tube(twist(P,Q,2.2),[.16]*12+[.03],DD,seg=5,studs=False)
leaf(k,[(-.2,4.7,7.0),(-.5,4.4,8.0),(-.5,3.6,9.0)],1.8,FL,side=(.8,.1,.1),nv=4,cup=.2,studs=False); k.cone((-.52,3.95,8.75),(-.45,3.1,9.3),.18,INK,seg=5)
for y,z,l in ((1.6,5.5,1.0),(.5,5.85,1.25),(-.6,6.0,1.1),(-1.5,6.35,.9)): leaf(k,[(0,y,z-.35),(0,y+.25,z+l*.45),(0,y+.9,z+l)],.9,D,side=(0,.8,-.4),nv=3,cup=0,studs=False)
# head, level: narrow wedge, hooked beak
n=len(k.parts)
k.blob((2.9,2.5,2.9),B,e=.75,ev=.7,nu=18,nv=9,at=(0,.2,.6)); hd=k.parts[-1]
hb.lathe(k,[(0,0),(1.12,.05),(1.0,1.0),(.72,2.0),(.42,2.8),(0,3.05)],B,seg=14,sy=.62,rot=(90,0,0),at=(0,-.55,-.05)); sn=k.parts[-1]; hs=Surf([hd])
k.tube([(0,-2.35,.42),(0,-3.2,.3),(0,-3.95,-.1),(0,-4.1,-1.0),(0,-3.8,-1.6)],[.12,.42,.36,.24,.02],DD,seg=6,studs=False,smooth=False)
for y,z,l in ((-1.5,.55,.65),(-2.15,.48,.8),(-2.8,.42,.7)): k.cone((0,y,z-.1),(0,y+.35,z+l),.2,DD,seg=4,smooth=False)
i=len(k.parts); k.tube([(0,.3,0),(0,-1.0,-.05),(0,-2.2,.05),(0,-3.0,.4)],[.95,.8,.5,.05],D,seg=10,studs=False)
for v in k.parts[-1].data.vertices: v.co.z*=.6
k.blob((1.5,2.9,.3),FL,e=.8,nu=12,nv=4,at=(0,-1.0,.42),studs=False)
for x,y,l in ((.82,-.35,.6),(.72,-1.0,.85),(.55,-1.65,.6),(.36,-2.2,.75)): k.cone((x,y,.3),(x*1.12,y-.12,.4+l),.17,BONE,seg=5,mirror=True)
k.group(i,T(0,.35,-.75,rx=24))
for x,y,l in ((1.02,-.75,.7),(.92,-1.3,1.0),(.78,-1.85,.65),(.62,-2.4,.95),(.42,-2.95,.6)): k.cone((x,y,-.15),(x*1.1,y-.2,-.25-l),.18,BONE,seg=5,mirror=True)
# three eyes, thorn lids
for x,z,s in ((.66,1.12,1),):
    for f in (1,-1):
        E=[(-.62,-.2),(-.2,-.36),(.35,-.2),(.72,.3),(.25,.3),(-.3,.1)]; E=[(a*f,b) for a,b in E]
        decal(k,hs,poly(x*f,z,E,s=1.0,sub=2),INK,lift=.07); decal(k,hs,poly(x*f,z,E,s=.74,sub=2),GL,lift=.15,bulge=.07); decal(k,hs,oval(x*f+.04*f,z+.02,.13,.5,7),INK,lift=.25)
p,m=hs.at(0,1.95); patch(k,hs,(0,.2,.6),(0,-1,.98),oval(0,0,.72,.66,10),INK,lift=.09); patch(k,hs,(0,.2,.6),(0,-1,.98),oval(0,0,.5,.46,10),GL,lift=.17,bulge=.05); patch(k,hs,(0,.2,.6),(0,-1,.98),oval(0,0,.12,.42,6),INK,lift=.27)
k.cone((.2,-1.25,1.22),(1.95,-.8,2.35),.3,DD,seg=5,smooth=False,mirror=True)
# leaf ears and a torn collar
leaf(k,[(1.0,.7,1.3),(2.0,1.0,2.4),(2.6,1.7,3.6)],1.5,B,side=(.55,-.55,.2),nv=4,cup=.25,mirror=True)
leaf(k,[(1.0,.9,.2),(2.1,1.3,.5),(3.0,2.0,.7)],1.2,D,side=(.1,-.3,.8),nv=4,cup=.2,mirror=True,studs=False)
leaf(k,[(0,.7,1.6),(0,1.5,2.7),(0,2.8,3.4)],1.3,D,side=(1,0,0),nv=4,cup=.2,studs=False)
k.group(n,T(0,-3.0,6.9,rx=10,s=1.2))
# raptor legs with a raised hook claw
limb(k,[(.7,1.3,4.6,.8),(1.45,.6,3.8,1.12),(1.75,-.35,2.75,.62),(1.65,.7,1.75,.42),(1.7,1.5,1.35,.38),(1.75,1.0,.45,.45)],11,B,seg=9,mirror=True)
for u in (-.42,0,.42): k.tube([(1.75+u*.5,1.1,.5),(1.75+u*1.3,0,.42),(1.75+u*1.8,-.75,.2)],[.36,.28,.2],D,seg=6,studs=False,mirror=True); k.cone((1.75+u*1.75,-.65,.28),(1.75+u*2.1,-1.6,.02),.2,INK,seg=5,mirror=True)
k.cone((1.3,.6,.7),(1.05,-.45,1.35),.24,INK,mid=(1.15,-.15,.65),seg=5,mirror=True)
# long lash arms
limb(k,[(.7,-1.4,5.0,.55),(1.9,-1.4,4.5,.48),(2.6,-2.4,3.9,.36),(2.35,-3.6,4.1,.34)],8,B,seg=7,mirror=True)
for a,b in ((-.35,.1),(.1,-.15),(.5,.2)): k.cone((2.35+a*.4,-3.55,4.1),(2.3+a*1.6,-4.7,3.2+b),.2,INK,mid=(2.35+a*1.3,-4.4,4.15+b),seg=5,mirror=True)
for x,y,z in ((1.9,-1.35,4.95),(2.6,-2.2,4.25)): k.cone((x,y,z-.1),(x+.55,y+.5,z+.6),.18,DD,seg=4,mirror=True)
k.nostuds((0,-4.8,7.0),1.6); k.glow(GL); zdone(k,spots=([L],.25))
