import sys,math; sys.path.insert(0,__file__.rsplit('/',1)[0])
from helpers_a import *
k=setup('S024_Gelatitan',pitch=.76,tol=.3)
B,L,D,INK,GL,LEAF,LD='#38e0c0','#a8fff0','#128a7c','#03211f','#ffb01f','#4f9e2c','#2c6420'
# towering melted jelly body leaning over its prey
k.blob((5.6,4.4,5.0),B,e=.6,ev=.62,nu=26,nv=14,taper=.82,at=(0,.3,4.6))
k.blob((4.5,3.7,3.3),B,e=.62,ev=.65,nu=24,nv=12,at=(0,-.25,6.75))
k.blob((5.85,4.65,1.7),D,e=.62,ev=.8,nu=26,nv=6,at=(0,.3,2.85))
# vertical gullet with a burning core
k.blob((3.3,1.0,4.2),INK,e=.8,ev=.75,nu=24,nv=12,at=(0,-1.95,4.35),studs=False)
k.blob((2.2,.4,3.0),D,e=.9,nu=16,nv=8,at=(0,-2.36,4.3),studs=False)
k.blob((1.5,.4,2.2),'#7a3208',e=.9,nu=14,nv=8,at=(0,-2.46,4.3),studs=False)
k.blob((.8,.4,1.4),GL,e=.9,nu=12,nv=8,at=(0,-2.54,4.3),studs=False)
# long jelly fangs: uneven, some fused into bars
for x,z,l in ((-1.3,5.55,1.1),(-.78,6.0,1.7),(-.25,6.15,1.15),(.3,6.15,2.0),(.85,5.95,1.0),(1.32,5.5,1.35)): k.cone((x,-2.3,z),(x*.9,-2.62,z-l),.31,L,seg=7,mid=(x*.97,-2.72,z-l*.5))
for x,z,l in ((-1.15,3.0,1.3),(-.55,2.6,.95),(.05,2.5,1.5),(.6,2.6,.8),(1.18,3.05,1.15)): k.cone((x,-2.3,z),(x*.92,-2.6,z+l),.31,L,seg=7,mid=(x*.97,-2.7,z+l*.5))
for x in (-1.5,1.52): k.tube([(x,-2.0,5.4),(x*.93,-2.3,4.35),(x,-2.0,3.2)],[.3,.1,.3],B,seg=7,studs=False)
# three furious eyes under one melted lid
k.eye((0,-2.1,7.95),(.95,.95),GL,INK,pit=18,mirror=False,slit=.2)
k.eye((1.18,-2.0,7.05),(1.0,.62),GL,INK,yaw=20,tilt=-28,slit=.16)
k.tube([(0,-2.35,7.42),(.6,-2.42,7.35),(1.45,-2.15,7.75),(2.05,-1.5,8.2)],[.27,.3,.3,.08],D,seg=8,studs=False,mirror=True)
k.tube([(-.75,-1.95,8.35),(0,-2.05,8.72),(.75,-1.95,8.35)],[.08,.27,.08],D,seg=7,studs=False)
# melted ear-horns
k.tube([(1.45,-.1,7.6),(2.25,0,8.35),(2.55,-.1,9.25),(2.2,-.35,10.0)],[.85,.62,.36,.02],B,seg=10,mirror=True)
k.tube([(1.75,-.55,7.95),(2.28,-.42,8.5),(2.48,-.42,9.1)],[.3,.3,.03],D,seg=7,studs=False,mirror=True)
# torn jungle leaf stuck on like a crest
lf=[(-.1,0),(.55,.35),(.35,.6),(1.0,1.0),(.6,1.25),(.95,1.8),(.45,1.85),(.25,2.7),(-.1,2.0),(-.6,2.15),(-.5,1.5),(-.95,1.35),(-.6,.95),(-.85,.5)]
k.slab([(x*1.25,z*.95) for x,z in lf],.26,LEAF,bevel=.07,at=(0,-.75,8.5),rot=(-28,0,0))
k.slab([(x*1.1,z*.85) for x,z in lf],.26,LD,bevel=.07,at=(.35,-.35,8.5),rot=(-22,58,0),studs=False)
k.slab([(-x*1.1,z*.85) for x,z in lf],.26,LD,bevel=.07,at=(-.35,-.35,8.5),rot=(-22,-58,0),studs=False)
k.tube([(0,-.9,8.5),(0,-.35,9.6),(.15,.25,10.75)],[.15,.12,.03],LD,seg=6,studs=False)
# four limbs: huge knuckle-walking front pair, squat back pair
k.tube([(1.9,-.2,6.0),(3.05,-.5,5.2),(3.35,-1.0,3.2),(3.05,-1.6,1.3)],[1.05,1.0,.75,.9],B,seg=14,mirror=True)
k.blob((1.9,2.1,1.5),B,e=.6,nu=18,nv=9,at=(3.0,-1.75,.75),mirror=True)
for dx in (-.62,0,.62): k.cone((3.0+dx,-2.45,.75),(3.0+dx*1.25,-3.4,.05),.33,INK,mid=(3.0+dx*1.15,-3.15,.7),mirror=True)
k.tube([(1.7,1.5,3.2),(2.05,1.8,1.6),(2.1,1.7,.4)],[1.15,.95,1.1],B,seg=14,mirror=True)
for dx in (-.5,.1,.7): k.cone((2.1+dx,.95,.35),(2.15+dx*1.1,.2,.02),.28,INK,seg=6,mirror=True)
# drips
for i in range(12):
    a=2*math.pi*(i+.5)/12; c,s=math.cos(a),math.sin(a); l=.4+.7*((i*7)%5)/4
    if s<-.8: continue
    f=lambda w:math.copysign(abs(w)**.65,w)
    k.tube([(f(c)*2.55,.3+f(s)*2.0,2.6),(f(c)*2.6,.3+f(s)*2.05,2.2-l*.6),(f(c)*2.6,.3+f(s)*2.05,1.85-l),(f(c)*2.6,.3+f(s)*2.05,1.65-l)],[.42,.2,.27,.05],D,seg=7,studs=False)
# jagged back fin and tail
for z,y,l in ((7.6,1.35,.9),(6.4,1.95,1.15),(5.0,2.35,1.2),(3.7,2.4,1.0)): k.slab([(0,-.7),(l,-.1),(l*1.15,.75),(.25,.6),(0,.75)],.34,D,bevel=.08,at=(0,y-.2,z),rot=(0,0,90),studs=False)
k.nostuds((0,-2.2,4.4),2.0); k.nostuds((0,-2,7.7),1.0)
k.glow(GL); k.studs(); k.done()
