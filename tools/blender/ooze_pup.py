import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z4 import *
k=zsetup('S027_Ooze_Pup',pitch=.7)
B,D,DD,L,INK,GL,BONE='#3fd9a8','#1a8f72','#0c4a40','#b4ffe0','#05211d','#ff3fd0','#f4f0da'
# swamp hound in a stalking bow: rump up, chest at the ground, about to spring
limb(k,[(0,4.1,4.5,.8),(0,3.4,4.75,1.45),(0,2.0,4.0,1.15),(0,.5,3.05,1.6),(0,-.9,2.75,1.45),(0,-1.6,2.9,1.0)],10,B,seg=13); body=Surf(k.parts[-1])
for y,z in ((2.35,4.15),(1.45,3.65),(.55,3.1)): wrap(k,body,(0,y,z),[(cos(rad(a)),-.15,sin(rad(a))) for a in (-30,8,48)],DD,r=.2,lift=.15,mirror=True)
# ooze mane of spikes from skull to tail
for i,(y,z,l) in enumerate([(-1.0,3.9,1.5),(-.2,4.2,1.9),(.7,4.45,1.7),(1.6,4.75,1.4),(2.5,5.4,1.5),(3.3,5.95,1.2)]):
    limb(k,[(.0,y,z-.35,.5),(.22*(-1)**i,y+.35*l,z+.5*l,.3),(.3*(-1)**i,y+l,z+.72*l,.02)],3,D if i%2 else L,seg=6,studs=False)
# head low, one eye
n=len(k.parts)
k.blob((2.9,2.9,2.5),B,e=.8,ev=.85,nu=18,nv=8,at=(0,.3,.35)); hd=Surf(k.parts[-1])
limb(k,[(0,-.5,-.02,1.02),(0,-1.6,-.1,.78),(0,-2.7,-.12,.66),(0,-3.1,-.1,.4)],6,B,seg=12,studs=False); mz=Surf(k.parts[-1])
k.blob((.8,.6,.55),INK,e=.8,nu=9,nv=5,at=(0,-3.2,.2),studs=False)
for y in (-1.95,-2.4): k.tube([(-.55,y,.42),(0,y-.12,.72),(.55,y,.42)],[.04,.12,.04],D,seg=5,studs=False)
k.eye((0,-.92,1.2),(1.95,1.3),GL,INK,mirror=False,slit=0,rim=1.2,pit=14)
k.blob((.3,.3,.74),INK,e=1,nu=8,nv=6,at=(0,-1.43,1.14),rot=(-14,0,0),studs=False)
k.slab([(-1.9,.95),(-1.25,.3),(-.55,-.12),(0,-.34),(.55,-.12),(1.25,.3),(1.9,.95),(.8,.62),(0,.42),(-.8,.62)],.9,DD,bevel=.12,at=(0,-1.08,1.98),rot=(-18,5,0),studs=False)
for s in (1,-1): k.tube([(.75*s,-.9,2.1),(1.15*s,-.85,2.12),(1.6*s,-.45,2.25),(2.05*s,.4,2.85)],[.12,.33,.3,.03],DD,seg=6,studs=False,smooth=False)
k.blob((1.75,2.6,.9),INK,e=.75,nu=12,nv=5,at=(0,-1.3,-.75),studs=False)
i=len(k.parts)
limb(k,[(0,.3,0,.85),(0,-1.2,0,.62),(0,-2.6,0,.5),(0,-3.05,.05,.3)],6,D,seg=10,studs=False)
for v in k.parts[-1].data.vertices: v.co.z*=.62
k.blob((.7,2.2,.25),'#b0308f',e=.8,nu=8,nv=4,at=(0,-1.7,.32),studs=False)
for y,l in ((-2.75,.95),(-2.2,.45),(-1.7,.65),(-1.15,.4),(-.65,.55)): k.cone((.42 if y>-2.7 else .3,y,.15),(.55 if y>-2.7 else .42,y-.1,.3+l),.17,BONE,seg=5,mirror=True)
k.group(i,T(0,.1,-.95,rx=24))
for y,l in ((-2.95,.7),(-2.55,1.15),(-2.0,.5),(-1.5,.75),(-.95,.5)): x=.38 if y<-2.9 else .58; k.cone((x,y,-.3),(x*1.12,y-.06,-.55-l),.18,BONE,seg=5,mirror=True)
string(k,(.5,-2.2,-.6),(.45,-2.1,-1.95),.12,L); string(k,(-.55,-1.6,-.6),(-.5,-1.5,-1.75),.12,L); drip(k,(-.3,-2.6,-2.15),.9,.16,L)
# ears melted into long rags
leaf(k,[(1.0,.6,1.2),(2.0,1.3,1.9),(3.1,2.3,1.7),(3.7,3.0,.9)],1.25,D,side=(.2,.5,.85),nv=5,cup=.3,mirror=True,studs=False)
k.group(n,T(0,-2.35,3.35,rx=7))
# hind legs tall and bent, front legs stretched out
limb(k,[(.85,3.4,4.7,1.0),(1.45,2.7,3.5,1.05),(1.6,2.6,2.6,.6),(1.6,3.9,1.6,.36),(1.6,3.6,.5,.42)],7,B,seg=8,mirror=True)
limb(k,[(1.1,-.3,3.1,.95),(1.95,.4,2.1,.75),(2.15,-.3,1.1,.5),(2.2,-1.7,.7,.42),(2.25,-2.9,.45,.45)],7,B,seg=8,mirror=True)
clawfoot(k,(1.62,3.15,.38),(1.25,1.5,.75),DD,INK,nu=10,nv=5,l=.6,r=.17); clawfoot(k,(2.28,-3.2,.38),(1.4,1.5,.75),DD,INK,nu=10,nv=5,n=4,l=.75,r=.17,yaw=6)
for x,y,z,l in ((.5,.2,1.6,.9),(-.6,.9,1.75,1.2),(.4,1.7,2.7,1.1),(-.3,2.5,3.2,.8)): drip(k,(x,y,z),l,.34,B,seg=5)
drip(k,(2.0,.4,1.6),.95,.3,D,seg=5,mirror=True)
# whip tail, dripping
limb(k,[(0,4.3,4.9,.62),(0,5.4,5.6,.48),(.4,5.9,6.9,.4),(1.2,5.4,7.9,.34),(2.0,4.6,7.9,.36),(2.2,4.3,7.3,.5)],9,B,seg=7,studs=False); k.blob((1.25,1.2,1.3),D,e=.95,nu=9,nv=5,at=(2.2,4.25,7.1),studs=False); drip(k,(2.2,4.25,6.75),1.3,.36,D)
for d in ((1,0,.2),(-.6,-.8,.1),(.2,.9,.5),(0,-.4,1)): v=Vector(d).normalized(); k.cone(tuple(Vector((2.2,4.25,7.1))+v*.45),tuple(Vector((2.2,4.25,7.1))+v*1.25),.24,INK,seg=5)
puddle(k,1.15,D,.2,at=(1.7,3.9,0),seg=11,mirror=True); puddle(k,1.2,D,.2,at=(.1,-3.9,0),seg=14,ph=50)
k.nostuds((0,-3.6,4.2),1.35); k.glow(GL); zdone(k,spots=([L],.2))
