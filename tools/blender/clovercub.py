import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_zone import *
k=zsetup('S005_Clovercub',pitch=.68)
B,D,CL,CD,CR,INK,GL,BONE='#7be07a','#2f7d45','#3f9e3a','#205c2a','#dff0b4','#0a1a10','#ffb01f','#f6efcf'
# prowling bear: humped shoulders, rump low
k.blob((3.5,5.0,2.9),B,e=.65,ev=.7,nu=18,nv=7,at=(0,1.35,2.75)); k.blob((3.9,2.9,3.1),B,e=.65,ev=.7,nu=18,nv=7,at=(0,-.2,3.25))
back=Surf(k.parts[:])
# shell of overlapping clover leaflets
def lob(s): return [(0,0),(.55*s,.4*s),(.92*s,.95*s),(.85*s,1.45*s),(.42*s,1.62*s),(0,1.38*s),(-.42*s,1.62*s),(-.85*s,1.45*s),(-.92*s,.95*s),(-.55*s,.4*s)]
for y,z,rx,s,xs in ((-.6,4.75,-74,1.4,(0,)),(.3,4.55,-82,1.35,(.85,)),(1.5,4.45,-98,1.55,(0,)),(1.95,4.0,-108,1.3,(.8,))):
    for x in xs: k.slab(lob(s),.3,CL if x==0 else CD,bevel=.07,at=(x,y,z),rot=(rx,0,0) if x==0 else (rx,30,-24),mirror=x!=0,studs=x==0)
for y,z,l in ((-.2,4.7,1.1),(1.1,4.6,1.2),(2.4,4.2,1.1),(3.5,3.5,.9)): k.cone((0,y,z-.2),(0,y+.55,z+l),.33,BONE,seg=6)
# head low and forward, built level
n=len(k.parts)
k.blob((3.1,2.7,2.7),B,e=.65,ev=.7,nu=18,nv=7); hd=Surf(k.parts[-1])
k.blob((1.75,1.9,1.05),CR,e=.65,nu=16,nv=7,at=(0,-1.65,-.12),studs=False)             # upper muzzle
k.box((.95,.5,.5),INK,bevel=.14,at=(0,-2.55,.28),studs=False)
for z,y,w in ((.52,-1.95,.95),(.66,-1.55,1.2)): k.tube([(-w/2,y+.1,z-.12),(0,y-.05,z),(w/2,y+.1,z-.12)],[.05,.13,.05],D,seg=5,studs=False)   # snarl wrinkles
k.blob((1.6,1.75,.9),INK,e=.7,nu=14,nv=6,at=(0,-1.4,-.75),studs=False)
i=len(k.parts); k.blob((1.65,2.1,.62),B,e=.6,nu=14,nv=6,at=(0,-1.35,0),studs=False); k.blob((.85,1.5,.2),'#d6506a',e=.8,nu=10,nv=4,at=(0,-1.3,.34),studs=False)
for x,y,l in ((.6,-2.2,.8),(.2,-2.32,.42),(.68,-1.65,.42)): k.cone((x,y,.15),(x*1.05,y-.08,.25+l),.17,BONE,seg=5,mirror=True)
k.group(i,T(0,0,-1.12,rx=14))
for x,y,l in ((.66,-2.3,.95),(.24,-2.5,.42),(.78,-1.8,.55),(.8,-1.35,.4)): k.cone((x,y,-.4),(x*1.02,y-.1,-.5-l),.2,BONE,seg=5,mirror=True)
seye(k,hd,.86,.42,(.72,.5),GL,INK,tilt=-24,slit=.2)
decal(k,hd,oval(0,.98,.5,.62,12),INK,lift=.05); decal(k,hd,oval(0,.98,.3,.42,10),GL,lift=.1,bulge=.05); decal(k,hd,oval(0,.98,.08,.36,6),INK,lift=.17)
k.box((1.35,.7,.42),D,bevel=.12,at=(.88,-1.2,.86),rot=(-10,-26,10),studs=False,mirror=True)
# trefoil clover ears, torn, dark stems
for a,s in ((-62,.62),(0,.72),(62,.62)): k.slab(lob(s),.26,CL,bevel=.07,at=(1.3,.1,1.45),rot=(0,a+24,-8),mirror=True,studs=False)
k.tube([(1.05,.1,.8),(1.33,.1,1.5)],[.34,.2],CD,seg=7,studs=False,mirror=True)
for a in (-62,0,62): c,s=sin(rad(a+24)),cos(rad(a+24)); k.tube([(1.3,-.1,1.45),(1.3+c*.8,-.1,1.45+s*.8)],[.09,.02],GL if 0 else CD,seg=4,studs=False,mirror=True)
# cheek fur
for z,l in ((.0,.75),(-.45,.9),(-.9,.7)): k.cone((1.25,-.35,z+.1),(1.45+l,-.1,z-.35),.34,D,seg=5,mirror=True,smooth=False)
k.group(n,T(0,-2.5,3.45,rx=8))
# legs: heavy forelimbs with grass-knife claws
k.tube([(1.45,-.5,3.3),(2.05,-.8,2.2),(2.0,-1.0,.8)],[1.0,.8,.72],B,seg=9,mirror=True)
clawfoot(k,(2.05,-1.35,.45),(1.6,1.7,.9),D,BONE,n=4,l=.95,r=.2,nu=12,nv=5)
k.tube([(1.35,2.6,2.6),(1.75,2.5,1.6),(1.7,2.7,.6)],[1.1,.85,.65],B,seg=9,mirror=True)
clawfoot(k,(1.75,2.4,.4),(1.35,1.6,.8),D,BONE,n=3,l=.6,r=.18,nu=12,nv=5)
k.blob((.9,.9,.9),D,e=.9,nu=10,nv=6,at=(0,3.95,3.1),studs=False)
k.glow(GL); k.nostuds((0,-4.2,3.4),1.6); zdone(k)
