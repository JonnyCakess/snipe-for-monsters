import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S097_Emberkin',pitch=.66)
O,OD,Y,RD,INK,GL,ASH='#ff7b2e','#d9501a','#ffd23f','#ff3a12','#160c0a','#e6ff4a','#efe2d0'
# charcoal burner: a lump of live coal on spider-thin charred limbs, four arms, carrying its own burning firewood on its back
i0=len(k.parts); k.blob((4.3,3.6,4.3),O,e=.75,ev=.7,nu=18,nv=8,at=(0,.4,4.5),rot=(12,0,0)); bd=Surf(k.parts[-1]); C=(0,.4,4.5)
crustplates(k,bd,C,cells(22,4),[CHAR,'#3a302d'],gap=.2,lift=.22,keep=lambda d:d.y>.05 or d.z<-.45 or abs(d.x)>.8)
# firewood
Rnd=random.Random(3)
for a,l,r,ty in ((-50,5.6,.42,.1),(-33,6.6,.46,.6),(-15,7.1,.52,.1),(3,7.4,.42,.7),(19,6.7,.5,.1),(36,6.9,.44,.6),(53,5.2,.42,.1)):
    b=Vector((0,2.2+ty,5.1)); d=Vector((sin(rad(a)),.2,cos(rad(a)))); log(k,b-d*.8,b+d*l,r,[CHAR,'#3a302d',CHAR,O],seed=int(a+90),seg=6)
hoop(k,(0,2.6,6.2),2.0,1.05,.5,.25,IRON,rot=(-16,0,0),seg=12)
# head: a coal cracked in two, jaw sits askew
n=len(k.parts)
k.blob((4.7,3.7,3.7),O,e=.78,ev=.72,nu=20,nv=9); hd=Surf(k.parts[-1])
crustplates(k,hd,(0,0,0),cells(20,9),[CHAR,'#3a302d'],gap=.2,lift=.24,keep=lambda d:d.z>.35 and d.y>-.6 or d.y>.2)
up=[(-2.0,.32),(-1.45,-.18),(-1.0,.02),(-.45,-.5),(.1,-.22),(.6,-.72),(1.1,-.5),(1.75,-.62)]
up=[(x,z-.13*x+.05) for x,z in up]
lo=[(1.5,-1.45),(.95,-1.62),(.4,-1.3),(-.1,-1.5),(-.7,-.95),(-1.15,-.8),(-1.6,-.2)]
decal(k,hd,poly(0,0,up+lo,sub=2),INK,lift=.06)
teeth(k,hd,[(-1.55,.15),(-1.0,.15),(-.45,-.3),(.1,-.22),(.62,-.68),(1.15,-.62)],[.55,.95,.6,1.05,.6,.8],ASH,r=.24,out=.3,seg=4,smooth=False)
teeth(k,hd,[(-1.2,-.8),(-.72,-1.05),(-.05,-1.4),(.45,-1.22),(1.0,-1.55)],[.75,.5,.85,.55,.75],ASH,down=False,r=.22,out=.36,seg=4,smooth=False)
E_=[(-.75,.12),(-.2,-.42),(.5,-.3),(.8,.42),(.1,.34)]
blade(k,hd,.98,.66,E_,GL,INK,s=.92,tilt=8,rim=1.5,slit=(.14,.6)); blade(k,hd,0,1.22,[(-.3,0),(0,-.5),(.3,0),(0,.55)],GL,INK,s=1,rim=1.5,slit=(.11,.6),mirror=False)
for s in (1,-1): k.slab([(s*x,z) for x,z in [(-.3,-.25),(.5,.0),(1.7,.75),(2.3,1.5),(1.2,1.0),(.2,.5)]][::s],.6,CHAR,bevel=.1,at=(s*.45,-1.68,1.15),rot=(-14,0,s*24),studs=False)
k.group(n,T(0,-1.35,7.2,rx=6,rz=5,ry=-4))
# limbs: burnt sticks with ember joints
def arm(P,r,s,claw,yaw=0):
    for a,b in zip(P,P[1:]): limb(k,[(*a,r*1.05),(*((Vector(a)+Vector(b))/2),r*.8),(*b,r*1.05)],2,CHAR,seg=7,smooth=False)
    for j in P[1:-1]: k.blob((r*2.7,)*3,O,e=1,nu=8,nv=5,at=j,studs=False)
    h=Vector(P[-1]); k.blob((1.25,1.3,1.1),O,e=.7,nu=10,nv=5,at=h)
    for u in claw: d=Vector(u); k.tube([h+d*.35,h+d*1.0+Vector((0,0,.1)),h+d*1.0+Vector((d.x*.5,-.75,-.55))],[.26,.24,.015],INK,seg=5,studs=False)
for s in (1,-1):
    up_=1 if s<0 else 0
    arm([(s*1.8,-.2,5.6),(s*3.6,.2,6.3+.5*up_),(s*3.6,-1.9,7.6+1.0*up_)],.42,s,[(-.75,-.1,.6),(0,-.1,1),(.75,-.1,.6)])
    arm([(s*1.7,-.7,4.1),(s*3.3,-.6,3.0),(s*3.1,-2.6,1.0)],.46,s,[(-.7,-.7,-.1),(0,-1,0),(.7,-.7,-.1)])
    k.tube([(s*1.2,.6,3.0),(s*2.1,-.3,2.2),(s*1.7,1.0,.9)],[.75,.6,.42],O,seg=8); clawfoot(k,(s*1.75,.5,.45),(1.5,2.0,.9),CHAR,INK,l=.55,r=.22,nu=10,nv=5,mirror=False,studs=False)
# fuse tail with a spark
P=curve([(0,1.9,3.0),(-.6,3.2,2.0),(-1.6,3.7,2.4),(-2.6,3.3,3.6)],10); k.tube(P,[.3]*8+[.26,.24,.2],OD,seg=6,studs=False)
k.blob((1.0,1.0,1.0),RD,e=.7,nu=8,nv=5,at=tuple(P[-1]),studs=False,smooth=False)
for i in range(6): a=60*i; k.cone(tuple(P[-1]),tuple(P[-1]+Vector((cos(rad(a))*.5,-.2,sin(rad(a))*.5+.75))*(1.3 if i%2 else 1.0)),.3,(Y,O)[i%2],seg=4)
k.nostuds((0,-3.5,7.2),2.0); k.glow(GL,Y); zdone(k)
