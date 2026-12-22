import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z8 import *
k=zsetup('S061_Shellybop',pitch=.82)
B,D,DD,L,INK,GL,FL,FD,PE='#fff1d6','#d08a4e','#7a4324','#ffffff','#0b1a22','#ff3fa0','#2a8791','#134a58','#ff9d7a'
# something in a stolen murex shell: eyes in the dark of the opening, a rasp for a tongue, two clubs for arms
n=len(k.parts); C=(0,.5,5.2)
hb.lathe(k,[(0,-3.5),(1.1,-3.2),(2.5,-1.7),(3.2,.1),(3.05,1.35),(2.1,1.75)],B,seg=20)
hb.lathe(k,[(2.15,1.3),(2.35,2.3),(2.0,3.0),(1.35,3.2)],B,seg=16); hb.lathe(k,[(1.4,2.9),(1.55,3.7),(1.2,4.3),(.75,4.4)],B,seg=14); hb.lathe(k,[(.8,4.2),(.9,4.8),(.45,5.5),(0,6.4)],D,seg=10,studs=False)
W=k.parts[n:]; 
# murex thorns on the shoulder of every whorl, curved up
for r,z,l,q,N,ph in ((3.0,1.1,2.2,.48,8,-45),(2.2,2.65,1.4,.36,6,-60),(1.4,4.0,.95,.26,5,-30)):
    for i in range(N):
        a=ph+(360/N)*i
        if r==3.0 and (-118<((a+180)%360-180)<-62): continue
        c,s=cos(rad(a)),sin(rad(a)); ll=l*(1 if i%2 else .72)
        k.tube([(c*(r-.35),s*(r-.35),z-.15),(c*(r+ll*.55),s*(r+ll*.55),z+ll*.12),(c*(r+ll*.85),s*(r+ll*.85),z+ll*.75)],[q,q*.62,.015],D if i%2 else DD,seg=5,studs=False,smooth=False)
for z,r in ((-.9,2.98),(.0,3.24),(-1.75,2.52)):                                                    # brown spiral bands
    k.tube([(cos(rad(a))*r,sin(rad(a))*r,z+.0016*(a+50)) for a in range(-35,216,25)],[.05]+[.17]*9+[.05],D,seg=5,studs=False)
M=T(0,.5,5.3,rx=-9,ry=11); k.group(n,M); sh=Surf(k.parts[n])
# opening: teardrop, flared lip on one side
o=[(-.2,2.0),(.75,1.75),(1.55,1.0),(1.85,.0),(1.7,-1.0),(1.1,-1.95),(.2,-2.6),(-.7,-2.4),(-1.45,-1.5),(-1.8,-.4),(-1.65,.8),(-1.05,1.7)]
cx,cz=-.1,5.0
decal(k,sh,poly(cx,cz,o,0,1.16,2),PE,lift=.12,rings=3); decal(k,sh,poly(cx,cz,o,0,.98,2),INK,lift=.24,rings=3)
P=[sh.at(cx+x*1.14,cz+z*1.14) for x,z in o]; k.tube([l+m*.18 for l,m in P[:8]],[.1,.3,.42,.46,.44,.4,.3,.1],B,seg=6,studs=False,smooth=False)
k.tube([l+m*.14 for l,m in P[7:]+P[:1]],[.1,.2,.24,.24,.2,.1],PE,seg=6,studs=False)
for x,z,l in ((1.55,1.55,1.5),(2.05,.55,1.75),(2.05,-.6,1.6),(1.6,-1.7,1.25)):                      # lip claws close over the hole like bars
    p,m=sh.at(cx+x*1.05,cz+z*1.05); k.tube([p,p+m*.95+Vector((-.1,0,.12)),p+m*1.0+Vector((-l*.75,0,-.05)),p+m*.55+Vector((-l*1.15,0,-.3))],[.36,.3,.2,.015],D,seg=5,studs=False,smooth=False)
# eyes in the dark, one big one small
E_=[(-.8,-.28),(0,-.44),(.75,-.1),(.95,.45),(.2,.34),(-.45,.08)]
decal(k,sh,poly(cx+.62,cz+.72,E_,0,1.06,2),GL,lift=.42,bulge=.12); decal(k,sh,poly(cx-.78,cz+.6,[(-x,z) for x,z in E_][::-1],0,.86,2),GL,lift=.42,bulge=.12)
decal(k,sh,oval(cx+.62,cz+.78,.17,.72,7),INK,lift=.62); decal(k,sh,oval(cx-.78,cz+.65,.15,.58,7),INK,lift=.62)
for x,z,l in ((-.95,-.35,.75),(-.6,-.55,1.05),(.35,-.6,.95),(.8,-.4,.7),(1.15,-.1,.5)): p,m=sh.at(cx+x,cz+z); k.cone(tuple(p+m*.2),tuple(p+m*.55+Vector((0,0,-l))),.2,L,seg=4,smooth=False)      # fangs over the tongue
# rasp tongue: broad ribbon with rows of hooks
p0,m0=sh.at(cx-.15,cz-1.0); tp,tr=curve([(p0.x,p0.y+.2,p0.z,.75),(-.3,-3.6,3.35,.8),(-.35,-4.3,2.0,.75),(-.2,-4.6,.85,.7),(.0,-5.6,.4,.62),(.25,-6.4,1.0,.5),(.3,-6.3,1.75,.3)],12)
i=len(k.parts); V=[];F=[]
for j,(p,r) in enumerate(zip(tp,tr)):
    t=(tp[min(j+1,12)]-tp[max(j-1,0)]).normalized(); u=Vector((1,0,0)); u=(u-t*u.dot(t)).normalized(); w=t.cross(u)
    V+=[p-u*r-w*.1,p-u*r*.5+w*.16,p+u*r*.5+w*.16,p+u*r-w*.1,p-w*.24]
    if j: F+=[((j-1)*5+q,(j-1)*5+(q+1)%5,j*5+(q+1)%5,j*5+q) for q in range(5)]
F+=[(0,1,2,3,4),tuple(12*5+q for q in range(5))]; k.mesh(V,F,FL,studs=False,smooth=False)
for j in range(1,12):
    p,r=tp[j],tr[j]; t=(tp[j+1]-tp[j-1]).normalized(); u=Vector((1,0,0)); u=(u-t*u.dot(t)).normalized(); w=t.cross(u)
    for q in ((-.75,0,.75) if j%2 else (-.38,.38)): a=p+u*r*q+w*.05; k.cone(tuple(a),tuple(a+w*.5-t*.32),.15,L,seg=4,smooth=False)
# legs and arms of whatever lives inside
limb(k,[(1.1,.5,2.9,1.15),(1.75,.1,2.1,1.0),(1.9,.2,1.0,.75)],5,FL,seg=10,mirror=True); clawfoot(k,(1.95,-.3,.5),(1.9,2.2,1.0),FL,INK,l=.8,r=.26,yaw=12,nu=12,nv=5)
for s,Q in ((1,[(2.3,-.9,4.0,.6),(4.0,-1.3,3.5,.55),(4.9,-1.9,4.5,.5),(4.7,-2.9,5.7,.55)]),(-1,[(-2.3,-.8,4.0,.6),(-3.9,-1.0,3.2,.55),(-4.6,-2.1,2.6,.5),(-4.4,-3.2,2.2,.55)])):
    limb(k,Q,7,FL,seg=8); c=Vector(Q[-1][:3])+Vector((0,-.2,.35 if s>0 else -.1)); k.blob((2.1,2.0,2.1),B,e=.75,nu=14,nv=7,at=tuple(c)); 
    for d,l in (((s*.9,-.2,.35),1.0),((0,-.6,.9),1.0),((-s*.3,-1,.15),1.1),((s*.5,-.8,-.5),.9),((0,.4,.95),.8)): d=Vector(d).normalized(); k.cone(tuple(c+d*.75),tuple(c+d*(1.0+l)),.36,DD,seg=5,smooth=False)
limb(k,[(0,2.2,3.2,.9),(0,3.7,2.0,.65),(.5,5.0,1.1,.42),(1.3,5.7,1.6,.12)],6,FL,seg=8)
barnacle(k,sh,(0,.5,5.0),[(pit(-25,-25),.42,.4),(pit(-12,-8),.3,.32),(pit(120,-5),.5,.45),(pit(100,12),.35,.35)],PE,DD)
k.nostuds((0,-2.5,5.2),2.1); k.glow(GL); zdone(k,spots=([D,PE],.22))
