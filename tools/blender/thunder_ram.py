import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z16 import *
# upright battering ram: thunderhead fleece, iron anvil brow, one horn snapped off and grown back as lightning
k=zsetup('S123_Thunder_Ram',pitch=.92)
A,A2,A3,C,C2='#ffe066','#e0a520','#8a5a10','#37dcff','#e6fdff'
for s in (1,-1):
    y=-.5*s
    limb(k,[(s*1.4,.4,5.0,1.5),(s*2.1,-.7+y,3.7,1.15),(s*1.9,.7+y,2.2,.62),(s*2.0,.1+y,.9,.62)],6,A,seg=9)
    for d in (-.45,.45): k.tube([(s*2.0+d,.15+y,1.1),(s*2.0+d*1.15,-.3+y,.5),(s*2.0+d*1.3,-1.5+y,.02)],[.55,.62,.12],INK,seg=5,studs=False,smooth=False)
    k.tube([(s*2.0,.2+y,1.05),(s*2.0,.15+y,1.45)],[.95,.85],A3,seg=9,studs=False,smooth=False)
k.blob((4.2,3.2,3.8),A,e=.7,nu=16,nv=7,at=(0,.2,5.9)); bl=Surf(k.parts[-1])
for z,w in ((4.9,1.1),(5.6,1.35),(6.3,1.2)): wrap(k,bl,(0,.2,z),[(sin(rad(a))*1,-cos(rad(a)),0) for a in (-52*w,-26*w,0,26*w,52*w)],A2,r=.2,lift=.3,seg=5)
# fleece
cloud(k,[(0,.9,8.3,6.0,4.2,3.2),(2.7,.2,8.6,2.8,3.0,2.7),(-2.7,.2,8.6,2.8,3.0,2.7),(1.6,-1.0,7.4,2.3,1.8,1.7),(-1.6,-1.0,7.4,2.3,1.8,1.7),(0,2.1,6.4,4.2,2.6,3.0),(1.5,1.8,9.9,2.6,2.3,1.9),(-1.4,1.9,10.0,2.8,2.3,2.1)],cols=(HAZE,STORM,SLATE),seed=5,nu=9,nv=5,hi=.4)
cloud(k,[(0,2.9,4.7,1.7,1.7,1.6),(0,3.7,4.2,1.1,1.1,1.1)],cols=(HAZE,STORM,SLATE),seed=2,nu=7,nv=4)
# arms like piston hammers: hooves for fists
for s,f in ((1,(4.0,-2.6,4.5)),(-1,(-3.9,-2.3,3.9))):
    limb(k,[(s*3.2,.2,8.6,1.2),(s*4.0,.2,6.9,.95),(*f,.8)],5,A,seg=9)
    cloud(k,[(s*4.0,.1,7.0,2.0,2.0,1.5)],cols=(HAZE,STORM,SLATE),seed=8,nu=7,nv=4)
    F_=Vector(f); d=Vector((0,-.45,-.9)).normalized(); k.tube([F_-d*.2,F_+d*.35],[1.15,1.05],A3,seg=9,studs=False,smooth=False)
    for q in (-.62,.62): k.tube([F_+d*.2+Vector((q*.8,0,0)),F_+d*1.1+Vector((q*1.1,-.1,0)),F_+d*2.2+Vector((q*.8,-.35,0))],[.68,.78,.25],INK,seg=5,studs=False,smooth=False)
# head
n=len(k.parts)
k.blob((3.5,3.2,3.2),A,e=.75,nu=16,nv=8); sk=Surf(k.parts[-1])
k.blob((2.7,3.0,3.4),A,e=.7,nu=16,nv=9,at=(0,-1.05,-1.55),rot=(-14,0,0),taper=1.15); mz=Surf(k.parts[-1])
decal(k,mz,[(0,-1.35),(.55,-1.05),(1.0,-1.6),(1.05,-2.5),(.65,-3.05),(0,-3.2),(-.65,-3.05),(-1.05,-2.5),(-1.0,-1.6),(-.55,-1.05)],INK,lift=.07,rings=3)
teeth(k,mz,[(-.85,-1.55),(-.32,-1.4),(.32,-1.4),(.85,-1.55)],[1.0,.5,.5,1.25],WHITE,r=.23,seg=4,out=.2,smooth=False); teeth(k,mz,[(-.7,-2.85),(-.22,-3.0),(.25,-3.0),(.72,-2.85)],[.8,.4,.45,.6],WHITE,down=False,r=.22,seg=4,out=.25,smooth=False)
bolt(k,(0,-2.3,-2.5),(.5,-3.8,-4.1),.3,[C,C,C2],amp=.22,steps=3)
for s in (1,-1):
    decal(k,mz,oval(s*.5,-.62,.5,.26,7,tilt=s*35),INK,lift=.06)
    k.eye((s*1.02,-1.5,.12),(1.55,.68),C,INK,yaw=s*22,tilt=s*-24,pit=2,slit=.15,mirror=False,rim=1.2)
    k.tube([(s*1.4,.1,-.2),(s*2.3,.1,-.5),(s*3.1,-.3,-1.1)],[.3,.45,.015],A2,seg=4,studs=False,smooth=False)
# anvil brow, cracked
k.slab([(-2.0,.05),(-.95,-.05),(0,-.55),(.95,-.05),(2.0,.05),(1.7,.75),(1.2,1.5),(-1.2,1.5),(-1.7,.75)],1.0,STORM,bevel=.12,at=(0,-1.4,1.0),rot=(-4,0,0),only=('-y','+z'))
k.tube([(-.2,-1.9,2.1),(.15,-1.93,1.5),(-.15,-1.96,1.25),(.1,-2.0,.6)],[.05,.13,.13,.03],C,seg=4,studs=False,smooth=False)
# horns: big ribbed curl on the right, stump + lightning on the left
H=[(1.2,.2,1.5,.95),(2.3,1.0,2.6,.95),(3.3,1.7,1.7,.88),(3.7,1.3,-.1,.78),(3.7,-.1,-1.0,.62),(3.7,-1.4,-.3,.45),(3.9,-1.7,.8,.25),(4.3,-1.4,1.6,.03)]
p,r=curve(H,16); r=[q*(1.08 if i%2 else .84) for i,q in enumerate(r)]; i=len(k.parts); k.tube(p,r,SLATE,seg=7,studs=False,smooth=False); paint(k,i,[SLATE,STORM],7)
for o in k.parts[i:]:
    for f_ in o.data.polygons:
        if f_.index<16*7: f_.material_index=(f_.index//7)%2
p,r=curve([(-x,y,z,q) for x,y,z,q in H[:4]],7); m=5; r=[q*(1.08 if i%2 else .84) for i,q in enumerate(r)]; k.tube(p[:m],r[:m],SLATE,seg=7,studs=False,smooth=False)
P=[p[m-1],Vector((-3.9,1.5,.9)),Vector((-3.3,1.2,.5)),Vector((-4.2,.5,-.9)),Vector((-3.4,.0,-.8)),Vector((-4.1,-1.3,-.6)),Vector((-3.5,-1.3,-.1)),Vector((-4.5,-2.3,1.3))]
i=len(k.parts); k.tube(P,[.62,.55,.52,.46,.42,.35,.3,.02],C,seg=4,studs=False,smooth=False); paint(k,i,[C,C,C2,C,C,C2,C2],4)
k.group(n,T(0,-2.0,10.6,rx=10,rz=-6,s=1.08))
k.nostuds((0,-3.8,9.6),2.3); k.glow(C); zdone(k)
