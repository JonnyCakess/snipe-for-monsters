import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z10 import *
# terror bird; stone: rose quartz points as feathers, saw-edged quartz bill
k=zsetup('S074_Quartzy',pitch=.66)
B,D,DD,L,ROCK,INK,GL,W='#ff9df5','#d44fc4','#7a2478','#ffd6fb','#4a2348','#220a24','#c8ff3a','#fff2fd'
# round body carried low between bent legs, neck like a hook
k.blob((4.0,4.9,3.7),B,e=.75,ev=.7,nu=20,nv=10,at=(0,1.1,4.5),rot=(-14,0,0)); body=Surf(k.parts[-1]); O=(0,1.1,4.5)
P,Q=curve([(0,-.2,5.0,1.45),(0,-1.5,5.9,1.05),(0,-2.4,6.6,1.0),(0,-2.9,7.2,1.0)],7); k.tube(P,Q,ROCK,seg=11,studs=False); neck=Surf(k.parts[-1])
# ruff of quartz points round the neck
for i,a in enumerate(range(0,360,30)):
    c,s=cos(rad(a)),sin(rad(a)); b=Vector((c*1.15,-1.15+s*.55,5.65+s*.95)); gem(k,b,b+Vector((c*1.9,.35+.3*s,s*1.6)),.42,[ROCK,DD,D] if i%2 else [DD,D,B],seg=5)
patch(k,body,O,(0,-.75,-.6),oval(0,0,2.4,2.2,12),L,lift=.06,rings=2)
# head: small dark skull, one eye, saw bill made of two crystals
n=len(k.parts)
k.blob((3.1,2.9,3.3),B,e=.8,ev=.75,nu=18,nv=9,at=(0,.2,.75)); hd=Surf(k.parts[-1])
E_=[(-1.0,.42),(-.55,-.3),(0,-.55),(.55,-.3),(1.0,.42),(.45,.3),(0,.12),(-.45,.3)]
decal(k,hd,poly(0,1.36,E_,0,1.5,2),INK,lift=.07,rings=3); decal(k,hd,poly(0,1.33,E_,0,1.17,2),GL,lift=.15,bulge=.08,rings=3); decal(k,hd,oval(0,1.2,.2,.74,7),INK,lift=.27)
for s in (1,-1): gem(k,(s*.05,-1.2,1.86),(s*2.3,-.9,2.75),.34,[DD,D],seg=4,neck=.5)
def bill(up):                                                             # hexagon prism halves with a saw edge
    s=1 if up else -1; R_=[(0,1.0,.78),(-1.4,.82,.72),(-2.9,.58,.62),(-4.3,.05,.1)] if up else [(0,.85,.45),(-1.2,.68,.42),(-2.4,.42,.36),(-3.4,.05,.08)]
    V=[];F=[]
    for y,w,h in R_:
        dz=-.16*(y/2)**2*(1 if up else .4); V+=[(-w,y,dz),(w,y,dz),(w*.95,y,dz+s*h*.45),(w*.4,y,dz+s*h),(-w*.4,y,dz+s*h),(-w*.95,y,dz+s*h*.45)]
    for r in range(3): F+=[(6*r+i,6*r+(i+1)%6,6*r+6+(i+1)%6,6*r+6+i) for i in range(6)]
    F+=[tuple(range(6)),tuple(18+i for i in range(6))]; i=len(k.parts); k.mesh(V,F,D if up else B,studs=False,smooth=False)
    if up: k.parts[-1].data.materials.append(k.mat(L)); [setattr(f,'material_index',1) for f in k.parts[-1].data.polygons if 12<=f.index<18]
    for j in range(5 if up else 4):
        y=-.55-.68*j; w=(1.0 if up else .85)*(1+y/5.2)*.84; dz=-.16*(y/2)**2*(1 if up else .4); l=(1.05,.62)[j%2]*(1-.08*j)*(1 if up else 1.25)
        k.cone((w,y,dz+.1*s),(w*(1.05 if up else 1.25),y-.15,dz-s*l),.27,W,seg=4,smooth=False,mirror=True)
    return i
i=bill(True); k.group(i,T(0,-.85,-.2,rx=2))
i=bill(False); k.blob((.55,2.2,.2),GL,e=.8,nu=8,nv=3,at=(0,-1.3,.06),studs=False); k.group(i,T(0,-.6,-.75,rx=34))
k.blob((1.6,1.9,1.5),INK,e=.8,nu=10,nv=5,at=(0,-.6,-.6),studs=False)
# crest: a fan of long points swept back
for a,l,r in ((-34,2.0,.34),(-14,2.9,.44),(6,3.3,.48),(28,2.5,.42),(50,1.7,.34)): u=Vector((sin(rad(a))*.75,.62,cos(rad(a)))); b=Vector((sin(rad(a))*.8,.55,1.9)); gem(k,b,b+u*l,r,[DD,D,B,W],neck=.72)
k.group(n,T(0,-3.4,7.5,rx=7,rz=-10))
# stub wings: rows of quartz points like a rack of daggers, raised to strike
for (y,z,a,l,r,q) in ((-.1,5.7,58,3.5,.44,0),(.5,5.5,38,3.7,.46,1),(1.1,5.2,18,3.3,.44,0),(1.7,4.9,-2,2.7,.4,1),(2.2,4.6,-22,2.0,.34,0)):
    b=Vector((1.55,y,z)); gem(k,b,b+Vector((cos(rad(a))*l,.35+.25*l*.6,sin(rad(a))*l)),r,[DD,D,B,W] if q else [ROCK,DD,D,B],neck=.75,mirror=True)
limb(k,[(1.3,.0,5.7,.75),(1.9,.8,5.5,.7),(1.9,2.3,4.7,.4)],4,ROCK,seg=8,studs=False,mirror=True)
# tail: three heavy points
for x,l in ((-.7,2.0),(0,2.8),(.7,2.0)): gem(k,(x,2.9,5.1),(x*2.2,2.9+l,5.5+.2*l),.5,[DD,D,B],neck=.6)
# runner's legs with scythe claws
limb(k,[(1.2,1.2,4.0,1.25),(1.75,.3,3.0,.95),(1.8,1.5,1.9,.5),(1.75,.5,.55,.42)],8,B,seg=10,mirror=True)
for z in (1.75,1.25,.85): k.tube([(1.8,1.25-(1.75-z)*.75,z+.16),(1.78,1.2-(1.75-z)*.75,z-.12)],[.62,.52],ROCK,seg=6,studs=False,smooth=False,mirror=True)
for u,l in ((-.55,1.5),(.1,1.8),(.75,1.5)): k.tube([(1.75,.5,.55),(1.75+u*.8,-.4,.5),(1.75+u*1.4,-l,.05)],[.42,.38,.02],ROCK,seg=6,studs=False,smooth=False,mirror=True)
k.cone((1.35,.2,.7),(1.15,-1.0,1.1),.3,W,mid=(1.2,-.5,1.35),seg=5,mirror=True); k.cone((1.75,.8,.5),(1.75,1.7,.05),.3,ROCK,seg=5,mirror=True)
k.nostuds((0,-5.0,8.3),1.5); k.glow(GL); zdone(k,spots=([L,D],.35))
