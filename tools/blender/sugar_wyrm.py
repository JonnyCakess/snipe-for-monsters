import sys; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_z5 import *
k=zsetup('S038_Sugar_Wyrm',pitch=.87)
B,D,DD,L,INK,GL,ICE,PK='#b388ff','#7443d0','#3f1f86','#f1e6ff','#160636','#f6ff2e','#e4fbff','#ff7ad0'
# lindworm of twisted sugar: two arms, no legs, tail ends in a club of rock candy
P=[(0,-2.9,7.5,1.0),(0,-2.3,6.1,1.2),(0,-1.5,4.4,1.55),(0,.2,2.6,1.75),(.9,2.4,1.55,1.6),(.6,4.8,1.3,1.38),(-1.6,6.0,1.15,1.15),(-3.6,4.9,1.05,.95),(-4.2,2.8,1.4,.75),(-4.1,1.3,2.9,.55),(-3.8,.9,4.5,.42)]
p,r=curve(P,30); rope(k,p,r,(B,D,B,L),seg=12,lobes=4,twist_=13,depth=.12)
# rock candy: crystals along the spine
import random; rnd=random.Random(4)
for i,l in ((3,1.3),(5,1.7),(7,2.0),(9,2.2),(11,2.0),(13,1.7),(15,1.5),(17,1.3),(19,1.1),(21,.9)):
    t=(p[i+1]-p[i-1]).normalized(); up=(Vector((0,.45 if i<9 else 0,1 if i>6 else .25))+(Vector((0,1,0)) if i<7 else Vector())); up=(up-t*up.dot(t)).normalized(); s=t.cross(up)
    for u,q,c in ((0,1,ICE),(.55,.68,B),(-.6,.6,PK if i%4==1 else D)):
        d=(up+s*u+t*rnd.uniform(-.1,.35)).normalized(); a=p[i]+d*r[i]*.75; k.crystal(a,p[i]+d*(r[i]+l*q),.4*q+.06,c,seg=5)
e=p[-1]; k.tube([e-Vector((0,0,.3)),e+Vector((.05,-.1,2.6))],[.2,.16],L,seg=6,studs=False)
for i in range(13):
    a=rad(137.5*i); z=-.4+i*.21; d=Vector((cos(a),sin(a),(-.45+.13*i))).normalized(); c=e+Vector((0,-.05,.6+z*.55)); k.crystal(c,c+d*(1.25+.35*(i%3)),.36,(ICE,B,D,PK)[i%4],seg=5)
# arms prop the chest up
k.tube([(1.1,-1.5,4.7),(2.5,-1.0,4.3),(3.1,-1.7,2.7),(3.0,-2.7,1.0)],[.85,.75,.56,.5],B,seg=9,mirror=True)
for a,b,q in (((2.5,-.8,4.4),(3.4,.4,5.6),.42),((2.7,-.7,4.0),(4.0,.1,4.4),.3)): k.crystal(a,b,q,ICE,seg=5,mirror=True)
k.blob((1.5,1.6,.95),D,e=.65,nu=12,nv=5,at=(3.0,-2.9,.5),mirror=True)
for u in (-.55,0,.55): k.cone((3.0+u,-3.4,.55),(3.0+u*1.6,-4.7,.03),.27,ICE,mid=(3.0+u*1.35,-4.1,.72),seg=5,mirror=True)
# head: long needle-jawed snout, one eye
n=len(k.parts)
k.blob((2.9,3.1,2.5),B,e=.72,ev=.7,nu=20,nv=9,at=(0,.2,.35)); sk=Surf(k.parts[-1])
k.eye((0,-1.2,.92),(2.35,.95),GL,INK,mirror=False,slit=.12,rim=1.22,nu=16,pit=18)
U,ur=curve([(0,-.5,-.35,1.15),(0,-2.0,-.45,.8),(0,-3.6,-.55,.5),(0,-4.7,-.3,.62),(0,-5.25,-.35,.3)],8); k.tube(U,ur,B,seg=10)
k.crystal((0,-4.6,.0),(0,-4.9,1.35),.3,ICE,seg=5)
i=len(k.parts); q,qr=curve([(0,.2,0,1.0),(0,-1.6,-.02,.62),(0,-3.2,0,.44),(0,-4.4,.08,.5),(0,-4.8,.12,.22)],7); k.tube(q,qr,D,seg=9)
for j,(y,l) in enumerate(((-1.5,.9),(-2.5,1.3),(-3.4,.9),(-4.3,1.5))):
    x=.62-.07*(-y-1.3) if y>-3.6 else .42; k.crystal((x*.8,y,.12),(x+.32,y-.18,.2+l),.23,ICE,seg=4,mirror=True)
k.group(i,T(0,-.3,-1.2,rx=27))
for y,l in ((-1.9,.9),(-2.9,1.35),(-3.8,.9),(-4.7,1.7)): x=.68-.08*(-y-1.7) if y>-3.8 else .5; k.crystal((x*.85,y,-.6),(x+.34,y-.12,-.7-l),.25,ICE,seg=4,mirror=True)
k.blob((1.5,1.8,1.3),INK,e=.8,nu=10,nv=6,at=(0,-.7,-.75),studs=False)
# brow and crown of shards swept back
k.crystal((-.12,-1.62,1.42),(2.1,-.75,2.2),.36,DD,seg=5,mirror=True)
for x,a,b,q,c in ((.45,(0,.2,1.2),(.5,2.2,3.6),.46,ICE),(1.05,(0,.4,.9),(1.0,2.4,2.4),.42,PK),(1.3,(0,.5,.2),(1.5,2.0,.8),.38,D)): k.crystal((x,a[1],a[2]),(x+b[0],b[1],b[2]),q,c,seg=5,mirror=True)
k.crystal((0,0,1.3),(0,1.7,4.6),.5,B,seg=5)
k.group(n,T(0,-2.9,8.1,rx=8,rz=24))
k.nostuds((0,-4.6,8.7),1.2); k.nostuds((1,-6,7.6),1.2); k.glow(GL); zdone(k)
