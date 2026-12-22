import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S103_Ashen_Archon',pitch=1.0)
P1,P2,PL,DK,B1,B2,INK,O,Y,HOT,BL,W='#ffb070','#d98a52','#ffdcb8','#5a3f38','#3d373f','#57505c','#120b0c','#ff7a1f','#ffd23f','#fff2a0','#4fe8ff','#fff3e2'
# ruler of the ash: a centaur of cooled ash on four basalt-column legs, a sun of basalt columns burning behind a cracked mask
k.blob((5.2,6.4,3.2),P1,e=.72,ev=.7,nu=16,nv=6,at=(0,1.0,4.6)); bd=Surf(k.parts[-1]); C=(0,1.0,4.6)
# ash skirts: layered flakes over the flanks
for e,l,c,off in ((-8,1.5,P2,0),(24,1.5,PL,14)):
    for a in range(-20,201,36): plate(k,bd,C,pit(a+off,e),1.9,l,c,th=.25,raise_=.5,down=(0,0,-1),studs=False)
# legs: broken columns stacked with molten joints
for s in (1,-1):
    for (x0,y0,z0),(x1,y1,z1),(x2,y2),r in (((2.0,-1.0,4.7),(5.0,-2.3,6.4),(6.2,-3.4),.8),((2.0,3.0,4.6),(4.9,3.9,6.0),(6.0,4.8),.75)):
        a,b,c=Vector((s*x0,y0,z0)),Vector((s*x1,y1,z1)),Vector((s*x2,y2,0))
        gem(k,a,b+(b-a)*.12,r,[B1,B1,B2],cut='beryl'); k.blob((r*2.2,)*3,O,e=1,nu=8,nv=5,at=tuple(b),studs=False)
        m=b.lerp(c,.52); gem(k,b+Vector((0,0,.9)),m,r*1.02,[B2,B1,B1],cut='beryl',studs=True); k.tube([m+Vector((0,0,.2)),m-Vector((0,0,.4))],[r*.7,r*.7],O,seg=6,studs=False)
        gem(k,m-Vector((0,0,.2)),c+Vector((0,0,.35)),r*.9,[B1,B1,B1],cut='beryl',studs=True)
        for q in (-32,0,32): d=Vector((s*sin(rad(q+38)),-cos(rad(q+38)),0)); k.tube([c+d*.4+Vector((0,0,.55)),c+d*1.1+Vector((0,0,.5)),c+d*1.75],[.36,.28,.015],INK,seg=4,studs=False,smooth=False)
        for u,h in ((.2,1.2),): gem(k,b+Vector((s*u*.7,u*.5,.2)),b+Vector((s*u*1.2,u*.7,.9+h)),.36,[B1,B2],cut='beryl',seg=5)
# sun of columns behind the shoulders, each one lit at its end, on a burning ring
HC=Vector((0,1.5,9.4))
hb.lathe(k,[(2.3,-.35),(3.3,-.35),(3.3,.35),(2.3,.35)],O,seg=18,loop=True,at=tuple(HC),rot=(82,0,0),studs=False,smooth=False)
n=len(k.parts)
for i in range(11):
    a=-20+22*i; L=(4.6,6.3,5.2,7.0,5.4,7.2,5.8,7.3,5.0,6.5,4.4)[i]; d=Vector((cos(rad(a)),.0,sin(rad(a)))); r=(.7,.86)[i%2]; gem(k,d*2.6,d*(L+.4),r,[B1,B2,(O,Y)[i%2]] if i%2 else [B2,B1,O],cut='beryl',seg=6,studs=True)
k.group(n,T(*HC,rx=8))
# torso
hb.lathe(k,[(0,-2.4),(1.7,-2.2),(1.75,-1.0),(2.1,.6),(1.9,1.6),(.9,2.2),(0,2.3)],P1,seg=16,sy=.8,at=(0,-1.3,7.0),rot=(8,0,0)); to=Surf(k.parts[-1])
for z,w in ((7.9,1.5),(7.1,1.4),(6.3,1.3),(5.5,1.2)):
    for s in (1,-1): plate(k,to,(0,-1.3,z),(s*.42,-1,0),w,1.25,PL if z in(7.9,6.3) else P2,th=.25,raise_=.32,down=(-s*.25,-.2,-1))
crackline(k,to,[(0,8.6),(.15,7.8),(-.15,7.0),(.12,6.2),(0,5.2)],O,r=.17,lift=.4)
# arms: long, open hands with burning palms
for s,dz in ((1,0),(-1,1.0)):
    k.blob((2.0,2.0,1.7),P2,e=.6,nu=12,nv=5,at=(s*2.35,-1.2,8.6),rot=(0,s*18,0)); gem(k,(s*2.6,-1.0,9.0),(s*3.5,-.7,10.2),.5,[B1,B2],cut='beryl'); 
    H=Vector((s*3.7,-4.9,6.6+dz*2.0)); limb(k,[(s*2.5,-1.3,8.3,.72),(s*4.0,-2.2,7.0+dz*.4,.56),(*H,.45)],4,P1,seg=8)
    k.blob((1.3,.9,1.4),P2,e=.7,nu=10,nv=5,at=tuple(H)); k.blob((.75,.4,.8),BL,e=1,nu=8,nv=4,at=tuple(H+Vector((0,-.42,0))),studs=False)
    for u,v,l in ((-.62,.35,1.0),(-.25,.75,1.3),(.25,.75,1.3),(.62,.35,1.0),(-s*.7,-.4,.8)): d=Vector((u,-.15,v)).normalized(); p=H+Vector((u*.8,0,v*.8)); k.tube([p,p+d*l*.7,p+d*l*1.05+Vector((0,-.85,-.1))],[.24,.2,.015],INK,seg=4,studs=False,smooth=False)
# head: tall tragedy mask, cracked, a cold blue fire looks through it
n=len(k.parts)
k.blob((3.3,2.9,3.9),B1,e=.8,nu=10,nv=5,at=(0,.45,.2)); 
hb.lathe(k,[(0,-2.7),(.75,-2.5),(1.55,-1.3),(1.95,.4),(1.8,1.7),(1.1,2.5),(0,2.7)],PL,seg=18,sy=.72,at=(0,-.35,.1)); fc=Surf(k.parts[-1])
arch=[(-1.05,-1.75),(-1.0,-1.0),(-.62,-.45),(0,-.25),(.62,-.45),(1.0,-1.0),(1.05,-1.75),(.6,-1.35),(.2,-1.2),(-.2,-1.2),(-.6,-1.35)]
decal(k,fc,poly(0,0,arch,s=1.12,sub=1),INK,lift=.07,rings=2); 
teeth(k,fc,[(-.95,-1.0),(-.62,-.6),(-.22,-.35),(.22,-.35),(.62,-.6),(.95,-1.0)],[.6,.75,.62,.85,.6,.7],W,r=.2,out=.2,seg=4,smooth=False)
teeth(k,fc,[(-.78,-1.62),(-.3,-1.4),(.3,-1.4),(.78,-1.62)],[.5,.42],W,down=False,r=.18,out=.2,seg=4,smooth=False)
for s in (1,-1):
    decal(k,fc,poly(s*.88,.62,[(s*x,z) for x,z in [(-.62,-.32),(.1,-.32),(.75,.28),(.62,.62),(-.1,.22)]][::s],s=1.22,sub=2),INK,lift=.06); decal(k,fc,poly(s*.88,.62,[(s*x,z) for x,z in [(-.55,-.28),(.1,-.26),(.62,.25),(.5,.48),(-.08,.12)]][::s],sub=2),BL,lift=.14,bulge=.05); decal(k,fc,oval(s*.92,.6,.13,.42,7),INK,lift=.24)
    wrapd=[(s*.75,.15),(s*.85,-.35),(s*1.15,-.9),(s*1.2,-1.5)]; crackline(k,fc,wrapd,DK,r=.12,lift=.3)                    # burnt tear tracks
    k.slab([(s*x,z) for x,z in [(-.05,-.35),(.9,.0),(1.9,.8),(2.6,2.1),(1.4,1.25),(.1,.5)]][::s],.6,B1,bevel=.1,at=(s*.12,-1.62,1.15),rot=(-10,0,s*20),studs=False)
decal(k,fc,poly(0,1.55,[(-.34,0),(0,-.62),(.34,0),(0,.75)],s=1.25,sub=2),INK,lift=.06); decal(k,fc,poly(0,1.55,[(-.3,0),(0,-.52),(.3,0),(0,.62)],sub=2),BL,lift=.14); decal(k,fc,oval(0,1.55,.12,.6,7),INK,lift=.24)
crackline(k,fc,[(.35,2.2),(.62,1.75),(.45,1.4)],O,r=.1); crackline(k,fc,[(-1.5,1.7),(-1.15,1.35),(-1.35,1.0)],O,r=.1); crackline(k,fc,[(-1.7,-.2),(-1.35,-.45),(-1.5,-.9)],O,r=.1)
# beard of ash stalactites
for x,l in ((-1.15,1.0),(-.62,1.6),(0,2.3),(.62,1.75),(1.15,1.1)): icicle(k,(x,-1.0+abs(x)*.35,-2.0+abs(x)*.45),l,.42,(PL,P1)[int(abs(x)*10)%4==2],lean=(0,-.25),seg=5)
for x,h,r in ((-.95,1.7,.42),(0,2.5,.5),(.95,1.8,.42)): fire(k,(x,.3,1.9),h,r,[O,Y,BL,BL],lean=(x*.25,.1))
k.group(n,T(0,-2.6,10.4,rx=10,ry=5,rz=-5,s=.94))
# tail stump of columns
for x,y,z,r in ((0,1.6,.9,.8),(-.75,1.0,.4,.6),(.8,1.1,.6,.6)): gem(k,(x,3.6,5.0),(x*1.8,3.9+y*1.4,5.2+z),r,[B1,B2,O],cut='beryl')
k.nostuds((0,-4.5,10.4),2.3); k.glow(BL,Y,HOT); zdone(k)
