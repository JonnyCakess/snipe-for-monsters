import sys; sys.path.insert(0,__file__.rsplit("/",1)[0])
from helpers_z6 import *
k=zsetup('S042_Dunehopper',pitch=.66)
B,D,DD,L,INK,GL,BONE,OB='#c98b4f','#8f5526','#4c2a16','#f0d3a0','#1d0f0a','#ff3527','#fbeed0','#2f2540'
# giant jerboa: all hind legs, ears and chisel teeth, crouched to spring
k.blob((3.5,4.6,3.7),B,e=.85,ev=.8,nu=18,nv=9,at=(0,.9,4.2),rot=(-32,0,0)); body=Surf(k.parts[-1]); O=(0,.9,4.2)
k.blob((2.4,2.0,2.8),L,e=.9,nu=14,nv=6,at=(0,-.45,4.55),rot=(-25,0,0),studs=False)
for a in (68,42,16,-10): wrap(k,body,O,[pit(x,a) for x in (150,120,90,60,30)],DD,r=.2,lift=.15,seg=5)
# legs
k.blob((1.9,3.5,3.2),B,e=.85,ev=.8,nu=14,nv=8,at=(1.75,.9,3.6),rot=(28,0,0),mirror=True)
limb(k,[(1.95,-.2,2.7,.85),(2.1,1.2,2.2,.55),(2.15,2.7,1.5,.42),(2.15,3.1,.95,.48)],7,D,seg=8,mirror=True,studs=False)
limb(k,[(2.15,3.1,.85,.5),(2.2,1.5,.5,.42),(2.25,-.4,.4,.5),(2.25,-1.3,.38,.42)],6,B,seg=8,mirror=True)
for u in (-.5,0,.5): k.tube([(2.25+u*.6,-1.0,.42),(2.25+u*1.7,-1.9,.55),(2.25+u*2.2,-2.8,.04)],[.34,.3,.015],OB,seg=5,studs=False,mirror=True)
k.cone((2.15,3.2,1.0),(2.3,4.1,1.7),.3,OB,seg=5,mirror=True)
# tail: long whip, fan of obsidian blades
P,Q=curve([(0,2.4,3.0,.62),(0,4.2,2.0,.42),(.4,6.0,2.8,.32),(.6,6.6,5.2,.28),(.2,5.9,7.3,.24)],14); k.tube(P,Q,B,seg=7,studs=False)
for i in (3,6,9,12): k.tube([P[i]-(P[i+1]-P[i])*.25,P[i]+(P[i+1]-P[i])*.25],[Q[i]*1.25]*2,DD,seg=7,studs=False)
for x,y,z in ((-1.5,-.9,1.2),(-.85,-.6,2.3),(.1,-.2,2.9),(1.0,.0,2.2),(1.6,.2,1.0)): k.crystal(P[-1]-Vector((0,0,.2)),P[-1]+Vector((x,y,z)),.32,OB,seg=4,neck=.5,flare=1.3)
# head: a bleached rodent skull pushed through the fur
n=len(k.parts)
hb.lathe(k,[(0,-1.3),(1.2,-1.2),(1.85,-.4),(1.9,.5),(1.5,1.35),(.7,1.85),(0,1.95)],B,seg=20,sy=.92); hd=Surf(k.parts[-1])
hb.lathe(k,[(0,-.6),(1.62,-.4),(1.5,.7),(1.12,1.6),(.82,2.35),(.6,2.75),(0,2.85)],BONE,seg=14,sy=.72,rot=(90,0,0),at=(0,-1.05,-.25),smooth=False); mz=Surf(k.parts[-1])
decal(k,hd,[(-1.8,1.0),(-1.0,.78),(0,.55),(1.0,.78),(1.8,1.0),(1.86,.2),(1.45,-.5),(.6,-.5),(-.6,-.5),(-1.45,-.5),(-1.86,.2)],INK,lift=.06,rings=3)
E_=[(-.8,-.34),(-.1,-.42),(.6,-.1),(.95,.52),(.25,.34),(-.45,.0)]
blade(k,hd,.98,.36,E_,GL,INK,s=1.0,lift=.13,rim=1.2,slit=(.13,.55))
k.tube([(.2,-2.0,.62),(.85,-1.75,.95),(1.6,-1.2,1.5),(2.15,-.7,2.15)],[.12,.32,.3,.03],BONE,seg=5,studs=False,smooth=False,mirror=True)         # brow bone
for s in (1,-1): patch(k,mz,(0,-2.6,-.25),(s*.95,-1,.95),[(-.08,-.34),(.08,-.34),(.1,.05),(.0,.36),(-.1,.05)],INK,lift=.05)                                      # nose slits, no dog nose
for s,l in ((1,2.2),(-1,1.7)): k.tube([(s*.42,-3.0,-.35),(s*.62,-3.75,-.75),(s*.8,-3.85,-.9-l*.6),(s*.72,-3.3,-1.0-l)],[.3,.33,.26,.015],BONE,seg=5,studs=False,smooth=False)
for x,y,l in ((.78,-2.9,.55),(1.02,-2.3,.8),(1.2,-1.7,.55)): k.cone((x,y,-.75),(x*1.05,y-.1,-.8-l),.2,BONE,seg=4,mirror=True)
i=len(k.parts); k.tube([(0,.2,0),(0,-1.2,-.02),(0,-2.4,.1),(0,-2.8,.25)],[1.35,1.15,.7,.4],D,seg=10,studs=False)
for v in k.parts[-1].data.vertices: v.co.z*=.42
k.blob((1.9,2.8,.3),INK,e=.8,nu=10,nv=4,at=(0,-1.1,.42),studs=False); k.blob((.8,1.9,.3),'#8f2a3a',e=.8,nu=8,nv=4,at=(0,-1.1,.56),studs=False)
for s in (1,-1): k.tube([(s*.28,-2.4,.2),(s*.32,-2.85,.95),(s*.28,-2.6,1.7)],[.26,.28,.03],BONE,seg=4,studs=False,smooth=False)
for x,y,l in ((.75,-1.7,.6),(.95,-1.1,.8)): k.cone((x,y,.3),(x*1.05,y-.1,.45+l),.18,BONE,seg=4,mirror=True)
k.group(i,T(0,-.6,-1.0,rx=33))
for x,z,l in ((1.45,-.55,1.5),(1.6,-.05,1.8),(1.3,-1.0,1.2)): p,m=hd.at(x,z); k.cone(tuple(p-m*.1),tuple(p+Vector((l,.9,-.3*l))),.24,DD,seg=4,smooth=False,mirror=True)   # cheek quills
# ears: torn sails, dark inside, swept back
EA=[(-.35,0),(-.95,1.2),(-1.45,2.5),(-1.0,2.75),(-1.3,3.7),(-.55,6.2),(.1,5.0),(.75,4.3),(.55,3.6),(1.45,3.0),(1.4,1.7),(.45,.1)]
for s in (1,-1):
    i=len(k.parts); q=[(x*s,z*(1 if s>0 else .86)) for x,z in EA]
    k.slab(q if s>0 else q[::-1],.3,B,bevel=.06,studs=True,only=('+y',)); k.slab([(x*.62,.4+z*.78) for x,z in (q if s>0 else q[::-1])],.16,'#5b2140',bevel=0,at=(0,-.14,0),studs=False)
    k.tube([(0,-.12,.2),(s*-.1,-.2,2.2),(s*-.4,-.05,5.0*(1 if s>0 else .86))],[.26,.2,.03],DD,seg=5,studs=False)
    k.group(i,T(s*1.3,.45,.75,rx=-20,ry=s*(62 if s>0 else 76),rz=s*24))
for x,l,q in ((0,2.2,.42),(.55,1.5,.34),(-.55,1.6,.34)): k.cone((x,-.1,1.65),(x*1.5,.75,1.8+l),q,DD,seg=5,smooth=False)
k.group(n,T(0,-1.6,6.7,rx=10,s=1.08))
# arms: small, folded, sickle claws
limb(k,[(1.0,-.7,5.0,.5),(1.9,-1.3,4.2,.4),(1.5,-2.5,4.2,.34)],5,B,seg=7,studs=False,mirror=True)
for u in (-.3,.05,.4): k.tube([(1.5+u*.6,-2.4,4.2),(1.5+u*1.4,-3.3,4.15),(1.45+u*1.5,-3.7,3.1)],[.2,.18,.012],OB,seg=5,studs=False,mirror=True)
k.nostuds((0,-4.2,6.4),2.4); k.glow(GL); zdone(k,spots=([L,D],.25))
