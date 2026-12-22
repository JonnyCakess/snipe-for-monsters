import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S063_Abyss_Angler',pitch=.87)
B,D,DD,L,INK,GL,BONE,WD,WL,IR,IL='#ffd700','#c98408','#5a3208','#fff3a0','#140a18','#35ffe0','#fff8e2','#4b2f22','#8a5a38','#3a4a5c','#7d93a6'
# stonefish as big as a boat: it swallowed a wreck, carries the mast for a rod and fishes with the anchor
k.blob((7.4,7.2,5.0),B,e=.62,ev=.6,nu=18,nv=9,at=(0,1.0,4.6),rot=(-6,0,0)); body=Surf(k.parts[-1]); O=(0,1.0,4.6)
# upturned portcullis mouth: a drawbridge jaw whose fangs rise past the eyes
n=len(k.parts)
def bow(a,rx,ry): return Vector((rx*sin(rad(a)),-ry*cos(rad(a)),0))
hb.lathe(k,[(0,-2.3),(1.6,-2.2),(3.15,-1.25),(3.55,.2),(3.5,.75),(3.1,.85),(0,.7)],B,seg=22,sy=.88); jw=Surf(k.parts[-1])
k.blob((5.9,5.0,.7),INK,e=.9,nu=16,nv=4,at=(0,0,.78),studs=False)
k.tube([bow(a,3.38,2.95)+Vector((0,0,.8+.35*(abs(a)/100)**2)) for a in range(-100,101,20)],[.2]+[.36]*9+[.2],D,seg=6,studs=False)
for i in range(11):
    a=-85+17*i; b=bow(a,3.32,2.9)+Vector((0,0,.8)); l=(2.7,1.3,1.9)[i%3]*(1.0 if abs(i-5)>1 else .85)
    if i==5: l=1.0
    m=bow(a,1,1); k.tube([b,b+m*.32+Vector((0,0,l*.55)),b+m*.02+Vector((0,0,l))],[.36,.26,.015],BONE,seg=5,studs=False)
for a in (-64,-38,-13,13,38,64):                                                                                   # dark bars run down the chin
    P=[]
    for z in (.5,.05,-.35,-.62): d=bow(a,1,1); q,m=jw.out((0,0,0),(d.x,d.y,z)); P.append(q+m*.05)
    k.tube(P,[.26,.24,.17,.03],D,seg=4,studs=False)
k.group(n,T(0,-1.75,3.55,rx=-8))
# upper face: three eyes over the bars of teeth
k.blob((5.6,3.0,2.2),INK,e=.75,nu=16,nv=6,at=(0,-1.45,4.75),studs=False)
n=len(k.parts)
k.blob((6.2,4.4,2.7),B,e=.75,ev=.72,nu=22,nv=8); hd=Surf(k.parts[-1])
for x,l in ((.45,.85),(1.2,1.2),): p,m=hd.at(x,-.85); k.cone(tuple(p+Vector((0,.3,0))),(p.x*1.02,p.y-.1,p.z-l),.24,BONE,seg=5,mirror=True)
E_=[(-.85,-.36),(-.1,-.52),(.75,-.14),(1.05,.6),(.2,.42),(-.5,.05)]
blade(k,hd,1.65,.25,E_,GL,INK,s=1.0,lift=.07,rim=1.34,slit=(.15,.72))
decal(k,hd,poly(0,.42,[(0,.72),(.42,.05),(0,-.62),(-.42,.05)],0,1.32,2),INK,lift=.09); decal(k,hd,poly(0,.42,[(0,.72),(.42,.05),(0,-.62),(-.42,.05)],0,1,2),GL,lift=.17,bulge=.08); decal(k,hd,oval(0,.45,.13,.8,7),INK,lift=.3)
# brow: planks of the wreck nailed over the eyes
for s in (1,-1):
    k.box((2.7,.55,.62),WD,bevel=.06,at=(s*1.75,-1.75,1.42),rot=(-18,-s*24,s*20),studs=False); k.box((1.6,.45,.45),WL,bevel=0,at=(s*2.75,-1.1,2.0),rot=(-14,-s*42,s*30),studs=False)
    k.blob((.3,.3,.3),IL,e=1,nu=6,nv=4,at=(s*1.0,-2.15,1.2),studs=False)
k.group(n,T(0,-.95,6.35,rx=-4))
# tiger bands
for y in (2.1,3.4): wrap(k,body,(0,y,4.6),[(cos(rad(a)),(.14 if (a//38)%2 else -.12),sin(rad(a))) for a in range(-24,205,38)],D,r=.24,lift=.05,seg=5)
# ribs of the wreck stand along the back
for y,l,g in ((1.4,2.6,.0),(2.8,2.2,.1),(4.0,1.5,.2)):
    for s in (1,-1):
        p,m=body.out((0,y,4.4),(s*.72,0,1)); L_=l*(1 if s>0 else .7); k.tube([p-m*.3,p+Vector((s*.75,g,L_*.55)),p+Vector((s*.35,g*2,L_*1.1))],[.36,.3,.2],WL if y!=2.8 else WD,seg=4,studs=False,smooth=False)
# mast for a rod: leans over the head, crow of rope, chain, anchor
m0,m1=Vector((-.6,2.2,6.2)),Vector((4.2,-2.5,11.3)); k.tube([m0,m0.lerp(m1,.5),m1],[.5,.4,.3],WD,seg=8,studs=False); 
for f,c in ((.3,BONE),(.62,BONE),(.95,IL)): q=m0.lerp(m1,f); t=(m1-m0).normalized(); k.tube([q-t*.25,q+t*.25],[.5-.12*f+.08]*2,c,seg=8,studs=False)
q=m0.lerp(m1,.72); k.tube([q+Vector((-1.7,-.2,.35)),q+Vector((1.5,.1,-.2))],[.16,.22],WL,seg=6,studs=False)
k.slab([(-1.5,.0),(1.2,-.35),(1.0,-1.2),(.55,-.9),(.35,-1.9),(-.2,-1.25),(-.5,-2.3),(-.85,-1.2),(-1.35,-1.5)],.1,'#e9dfc4',bevel=0,at=tuple(q+Vector((0,.1,.15))),studs=False)      # rag of sail
e=m1+Vector((.05,-.25,-.1)); z=e.z
for i in range(4):
    R0,R1=.3,.09; P=[Vector((R0*.62*cos(rad(a)),0,R0*sin(rad(a)))) for a in range(0,360,60)]; j=len(k.parts); V=[];F=[]
    for a in range(6):
        d=P[a].normalized()
        for w in range(3): V.append(P[a]+d*R1*cos(rad(120*w))+Vector((0,R1*sin(rad(120*w)),0)))
    F=[(a*3+w,a*3+(w+1)%3,((a+1)%6)*3+(w+1)%3,((a+1)%6)*3+w) for a in range(6) for w in range(3)]; k.mesh(V,F,IL,studs=False,smooth=False); k.group(j,T(e.x,e.y,z-.3-i*.44,rz=90*(i%2)+20))
az=z-2.1; n=len(k.parts)
k.tube([(0,0,.2),(0,0,-2.2)],[.2,.26],IR,seg=6,studs=False); k.box((1.7,.3,.3),IR,bevel=0,at=(0,0,-.25),studs=False)
k.tube([(-1.55,0,-1.15),(-1.15,0,-1.95),(0,0,-2.4),(1.15,0,-1.95),(1.55,0,-1.15)],[.16,.26,.32,.26,.16],IR,seg=6,studs=False)
for s in (1,-1): k.slab([(s*1.05,-1.35),(s*1.62,-.45),(s*2.05,-1.35)][::s],.32,IR,bevel=0,studs=False)
k.blob((.95,.95,.95),GL,e=1,nu=10,nv=6,at=(0,-.12,-1.2),studs=False)                                             # stolen light as bait
for a in range(0,360,90): k.tube([(.12*cos(rad(a)),-.12+.12*sin(rad(a)),-1.9),(.62*cos(rad(a)),-.12+.62*sin(rad(a)),-1.25),(.3*cos(rad(a)),-.12+.3*sin(rad(a)),-.55)],[.12,.11,.08],IR,seg=4,studs=False)
k.group(n,T(e.x,e.y,az,rz=14,ry=-9))
# legs: thick fins that grew claws
for x,y,s in ((3.2,-.4,1),(2.9,3.2,.9)):
    limb(k,[(x*.75,y+.2,3.9,1.25*s),(x*1.22,y,3.0,1.1*s),(x*1.32,y-.2,1.2,.8*s)],5,B,seg=9,mirror=True)
    c=Vector((x*1.32,y-.2,.95)); fan(k,c,[c+Vector((cos(rad(a))*2.1*s,sin(rad(a))*2.1*s,-.9)) for a in (-128,-92,-56,-20)],D,DD,r=.32,notch=.74,mirror=True)
    k.cone(tuple(c+Vector((.5,.2,.9))),tuple(c+Vector((1.7,.7,1.9))),.36,DD,seg=5,smooth=False,mirror=True)
# cheek fins and tail
c=Vector((3.3,.9,5.0)); fan(k,c,[c+Vector(v) for v in ((.7,.9,2.0),(1.9,1.0,1.4),(2.3,1.1,.3),(1.8,1.0,-.7))],D,DD,r=.24,notch=.68,mirror=True)
limb(k,[(0,3.6,4.4,1.5),(0,5.0,4.2,.95),(.2,5.9,4.7,.65)],4,B,seg=10); c=Vector((.2,5.8,4.7)); fan(k,c,[c+Vector(v) for v in ((-.3,.6,2.6),(.2,1.7,2.1),(.4,2.3,.7),(.3,2.0,-.8),(0,1.1,-1.9))],D,DD,r=.26,notch=.68)
barnacle(k,body,O,[(pit(20,25),.5,.5),(pit(165,28),.48,.45)],BONE,D)

k.nostuds((0,-3.2,6.4),2.6); k.glow(GL); zdone(k,spots=([L,D],.3))
