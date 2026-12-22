import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S102_Inferno_Rex',pitch=.92)
R1,R2,DK,SL,INK,O,Y,HOT,GL,ST,W='#d11f1f','#8f1418','#3a1416','#2c2426','#130a0b','#ff7a1f','#ffd23f','#fff2a0','#b8ff3a','#7a828c','#f6e8d2'
# tyrant with a crown of live fire; the lower jaw is a forged bear trap, bolted on
limb(k,[(0,-1.7,6.3,1.6),(0,.2,5.9,2.25),(0,2.2,5.5,1.9),(.2,4.2,5.2,1.15),(.9,5.8,5.6,.7),(2.0,6.6,6.6,.42),(2.7,6.3,7.7,.12)],11,R1,seg=12); body=Surf(k.parts[-1])
# slag back: broken plates, fire welling up between them
for y,r in ((-.9,1.35),(.7,1.6),(2.3,1.35),(3.7,.9)):
    p,m=body.out((0,y,5.7 if y<2 else 5.3),(0,0,1)); k.blob((r*1.5,1.7,.7),O,e=.9,nu=9,nv=4,at=tuple(p),studs=False)
for y,l,w in ((-1.5,1.5,1.5),(-.1,2.0,1.9),(1.5,1.9,1.8),(3.0,1.5,1.4),(4.3,1.0,1.0)):
    for s in (1,-1):
        p,m=body.out((0,y,5.7 if y<2 else 5.2),(s*.62,0,1)); k.slab([(-w*.5,-.3),(-w*.42,l*.55),(-w*.05,l),(w*.3,l*.6),(w*.5,-.3)],.42,SL if s*(int(y*2)%2*2-1)>0 else '#443236',bevel=0,at=tuple(p),rot=(0,s*24,90),studs=True)
fire(k,(2.6,6.35,7.5),2.0,.55,[R1,O,Y,O],lean=(.1,-.1))
# legs
for s,dy in ((1,-.7),(-1,.6)):
    limb(k,[(s*1.7,.6,5.6,1.75),(s*2.3,-.5+dy*.6,3.9,1.3),(s*2.2,1.0+dy,2.4,.72),(s*2.3,.2+dy,.7,.66)],6,R1,seg=10); clawfoot(k,(s*2.35,-.3+dy,.5),(2.1,2.3,1.0),R2,INK,l=1.0,r=.32,mirror=False,nu=12,nv=5)
    k.cone((s*2.3,.6+dy,.6),(s*2.3,1.7+dy,.05),.3,INK,seg=5)
    hoop(k,(s*2.26,.62+dy,1.55),1.0,1.0,.55,.25,ST,rot=(-24,0,0),seg=8)
    # little arms, big irons
    limb(k,[(s*1.4,-2.2,5.6,.6),(s*2.1,-3.0,4.8,.45),(s*1.8,-3.9,4.9,.36)],3,R1,seg=7)
    for u in (-.35,.3): k.tube([(s*(1.8+u*.5),-3.95,4.9),(s*(1.8+u),-4.7,4.95),(s*(1.7+u),-5.0,4.2)],[.22,.18,.015],INK,seg=4,studs=False,smooth=False)
# neck
k.tube([(0,-1.0,6.6),(0,-2.0,7.8),(0,-2.7,8.6)],[1.9,1.65,1.5],R1,seg=12)
n=len(k.parts)
# skull: box-headed, deep snout
k.blob((4.3,3.3,3.1),R1,e=.6,ev=.6,nu=18,nv=8,at=(0,.2,.6)); sk=Surf(k.parts[-1])
k.blob((3.1,4.3,1.8),R1,e=.42,ev=.5,nu=16,nv=6,at=(0,-2.4,.15),rot=(4,0,0)); sn=Surf(k.parts[-1])
k.blob((3.2,4.4,.5),SL,e=.55,nu=14,nv=3,at=(0,-2.35,-.75),rot=(4,0,0),studs=False)
for x,y,l,r in ((1.35,-1.2,.9,.3),(1.42,-2.0,1.5,.36),(1.38,-2.85,1.0,.32),(1.15,-3.65,1.75,.38),(.42,-4.35,1.05,.3)): k.cone((x,y,-.7),(x*1.06,y-.2,-.85-l),r,W,seg=5,smooth=False,mirror=True)
for s in (1,-1): k.blob((.42,.5,.34),INK,e=1,nu=7,nv=4,at=(s*.62,-4.3,.62),rot=(0,0,s*24),studs=False); hb.rock(k,(.7,1.5,.5),SL,(s*.72,-3.3,1.12),nu=8,nv=4,seed=3,studs=False)
k.crystal((0,-3.7,.9),(0,-3.9,2.35),.5,SL,seg=5,neck=.35); k.crystal((0,-2.75,1.0),(0,-2.7,1.8),.4,SL,seg=5,neck=.35)
# eyes under slabs of slag, third one in the crown's root
for s in (1,-1):
    k.eye((s*1.4,-1.5,1.32),(1.5,.72),GL,INK,yaw=s*18,tilt=-s*30,pit=4,mirror=False,rim=1.3,nu=12,slit=.12)
    k.slab([(s*x,z) for x,z in [(-.95,-.4),(.1,-.1),(1.5,.75),(1.6,1.2),(.3,.8),(-.9,.3)]][::s],1.1,SL,bevel=.12,at=(s*1.12,-1.5,1.93),rot=(-8,s*-6,s*16),studs=False)
k.eye((0,-1.62,2.3),(.55,.95),GL,INK,pit=16,mirror=False,rim=1.4,nu=10)
# crown of fire: iron circlet, tall tongues
hoop(k,(0,.35,2.2),2.05,1.6,.6,.3,ST,rot=(-6,0,0),seg=14); k.blob((3.5,2.7,.9),O,e=.9,nu=12,nv=4,at=(0,.35,2.3),studs=False)
for x,y,h,r in ((0,.2,3.7,.85),(-1.05,.2,2.8,.65),(1.05,.3,3.0,.65),(-1.7,.6,1.9,.45),(1.7,.6,1.8,.45),(0,1.2,2.6,.7),(-.55,-.55,1.8,.42),(.6,-.55,2.0,.42)): fire(k,(x,y,2.35),h,r,[R1,O,Y,O,O] if h<2.7 else [O,Y,HOT,O],lean=(x*.22,.12),wig=.2 if x<=0 else -.2)
# trap jaw: two iron bars, saw plates, hinge bolts, a coal for a trigger plate
i=len(k.parts); J=[(1.75,.7,0),(1.85,-1.0,0),(1.75,-2.6,0),(1.2,-3.9,.05),(0,-4.4,.1)]; Pj=[Vector(p) for p in J]+[Vector((-p[0],p[1],p[2])) for p in J[-2::-1]]; Pj=curve(Pj,14)
for z,w in ((0,.5),):
    V=[];F_=[]; m=len(Pj)
    for a,p in enumerate(Pj):
        t=(Pj[min(a+1,m-1)]-Pj[max(a-1,0)]).normalized(); u=Vector((t.y,-t.x,0)).normalized(); u=u if u.dot(p-Vector((0,-1.4,0)))>0 else -u
        V+=[p+u*.2+Vector((0,0,-.4)),p+u*.2+Vector((0,0,.35)),p-u*.2+Vector((0,0,.35)),p-u*.2+Vector((0,0,-.4))]
        if a: F_+=[((a-1)*4+c,(a-1)*4+(c+1)%4,a*4+(c+1)%4,a*4+c) for c in range(4)]
    F_+=[(0,1,2,3),tuple(4*(m-1)+c for c in range(4))[::-1]]; k.mesh(V,F_,ST,studs=False,smooth=False)
for a in range(1,14):                                                                                         # saw teeth, forge-hot tips
    p=Pj[a]; o=(p-Vector((0,-1.2,0))); o.z=0; o.normalize(); t=(Pj[a+1]-Pj[a-1]).normalized(); l=(1.0,1.45)[a%2]*(1.0 if a not in(6,7,8) else .85); lath(k,p+Vector((0,0,.2)),p+o*.18+Vector((0,0,.3+l)),.72,.26,[ST,'#e8482a',O],side=t,neck=.45,tip=0)
k.blob((2.9,3.7,.5),INK,e=.7,nu=12,nv=3,at=(0,-1.5,-.3),studs=False); k.blob((1.5,1.9,.5),O,e=.8,nu=10,nv=3,at=(0,-1.6,.0),studs=False); k.blob((.8,1.1,.4),Y,e=.8,nu=8,nv=3,at=(0,-1.6,.12),studs=False)
k.group(i,T(0,.2,-1.15,rx=27))
k.blob((2.9,1.8,2.2),INK,e=.8,nu=10,nv=5,at=(0,.0,-1.0),studs=False)
for s in (1,-1):
    k.tube([(s*1.7,.35,-.95),(s*2.4,.35,-.95)],[.72,.72],ST,seg=8,studs=False,smooth=False); k.tube([(s*2.3,.35,-.95),(s*2.62,.35,-.95)],[.36,.3],SL,seg=6,studs=False,smooth=False)
    k.box((.36,.75,2.1),ST,bevel=.08,at=(s*2.12,.25,.15),rot=(-8,0,0),studs=False); rivets(k,[((s*2.28,.15,.85),(s,0,0))],.2,SL)
k.group(n,T(0,-2.9,9.0,rx=9,ry=-4,rz=6))
k.nostuds((0,-6,8.8),1.9); k.nostuds((0,-4.6,10.3),1.6); k.glow(GL,Y,HOT); zdone(k,spots=([R2,'#e8432a'],.3,lambda c,src:src==R1))
