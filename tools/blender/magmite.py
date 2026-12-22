import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z13 import *
k=zsetup('S098_Magmite',pitch=.74)
R1,R2,DK,Y,O,INK,GL,CL='#ff3d2e','#c9241c','#4a1416','#ffd23f','#ff9a1f','#16080a','#8dffef','#1c1012'
# tick that drank a volcano: tiny head, legs bowed under a magma-tight belly that stands straight up
C=(0,.55,7.4); hb.lathe(k,[(0,-3.6),(1.3,-3.3),(2.6,-2.2),(3.3,-.6),(3.35,.8),(2.75,2.2),(1.6,3.1),(0,3.4)],O,seg=18,at=C,rot=(-8,0,0),studs=False); ab=Surf(k.parts[-1])
crustplates(k,ab,C,cells(34,2),lambda d,i:(DK if d.z>.62 or i%6==0 else R2 if i%3==0 else R1),gap=.13,lift=.28,keep=lambda d:d.z<.93)
# blow hole
t,m=ab.out(C,(0,-.05,1))
for i in range(7): a=360*i/7; p=t+Vector((cos(rad(a))*.95,sin(rad(a))*.95,-.2)); k.crystal(tuple(p),tuple(p+Vector((cos(rad(a))*.5,sin(rad(a))*.5,.9+.5*(i%2)))),.45,DK,seg=4,neck=.4)
fire(k,t-Vector((.5,0,.2)),1.5,.45,[O,Y,O,R1],lean=(-.4,0)); fire(k,t-Vector((0,0,.2)),2.3,.65,[O,Y,Y,O],lean=(.2,.1)); 
# front body and head shield
k.blob((4.6,4.0,2.7),DK,e=.75,nu=16,nv=6,at=(0,-1.2,3.3)); th=Surf(k.parts[-1])
n=len(k.parts)
hb.lathe(k,[(0,-1.3),(1.9,-1.1),(2.35,0),(2.0,1.2),(1.1,2.0),(0,2.2)],R1,seg=16,sy=.62,rot=(90,0,0)); hd=Surf(k.parts[-1])
k.group(n,T(0,0,0))
E_=[(-.72,.0),(-.2,-.38),(.5,-.28),(.78,.35),(.05,.28)]
blade(k,hd,1.0,.44,[(-.75,-.12),(-.2,-.44),(.5,-.22),(.72,.46),(.05,.28)],GL,INK,rim=1.35,tilt=4,slit=(.14,.6)); blade(k,hd,0,.72,[(-.3,.1),(0,-.42),(.3,.1),(0,.5)],GL,INK,rim=1.5,slit=(.11,.6),mirror=False)
for s in (1,-1): k.slab([(s*x,z) for x,z in [(-.1,-.3),(.9,.0),(2.0,.75),(1.1,.6),(.1,.35)]][::s],.8,DK,bevel=.1,at=(s*.35,-1.15,1.0),rot=(-24,0,s*22),studs=False)
for s in (1,-1): k.tube([(s*1.4,-.1,.8),(s*2.5,-.3,1.6),(s*2.6,-1.1,2.7),(s*2.0,-1.9,3.2)],[.55,.46,.28,.015],CL,seg=6,studs=False,smooth=False)
# drill snout: barbed iron spike glowing at the point
i=len(k.parts); P=[(0,-1.7,-.1),(0,-2.5,-.45),(0,-3.2,-1.2),(0,-3.6,-2.3)]; k.tube(P,[.62,.5,.34,.015],IRON,seg=6,studs=False,smooth=False); paint(k,i,[IRON,IRON,'#ff6a1f'],6)
for y,z,r in ((-2.25,-.2,.58),(-2.7,-.65,.5),(-3.1,-1.1,.4)):
    for a in (20,160,-60,-120,90): d=Vector((cos(rad(a)),0,sin(rad(a)))); p=Vector((0,y,z))+d*r*.7; k.cone(tuple(p),tuple(p+d*.62+Vector((0,.55,.2))),.2,INK,seg=4,smooth=False)
for a in (200,235,270,305,340,160,20): d=Vector((cos(rad(a)),0,sin(rad(a)))); p=Vector((d.x*1.15,-1.75,-.2+d.z*.72)); k.cone(tuple(p),tuple(p+Vector((d.x*.1,-.95,-.25))),.24,'#f6e6cf',seg=4,smooth=False)
for s in (1,-1): k.tube([(s*1.5,-1.1,-.4),(s*2.4,-2.2,-.7),(s*1.75,-3.5,-1.1)],[.48,.42,.015],'#f6e6cf',seg=6,studs=False,smooth=False)
k.group(n,T(0,-2.35,3.85,rx=2,s=1.12))
# legs
for (a,b,c,dd),r in (([(1.6,-2.2,3.3),(3.5,-2.9,5.0),(3.8,-3.3,2.6),(4.1,-3.7,0)],.5),([(2.0,-.8,3.2),(4.0,-.6,5.0),(4.3,-.5,2.6),(4.6,-.3,0)],.5),([(1.7,.6,3.1),(3.5,1.8,4.6),(3.8,2.5,2.4),(4.0,3.0,0)],.5)):
    limb(k,[(*a,r*1.1),(*b,r*1.15)],2,R2,seg=8,mirror=True); limb(k,[(*b,r*1.15),(*c,r*1.2)],2,R2,seg=8,mirror=True)
    k.blob((1.25,1.25,1.25),O,e=1,nu=8,nv=5,at=b,studs=False,mirror=True)
    k.crystal(tuple(b),(b[0]*1.18,b[1]*1.1,b[2]+1.3),.4,DK,seg=4,neck=.3,mirror=True)
    k.cone(c,dd,r*1.1,CL,seg=5,smooth=False,mirror=True)
k.nostuds((0,-5,4),2.2); k.glow(GL,Y); zdone(k)
